import Foundation

/// Mirrors `waystone/src/core/utils/interpolation/along-path.ts`.

public func interpolateAlongPath(fraction: Double, coordinates: [LatLon]) -> LatLon? {
    Interpolation.alongPath(fraction: fraction, coordinates: coordinates)
}

public func interpolateAlongPath(fraction: Double, lineString: GeoJSONLineString) -> LatLon? {
    Interpolation.alongPath(fraction: fraction, lineString: lineString)
}

public func interpolateAlongPath(fraction: Double, positions: [(Double, Double)]) -> LatLon? {
    Interpolation.alongPath(fraction: fraction, positions: positions)
}