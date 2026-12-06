#if os(iOS) || os(visionOS) || os(tvOS) || os(macOS)

import CoreGraphics
import WaystoneContract

@MainActor
public enum WaystoneSnapshotCaptureRegistry {
    public enum CaptureError: Error, CustomStringConvertible {
        case noHandler(MapProviderId)

        public var description: String {
            switch self {
            case .noHandler(let provider):
                "no snapshot capture handler registered for provider \(provider.rawValue)"
            }
        }
    }

    public typealias Handler = @MainActor (
        MapContentRequest,
        CGSize,
        MapSnapshotPriority
    ) async throws -> WaystonePlatformImage?

    private static var handlers: [MapProviderId: Handler] = [:]

    public static func register(_ provider: MapProviderId, handler: @escaping Handler) {
        handlers[provider] = handler
    }

    public static func capture(
        request: MapContentRequest,
        size: CGSize,
        priority: MapSnapshotPriority = .background
    ) async throws -> WaystonePlatformImage? {
        let provider = MapProviderResolver.resolve(for: request)
        var resolved = request
        resolved.mapProviderId = provider
        guard let handler = handlers[provider] else {
            throw CaptureError.noHandler(provider)
        }
        let image = try await handler(resolved, size, priority)
        if let image {
            persistSnapshot(image: image, request: resolved, provider: provider)
        }
        return image
    }

    private static func persistSnapshot(
        image: WaystonePlatformImage,
        request: MapContentRequest,
        provider: MapProviderId
    ) {
        guard let cameraFrame = request.cameraFrame else { return }
        try? WaystoneMapSnapshotDiskStore.shared.save(
            mapId: request.id,
            provider: provider,
            image: image,
            cameraFrame: cameraFrame,
            selectedPinId: request.selectedPinId
        )
        MapLocalStore.shared.patch(
            mapID: request.id,
            cameraFrame: cameraFrame,
            selectedPinId: .some(request.selectedPinId)
        )
    }

    public static func resetForTesting() {
        handlers.removeAll()
    }
}
#endif
