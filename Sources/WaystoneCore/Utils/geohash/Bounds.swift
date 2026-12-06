import Foundation

/// Mirrors `waystone/src/core/utils/geohash/bounds.ts`.

public func geohashBounds(_ hash: String) throws -> Bounds {
    try Geohash.bounds(hash)
}