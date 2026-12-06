import Foundation
import WaystoneContract

/// UI lifecycle helpers aligned with Node `@local-hosting/waystone/ui` map-freeze and placeholder timing.
public enum WaystoneMapLifecycle {
    public static func delayForWebGLRelease(
        delay: Duration = .milliseconds(Int(WaystoneMapLifecycleConstants.defaultWebGLReleaseDelayMs * 1000))
    ) async {
        try? await Task.sleep(for: delay)
    }

    public static func waitForStyleReady(
        isReady: @escaping () -> Bool,
        timeout: Duration = .seconds(Int(WaystoneMapLifecycleConstants.defaultStyleReadyTimeoutMs))
    ) async -> Bool {
        let deadline = ContinuousClock.now + timeout
        while ContinuousClock.now < deadline {
            if isReady() { return true }
            try? await Task.sleep(for: .milliseconds(16))
        }
        return isReady()
    }

    public static func stuckPlaceholderDuration() -> Duration {
        .seconds(Int(WaystoneMapLifecycleConstants.stuckPlaceholderMs))
    }
}
