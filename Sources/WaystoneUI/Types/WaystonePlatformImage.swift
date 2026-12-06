import SwiftUI

#if canImport(UIKit)
import UIKit

/// Bitmap image type for Waystone peek snapshots.
public typealias WaystonePlatformImage = UIImage
#elseif canImport(AppKit)
import AppKit

/// Bitmap image type for Waystone peek snapshots.
public typealias WaystonePlatformImage = NSImage
#endif

extension Image {
    /// Cross-platform bridge from a ``WaystonePlatformImage`` (`UIImage` or `NSImage`).
    init(waystoneImage image: WaystonePlatformImage) {
        #if canImport(UIKit)
        self.init(uiImage: image)
        #elseif canImport(AppKit)
        self.init(nsImage: image)
        #endif
    }
}

extension WaystonePlatformImage {
    /// Backing `CGImage`, used when compositing pins onto a snapshot via Core Graphics.
    var waystoneCGImage: CGImage? {
        #if canImport(UIKit)
        return cgImage
        #elseif canImport(AppKit)
        var rect = CGRect(origin: .zero, size: size)
        return cgImage(forProposedRect: &rect, context: nil, hints: nil)
        #endif
    }

    /// Pixel scale of the image; `NSImage` is point-based so macOS reports `1`.
    var waystoneScale: CGFloat {
        #if canImport(UIKit)
        return scale
        #else
        return 1
        #endif
    }
}
