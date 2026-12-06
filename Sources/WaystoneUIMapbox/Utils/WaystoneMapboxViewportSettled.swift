#if os(iOS)
import Foundation
import WaystoneUI
import MapboxMaps

public enum WaystoneMapboxViewportSettled {
    /// Observe viewport settle events on a Mapbox map.
    public static func observe(
        map: MapboxMap,
        onSettled: @escaping () -> Void
    ) -> [Cancelable] {
        let coordinator = WaystoneMapViewportSettledCoordinator(onSettled: onSettled)

        return [
            map.onMapIdle.observe { _ in coordinator.handleInteractionEnd() },
            map.onCameraChanged.observe { _ in coordinator.handleMove() },
        ]
    }
}
#endif
