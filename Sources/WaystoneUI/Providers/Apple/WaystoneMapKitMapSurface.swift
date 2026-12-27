#if os(iOS) || os(visionOS) || os(tvOS) || os(macOS)

import CoreLocation
import WaystoneContract
import MapKit
import SwiftUI

struct WaystoneMapKitMapSurface: View {
    let request: MapContentRequest
    @Binding var position: MapCameraPosition
    @Binding var zoomLevel: Float
    let selectedPinId: UUID?
    let onPinTap: (WaystoneContract.MapPin, Bool) -> Void
    let onPinInteractionBegan: () -> Void
    var onPinInteractionEnded: (() -> Void)?
    var frozenSnapshot: WaystonePlatformImage?

    @Environment(\.waystoneMapSurfaceReady) private var mapSurfaceReady
    @Environment(\.waystoneMapIsTransitioning) private var isTransitioning
    @Environment(\.waystoneAnimationSpeed) private var animationSpeed

    @State private var mapReady = false
    @State private var liveDidRender = false
    @State private var reportedCameraFrame: MapCameraFrame?
    @State private var pinsLayoutSettling = false
    @State private var lastSettledLayoutSize: CGSize = .zero
    @State private var trackedIdentity: LiveMapRequestIdentity?

    private var hideLiveMapPins: Bool {
        MapPinTransitionCoverPolicy.hideLiveMapPins(
            mapIsTransitioning: isTransitioning,
            pinsLayoutSettling: pinsLayoutSettling,
            livePainted: liveDidRender
        )
    }

    private func snapshotCoversLive(mapVisible: Bool) -> Bool {
        MapPinTransitionCoverPolicy.snapshotCoversLive(
            mapIsTransitioning: isTransitioning,
            pinsLayoutSettling: pinsLayoutSettling,
            livePainted: mapVisible && liveDidRender
        )
    }

    private func noteLayoutSizeChange(_ newSize: CGSize) {
        if MapPinLayoutSettlingPolicy.shouldBeginSettling(
            isTransitioning: isTransitioning,
            previousSize: lastSettledLayoutSize,
            newSize: newSize,
            mapReady: mapReady
        ) {
            pinsLayoutSettling = true
        }
    }

    private func markLayoutSettled(_ size: CGSize) {
        if MapSurfaceMountPolicy.isValidLayoutSize(size) {
            lastSettledLayoutSize = size
        }
        pinsLayoutSettling = false
    }

    private func handleCardIdentityChange() {
        let next = LiveMapRequestIdentity(request: request)
        let action = LiveMapRetargetPolicy.cardChangeAction(previous: trackedIdentity, next: next)
        switch action {
        case .retargetCameraAndPins:
            retargetForCardChange()
        case .reloadStyle:
            reloadForStyleChange()
        }
        trackedIdentity = next
    }

    private func retargetForCardChange() {
        let frame = MapCameraFrameResolver.resolve(for: request)
        if reportedCameraFrame?.isApproximatelyEqual(to: frame) != true {
            reportedCameraFrame = frame
        }
    }

    private func reloadForStyleChange() {
        liveDidRender = false
    }

    var body: some View {
        GeometryReader { geo in
            mapBody(size: geo.size)
        }
        .clipped()
    }


    private func syncMapReady(for size: CGSize) {
        let canMount = MapSurfaceMountPolicy.canMountMap(surfaceReady: mapSurfaceReady, layoutSize: size)
        mapReady = canMount
    }

    @ViewBuilder
    private func mapBody(size: CGSize) -> some View {
        let canMount = MapSurfaceMountPolicy.canMountMap(surfaceReady: mapSurfaceReady, layoutSize: size)
        let showMap = MapSurfaceMountPolicy.shouldShowLiveMap(
            canMount: canMount,
            mapReady: mapReady,
            isTransitioning: isTransitioning,
            liveAlreadyPainted: liveDidRender
        )
        // Reported to the host so it can lift the in-card cover once the surface shows map content.
        let showFrozenUnderlay = isTransitioning && frozenSnapshot != nil && !liveDidRender

        ZStack {
            // Backstop only — the snapshot cover below spans the pre-mount and unpainted windows.
            WaystoneMapTheme.placeholderBackground
            if showMap {
                liveMap(size: size)
            }
            // Mirror the Mapbox surface: keep the live map underneath and hold a cover above it until its
            // first paint so a cold load can't flash the surface's blank base. The cover is the frozen
            // snapshot when we have one (seamless continuity from the card image), the dark placeholder
            // otherwise — the underlay alone can't mask an opaque live base that composites above it.
            Group {
                if let snapshot = frozenSnapshot {
                    Image(waystoneImage: snapshot)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: size.width, height: size.height)
                        .clipped()
                } else {
                    WaystoneMapTheme.placeholderBackground
                        .frame(width: size.width, height: size.height)
                }
            }
            .opacity(
                MapPinTransitionCoverPolicy.coversLiveSurface(
                    livePainted: liveDidRender
                ) ? 1 : 0
            )
            .allowsHitTesting(false)
            .animation(
                .easeOut(duration: WaystoneMapCrossFadeConstants.scaledDuration(animationSpeed: animationSpeed)),
                value: liveDidRender
            )
        }
        .frame(width: size.width, height: size.height)
        .onChange(of: size) { _, newSize in
            noteLayoutSizeChange(newSize)
            syncMapReady(for: newSize)
        }
        .onChange(of: mapSurfaceReady) { _, _ in
            syncMapReady(for: size)
        }
        .onAppear {
            syncMapReady(for: size)
            if MapSurfaceMountPolicy.isValidLayoutSize(size) {
                lastSettledLayoutSize = size
            }
            trackedIdentity = LiveMapRequestIdentity(request: request)
        }
        .onDisappear {
            mapReady = false
            liveDidRender = false
            pinsLayoutSettling = false
            lastSettledLayoutSize = .zero
        }
        .onChange(of: request.id) { _, _ in
            handleCardIdentityChange()
        }
        .onChange(of: showMap) { _, isShowing in
            if !isShowing {
                guard !MapSurfaceMountPolicy.retainsWarmMountDuringTransitionGap(
                    isTransitioning: isTransitioning,
                    liveAlreadyPainted: liveDidRender
                ) else { return }
                liveDidRender = false
            }
        }
        .preference(key: WaystoneMapCameraFrameKey.self, value: reportedCameraFrame)
        .preference(key: WaystoneLiveRenderingKey.self, value: showMap && liveDidRender && !hideLiveMapPins)
        .preference(key: WaystoneLiveSurfaceRevealedKey.self, value: showMap && liveDidRender)
        .preference(
            key: WaystoneMapRenderedKey.self,
            value: (showMap && liveDidRender) || showFrozenUnderlay
        )
        .preference(key: WaystoneMapSnapshotCoversLiveKey.self, value: showMap && snapshotCoversLive(mapVisible: showMap))
        .onChange(of: isTransitioning) { wasTransitioning, transitioning in
            if transitioning, !wasTransitioning {
                pinsLayoutSettling = false
            }
        }
    }

    private func liveMap(size: CGSize) -> some View {
        Map(position: $position, interactionModes: request.mapAcceptsUserInteraction ? .all : []) {
            if request.showUserPuck {
                UserAnnotation()
            }
            if !hideLiveMapPins {
                ForEach(request.pins) { (pin: WaystoneContract.MapPin) in
                    pinAnnotation(for: pin)
                }
            }
        }
        .mapStyle(WaystoneMapProviderRegistry.apple.mapStyle.mapKitStyle)
        .onMapCameraChange(frequency: .continuous) { context in
            let camera = context.camera
            let zoom = WaystoneMapKitCamera.zoom(
                fromDistance: camera.distance,
                latitude: camera.centerCoordinate.latitude
            )
            zoomLevel = Float(zoom)
            WaystoneLiveCameraCache.note(WaystoneMapKitCamera.frame(from: camera), for: request.id)
        }
        .onMapCameraChange(frequency: .onEnd) { context in
            if pinsLayoutSettling {
                markLayoutSettled(size)
            } else if MapSurfaceMountPolicy.isValidLayoutSize(size) {
                lastSettledLayoutSize = size
            }
            if !liveDidRender {
                liveDidRender = true
            }
            let nextFrame = WaystoneMapKitCamera.frame(from: context.camera)
            WaystoneLiveCameraCache.note(nextFrame, for: request.id)
            if reportedCameraFrame?.isApproximatelyEqual(to: nextFrame) != true {
                reportedCameraFrame = nextFrame
            }
        }
        .allowsHitTesting(request.mapAcceptsUserInteraction)
        .waystoneIgnoresSafeArea(when: request.mapAcceptsUserInteraction)
        .mapSurfaceTouchShield(
            isActive: request.mapAcceptsUserInteraction,
            onBegan: onPinInteractionBegan,
            onEnded: onPinInteractionEnded
        )
        .frame(width: size.width, height: size.height)
        .clipped()
#if canImport(UIKit)
        .waystoneIsolatePlatformMapAccessibility()
#endif
    }

    @MapContentBuilder
    private func pinAnnotation(for pin: WaystoneContract.MapPin) -> some MapContent {
        let isSelected = selectedPinId == pin.id
        Annotation(pin.pinHeading, coordinate: pin.coordinate, anchor: .bottom) {
            WaystonePlacePinView(
                pin: pin,
                zoom: CGFloat(zoomLevel),
                tap: WaystoneTap(id: pin.id, coordinate: pin.coordinate),
                color: pin.isPrimary ? WaystoneMapTheme.accent : WaystoneMapTheme.secondary,
                pinStyle: pin.isPrimary ? .primary : .secondary,
                onTap: { tapped, _, isCircleTap in onPinTap(tapped, isCircleTap) },
                onInteractionBegan: onPinInteractionBegan,
                selected: isSelected,
                visible: true,
                allowCallout: true,
                showText: true
            )
        }
    }

}

private extension WaystoneContract.MapPin {
    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

private extension View {
    func mapSurfaceTouchShield(
        isActive: Bool,
        onBegan: @escaping () -> Void,
        onEnded: (() -> Void)?
    ) -> some View {
        modifier(MapKitSurfaceTouchShieldModifier(isActive: isActive, onBegan: onBegan, onEnded: onEnded))
    }
}

private struct MapKitSurfaceTouchShieldModifier: ViewModifier {
    let isActive: Bool
    let onBegan: () -> Void
    let onEnded: (() -> Void)?

    func body(content: Content) -> some View {
        if isActive {
            content.simultaneousGesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in onBegan() }
                    .onEnded { _ in onEnded?() }
            )
        } else {
            content
        }
    }
}
#endif
