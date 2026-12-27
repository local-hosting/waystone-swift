#if os(iOS) || os(visionOS) || os(tvOS) || os(macOS)

import XCTest
import WaystoneContract
import WaystoneUI

@MainActor
final class WaystoneMapControllerTests: XCTestCase {
    func testZoomUsesLiveCameraAndAccumulatesRapidTaps() {
        let controller = WaystoneMapController()
        let owner = UUID()
        var camera = MapCameraFrame(centerLatitude: 45.5, centerLongitude: -73.5, zoom: 12, bearing: 20, pitch: 30)
        var applied: [MapCameraFrame] = []
        controller.attach(owner: owner, readCamera: { camera }, applyCamera: { applied.append($0) })

        camera.centerLatitude = 45.6
        controller.zoomIn()
        controller.zoomIn()
        controller.zoomOut()

        XCTAssertEqual(applied.map(\.zoom), [13, 14, 13])
        XCTAssertEqual(applied.last?.centerLatitude, 45.6)
        XCTAssertEqual(applied.last?.bearing, 20)
        XCTAssertEqual(applied.last?.pitch, 30)
    }

    func testZoomLimitsAndDetach() {
        let controller = WaystoneMapController(minZoom: 10, maxZoom: 19)
        let owner = UUID()
        var camera = MapCameraFrame(centerLatitude: 45.5, centerLongitude: -73.5, zoom: 18.5)
        var applied: [MapCameraFrame] = []
        controller.attach(owner: owner, readCamera: { camera }, applyCamera: { applied.append($0) })

        controller.zoomIn()
        controller.zoomIn()
        XCTAssertEqual(applied.map(\.zoom), [19])
        XCTAssertFalse(controller.canZoomIn)

        controller.attach(owner: owner, readCamera: { camera }, applyCamera: { applied.append($0) })
        camera.zoom = 10.5
        controller.zoomOut()
        XCTAssertEqual(applied.last?.zoom, 10)
        XCTAssertFalse(controller.canZoomOut)

        controller.detach(owner: UUID())
        XCTAssertTrue(controller.isAttached)
        controller.detach(owner: owner)
        controller.zoomIn()
        XCTAssertFalse(controller.isAttached)
        XCTAssertEqual(applied.count, 2)
    }
}

#endif
