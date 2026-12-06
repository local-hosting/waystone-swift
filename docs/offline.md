> TypeScript entry: [`waystone/docs/offline.md`](../waystone/docs/offline.md)

# Offline maps (Swift)

Contract types live in **`WaystoneContract`** (`MapOffline.swift`, `MapOfflinePolicy.swift`).

## Swift-only notes

- **`MapCameraStore`** already persists camera per `mapId` (`UserDefaults`).
- **`WaystoneMapProviderSnapshotCache`** is in-memory today; Tier B adds disk persistence for snapshot fallback.
- **`WaystoneMapboxOfflineRegionStore`** (`WaystoneUIMapbox`) — opt-in Mapbox `TileStore` offline regions keyed by `mapId`. The region descriptor requests a persistent style pack as well as tiles; style packs may be shared by multiple regions and are not removed when a region is removed.
- **MapKit** does not provide equivalent downloadable offline regions through this integration (`MapOfflinePlatform.nativeMapKit`).

## Tier D context load hook

- Set `offlineContext` on `MapContentRequest` (or `WaystoneMapContentWithLifecycle`)
- Default Mapbox handler registers in `WaystoneMapboxBootstrap`
- Override: `WaystoneRuntime.prefetchOfflineRegionOnContextLoad`

## Tests

`Tests/WaystoneContractTests/MapOfflinePolicyTests.swift`
