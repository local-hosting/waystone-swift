> **Canonical parity doc:** [`waystone/docs/parity.md`](../waystone/docs/parity.md) — module map, fixture CI, **API cheat sheet** (Tier 1 / 1.5 / Turf rules).

# Swift Waystone parity (Swift-only notes)

Provider checklist: [`providers.md`](providers.md).

## Fixture CI

From the local-hosting repo root:

```bash
bash waystone/src/core/scripts/verify-parity.sh
```

Or from `waystone/`: `yarn verify:parity`. Export / drift-check details: [waystone `parity.md` — Fixture contract](../waystone/docs/parity.md#fixture-contract).

## Tier 2 — offline policy fixtures

`offline` in `parity-fixtures.json` locks zoom clamp, tile count, coverage thresholds, and the oversized-prefetch error. `WaystoneCoreTests` checks `MapOfflinePolicyResolver` against those numbers. Lifecycle timing stays a conceptual mirror.

## Tier 2 — map UI lifecycle

| Node (`@local-hosting/waystone/ui`, contract) | Swift |
|------|-------|
| `ensureMapReady` / bootstrap phases | `WaystoneMapBootstrap.prepareMapbox()` |
| placeholder / snapshot / live | `MapContentPhase`, `MapContentPhaseResolver`, `WaystoneMapContentWithLifecycle` |
| `MapStagePolicyResolver` | `MapStagePolicyResolver` (WaystoneContract) |
| `whenStyleReady`, `delayForWebGLRelease` | `WaystoneMapLifecycle.waitForStyleReady`, `.delayForWebGLRelease` |
| `STUCK_PLACEHOLDER_MS`, WebGL budget | `WaystoneMapLifecycleConstants` |

## Web-only map surface

`@local-hosting/waystone/ui/elements-lite` (custom-element slim embed) has **no Swift module**. Parity for lifecycle and offline policy stays on **Tier 2** (`WaystoneUI`, `WaystoneContract`); use native map hosts (MapKit / Mapbox) instead of DOM elements.

## Swift-specific behavior

- **`fitViewport(mapSize:)`** — size-aware zoom on `BoundsCalculator` (no Node equivalent).
- **`Buffer.bufferLine` / `bufferPolygon`** — throw `BufferError.unsupportedGeometry` (use Node `@local-hosting/waystone/core/turf` or point buffers only).
- **Point buffer rings** — Turf Swift circle (`vertices + 1`); Node `bufferPoint` is turf-free spherical (fixture tolerances cover drift).
- **GeoJSON repair** — ring close + dedupe parity; no Turf sliver/area filters from Node.
- **API shape** — Swift also exposes **Node export names** (`calculateCenterAndZoom`, `encodeGeohash`, `validateOfflinePrefetchRequest`, `interpolateAlongPath`, …) via top-level functions and files mirroring `waystone/src/core/utils/*` (e.g. `bounds/CalculateZoom.swift`, `contract/Offline.swift`). Abbreviated enum helpers (`BoundsCalculator.centerAndZoom`, `Interpolation.alongPath`) remain for idiomatic Swift.

## Map provider switching

| Node | Swift |
|------|-------|
| `MapStaticProviderId` (`maptiler` \| `mapbox`) | `MapProviderId` (`mapbox` \| `apple`) |
| `configure({ maptiler, mapbox })` | `WaystoneMapProviderRegistry.configure(provider:mapbox:apple:)` |
| `WAYSTONE_MAP_PROVIDER` / `MAP_PROVIDER` env | Same keys + `Info.plist` `WAYSTONE_MAP_PROVIDER` |
| `provider="mapbox"` on map element | `MapContentRequest.mapProviderId` per map |

MapKit: `WaystoneMapKitMapContent`; Mapbox: `WaystoneMapboxMapContent`. Default **mapbox** on iOS (incl. CarPlay) and visionOS; **apple** on tvOS (no Mapbox SDK).

## Platform support (live maps)

Full matrix: [`platforms.md`](platforms.md).

| Platform | MapKit | Mapbox |
|----------|--------|--------|
| iOS / iPad / CarPlay / Catalyst | Yes | Yes |
| visionOS | Yes | Yes (Mapbox Maps SDK ≥ 11.2) |
| tvOS | Yes (default) | No — coerced to MapKit |

## Daylight parity helpers (v5)

- `Interpolation.alongPath` ↔ `interpolateAlongPath`
- `Bearing.randomPointInCircle` / `randomPointInCircleKm` ↔ `randomPointInCircle`
- `WaystoneColor`, `WaystonePaletteCycler` ↔ waystone color utils
- `Easing.easeInOutCubic` ↔ `easeInOutCubic`
- `WaystoneRouteProgressGradient` ↔ `buildRouteProgressGradient`
- `WaystoneMapViewportSettledCoordinator` / `WaystoneMapboxViewportSettled` ↔ `onMapViewportSettled`

Offline: [`offline.md`](offline.md) · [waystone `offline.md`](../waystone/docs/offline.md).

## Saved map positions

Use `MapCameraPersistPort` to supply host storage, `WaystoneSavedCameraStore` with `.waystoneSavedCameras(_:mapID:)` to restore saved cameras in card and expanded maps, and `WaystoneMapControls` to show **Save map position**. This mirrors `createSavedMapCamera` from `@local-hosting/waystone/core/map-session`.
