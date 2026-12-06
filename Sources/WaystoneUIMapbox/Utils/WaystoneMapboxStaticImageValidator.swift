#if os(iOS) || os(visionOS)

import WaystoneUI
import UIKit

/// Rejects uniform plates from the Static Images API — real map tiles always vary across the sample grid.
enum WaystoneMapboxStaticImageValidator {
    static func hasVisibleMapContent(_ image: UIImage) -> Bool {
        WaystoneMapSnapshotContentPolicy.acceptsPersistedMapBitmap(image)
    }
}
#endif
