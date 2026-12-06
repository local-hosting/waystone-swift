import Foundation

/// Mirrors `waystone/src/core/utils/coordinates/validation.ts`.

public func isValidCoordinate(_ coordinate: LatLon) -> Bool {
    Coordinates.isValid(coordinate)
}