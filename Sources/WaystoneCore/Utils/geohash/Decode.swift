import Foundation

/// Mirrors `waystone/src/core/utils/geohash/decode.ts`.

public func decodeGeohash(_ hash: String) throws -> LatLon {
    try Geohash.decode(hash)
}