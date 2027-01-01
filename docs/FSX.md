# FSX Framework (`fsx_core`) Support

`pr_bridge` includes native, zero-impact adapters for **[FSX Framework](https://github.com/fsx-framework/fsx-core)** (`fsx_core` v1.0.3+) and its official ecosystem (`fsx_inventory`, `fsx_target`, `fsx_lib`).

## Why No Changes to `fxmanifest.lua` Are Required

FSX enforces per-resource capability grants (`fsx_grants`) approved by the server operator. Because `@pr_bridge/init.lua` executes inside every consumer resource's Lua VM, loading `@fsx_core/server/sdk.lua` inside consumers would require individual grants on every script.

Instead, `pr_bridge` uses a **self-hosted dynamic SDK pattern**:

1. Only inside the `pr_bridge` resource itself — and only when `fsx_core` is `started` or `starting` — `bridge/frameworks/fsx/host_server.lua` and `host_client.lua` dynamically load `@fsx_core/server/sdk.lua` and `@fsx_core/client/sdk.lua`.
2. Consumer resources using `@pr_bridge/init.lua` delegate transparently through `bridge/frameworks/fsx/rpc.lua` to internal exports (`pr_bridge_fsx_call` / `pr_bridge_fsx_client_call`).
3. `fxmanifest.lua` remains completely untouched and carries **zero dependency on `fsx_core`**, so ESX, QB, QBox, Forge, ND, Ox, and TMC servers are unaffected.

## Auto-Detected FSX Adapters

| Bridge Area | Detected Resource | Adapter Folder | Backend |
|---|---|---|---|
| `frameworks` | `fsx_core` | `bridge/frameworks/fsx` | `FSX.actor`, `FSX.player`, `FSX.groups.*`, `FSX.money.*`, `FSX.status.*`, `FSX.data.*`, `FSX.licenses.*`, `FSX.client.*` |
| `inventories` | `fsx_inventory` / `fsx_core` | `bridge/inventories/fsx` | `FSX.inventory.*`, `FSX.stash.*`, `exports.fsx_inventory` |
| `database` | `fsx_core` (after SQL drivers) | `bridge/database/fsx` | Native `FSX.data.*` on FSX's embedded WAL SQLite (`world.sqlite3`) |
| `banking` | `fsx_core` | `bridge/banking/fsx` | `FSX.money.*` (`cash`/`bank` + group accounts) |
| `vehicle_key` | `fsx_core` | `bridge/vehicle_key/fsx` | `FSX.vehicles.get/list/setKeys` + `fsx:locked` statebag |
| `targets` | `fsx_target` | `bridge/targets/fsx` | `exports.fsx_target:*` (when `Config.Target = "auto"` or `"fsx"`) |
| `notifications` | `fsx_lib` | `bridge/notifications/fsx_lib` | `exports.fsx_lib:toast` |
| `menus` | `fsx_lib` | `bridge/menus/fsx_lib` | `registerContext`, `registerMenu`, `inputDialog`, `alertDialog` |
| `progressbar` | `fsx_lib` | `bridge/progressbar/fsx_lib` | `progressBar`, `progressCircle`, `cancelProgress`, `isProgressActive` |
| `textui` | `fsx_lib` | `bridge/textui/fsx_lib` | `showTextUI`, `hideTextUI`, `isTextUIOpen` |
| `minigames` | `fsx_lib` | `bridge/minigames/fsx_lib` | `skillCheck`, `cancelSkillCheck`, `isSkillCheckActive` |

## Native FSX Storage (`pr_lib.database`)

FSX Core owns `world.sqlite3` exclusively in WAL mode (`synchronous = FULL`, `STRICT` tables, append-only ledgers, and durable operation receipts). It intentionally does not accept arbitrary raw SQL from scripts.

When `ActiveBridges.database == "fsx"` (detected automatically when no SQL resource such as `oxmysql` is started, or forced with `Config.Database = "fsx"`), `pr_lib.database` exposes native durable key/value storage backed directly by `FSX.data.*`:

```lua
-- Character-scoped durable data
local ok, err = pr_lib.database.set(source, "housing_prefs", { theme = "dark" })
local prefs, version = pr_lib.database.get(source, "housing_prefs")

-- Shared world-scoped durable data
pr_lib.database.setShared("server_banner", { text = "Welcome" })
local banner, bannerVersion = pr_lib.database.getShared("server_banner")
local keysPage = pr_lib.database.listShared("server_")

-- Account-scoped durable data
pr_lib.database.setAccount(source, "ui_settings", { compact = true })
local settings = pr_lib.database.getAccount(source, "ui_settings")
```

Legacy raw SQL methods (`query`, `execute`, `insert`, `scalar`, etc.) emit a single clear warning and return `nil` on the native `fsx` driver. If a server also runs legacy SQL scripts, start `oxmysql` (or an equivalent SQL driver) and `ConfigBridge.database` will prioritize it automatically.

## Server Load Order (`server.cfg`)

```cfg
ensure fsx_core
ensure fsx_lib
ensure fsx_target
ensure fsx_inventory
ensure pr_bridge
```

## Policy Block (`resources.approved.toml` / `fsx.toml`)

Grant only the capabilities your server requires. A typical full-featured policy for `pr_bridge` is:

```toml
[resources.pr_bridge]
requires = ["identity", "groups", "economy", "inventory", "status", "vehicles"]
grants = [
    "operation.read", "operation.resolve",
    "profile.read", "profile.lookup",
    "groups.read", "groups.read_any", "groups.duty", "groups.manage_any",
    "money.read", "money.pay", "money.charge", "money.move",
    "inventory.read", "inventory.grant", "inventory.take", "inventory.use", "inventory.metadata",
    "stash.manage",
    "status.read", "status.adjust",
    "licenses.read",
    "data.read", "data.write", "data.read_any", "data.write_any",
    "data.read_shared", "data.write_shared", "data.read_account", "data.write_account",
    "vehicle.read", "vehicle.keys",
]
stashes = ["@pr_bridge"]
budgets = { pay_per_call = "50000", pay_per_hour = "500000" }
```

*(Adjust `budgets.grant_items_per_hour` for any items granted via `pr_lib.inventory.AddItem`.)*

## Configuration (`Config.FSX` in `bridge/config.lua`)

```lua
Config.FSX = {
    MinorDigits = 0, -- Must match economy.minor_digits in fsx.toml (0-4)
    DefaultAccounts = {
        cash = "cash",
        bank = "bank",
    },
    StashPrefix = "pr_",
    StrictCallerPolicy = false, -- Set true to restrict mutations to AllowedResources
    AllowedResources = {},
}
```

### Security Recommendation

Because `pr_bridge` centralizes FSX grants, production servers should enable `StrictCallerPolicy = true` and explicitly list the resources permitted to invoke durable write operations (money, inventory, groups, stashes, vehicle keys, and `FSX.data` writes).

## Known FSX Core Constraints

- **Static catalogs:** Item and group definitions live in `fsx.toml` and cannot be mutated at runtime. `AddItems` / `RefreshItems` return explicit unsupported errors.
- **Minor-unit currency:** FSX stores amounts as canonical minor-unit strings (no floats). `Config.FSX.MinorDigits` must match `economy.minor_digits` in `fsx.toml`.
- **Canonical item metadata:** Metadata on unique items is sanitized to lowercase `[a-z0-9_]` keys, non-negative integers, depth `<= 2`, and `<= 1024` bytes.
- **Group account access:** `FSX.money.groupBalance` and `FSX.money.groupMove` require an online group member actor holding the group's `account_min_grade`.
- **Target selection:** `Config.Target` remains `"native"` by default; set `Config.Target = "auto"` or `"fsx"` to route targeting through `fsx_target`.
