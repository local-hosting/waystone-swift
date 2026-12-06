import Foundation

/// Mirrors `waystone/src/core/utils/geohash/validation.ts`.

public func validateGeohash(_ hash: String) -> Bool {
    Geohash.isValid(hash)
}