#if os(iOS) || os(visionOS) || os(tvOS) || os(macOS)

import Combine
import Foundation
import SwiftUI
import WaystoneContract

/// Shared saved cameras for the card and expanded views of each map.
@MainActor
public final class WaystoneSavedCameraStore: ObservableObject {
    public let port: any MapCameraPersistPort

    @Published public private(set) var savedCameras: [String: MapCameraFrame] = [:]
    @Published public private(set) var saving: Set<String> = []
    /// Changes when a collapsed view should return to its saved or default camera.
    @Published public private(set) var restoreRevisions: [String: Int] = [:]

    private var loaded: Set<String> = []
    private var versions: [String: Int] = [:]

    public init(port: any MapCameraPersistPort) {
        self.port = port
    }

    public func savedCamera(for mapID: String) -> MapCameraFrame? {
        if let saved = savedCameras[mapID] { return saved }
        if loaded.contains(mapID) { return nil }
        return port.cachedCamera(mapID: mapID)
    }

    public func canSave(mapID: String) -> Bool {
        port.canSaveCamera(mapID: mapID)
    }

    @discardableResult
    public func load(mapID: String) async throws -> MapCameraFrame? {
        let version = versions[mapID, default: 0]
        let camera = try await port.loadCamera(mapID: mapID)
        guard versions[mapID, default: 0] == version, !saving.contains(mapID) else {
            return savedCamera(for: mapID)
        }
        loaded.insert(mapID)
        if savedCameras[mapID] != camera {
            savedCameras[mapID] = camera
        }
        return camera
    }

    public func save(_ camera: MapCameraFrame, mapID: String) async throws {
        guard canSave(mapID: mapID) else { throw MapCameraPersistenceError.notAllowed }
        guard !saving.contains(mapID) else { throw MapCameraPersistenceError.saveInProgress }
        saving.insert(mapID)
        versions[mapID, default: 0] += 1
        defer { saving.remove(mapID) }
        try await port.saveCamera(camera, mapID: mapID)
        loaded.insert(mapID)
        savedCameras[mapID] = camera
    }

    func restoreCollapsedView(mapID: String) {
        restoreRevisions[mapID, default: 0] += 1
    }
}

/// Local device storage for maps that do not use a host storage service.
@MainActor
public final class WaystoneLocalCameraPersistPort: MapCameraPersistPort {
    private let defaults: UserDefaults
    private let keyPrefix: String

    public init(defaults: UserDefaults = .standard, keyPrefix: String = "waystone.map.savedCamera.") {
        self.defaults = defaults
        self.keyPrefix = keyPrefix
    }

    public func cachedCamera(mapID: String) -> MapCameraFrame? {
        guard let data = defaults.data(forKey: keyPrefix + mapID) else { return nil }
        return try? JSONDecoder().decode(MapCameraFrame.self, from: data)
    }

    public func loadCamera(mapID: String) async throws -> MapCameraFrame? {
        guard let data = defaults.data(forKey: keyPrefix + mapID) else { return nil }
        return try JSONDecoder().decode(MapCameraFrame.self, from: data)
    }

    public func saveCamera(_ camera: MapCameraFrame, mapID: String) async throws {
        let data = try JSONEncoder().encode(camera)
        defaults.set(data, forKey: keyPrefix + mapID)
    }
}

public struct WaystoneSavedCameraBinding {
    let store: WaystoneSavedCameraStore
    let mapID: String?
}

private struct WaystoneSavedCameraKey: EnvironmentKey {
    static let defaultValue: WaystoneSavedCameraBinding? = nil
}

public extension EnvironmentValues {
    public var waystoneSavedCamera: WaystoneSavedCameraBinding? {
        get { self[WaystoneSavedCameraKey.self] }
        set { self[WaystoneSavedCameraKey.self] = newValue }
    }
}

public extension View {
    /// Uses saved cameras for this map. Pass `mapID` when the storage key differs from the view's map id.
    func waystoneSavedCameras(_ store: WaystoneSavedCameraStore, mapID: String? = nil) -> some View {
        environment(\.waystoneSavedCamera, WaystoneSavedCameraBinding(store: store, mapID: mapID))
    }
}

/// Resolves the saved camera before rendering either provider.
struct WaystoneSavedCameraContent<Content: View>: View {
    @ObservedObject var store: WaystoneSavedCameraStore
    let request: MapContentRequest
    let persistenceID: String
    let content: (MapContentRequest) -> Content

    var body: some View {
        let saved = store.savedCamera(for: persistenceID)
        let resolved = resolve(saved: saved)
        content(resolved)
            .environment(
                \.waystoneSavedCameraState,
                WaystoneSavedCameraState(
                    store: store,
                    persistenceID: persistenceID,
                    saved: saved,
                    restoreRevision: store.restoreRevisions[persistenceID, default: 0]
                )
            )
            .task(id: persistenceID) {
                _ = try? await store.load(mapID: persistenceID)
            }
            .onDisappear {
                if request.isExpanded {
                    store.restoreCollapsedView(mapID: persistenceID)
                }
            }
    }

    private func resolve(saved: MapCameraFrame?) -> MapContentRequest {
        var next = request
        if let saved {
            next.cameraFrame = saved
        }
        return next
    }
}

struct WaystoneSavedCameraState {
    let store: WaystoneSavedCameraStore
    let persistenceID: String
    let saved: MapCameraFrame?
    let restoreRevision: Int
}

private struct WaystoneSavedCameraStateKey: EnvironmentKey {
    static let defaultValue: WaystoneSavedCameraState? = nil
}

extension EnvironmentValues {
    var waystoneSavedCameraState: WaystoneSavedCameraState? {
        get { self[WaystoneSavedCameraStateKey.self] }
        set { self[WaystoneSavedCameraStateKey.self] = newValue }
    }
}

/// Applies saved-camera changes to a mounted provider, including cards that remain mounted below an expanded map.
public struct WaystoneSavedCameraAttachment: ViewModifier {
    @Environment(\.waystoneSavedCameraState) private var state

    let request: MapContentRequest
    let applyCamera: (MapCameraFrame) -> Void

    public init(request: MapContentRequest, applyCamera: @escaping (MapCameraFrame) -> Void) {
        self.request = request
        self.applyCamera = applyCamera
    }

    public func body(content: Content) -> some View {
        content
            .onChange(of: state?.saved) { _, saved in
                guard state != nil, let saved else { return }
                apply(saved)
            }
            .onChange(of: state?.restoreRevision) { _, _ in
                guard let state, !request.isExpanded else { return }
                var declared = request
                if let saved = state.saved {
                    declared.cameraFrame = saved
                }
                apply(MapCameraFrameResolver.resolve(for: declared))
            }
            .onAppear {
                guard let saved = state?.saved else { return }
                apply(saved)
            }
    }

    private func apply(_ frame: MapCameraFrame) {
        WaystoneLiveCameraCache.note(frame, for: request.id)
        applyCamera(frame)
    }
}

#endif
