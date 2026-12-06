# WaystoneTestApp

Standalone iOS demo for Waystone map surfaces, static/dynamic pins, snapshots, provider switching, and expand/collapse.

## Run in Xcode

Open `WaystoneTestApp.xcodeproj` and run the **WaystoneTestApp** scheme on an iOS simulator.

## Run from CLI

```bash
cd WaystoneTestApp
xcodebuild -resolvePackageDependencies -project WaystoneTestApp.xcodeproj -scheme WaystoneTestApp
xcodebuild -project WaystoneTestApp.xcodeproj -scheme WaystoneTestApp \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
  -disableAutomaticPackageResolution build
```

Mapbox token (local only): set `MAPBOX_TOKEN` in the environment, or add `MBXAccessToken` in a **local** `Info.plist` overlay / Xcode scheme (do not commit tokens). Same keys as `waystone/.env` (`MAPBOX_TOKEN`).

## UI tests

```bash
./scripts/run-ui-tests.sh              # all UI tests (card switch + regression)
./scripts/run-ui-tests.sh smoke        # launch only
./scripts/run-ui-tests.sh switch       # card switch regression (5 tests)
./scripts/run-ui-tests.sh regression   # provider, expand/collapse, flash, multi-pin (4 tests)
```

## Map capture regression (unit + Static API smoke)

From the waystone-swift package root:

```bash
./scripts/test-map-capture.sh
```

## Map provider picker

Use the **Mapbox / Apple** segmented control (top-right) to switch map providers at runtime without rebuilding.

## Demo features

- Six pinned cities with hoisted map card (New York, Louisville, Chicago, Austin, Seattle, Miami)
- NYC ships a second pin (Brooklyn Bridge) for multi-pin selection regression
- Static snapshot and live map markers via Waystone lifecycle
- Card paging at the bottom
- Tap card to expand/collapse full-screen map
- UITest mode (`-UITestMode`) exposes city and pin selectors for automation
