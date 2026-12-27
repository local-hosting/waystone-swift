#if os(iOS) || os(visionOS) || os(tvOS) || os(macOS)

import WaystoneContract
import SwiftUI

/// Top-level map view — routes to registered map providers (Mapbox via WaystoneUIMapbox, Apple via WaystoneUI).
public struct WaystoneMapContent: View {
    let request: MapContentRequest
    @Environment(\.waystoneSavedCamera) private var savedCamera

    public init(request: MapContentRequest) {
        self.request = request
    }

    public var body: some View {
        if let savedCamera {
            WaystoneSavedCameraContent(
                store: savedCamera.store,
                request: request,
                persistenceID: savedCamera.mapID ?? request.id
            ) { resolved in
                mapContent(request: resolved)
            }
        } else {
            mapContent(request: request)
        }
    }

    private func mapContent(request: MapContentRequest) -> some View {
        Group {
            if let content = WaystoneMapProviderContentRegistry.content(for: request) {
                content
                    .id(WaystoneMapProviderRegistry.resolve(for: request))
            } else {
                missingProviderFallback
            }
        }
        .onAppear { MapOfflineContextLoader.loadIfNeeded(for: request) }
        .onChange(of: request.offlineContext) { _, _ in
            MapOfflineContextLoader.loadIfNeeded(for: request)
        }
        .allowsHitTesting(request.mapAcceptsUserInteraction)
        .preference(
            key: WaystoneMapInteractiveGesturesKey.self,
            value: request.mapAcceptsUserInteraction
        )
#if canImport(UIKit)
        .waystonePlatformMapUserInteraction(request.mapAcceptsUserInteraction)
        .waystoneIsolatePlatformMapAccessibility()
#endif
    }

    private var missingProviderFallback: some View {
        ZStack {
            WaystoneMapTheme.placeholderBackground
            Text("Map provider is not registered")
                .font(WaystoneMapTheme.placeholderTitleFont)
                .foregroundStyle(.secondary)
        }
    }
}

/// Host-driven map content that resolves placeholder / snapshot / live from host composition policy.
public struct WaystoneMapContentWithLifecycle: View {
    let id: String
    let policy: MapStagePolicy
    let lifecycle: MapLifecycleState
    let isExpanded: Bool
    let title: String
    let mapStyleURI: String
    let preferredZoom: Double
    let pins: [MapPin]
    let showUserPuck: Bool
    let mapProviderId: MapProviderId?
    let selectedPinId: UUID?
    let offlineContext: MapOfflineContextLoad?
    let cameraFrame: MapCameraFrame?

    public init(
        id: String,
        policy: MapStagePolicy,
        lifecycle: MapLifecycleState,
        isExpanded: Bool,
        title: String = "",
        mapStyleURI: String = "",
        preferredZoom: Double = 12,
        pins: [MapPin] = [],
        showUserPuck: Bool = false,
        mapProviderId: MapProviderId? = nil,
        selectedPinId: UUID? = nil,
        offlineContext: MapOfflineContextLoad? = nil,
        cameraFrame: MapCameraFrame? = nil
    ) {
        self.id = id
        self.policy = policy
        self.lifecycle = lifecycle
        self.isExpanded = isExpanded
        self.title = title
        self.mapStyleURI = mapStyleURI
        self.preferredZoom = preferredZoom
        self.pins = pins
        self.showUserPuck = showUserPuck
        self.mapProviderId = mapProviderId
        self.selectedPinId = selectedPinId
        self.offlineContext = offlineContext
        self.cameraFrame = cameraFrame
    }

    public var body: some View {
        WaystoneMapContent(
            request: MapContentRequestBuilder.make(
                id: id,
                policy: policy,
                lifecycle: lifecycle,
                isExpanded: isExpanded,
                title: title,
                mapStyleURI: mapStyleURI,
                preferredZoom: preferredZoom,
                pins: pins,
                showUserPuck: showUserPuck,
                mapProviderId: mapProviderId,
                cameraFrame: cameraFrame,
                selectedPinId: selectedPinId,
                offlineContext: offlineContext
            )
        )
        .environment(\.waystoneMapSurfaceReady, lifecycle.isSurfaceReady)
        .environment(\.waystoneMapIsTransitioning, lifecycle.isTransitioning)
    }
}
#endif
