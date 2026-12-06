# Waystone (Swift)

Swift counterpart to [`@local-hosting/waystone`](https://github.com/local-hosting/waystone) — geo math in **WaystoneCore**, map UI in **WaystoneUI**, runtime contract in **WaystoneContract**, dynamic registration in **Waystone**.

## Targets

| Target | Role | Node equivalent |
|--------|------|-----------------|
| **WaystoneCore** | Bounds, distance, bearing, coordinates, H3 — no Mapbox | `@local-hosting/waystone/core`, `@local-hosting/waystone/h3` |
| **WaystoneContract** | `WaystoneRuntime`, `MapContentRequest` — linked by host before dlopen | app wiring + `types/` |
| **WaystoneUIMapbox** | Mapbox provider, snapshots, live surface | optional Mapbox dep |
| **WaystoneUI** | SwiftUI map surface, markers, snapshots, theme | `@local-hosting/waystone/ui` |
| **Waystone** | `dlopen` entry + `WaystoneRegister` | side-effect registration |
| **WaystoneTestApp** | Standalone iOS demo (`WaystoneTestApp/WaystoneTestApp.xcodeproj`) | waystone Vite demo |

## Source layout

Mirrors Node waystone folder domains:

```text
Sources/
  WaystoneCore/
    Constants/
    Types/
    Utils/{bounds,bearing,coordinates,distance,h3,geohash,geojson}/
  WaystoneContract/
    Runtime/
    Types/
  WaystoneUI/
    Bootstrap/
    Policy/
    Components/{Map,Point,Callout}/
    Utils/
  Waystone/
    Register/
Tests/
  WaystoneCoreTests/
    Utils/{bounds,bearing,coordinates,distance,h3,geohash,geojson}/
    Fixtures/
```

## Phase 2 (current)

- WaystoneCore geohash + GeoJSON validation/repair
- WaystoneContract map lifecycle phase resolver
- WaystoneUI `WaystoneMapContentWithLifecycle` for placeholder / snapshot / live

## Phase 1

- WaystoneCore geo calculators with shared JSON fixtures vs Node waystone
- WaystoneContract lazy-load registration surface
- WaystoneUI map content (placeholder, snapshot, live Mapbox)
- Waystone dynamic framework registers UI via `WaystoneRegister`

## Usage

```swift
import WaystoneCore

let center = BoundsCalculator.centerAndZoom(from: [-74.006, 40.7128, -73.9855, 40.758])
let meters = Distance.haversineMeters(
    from: LatLon(latitude: 40.7128, longitude: -74.006),
    to: LatLon(latitude: 34.0522, longitude: -118.2437)
)
let mid = Bearing.midpoint(
    from: LatLon(latitude: 40.7128, longitude: -74.006),
    to: LatLon(latitude: 34.0522, longitude: -118.2437)
)
let cell = try H3.coordinatesToCell(LatLon(latitude: 40.7128, longitude: -74.006), resolution: 9)
let parent = try H3.parent(of: cell, resolution: 8)
```

Host apps link **WaystoneContract** only; `dlopen` Waystone.framework after the map host paints, then call `WaystoneRegister.registerMapContent()`.

Apps that link map UI directly (no `dlopen`) can depend on **WaystoneUI** + **WaystoneContract**.

## H3

H3 indexing uses the [`SwiftyH3`](https:/github.com/pawelmajcher/SwiftyH3) package (wraps Uber's H3 C library). `WaystoneCore`'s `H3` enum is a thin adapter over it. Bump the version range in `Package.swift` when updating.

## Development

```bash
swift build
swift test --filter WaystoneCoreTests
swift test --filter WaystoneContractTests
./scripts/test-ui.sh
```

## Parity fixtures

`Tests/WaystoneCoreTests/Fixtures/parity-fixtures.json` is the cross-platform contract. Regenerate from Node with:

```bash
bash ../waystone/src/core/scripts/verify-parity.sh
```

From the `local-hosting` repo root: `bash waystone/src/core/scripts/verify-parity.sh`. See [`waystone/docs/parity.md`](../waystone/docs/parity.md).

## Related

- Node waystone: [`../waystone`](../waystone) (sibling in the local-hosting workspace)
- Plan: Swift Waystone package migration phases (Places stack-first shell → map content → offline)

## Map provider switching

Mirrors `@local-hosting/waystone/ui` provider selection:

```swift
import WaystoneContract

/ Global default (before registerMapContent)
WaystoneMapProviderRegistry.configure(provider: .apple, apple: .init(mapStyle: .standard))

/ Per-map override
MapContentRequest(
    id: "card-1",
    phase: .live,
    isExpanded: true,
    mapProviderId: .mapbox
)
```

Environment / Info.plist: `WAYSTONE_MAP_PROVIDER=apple` or `mapbox` (aliases: `mapkit`, `apple-maps`).

## Map cards — external live host (Places + WaystoneTestApp)

Live map content mounts **inside** the active card slot (stack center or expanded overlay). Expand/collapse animates the card chrome; the map is clipped to that slot — no external host or frame preference bridge.

### Host wiring

1. ``WaystoneCenterCardMediaStore.syncCollectionMedia`` — focused static snapshot, then ``liveCardID``.
2. Card content: ``WaystoneMapCardSlot`` with ``MapCardMediaPresentationContext`` (static peek for fan/back; live only on top slot).
3. Expanded overlay uses the same slot via ``CardExpanded`` — live stays in the overlay tree for the collapse spring.

### Boot sequence

```text
layout size → silent static capture → liveCardID → live tiles paint (no center static overlay when live-first)
```

Back cards are **static snapshots only** — never live. Only the top stack card (or its expanded overlay) mounts live GPU data via ``liveCardID``. Use ``MapMediaSurfaceLayout.mapContentSize`` with your footer inset for capture/live alignment.

WaystoneTestApp is the reference implementation for Places.

