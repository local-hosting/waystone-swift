#if os(iOS) || os(visionOS) || os(tvOS) || os(macOS)

import Foundation
import XCTest
import WaystoneContract
@testable import WaystoneUI

@MainActor
private final class TestCameraPort: MapCameraPersistPort {
    var cameras: [String: MapCameraFrame] = [:]
    var writes = 0
    var fail = false
    var writable = true

    func loadCamera(mapID: String) async throws -> MapCameraFrame? {
        cameras[mapID]
    }

    func saveCamera(_ camera: MapCameraFrame, mapID: String) async throws {
        if fail { throw MapCameraPersistenceError.notAllowed }
        writes += 1
        cameras[mapID] = camera
    }

    func canSaveCamera(mapID: String) -> Bool { writable }
}

private struct SavedCameraFixtures: Decodable {
    struct Camera: Decodable {
        let center: [Double]
        let zoom: Double
        let pitch: Double
        let bearing: Double

        var frame: MapCameraFrame {
            MapCameraFrame(
                centerLatitude: center[1],
                centerLongitude: center[0],
                zoom: zoom,
                bearing: bearing,
                pitch: pitch
            )
        }
    }

    struct Case: Decodable {
        let name: String
        let live: Camera?
        let dirty: Bool
    }

    let saved: Camera
    let cases: [Case]
}

@MainActor
final class WaystoneSavedCameraTests: XCTestCase {
    func testSharedComparisonFixtures() throws {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("WaystoneCoreTests/Fixtures/saved-map-camera-fixtures.json")
        let fixtures = try JSONDecoder().decode(SavedCameraFixtures.self, from: Data(contentsOf: url))
        for item in fixtures.cases {
            XCTAssertEqual(
                MapCameraPersistencePolicy.isDirty(live: item.live?.frame, saved: fixtures.saved.frame),
                item.dirty,
                item.name
            )
        }
    }

    func testSaveRestoreAndRevert() async throws {
        let port = TestCameraPort()
        let store = WaystoneSavedCameraStore(port: port)
        let initial = MapCameraFrame(centerLatitude: 45.5, centerLongitude: -73.5, zoom: 12, pitch: 0)
        var camera = initial
        let controller = WaystoneMapController()
        controller.attach(
            owner: UUID(),
            readCamera: { camera },
            applyCamera: { camera = $0 }
        )
        controller.configurePersistence(store: store, mapID: "map", initialCamera: initial)

        controller.zoomIn()
        XCTAssertTrue(controller.canSaveCamera)
        XCTAssertEqual(port.writes, 0)

        try await controller.saveCamera()
        XCTAssertEqual(port.cameras["map"]?.zoom, 13)
        XCTAssertFalse(controller.isViewDirty)

        controller.zoomIn()
        controller.revertCamera()
        XCTAssertEqual(camera.zoom, 13)
        XCTAssertFalse(controller.isViewDirty)

        let reopened = WaystoneSavedCameraStore(port: port)
        let loaded = try await reopened.load(mapID: "map")
        XCTAssertEqual(loaded?.zoom, 13)
    }

    func testFailedAndDisallowedSavesKeepPreviousCamera() async throws {
        let port = TestCameraPort()
        let store = WaystoneSavedCameraStore(port: port)
        let initial = MapCameraFrame(centerLatitude: 45.5, centerLongitude: -73.5, zoom: 12, pitch: 0)
        var changed = initial
        changed.zoom = 14
        try await store.save(initial, mapID: "map")

        port.fail = true
        do {
            try await store.save(changed, mapID: "map")
            XCTFail("Expected save to fail")
        } catch {
            XCTAssertEqual(store.savedCamera(for: "map"), initial)
        }

        port.fail = false
        port.writable = false
        do {
            try await store.save(changed, mapID: "map")
            XCTFail("Expected save to be denied")
        } catch {
            XCTAssertEqual(error as? MapCameraPersistenceError, .notAllowed)
        }
        XCTAssertEqual(port.writes, 1)
        XCTAssertFalse(store.saving.contains("map"))
    }

    func testLocalStoragePersistsSavedCamera() async throws {
        let suite = "waystone.saved-camera.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let camera = MapCameraFrame(centerLatitude: 45.5, centerLongitude: -73.5, zoom: 15, pitch: 0)
        try await WaystoneLocalCameraPersistPort(defaults: defaults).saveCamera(camera, mapID: "sample")
        let loaded = try await WaystoneLocalCameraPersistPort(defaults: defaults).loadCamera(mapID: "sample")
        XCTAssertEqual(loaded, camera)
    }
}

#endif
