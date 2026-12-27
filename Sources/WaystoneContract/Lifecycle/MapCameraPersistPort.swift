import Foundation

/// Camera storage supplied by the host, independent of any storage implementation.
@MainActor
public protocol MapCameraPersistPort: AnyObject {
    func loadCamera(mapID: String) async throws -> MapCameraFrame?
    func saveCamera(_ camera: MapCameraFrame, mapID: String) async throws
    func canSaveCamera(mapID: String) -> Bool
    /// Optional synchronous value used for the first render.
    func cachedCamera(mapID: String) -> MapCameraFrame?
}

public extension MapCameraPersistPort {
    func canSaveCamera(mapID: String) -> Bool { true }
    func cachedCamera(mapID: String) -> MapCameraFrame? { nil }
}

public enum MapCameraPersistencePolicy {
    /// Same tolerance as TypeScript `isMapViewDirty`.
    public static let tolerance = MapCameraFrame.ApproximateMatch(
        centerDegrees: 1e-6,
        zoom: 1e-6,
        bearing: 1e-6,
        pitch: 1e-6
    )

    public static func isSame(_ a: MapCameraFrame?, _ b: MapCameraFrame?) -> Bool {
        guard let a, let b else { return false }
        return a.isApproximatelyEqual(to: b, tolerance: tolerance)
    }

    public static func isDirty(live: MapCameraFrame?, saved: MapCameraFrame?) -> Bool {
        guard let live else { return false }
        guard let saved else { return true }
        return !isSame(live, saved)
    }

    public static func shouldApplyRefresh(
        incoming: MapCameraFrame?,
        saved: MapCameraFrame?,
        live: MapCameraFrame?
    ) -> Bool {
        guard let incoming else { return false }
        if isSame(saved, incoming) { return false }
        if isSame(live, incoming) { return false }
        return true
    }
}

public enum MapCameraPersistenceError: Error, Equatable {
    case notAllowed
    case saveInProgress
    case mapNotAttached
}
