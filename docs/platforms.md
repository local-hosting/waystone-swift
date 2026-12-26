# Waystone map platforms

UIKit-based targets supported by **WaystoneUI** (MapKit) and **WaystoneUIMapbox** (Mapbox Maps SDK v11.25+).

## Live map matrix

| Platform | Apple MapKit (`.apple`) | Mapbox (`.mapbox`) | Default when unset |
|----------|-------------------------|--------------------|--------------------|
| iOS / iPadOS / **CarPlay** | Yes | Yes | `.mapbox` |
| Mac Catalyst | Yes (iOS slice) | Yes (iOS slice) | `.mapbox` |
| visionOS | Yes | Yes (native SDK since Mapbox 11.2) | `.mapbox` |
| tvOS | Yes | No (Mapbox SDK has no tvOS product) | `.apple` |

Configure explicitly with `WaystoneMapProviderRegistry.configure(provider:)` or `WAYSTONE_MAP_PROVIDER` / `MAP_PROVIDER` (`mapbox`, `apple`, `mapkit`).

On **tvOS**, a configured `.mapbox` provider is coerced to `.apple` at runtime.

## CarPlay

**CarPlay is the iOS binary slice** — no separate Waystone target or `#if` gate. Any host with a CarPlay navigation entitlement that already links Waystone on iPhone gets the same MapKit and Mapbox backends in the CarPlay scene (`CPWindow` / `CPTemplateApplicationScene`).

- **MapKit** — native CarPlay map templates (`CPMapTemplate`) and MapKit views in the CarPlay window.
- **Mapbox** — Mapbox Maps SDK for iOS (same product Waystone links); render into the CarPlay-connected `CPWindow`. Mapbox Navigation SDK adds higher-level CarPlay UI (`CarPlayManager`); Waystone uses **Maps** only, so CarPlay map chrome is host-owned.

Requires Apple's CarPlay navigation entitlement and scene delegate wiring in the app — Waystone does not register CarPlay scenes.

## Registration

`WaystoneRegister.registerMapContent()`:

- **iOS, visionOS, tvOS** — registers `WaystoneMapContent` and activates MapKit (`WaystoneUIRegistration`).
- **iOS, visionOS** — also activates Mapbox (`WaystoneUIMapboxRegistration`). Includes CarPlay (iOS).
- Other platforms — no live map registration (host must not depend on maps there).

## H3 (WaystoneCore)

Uber H3 (`Ch3.xcframework`, SPM target `WaystoneH3FFI`, Clang module `WaystoneH3FFI`) links on **iOS and macOS** only. On tvOS and visionOS, `H3` APIs throw `H3Error.unavailableOnPlatform`.

## References

- [Mapbox — Work with visionOS](https:/docs.mapbox.com/ios/maps/guides/work-with-visionos/)
- [Mapbox Navigation — CarPlay](https:/docs.mapbox.com/ios/navigation/guides/system-integration/carplay/) (Navigation SDK; Maps SDK uses same iOS slice)
- Provider switching: `docs/parity.md` § Map provider switching
