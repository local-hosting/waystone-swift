# `Sources/` — Utils vs UI

| Folder | Layer | TypeScript |
|--------|--------|------------|
| **`WaystoneCore/`** | Utils + shared types | `waystone/src/core`, `waystone/src/h3` |
| **`WaystoneContract/`** | Map contract | `waystone/src/core/contract` |
| **`WaystoneUI/`** | Shared map UI (MapKit) | `waystone/src/ui/` |
| **`WaystoneUIMapbox/`** | Mapbox map UI | `waystone/src/providers/mapbox/ui` |
| **`Waystone/`** | Umbrella registration | — |

```text
Utils     → WaystoneCore/Utils/*
Contract  → WaystoneContract/*
UI        → WaystoneUI/*, WaystoneUIMapbox/*
```

Full map: [docs/folder-structure.md](../docs/folder-structure.md).