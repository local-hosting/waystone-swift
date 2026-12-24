import WaystoneContract
import XCTest

final class ReverseGeocodeResultTests: XCTestCase {
    func testPlaceLabelPrefersNeighborhood() {
        let result = ReverseGeocodeResult(name: "1 Main St", neighborhood: "Mission", city: "San Francisco", region: "CA")
        XCTAssertEqual(result.placeLabel, "Mission")
    }

    func testPlaceLabelFallsBackThroughCityCountyRegionCountry() {
        XCTAssertEqual(ReverseGeocodeResult(city: "Portland", county: "Multnomah").placeLabel, "Portland")
        XCTAssertEqual(ReverseGeocodeResult(county: "Marin County", region: "CA").placeLabel, "Marin County")
        XCTAssertEqual(ReverseGeocodeResult(region: "Ontario", country: "Canada").placeLabel, "Ontario")
        XCTAssertEqual(ReverseGeocodeResult(country: "Iceland").placeLabel, "Iceland")
    }

    func testPlaceLabelSkipsBlankComponentsAndIgnoresStreetName() {
        let result = ReverseGeocodeResult(name: "Trailhead", neighborhood: "  ", city: "", county: "Teton County")
        XCTAssertEqual(result.placeLabel, "Teton County")
        XCTAssertNil(ReverseGeocodeResult(name: "Open ocean").placeLabel)
    }

    func testResultRoundTripsThroughCodableForCaching() throws {
        let result = ReverseGeocodeResult(neighborhood: "Le Marais", city: "Paris", country: "France")
        let decoded = try JSONDecoder().decode(ReverseGeocodeResult.self, from: JSONEncoder().encode(result))
        XCTAssertEqual(decoded, result)
    }
}
