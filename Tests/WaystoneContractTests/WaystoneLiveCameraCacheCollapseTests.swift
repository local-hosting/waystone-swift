import WaystoneContract
import XCTest

@MainActor
final class WaystoneLiveCameraCacheCollapseTests: XCTestCase {
    private final class StoreStub: WaystoneLiveCameraStoreWriting {
        var frames: [String: MapCameraFrame] = [:]

        func setLiveCameraFrame(_ frame: MapCameraFrame, for mapID: String) {
            frames[mapID] = frame
        }

        func frame(for mapID: String) -> MapCameraFrame? {
            frames[mapID]
        }
    }

    override func tearDown() {
        WaystoneLiveCameraCache.removeAll()
        super.tearDown()
    }

    func testLiveCacheWinsOverStaleStoreOnFlush() {
        let previous = MapCameraFrame(
            centerLatitude: 30.2672,
            centerLongitude: -97.7431,
            zoom: 12,
            bearing: 0,
            pitch: 0
        )
        let current = MapCameraFrame(
            centerLatitude: 30.3,
            centerLongitude: -97.8,
            zoom: 14,
            bearing: 20,
            pitch: 10
        )
        let store = StoreStub()
        store.setLiveCameraFrame(previous, for: "city-lights")
        WaystoneLiveCameraCache.note(current, for: "city-lights")

        let flushed = WaystoneLiveCameraCache.flush(into: store, mapID: "city-lights")

        XCTAssertEqual(flushed, current)
        XCTAssertEqual(store.frame(for: "city-lights"), current)
        XCTAssertFalse(previous.isApproximatelyEqual(to: current))
    }
}
