import Foundation

/// Coordinate to resolve into a human place name.
public struct ReverseGeocodeOptions: Sendable, Equatable {
    public var latitude: Double
    public var longitude: Double
    /// BCP-47 locale for returned names; nil uses the device locale.
    public var localeIdentifier: String?

    public init(latitude: Double, longitude: Double, localeIdentifier: String? = nil) {
        self.latitude = latitude
        self.longitude = longitude
        self.localeIdentifier = localeIdentifier
    }
}

/// Provider-neutral place components for one coordinate.
public struct ReverseGeocodeResult: Sendable, Equatable, Codable {
    public var name: String?
    public var neighborhood: String?
    public var city: String?
    public var county: String?
    public var region: String?
    public var country: String?

    public init(
        name: String? = nil,
        neighborhood: String? = nil,
        city: String? = nil,
        county: String? = nil,
        region: String? = nil,
        country: String? = nil
    ) {
        self.name = name
        self.neighborhood = neighborhood
        self.city = city
        self.county = county
        self.region = region
        self.country = country
    }

    /// Short label for a map card: neighborhood, then city, county, region, country.
    public var placeLabel: String? {
        [neighborhood, city, county, region, country]
            .lazy
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first { !$0.isEmpty }
    }
}
