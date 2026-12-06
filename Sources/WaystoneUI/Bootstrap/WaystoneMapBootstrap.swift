#if os(iOS) || os(visionOS) || os(tvOS) || os(macOS)

import WaystoneContract

public enum WaystoneMapBootstrap {
    private static var preparedProvider: MapProviderId?

    /// Prepare the configured map provider before any map mounts.
    public static func prepare(provider: MapProviderId? = nil) {
        let resolved = provider ?? WaystoneMapProviderRegistry.defaultProvider
        guard preparedProvider != resolved else { return }
        preparedProvider = resolved
        WaystoneMapProviderBootstrapRegistry.prepare(resolved)
    }

    public static func resetForTesting() {
        preparedProvider = nil
    }
}
#endif
