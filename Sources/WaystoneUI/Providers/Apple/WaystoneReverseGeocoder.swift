import CoreLocation
import Foundation
import WaystoneContract

/// Apple reverse geocoding (CoreLocation / Apple Maps) into ``ReverseGeocodeResult``.
public enum WaystoneReverseGeocoder {
    /// Resolve one coordinate. Nil when Apple has no placemark for it.
    /// Apple throttles bursts — callers should cache results per map.
    public static func reverseGeocode(_ options: ReverseGeocodeOptions) async throws -> ReverseGeocodeResult? {
        let location = CLLocation(latitude: options.latitude, longitude: options.longitude)
        let locale = options.localeIdentifier.map(Locale.init(identifier:))
        let placemarks = try await CLGeocoder().reverseGeocodeLocation(location, preferredLocale: locale)
        return placemarks.first.map(result(from:))
    }

    /// Place label for one coordinate (see ``ReverseGeocodeResult/placeLabel``).
    public static func placeLabel(_ options: ReverseGeocodeOptions) async throws -> String? {
        try await reverseGeocode(options)?.placeLabel
    }

    static func result(from placemark: CLPlacemark) -> ReverseGeocodeResult {
        ReverseGeocodeResult(
            name: placemark.name,
            neighborhood: placemark.subLocality,
            city: placemark.locality,
            county: placemark.subAdministrativeArea,
            region: placemark.administrativeArea,
            country: placemark.country
        )
    }
}
