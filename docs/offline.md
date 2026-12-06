> TypeScript entry: [`waystone/docs/offline.md`](../waystone/docs/offline.md)

# Offline maps (Swift)

Contract types live in **`WaystoneContract`** (`MapOffline.swift`, `MapOfflinePolicy.swift`).

## Swift-only notes

- **`MapCameraStore`** already persists camera per `mapId` (`UserDefaults`).
- **`WaystoneMapProviderSnapshotCache`** is in-memory today; Tier B adds disk persistence for snapshot fallback.
- **`WaystoneMapboxOfflineRegionStore`** (`WaystoneUIMapbox`) — Mapbox `TileStore` offline regions keyed by `mapId`.
- **MapKit** reports best-effort coverage only (`MapOfflinePlatform.nativeMapKit`).

## Tier D context load hook

- Set `offlineContext` on `MapContentRequest` (or `WaystoneMapContentWithLifecycle`)
- Default Mapbox handler registers in `WaystoneMapboxBootstrap`
- Override: `WaystoneRuntime.prefetchOfflineRegionOnContextLoad`

## Tests

`Tests/WaystoneContractTests/MapOfflinePolicyTests.swift`
