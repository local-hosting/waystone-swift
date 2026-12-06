#if os(iOS) || os(visionOS)

import WaystoneContract
import WaystoneUI
import MapboxCommon
import MapboxMaps
import SwiftUI

@MainActor
enum WaystoneMapboxBootstrap {
    private static var didRegister = false

    static func activate() {
        guard !didRegister else { return }
        didRegister = true
        WaystoneMapProviderBootstrapRegistry.register(.mapbox) {
            WaystoneMapboxBootstrap.prepareMapbox()
        }
        WaystoneMapProviderContentRegistry.register(.mapbox) { request in
            AnyView(WaystoneMapboxMapContent(request: request))
        }
        WaystoneSnapshotCaptureRegistry.register(.mapbox) { request, size, priority in
            try await WaystoneCardSnapshotCaptureMapbox.capture(
                request: request,
                size: size,
                priority: priority
            )
        }
        LiveMapSnapshotCoordinator.canStartSnapshotCapture = {
            WaystoneMapboxLiveMapRegistry.canStartSnapshotCapture
        }
        WaystoneRuntime.prefetchOfflineRegionOnContextLoad = { prefetchRequest, contentRequest in
            guard let styleURI = StyleURI(rawValue: contentRequest.mapStyleURI) else { return }
            _ = WaystoneMapboxOfflineRegionStore.shared.prefetch(
                request: prefetchRequest,
                styleURI: styleURI,
                policy: contentRequest.offlineContext?.policy ?? .cacheFirst,
                completion: { _ in }
            )
        }
        LiveMapSnapshotCoordinator.waitUntilSafeForSnapshot = {
            try await WaystoneMapboxLiveMapRegistry.waitUntilSafeForSnapshot()
        }
    }

    static func prepareMapbox() {
        if MapboxOptions.accessToken.isEmpty,
           let token = Bundle.main.object(forInfoDictionaryKey: "MBXAccessToken") as? String,
           !token.isEmpty {
            MapboxOptions.accessToken = token
        }
        _ = WaystoneMapboxConfiguration.telemetryOptOut
        _ = WaystoneMapboxLogging.configureOnce
    }

    static func resetForTesting() {
        didRegister = false
        WaystoneRuntime.prefetchOfflineRegionOnContextLoad = nil
    }
}

private enum WaystoneMapboxConfiguration {
    static let telemetryOptOut: Void = {
        UserDefaults.standard.register(defaults: ["MGLMapboxMetricsEnabled": false])
        UserDefaults.standard.set(false, forKey: "MGLMapboxMetricsEnabled")
    }()
}

private enum WaystoneMapboxLogging {
    static let configureOnce: Void = {
        LogConfiguration.setLoggingLevelForUpTo(nil)
    }()
}
#endif
