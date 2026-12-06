#if os(iOS) || os(visionOS)

@MainActor
public enum WaystoneUIMapboxRegistration {
    public static func activate() {
        WaystoneMapboxBootstrap.activate()
    }

    public static func resetForTesting() {
        WaystoneMapboxBootstrap.resetForTesting()
    }
}
#endif
