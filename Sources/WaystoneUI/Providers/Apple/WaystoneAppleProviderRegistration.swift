#if os(iOS) || os(visionOS) || os(tvOS) || os(macOS)

import WaystoneContract
import SwiftUI

@MainActor
public enum WaystoneAppleProviderRegistration {
    private static var didRegister = false

    public static func activate() {
        guard !didRegister else { return }
        didRegister = true
        WaystoneMapProviderContentRegistry.register(.apple) { request in
            AnyView(WaystoneMapKitMapContent(request: request))
        }
        WaystoneSnapshotCaptureRegistry.register(.apple) { request, size, _ in
            await WaystoneCardSnapshotCapture.captureApple(request: request, size: size)
        }
    }

    public static func resetForTesting() {
        didRegister = false
    }
}
#endif
