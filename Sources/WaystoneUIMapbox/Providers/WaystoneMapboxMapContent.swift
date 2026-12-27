#if os(iOS) || os(visionOS)

import CoreLocation
import WaystoneContract
import WaystoneUI
import MapboxMaps
import SwiftUI

/// Mapbox-backed map content for placeholder, snapshot, and live phases.
struct WaystoneMapboxMapContent: View {
    let request: MapContentRequest

    @Environment(\.waystoneTransitionSnapshot) private var transitionSnapshot
    @Environment(\.waystoneMapIsTransitioning) private var mapIsTransitioning
    @State private var viewport: Viewport = .idle
    @State private var collapsedSnapshot: UIImage?
    @State private var zoomLevel: Float = 12
    @State private var currentZoom: CGFloat = 12
    @State private var isPlusEnabled = true
    @State private var isMinusEnabled = true
    @State private var liveCameraState: CameraState?
    @State private var selectedPinId: UUID?
    @State private var appliedCameraFrame: MapCameraFrame?
    @State private var trackedIdentity: LiveMapRequestIdentity?

    var body: some View {
        phaseContent
            .onAppear {
                seedTransitionSnapshotIfNeeded()
                seedViewportIfNeeded()
                seedSelectedPinIfNeeded()
                trackedIdentity = LiveMapRequestIdentity(request: request)
            }
            .onChange(of: transitionSnapshot) { _, snapshot in
                // Poster refresh while collapsed live runs must not swap the cover bitmap once seeded.
                guard collapsedSnapshot == nil else { return }
                seedTransitionSnapshotIfNeeded()
                _ = snapshot
            }
            .onChange(of: request.id) { _, _ in
                handleCardIdentityChange()
            }
            .onChange(of: request.mapProviderId) { _, _ in
                resetForProviderChange()
            }
            .onChange(of: request.cameraFrame) { _, frame in
                guard let frame else { return }
                guard LiveMapViewportLockPolicy.shouldApplyDeclaredCameraRetarget(
                    locksLiveViewport: request.locksLiveViewport
                ) else { return }
                // Never jump the live map backward to a lagging store/request frame. The user may
                // already be looking at a newer pan held in ``WaystoneLiveCameraCache``.
                if let live = WaystoneLiveCameraCache.frame(for: request.id),
                   !live.isApproximatelyEqual(to: frame) {
                    return
                }
                applyCameraFrame(frame)
            }
            .onChange(of: request.livePinGeometryEpoch) { _, _ in
                retargetForPinGeometryChange()
            }
            .onChange(of: request.selectedPinId) { _, pinId in
                selectedPinId = pinId
            }
            .preference(key: WaystoneSelectedPinIdKey.self, value: selectedPinId)
            .modifier(
                WaystoneSavedCameraAttachment(request: request) { frame in
                    appliedCameraFrame = frame
                    viewport = WaystoneMapViewport.from(frame)
                    zoomLevel = Float(frame.zoom)
                    currentZoom = CGFloat(frame.zoom)
                }
            )
            .modifier(
                WaystoneMapControllerAttachment(
                    mapID: request.id,
                    initialCamera: MapCameraFrameResolver.resolve(for: request),
                    applyCamera: { frame in
                        appliedCameraFrame = frame
                        withViewportAnimation(.easeInOut(duration: 0.4)) {
                            viewport = WaystoneMapViewport.from(frame)
                        }
                    }
                )
            )
    }


    private func seedTransitionSnapshotIfNeeded() {
        guard collapsedSnapshot == nil, let transitionSnapshot else { return }
        collapsedSnapshot = transitionSnapshot
    }

    private func handleCardIdentityChange() {
        let next = LiveMapRequestIdentity(request: request)
        let action = LiveMapRetargetPolicy.cardChangeAction(previous: trackedIdentity, next: next)
        switch action {
        case .retargetCameraAndPins:
            retargetForCardChange()
        case .reloadStyle:
            resetForCardChange()
        }
        trackedIdentity = next
    }

    /// Session-global surface: jump camera and swap pins without tearing down Mapbox.
    private func retargetForCardChange() {
        liveCameraState = nil
        appliedCameraFrame = nil
        seedSelectedPinIfNeeded()
        applyCameraFrame(request.cameraFrame)
        if let transitionSnapshot {
            collapsedSnapshot = transitionSnapshot
        }
    }

    /// Venues/geofence landed after a null-island warm — follow the card's declared camera and pins.
    private func retargetForPinGeometryChange() {
        seedSelectedPinIfNeeded()
        guard LiveMapViewportLockPolicy.shouldApplyDeclaredCameraRetarget(
            locksLiveViewport: request.locksLiveViewport
        ) else { return }
        WaystoneLiveCameraCache.remove(for: request.id)
        appliedCameraFrame = nil
        liveCameraState = nil
        applyCameraFrame(request.cameraFrame)
    }

    private func resetForCardChange() {
        appliedCameraFrame = nil
        collapsedSnapshot = nil
        liveCameraState = nil
        seedSelectedPinIfNeeded()
        applyCameraFrame(request.cameraFrame)
    }

    private func resetForProviderChange() {
        collapsedSnapshot = nil
        seedSelectedPinIfNeeded()
        applyCameraFrame(request.cameraFrame)
    }

    private func seedViewportIfNeeded() {
        guard case .idle = viewport else { return }
        applyCameraFrame(request.cameraFrame)
    }

    private func seedSelectedPinIfNeeded() {
        selectedPinId = request.selectedPinId
    }

    private func selectPin(_ pin: MapPin) {
        selectedPinId = pin.id
    }

    private func applyCameraFrame(_ frame: MapCameraFrame?) {
        var draft = request
        draft.cameraFrame = frame
        let resolved = MapCameraFrameResolver.resolve(for: draft)
        if let appliedCameraFrame, appliedCameraFrame.isApproximatelyEqual(to: resolved) {
            return
        }
        appliedCameraFrame = resolved
        viewport = WaystoneMapViewport.from(resolved)
        zoomLevel = Float(resolved.zoom)
        currentZoom = CGFloat(resolved.zoom)
    }

    @ViewBuilder
    private var phaseContent: some View {
        switch request.phase {
        case .placeholder:
            placeholderContent
        case .snapshot:
            WaystoneCollapsedSnapshotView(
                request: request,
                viewport: $viewport,
                snapshot: $collapsedSnapshot
            )
        case .live:
            WaystoneMapSurface(
                request: request,
                viewport: $viewport,
                zoomLevel: $zoomLevel,
                currentZoom: $currentZoom,
                isPlusEnabled: $isPlusEnabled,
                isMinusEnabled: $isMinusEnabled,
                liveCameraState: $liveCameraState,
                selectedPinId: selectedPinId,
                onPinTap: { pin, _ in selectPin(pin) },
                onPinInteractionBegan: {},
                // Fall back to the bridged transition snapshot directly: `collapsedSnapshot` is only seeded in
                // `onAppear`/`onChange`, which SwiftUI defers while `isTransitioning` is true. On the focused center slot
                // handoff that leaves it nil for the live surface's first frames, so the base layer would paint gray
                // ("image then vanishes"). The environment snapshot is available at construction, bridging that gap.
                frozenSnapshot: collapsedSnapshot ?? transitionSnapshot
            )
        }
    }

    private var placeholderContent: some View {
        ZStack {
            WaystoneMapTheme.placeholderBackground
            Text(request.title)
                .font(WaystoneMapTheme.placeholderTitleFont)
                .foregroundStyle(.secondary)
        }
    }
}

private extension MapPin {
    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}
#endif
