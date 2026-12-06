# Repository folder structure (Utils vs UI)

Canonical cross-platform layout: [`waystone/docs/folder-structure.md`](../../waystone/docs/folder-structure.md).

## SPM targets ↔ folders

| Target | `Sources/` folder | TypeScript |
|--------|-----------------|------------|
| **WaystoneCore** | `WaystoneCore/` — **Utils**, Types, Constants | `waystone/src/core`, `waystone/src/h3` |
| **WaystoneContract** | `WaystoneContract/` | `waystone/src/core/contract` |
| **WaystoneUI** | `WaystoneUI/` | `waystone/src/ui/` (components + core facades) |
| **WaystoneUIMapbox** | `WaystoneUIMapbox/` | `waystone/src/providers/mapbox/ui` |
| **Waystone** | `Waystone/Register/` | App registration helper |

```text
Sources/
├── WaystoneCore/
│   ├── Utils/           ← UTILS (parity with waystone/src/core/utils/*)
│   │   ├── bounds/
│   │   ├── bearing/
│   │   ├── coordinates/
│   │   ├── geohash/
│   │   ├── geojson/
│   │   ├── h3/
│   │   ├── turf/
│   │   └── …
│   ├── Types/
│   └── Constants/
├── WaystoneContract/      ← shared map contract (offline, lifecycle policy)
│   ├── Types/
│   ├── Lifecycle/
│   ├── Policy/
│   ├── Providers/
│   └── Runtime/
├── WaystoneUI/            ← UI (MapKit + shared SwiftUI)
│   ├── Components/
│   ├── Bootstrap/
│   ├── Utils/
│   ├── Stores/
│   └── Providers/
├── WaystoneUIMapbox/      ← Mapbox-specific UI
│   ├── Components/
│   ├── Bootstrap/
│   └── Utils/
└── Waystone/
    └── Register/
```

## Utils vs UI rules

| Put here | Examples |
|----------|----------|
| **Utils** (`WaystoneCore/Utils`) | Bearings, bounds, geohash, GeoJSON repair, H3 cells, Turf-backed area/length |
| **Contract** (`WaystoneContract`) | Offline prefetch policy, map lifecycle constants, provider ids |
| **UI** (`WaystoneUI`, `WaystoneUIMapbox`) | Map views, snapshots, pins, style bootstrap, viewport settled |

**No DOM / custom elements in Swift.** Web-only: `@local-hosting/waystone/ui/elements-lite`.

## Utils domain parity

Each `WaystoneCore/Utils/<name>/` folder should have a sibling under `waystone/src/core/utils/<name>/` (or `utils/h3` for H3-only APIs). READMEs in both trees link to [parity.md](parity.md).

## Tests

| Suite | Fixtures |
|-------|----------|
| `WaystoneCoreTests` | `Tests/WaystoneCoreTests/Fixtures/parity-fixtures.json` (generated from Node) |
| `WaystoneUITests` | UI-specific fixtures under `Tests/WaystoneUITests/Fixtures/` |

Regenerate shared fixtures from the Node repo root: `yarn verify:parity`.