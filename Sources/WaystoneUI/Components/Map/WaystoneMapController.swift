#if os(iOS) || os(visionOS) || os(tvOS) || os(macOS)

import Combine
import CoreLocation
import Foundation
import SwiftUI
import WaystoneContract

/// Connects map controls to the live camera of either map provider.
@MainActor
public final class WaystoneMapController: NSObject, ObservableObject, CLLocationManagerDelegate {
    public let minZoom: Double
    public let maxZoom: Double

    @Published public private(set) var zoom: Double?
    @Published public private(set) var isAttached = false
    @Published public private(set) var hasLocationPermission = false
    @Published var locationError: String?
    @Published public private(set) var isViewDirty = false
    @Published var saveError: String?

    private var savedCameraStore: WaystoneSavedCameraStore?
    private var persistenceID: String?
    private var baselineCamera: MapCameraFrame?
    private var liveCamera: MapCameraFrame?
    private var savedCameraSubscription: AnyCancellable?

    private var owner: UUID?
    private var applyCamera: ((MapCameraFrame) -> Void)?
    private var readCamera: (() -> MapCameraFrame)?
    private var pendingTarget: (frame: MapCameraFrame, until: Date)?
    private var locationManager: CLLocationManager?
    private var awaitingLocation = false

    public init(minZoom: Double = 10, maxZoom: Double = 19) {
        precondition(minZoom <= maxZoom, "Minimum zoom must not exceed maximum zoom")
        self.minZoom = minZoom
        self.maxZoom = maxZoom
        super.init()
    }

    public var canZoomIn: Bool {
        isAttached && (zoom ?? minZoom) < maxZoom
    }

    public var canZoomOut: Bool {
        isAttached && (zoom ?? maxZoom) > minZoom
    }

    public func zoomIn() {
        zoom(by: 1)
    }

    public func zoomOut() {
        zoom(by: -1)
    }

    public var savedCamera: MapCameraFrame? {
        guard let savedCameraStore, let persistenceID else { return nil }
        return savedCameraStore.savedCamera(for: persistenceID)
    }

    public var canSaveCamera: Bool {
        guard isAttached, let savedCameraStore, let persistenceID else { return false }
        return isViewDirty
            && !savedCameraStore.saving.contains(persistenceID)
            && savedCameraStore.canSave(mapID: persistenceID)
    }

    public func saveCamera() async throws {
        guard isAttached, let readCamera, let savedCameraStore, let persistenceID else {
            throw MapCameraPersistenceError.mapNotAttached
        }
        let frame = currentTarget(readCamera)
        try await savedCameraStore.save(frame, mapID: persistenceID)
        if self.savedCameraStore === savedCameraStore, self.persistenceID == persistenceID {
            baselineCamera = frame
            updateDirtyState()
        }
    }

    public func revertCamera() {
        guard isAttached, let applyCamera, let target = savedCamera ?? baselineCamera else { return }
        move(to: target, apply: applyCamera)
    }

    func configurePersistence(
        store: WaystoneSavedCameraStore?,
        mapID: String,
        initialCamera: MapCameraFrame
    ) {
        savedCameraStore = store
        persistenceID = store == nil ? nil : mapID
        baselineCamera = store?.savedCamera(for: mapID) ?? initialCamera
        savedCameraSubscription = store?.objectWillChange.sink { [weak self] _ in
            DispatchQueue.main.async {
                self?.objectWillChange.send()
                self?.updateDirtyState()
            }
        }
        updateDirtyState()
    }

    private func updateDirtyState() {
        let dirty = savedCameraStore != nil
            && MapCameraPersistencePolicy.isDirty(
                live: liveCamera,
                saved: savedCamera ?? baselineCamera
            )
        if isViewDirty != dirty {
            isViewDirty = dirty
        }
    }

    public func locateUser() {
        guard isAttached else { return }
        let manager = getLocationManager()
        awaitingLocation = true
        handleAuthorization(manager)
    }

    public func attach(
        owner: UUID,
        readCamera: @escaping () -> MapCameraFrame,
        applyCamera: @escaping (MapCameraFrame) -> Void
    ) {
        self.owner = owner
        self.readCamera = readCamera
        self.applyCamera = applyCamera
        pendingTarget = nil
        liveCamera = readCamera()
        zoom = liveCamera?.zoom
        isAttached = true
        updateDirtyState()
        refreshLocationPermission()
    }

    public func detach(owner: UUID) {
        guard self.owner == owner else { return }
        self.owner = nil
        readCamera = nil
        applyCamera = nil
        pendingTarget = nil
        awaitingLocation = false
        isAttached = false
    }

    public func reportCamera(_ frame: MapCameraFrame) {
        guard isAttached else { return }
        if let pendingTarget {
            if frame.isApproximatelyEqual(to: pendingTarget.frame) || Date() >= pendingTarget.until {
                self.pendingTarget = nil
            } else {
                return
            }
        }
        liveCamera = frame
        updateDirtyState()
        if zoom != frame.zoom {
            zoom = frame.zoom
        }
    }

    private func zoom(by delta: Double) {
        guard let applyCamera, let readCamera else { return }
        var frame = currentTarget(readCamera)
        if delta > 0 && frame.zoom >= maxZoom { return }
        if delta < 0 && frame.zoom <= minZoom { return }
        let nextZoom = min(max(frame.zoom + delta, minZoom), maxZoom)
        guard nextZoom != frame.zoom else { return }
        frame.zoom = nextZoom
        move(to: frame, apply: applyCamera)
    }

    private func currentTarget(_ readCamera: () -> MapCameraFrame) -> MapCameraFrame {
        if let pendingTarget, Date() < pendingTarget.until {
            return pendingTarget.frame
        }
        return readCamera()
    }

    private func move(to frame: MapCameraFrame, apply: (MapCameraFrame) -> Void) {
        pendingTarget = (frame, Date().addingTimeInterval(0.6))
        zoom = frame.zoom
        liveCamera = frame
        updateDirtyState()
        apply(frame)
    }

    private func getLocationManager() -> CLLocationManager {
        if let locationManager { return locationManager }
        let manager = CLLocationManager()
        manager.delegate = self
        locationManager = manager
        return manager
    }

    private func refreshLocationPermission() {
        let status = getLocationManager().authorizationStatus
        hasLocationPermission = isAuthorized(status)
    }

    private func isAuthorized(_ status: CLAuthorizationStatus) -> Bool {
        #if os(iOS) || os(visionOS) || os(tvOS)
        return status == .authorizedWhenInUse || status == .authorizedAlways
        #else
        return status == .authorizedAlways
        #endif
    }

    private func handleAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        hasLocationPermission = isAuthorized(status)
        guard awaitingLocation else { return }
        switch status {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .authorizedAlways, .authorizedWhenInUse:
            if let location = manager.location, abs(location.timestamp.timeIntervalSinceNow) < 60 {
                center(on: location)
            } else {
                manager.requestLocation()
            }
        case .denied, .restricted:
            awaitingLocation = false
            locationError = "Allow location access for this app in Settings to show your location."
        @unknown default:
            awaitingLocation = false
            locationError = "Your location is currently unavailable."
        }
    }

    private func center(on location: CLLocation) {
        guard awaitingLocation, let applyCamera, let readCamera else { return }
        awaitingLocation = false
        var frame = currentTarget(readCamera)
        frame.centerLatitude = location.coordinate.latitude
        frame.centerLongitude = location.coordinate.longitude
        move(to: frame, apply: applyCamera)
    }

    nonisolated public func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        MainActor.assumeIsolated {
            if let locationManager {
                handleAuthorization(locationManager)
            }
        }
    }

    nonisolated public func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        MainActor.assumeIsolated {
            center(on: location)
        }
    }

    nonisolated public func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        MainActor.assumeIsolated {
            guard awaitingLocation else { return }
            awaitingLocation = false
            locationError = "Your location is currently unavailable. Try again in a moment."
        }
    }
}

private struct WaystoneMapControllerKey: EnvironmentKey {
    static let defaultValue: WaystoneMapController? = nil
}

public extension EnvironmentValues {
    var waystoneMapController: WaystoneMapController? {
        get { self[WaystoneMapControllerKey.self] }
        set { self[WaystoneMapControllerKey.self] = newValue }
    }
}

public extension View {
    /// Connects this map to controls that share the same controller.
    func waystoneMapController(_ controller: WaystoneMapController) -> some View {
        environment(\.waystoneMapController, controller)
    }
}

public struct WaystoneMapControllerAttachment: ViewModifier {
    @Environment(\.waystoneMapController) private var controller
    @Environment(\.waystoneSavedCameraState) private var savedCameraState
    @State private var owner = UUID()
    @State private var attachedController: WaystoneMapController?

    let mapID: String
    let initialCamera: MapCameraFrame
    let applyCamera: (MapCameraFrame) -> Void

    public init(
        mapID: String,
        initialCamera: MapCameraFrame,
        applyCamera: @escaping (MapCameraFrame) -> Void
    ) {
        self.mapID = mapID
        self.initialCamera = initialCamera
        self.applyCamera = applyCamera
    }

    public func body(content: Content) -> some View {
        content
            .onAppear { attach() }
            .onChange(of: mapID) { _, _ in attach() }
            .onChange(of: savedCameraState?.persistenceID) { _, _ in attach() }
            .onChange(of: savedCameraState.map { ObjectIdentifier($0.store) }) { _, _ in attach() }
            .onChange(of: controller.map(ObjectIdentifier.init)) { _, _ in
                attach()
            }
            .onDisappear {
                controller?.detach(owner: owner)
            }
            .onPreferenceChange(WaystoneMapCameraFrameKey.self) { frame in
                if let frame {
                    controller?.reportCamera(frame)
                }
            }
    }

    private func attach() {
        attachedController?.detach(owner: owner)
        attachedController = controller
        let mapID = mapID
        let initialCamera = initialCamera
        controller?.attach(
            owner: owner,
            readCamera: {
                WaystoneLiveCameraCache.frame(for: mapID) ?? initialCamera
            },
            applyCamera: { frame in
                WaystoneLiveCameraCache.note(frame, for: mapID)
                applyCamera(frame)
            }
        )
        controller?.configurePersistence(
            store: savedCameraState?.store,
            mapID: savedCameraState?.persistenceID ?? mapID,
            initialCamera: savedCameraState?.saved ?? initialCamera
        )
    }
}

#endif
