# Map provider alignment

See also [`waystone/docs/providers.md`](../waystone/docs/providers.md) (canonical cross-platform overview).

## Platform matrix

| Concern | TypeScript (`waystone`) | Swift (`WaystoneContract`) |
|---------|----------------------|---------------------------|
| Static provider id | `maptiler` \| `mapbox` | `mapbox` \| `apple` |
| Registry | `configureUIProviders` | `WaystoneMapProviderRegistry.configure(provider:mapbox:apple:)` |
| Env | `WAYSTONE_MAP_PROVIDER`, `MAP_PROVIDER` | Same + `Info.plist` |
| Mapbox runtime | `mapbox-provider.ts` | `WaystoneUIMapbox/` |
| Apple runtime | — | `WaystoneUI/Providers/Apple/` |


## Provider switching

```swift
import WaystoneContract

/ Global default (before map content mounts)
WaystoneMapProviderRegistry.configure(provider: .apple, apple: .init(mapStyle: .standard))

/ Per-map override
MapContentRequest(
    id: "card-1",
    phase: .live,
    isExpanded: true,
    mapProviderId: .mapbox
)
```

Env / Info.plist: `WAYSTONE_MAP_PROVIDER=apple` or `mapbox` (aliases: `mapkit`, `apple-maps`).

Registration: `WaystoneRegister.activate()` wires both `WaystoneMapboxBootstrap` and `WaystoneAppleProviderRegistration`.

---

## Swift parity checklist — Mapbox vs Apple

Legend: **✅** both providers · **🟡** partial / different behavior · **❌** not supported · **➖** N/A on Swift

Scope: **Places / card map shell** (`WaystoneMapContent`, lifecycle, pins). Not the full web `gk-*` component library.

### Map shell (contract lifecycle)

| Feature | Mapbox | Apple | Notes |
|---------|--------|-------|-------|
| Placeholder phase | ✅ | ✅ | `MapContentPhase` |
| Snapshot phase | ✅ | ✅ | Provider-specific capture |
| Live phase | ✅ | ✅ | `WaystoneMapboxMapContent` / `WaystoneMapKitMapContent` |
| Provider registry + per-map id | ✅ | ✅ | `MapProviderId` |
| Env / Info.plist default | ✅ | ✅ | Default **mapbox** |
| Bootstrap | ✅ | ➖ | Mapbox: token + SDK init; Apple: no token step |
| `WaystoneMapBootstrap.prepare()` | ✅ | ✅ | Dispatches to registered provider |

### Card map UX

| Feature | Mapbox | Apple | Notes |
|---------|--------|-------|-------|
| Pins + selection | ✅ | ✅ | `MapPin` |
| User location puck | ✅ | ✅ | `showUserPuck` |
| Camera frame resolver | ✅ | ✅ | Shared `MapCameraFrameResolver` |
| Expand / collapse transitions | ✅ | ✅ | Frozen snapshot underlay |
| Touch shield during interaction | ✅ | ✅ | |
| Zoom level reporting | ✅ | ✅ | |
| Programmatic zoom +/- chrome | ✅ | 🟡 | Mapbox surface has explicit +/- enablement |
| iOS live map | ✅ | ✅ | `#if os(iOS)` |
| macOS live map | ❌ | ❌ | Package lists macOS; map UI is iOS-gated today |

### Styling

| Feature | Mapbox | Apple | Notes |
|---------|--------|-------|-------|
| Custom style URI | ✅ | ❌ | `mapStyleURI` on request — Mapbox only |
| Built-in map styles | ✅ | ✅ | Mapbox Studio URI vs `AppleMapsProviderConfig.MapStyle` (`standard`, `imagery`, `hybrid`) |
| Transit / POI label tuning | ✅ | ➖ | `WaystoneMapboxStyleImportConfigurator` |

### Snapshots

| Feature | Mapbox | Apple | Notes |
|---------|--------|-------|-------|
| Card peek snapshot capture | ✅ | ✅ | `WaystoneSnapshotCaptureRegistry` |
| Pin compositing on snapshot | ✅ | ✅ | `WaystoneSnapshotPinDraw` |
| Defer capture while live GL mounted | ✅ | ➖ | `MapSnapshotCaptureGate` — Mapbox only |
| Live-map safe window | ✅ | ➖ | `WaystoneMapboxLiveMapRegistry` |

### Map overlays (web waystone equivalents)

| Feature | Mapbox | Apple | Notes |
|---------|--------|-------|-------|
| `gk-layer` / choropleth | ❌ | ❌ | Web only |
| `gk-isochrone` on map | ❌ | ❌ | Web only; core math in `WaystoneCore` |
| `gk-h3` viewport layer | ❌ | ❌ | Web only; H3 utils in `WaystoneCore` |
| Route progress `line-gradient` | ❌ | ❌ | Web: `buildRouteProgressGradient`; not wired in Swift UI yet |
| Custom GeoJSON layers | 🟡 | ❌ | Mapbox could add layers; not in card shell API |

### Utilities (provider-agnostic — `WaystoneCore`)

| Feature | Mapbox | Apple | Notes |
|---------|--------|-------|-------|
| `Interpolation.alongPath` | ✅ | ✅ | Same module |
| `Bearing.randomPointInCircle` | ✅ | ✅ | |
| `WaystoneColor` / `Easing` | ✅ | ✅ | |
| `WaystoneRouteProgressGradient` | ✅ | ✅ | Expression builder; map wiring TBD |
| `WaystoneMapViewportSettledCoordinator` | ✅ | ✅ | Generic coordinator |
| `WaystoneMapboxViewportSettled.observe` | ✅ | ➖ | Mapbox Maps SDK only |

---


## Out of scope (both cores)

Application data, auth, and integration tooling — host apps, not waystone cores.

Geo math (`interpolateAlongPath`, H3, distance, etc.) is provider-agnostic in `waystone` / `WaystoneCore`.

---

## Known Swift gaps (track here)

- [ ] macOS map surface (today iOS-only despite `Package.swift` platforms)
- [ ] Wire `WaystoneRouteProgressGradient` into a Mapbox line layer for commute/route UIs
- [ ] Document when hosts should prefer Apple (no token, native UX) vs Mapbox (Studio styles)
- [ ] Parity test matrix: same `MapContentRequest` on both providers (snapshot bytes / camera frame)
- [ ] Apple: optional elevation / realistic style when MapKit adds stable APIs

---

## Map cards — external live host (Places + WaystoneTestApp)

Live map content mounts **inside** the active card slot (stack center or expanded overlay). Expand/collapse animates the card chrome; the map is clipped to that slot.

### Host wiring

1. `WaystoneCenterCardMediaStore.syncCollectionMedia` — focused static snapshot, then `liveCardID`.
2. `WaystoneMapContentWithLifecycle` — resolves phase from `MapStagePolicy` + `MapLifecycleState`.
3. Register providers via `WaystoneRegister.activate()` before first map mount.
