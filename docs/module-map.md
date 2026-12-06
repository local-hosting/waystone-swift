# Waystone Swift module map

**Folder layout (Utils vs UI):** [folder-structure.md](folder-structure.md) · TypeScript canonical: [waystone `folder-structure.md`](../waystone/docs/folder-structure.md).

**TypeScript ↔ Swift imports and API names:** see the cheat sheet in [waystone `parity.md`](../waystone/docs/parity.md#api-cheat-sheet-cross-platform).

Quick path reference (Swift target → `Sources/`):

| Swift target | Folder |
|--------------|--------|
| WaystoneCore | `WaystoneCore/Utils/{bounds,bearing,coordinates,distance,geohash,geojson,h3,turf,…}/`, `Types/`, `Constants/` — Node export names also live in mirrored files (`CalculateZoom.swift`, `Encode.swift`, `AlongPath.swift`, …) |
| WaystoneContract | `WaystoneContract/{Types,Lifecycle,Policy,Runtime,Providers}/` + `Offline.swift` (same exports as `contract/offline.ts`) |
| WaystoneUI | `WaystoneUI/{Components,Bootstrap,Utils,Policy,Stores}/` |
| WaystoneUIMapbox | `WaystoneUIMapbox/` |
| Waystone | `Waystone/Register/` |

Fixture tiers and epsilons: [waystone `parity.md` — Tiers](../waystone/docs/parity.md#tiers). Swift-only notes: [`parity.md`](parity.md).
