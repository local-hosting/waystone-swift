import WaystoneContract
import SwiftUI

/// Hosts may read this preference to skip rasterization (e.g. `drawingGroup`) while a live Mapbox surface is mounted.
public struct WaystoneLiveRenderingKey: PreferenceKey {
    public static var defaultValue = false

    public static func reduce(value: inout Bool, nextValue: () -> Bool) {
        value = value || nextValue()
    }
}

/// When true, the map has visible raster content (snapshot or live frame) for the host to observe.
public struct WaystoneMapRenderedKey: PreferenceKey {
    public static var defaultValue = false

    public static func reduce(value: inout Bool, nextValue: () -> Bool) {
        value = value || nextValue()
    }
}

/// When true, the map owns pan/zoom gestures; host chrome should defer competing drag handlers.

/// When true, the live map surface is visible (cover lifted, camera settled) — not merely a frozen underlay.
public struct WaystoneLiveSurfaceRevealedKey: PreferenceKey {
    public static var defaultValue = false

    public static func reduce(value: inout Bool, nextValue: () -> Bool) {
        value = value || nextValue()
    }
}

public struct WaystoneMapInteractiveGesturesKey: PreferenceKey {
    public static var defaultValue = false

    public static func reduce(value: inout Bool, nextValue: () -> Bool) {
        value = value || nextValue()
    }
}

/// Latest selected pin id from a live map surface — hosts may persist across remounts.
public struct WaystoneSelectedPinIdKey: PreferenceKey {
    public static var defaultValue: UUID? = nil

    public static func reduce(value: inout UUID?, nextValue: () -> UUID?) {
        if let next = nextValue() {
            value = next
        }
    }
}

/// When true, the card slot should keep its peek snapshot (baked pins) over painted live map tiles.
public struct WaystoneMapSnapshotCoversLiveKey: PreferenceKey {
    public static var defaultValue = false

    public static func reduce(value: inout Bool, nextValue: () -> Bool) {
        value = value || nextValue()
    }
}

/// When true, the card slot peek snapshot is still opaque (including mid crossfade) — hosts defer live chrome until false.
public struct WaystoneMapSnapshotVisibleKey: PreferenceKey {
    public static var defaultValue = false

    public static func reduce(value: inout Bool, nextValue: () -> Bool) {
        value = value || nextValue()
    }
}

/// Latest provider-neutral camera frame from a live map surface — hosts may persist across provider switches.
public struct WaystoneMapCameraFrameKey: PreferenceKey {
    public static var defaultValue: MapCameraFrame? = nil

    public static func reduce(value: inout MapCameraFrame?, nextValue: () -> MapCameraFrame?) {
        if let next = nextValue() {
            value = next
        }
    }
}

private struct WaystoneMapSurfaceReadyKey: EnvironmentKey {
    static let defaultValue = true
}

private struct WaystoneMapIsTransitioningKey: EnvironmentKey {
    static let defaultValue = false
}

private struct WaystoneAnimationSpeedKey: EnvironmentKey {
    static let defaultValue: Double = 1.0
}

private struct WaystoneCardTransitionBaseSizeKey: EnvironmentKey {
    static let defaultValue: CGSize = .zero
}

private struct WaystoneCardTransitionTargetSizeKey: EnvironmentKey {
    static let defaultValue: CGSize = .zero
}

private struct WaystoneCardTransitionFullTargetSizeKey: EnvironmentKey {
    static let defaultValue: CGSize = .zero
}

#if os(iOS) || os(visionOS) || os(tvOS) || os(macOS)
private struct WaystoneTransitionSnapshotKey: EnvironmentKey {
    static let defaultValue: WaystonePlatformImage? = nil
}
#endif

public extension EnvironmentValues {
    /// When `false`, Waystone defers mounting the live Mapbox view until layout is stable.
    var waystoneMapSurfaceReady: Bool {
        get { self[WaystoneMapSurfaceReadyKey.self] }
        set { self[WaystoneMapSurfaceReadyKey.self] = newValue }
    }

    /// When `true`, Waystone may show a frozen snapshot overlay during host-driven transitions.
    var waystoneMapIsTransitioning: Bool {
        get { self[WaystoneMapIsTransitioningKey.self] }
        set { self[WaystoneMapIsTransitioningKey.self] = newValue }
    }

    /// Scales live-map snapshot cross-fade (pair with host ``CX.Animation.speed`` when using Corio).
    var waystoneAnimationSpeed: Double {
        get { self[WaystoneAnimationSpeedKey.self] }
        set { self[WaystoneAnimationSpeedKey.self] = newValue }
    }

    /// Collapsed card size when expand/collapse spring begins — drives snapshot vertical reveal.
    var waystoneCardTransitionBaseSize: CGSize {
        get { self[WaystoneCardTransitionBaseSizeKey.self] }
        set { self[WaystoneCardTransitionBaseSizeKey.self] = newValue }
    }

    /// Current spring target card size — pair with ``waystoneCardTransitionBaseSize``.
    var waystoneCardTransitionTargetSize: CGSize {
        get { self[WaystoneCardTransitionTargetSizeKey.self] }
        set { self[WaystoneCardTransitionTargetSizeKey.self] = newValue }
    }

    /// Final expanded card size for the active spring — snapshot source height uses this, not the in-flight target.
    var waystoneCardTransitionFullTargetSize: CGSize {
        get { self[WaystoneCardTransitionFullTargetSizeKey.self] }
        set { self[WaystoneCardTransitionFullTargetSizeKey.self] = newValue }
    }

#if os(iOS) || os(visionOS) || os(tvOS) || os(macOS)
    /// Host-owned static snapshot (e.g. card fan capture) for live-map crossfade on expand/remount.
    var waystoneTransitionSnapshot: WaystonePlatformImage? {
        get { self[WaystoneTransitionSnapshotKey.self] }
        set { self[WaystoneTransitionSnapshotKey.self] = newValue }
    }
#endif
}

extension View {
    public func waystoneIgnoresSafeArea(when active: Bool) -> some View {
        modifier(WaystoneConditionalIgnoresSafeArea(active: active))
    }
}

private struct WaystoneConditionalIgnoresSafeArea: ViewModifier {
    let active: Bool

    func body(content: Content) -> some View {
        if active {
            content.ignoresSafeArea()
        } else {
            content
        }
    }
}
