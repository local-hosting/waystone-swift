import WaystoneUI
import XCTest

final class WaystoneMapViewportSettledTests: XCTestCase {
    func testFiresAfterDragEnd() {
        let expectation = expectation(description: "settled")
        let coordinator = WaystoneMapViewportSettledCoordinator(onSettled: {
            expectation.fulfill()
        })

        coordinator.handleDragStart()
        coordinator.handleDragEnd()

        wait(for: [expectation], timeout: 1)
    }
}
