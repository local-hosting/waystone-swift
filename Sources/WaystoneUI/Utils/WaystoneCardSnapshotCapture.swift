#if os(iOS) || os(visionOS) || os(tvOS) || os(macOS)

import CoreLocation
import WaystoneContract
import MapKit
import SwiftUI

/// Captures card peek snapshots for any registered map provider.
public enum WaystoneCardSnapshotCapture {
    public static func capture(
        request: MapContentRequest,
        size: CGSize,
        priority: MapSnapshotPriority = .background
    ) async throws -> WaystonePlatformImage? {
        try await WaystoneSnapshotCaptureRegistry.capture(
            request: request,
            size: size,
            priority: priority
        )
    }

    static func captureApple(request: MapContentRequest, size: CGSize) async -> WaystonePlatformImage? {
        let coordinates = request.pins.map {
            CLLocationCoordinate2D(latitude: $0.latitude, longitude: $0.longitude)
        }
        let position: MapCameraPosition
        if let frame = request.cameraFrame {
            position = WaystoneMapKitCamera.from(frame)
        } else {
            position = WaystoneMapKitCamera.initialPosition(
                coordinates: coordinates,
                preferredZoom: request.preferredZoom
            )
        }
        let mapStyle = WaystoneMapProviderRegistry.apple.mapStyle
        return await WaystoneMapKitSnapshotService.capture(
            position: position,
            request: request,
            size: size,
            mapStyle: mapStyle
        )
    }
}
#endif
