import Waystone
import WaystoneContract
import WaystoneUI
import SwiftUI

@main
struct WaystoneTestAppApp: App {
    init() {
        WaystoneMapProviderRegistry.configure(
            provider: .mapbox,
            mapbox: MapboxProviderConfig(styleURI: WaystoneDemoConstants.mapStyleURI)
        )
        WaystoneRegister.registerMapContent()
        WaystoneMapBootstrap.prepare(provider: .mapbox)
    }

    var body: some Scene {
        WindowGroup {
            WaystoneDemoRootView()
                .preferredColorScheme(.dark)
        }
    }
}
