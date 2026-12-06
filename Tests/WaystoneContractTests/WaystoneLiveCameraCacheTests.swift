import WaystoneContract
import XCTest

@MainActor
final class WaystoneLiveCameraCacheTests: XCTestCase {
    private final class StoreStub: WaystoneLiveCameraStoreWriting {
        var frames: [String: MapCameraFrame] = [:]

        func setLiveCameraFrame(_ frame: MapCameraFrame, for mapID: String) {
            frames[mapID] = frame
        }
    }

    override func tearDown() {
        WaystoneLiveCameraCache.removeAll()
        super.tearDown()
    }

    func testNoteAndFlushCopiesLiveFrameIntoStore() {
        let frame = MapCameraFrame(
            centerLatitude: -16.5,
            centerLongitude: -151.7,
            zoom: 11,
            bearing: 12,
            pitch: 20
        )
        WaystoneLiveCameraCache.note(frame, for: "bora-bora-map")

        let store = StoreStub()
        let flushed = WaystoneLiveCameraCache.flush(into: store, mapID: "bora-bora-map")

        XCTAssertEqual(flushed, frame)
        XCTAssertEqual(store.frames["bora-bora-map"], frame)
    }

    func testFlushReturnsNilWhenCacheEmpty() {
        let store = StoreStub()
        XCTAssertNil(WaystoneLiveCameraCache.flush(into: store, mapID: "missing"))
        XCTAssertTrue(store.frames.isEmpty)
    }
}
