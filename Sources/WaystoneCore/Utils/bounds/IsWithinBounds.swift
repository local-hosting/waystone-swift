import Foundation

/// Mirrors `waystone/src/core/utils/bounds/is-within-bounds.ts`.

public func isWithinBounds(_ bounds: Bounds, coordinate: LatLon) -> Bool {
    BoundsCalculator.isWithin(bounds, coordinate: coordinate)
}