#if os(iOS) || os(visionOS) || os(tvOS) || os(macOS)

@MainActor
public enum WaystoneUIRegistration {
    public static func activate() {
        WaystoneAppleProviderRegistration.activate()
    }

    public static func resetForTesting() {
        WaystoneAppleProviderRegistration.resetForTesting()
        WaystoneMapProviderContentRegistry.resetForTesting()
        WaystoneSnapshotCaptureRegistry.resetForTesting()
        WaystoneMapProviderBootstrapRegistry.resetForTesting()
        WaystoneMapBootstrap.resetForTesting()
    }
}
#endif
