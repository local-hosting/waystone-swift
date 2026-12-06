// Registers live map content on iOS (incl. CarPlay), visionOS (MapKit + Mapbox), tvOS (MapKit only), and macOS (MapKit only).
// Platform matrix: waystone-swift/docs/platforms.md
import Foundation
import WaystoneContract
import WaystoneUI
#if os(iOS) || os(visionOS)
import WaystoneUIMapbox
#endif

#if canImport(SwiftUI)
import SwiftUI
#endif

public enum WaystoneRegister {
    public static let version = "0.1.0"
    private static var didPrepareProvider = false

    @MainActor
    public static func registerMapContent() {
        #if os(iOS) || os(visionOS) || os(tvOS)
        WaystoneUIRegistration.activate()
        #if os(iOS) || os(visionOS)
        WaystoneUIMapboxRegistration.activate()
        #endif
        WaystoneRuntime.mapContent = { request in
            AnyView(WaystoneMapContent(request: request))
        }
        waystoneLog("mapContent registered")
        #elseif os(macOS)
        WaystoneUIRegistration.activate()
        WaystoneRuntime.mapContent = { request in
            AnyView(WaystoneMapContent(request: request))
        }
        waystoneLog("mapContent registered (macOS)")
        #elseif canImport(SwiftUI)
        WaystoneRuntime.mapContent = { _ in
            AnyView(WaystoneUnavailableMapContent())
        }
        waystoneLog("mapContent placeholder registered")
        #endif
        prepareProviderIfNeeded()
    }

    @MainActor
    private static func prepareProviderIfNeeded() {
        guard !didPrepareProvider else { return }
        didPrepareProvider = true
        let provider = WaystoneMapProviderRegistry.defaultProvider
        waystoneLog("prepare provider=\(provider.rawValue)")
        #if os(iOS) || os(visionOS) || os(tvOS) || os(macOS)
        WaystoneMapBootstrap.prepare(provider: provider)
        #endif
    }
}

private func waystoneLog(_ message: String) {
    guard ProcessInfo.processInfo.environment["CF_WAYSTONE_DEBUG"] == "1" else { return }
    fputs("[WaystoneRegister] \(message)\n", stderr)
}

#if canImport(SwiftUI) && !os(iOS) && !os(visionOS) && !os(tvOS) && !os(macOS)
private struct WaystoneUnavailableMapContent: View {
    var body: some View {
        Color.clear
            .accessibilityLabel("Map unavailable on this platform")
    }
}
#endif

@_cdecl("WaystoneRegister")
public func WaystoneRegisterEntryPoint() {
    if Thread.isMainThread {
        MainActor.assumeIsolated {
            WaystoneRegister.registerMapContent()
        }
    } else {
        DispatchQueue.main.sync {
            WaystoneRegister.registerMapContent()
        }
    }
}
