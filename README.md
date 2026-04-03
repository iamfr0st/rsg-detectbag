# rsg-bagdetect

`rsg-bagdetect` is a small RedM resource that changes how inventory opens based on whether the player is currently wearing a satchel.

If the satchel is on, it opens the normal full inventory.

If the satchel is off, it opens a limited pocket inventory with only `5` slots and reduced carry weight.

This is useful for servers that want satchels to matter as real equipment instead of being cosmetic only.

## Features

- Detects whether the player is wearing a satchel
- Opens full inventory when a satchel is equipped
- Opens pocket-only inventory when no satchel is equipped
- Blocks pocket mode when the player still has items stored outside pocket slots
- Adds optional debug logging through config
- Uses live `LocalPlayer.state.has_satchel` first for better accuracy
- Falls back to reading `playerskins.clothes` if satchel state is not initialized yet

## How It Works

When the player presses the inventory key:

1. The default inventory key behavior is intercepted by this resource.
2. The client sends a request to the server.
3. The server checks `Player(src).state.has_satchel`.
4. If the satchel is on, the script opens the normal full inventory.
5. If the satchel is off, the script opens a limited inventory using the configured pocket slots and weight.
6. If the satchel state is missing, the script tries to initialize it from the `playerskins.clothes` JSON.

## Requirements

- [rsg-core](https://github.com/Rexshack-RedM)
- `oxmysql`
- `ox_lib` for the warning notification
- A working `playerskins` table with at least:
  - `citizenid`
  - `clothes`
- A wardrobe or appearance resource that updates:
  - `LocalPlayer.state.has_satchel`
- A matching limited inventory client event:
  - `rsg-inventory:client:openInventoryLimited`

## Important Integration Requirement

This resource works best when another client resource updates the player state live whenever clothing changes.

Expected live state:

```lua
LocalPlayer.state:set('has_satchel', true_or_false, true)
```

Your wardrobe resource should set this state whenever the player equips or removes a satchel.

Without that live state, `rsg-bagdetect` falls back to `playerskins.clothes`, but live state is the preferred and most accurate method.

## Example Wardrobe Integration

Example:

```lua
local function SetHasSatchel(state)
    LocalPlayer.state:set('has_satchel', state and true or false, true)
end
```

If you already use a wardrobe script that recalculates satchel state from worn components, that is enough as long as it updates `has_satchel`.

## Installation

1. Place the resource in your server resources folder.
2. Make sure the folder name is `rsg-bagdetect`.
3. Ensure the required dependencies are started before this resource.
4. Add this to your `server.cfg`:

```cfg
ensure oxmysql
ensure ox_lib
ensure rsg-core
ensure rsg-bagdetect
```

5. Restart the server or `ensure rsg-bagdetect`.

## Configuration

Edit [config.lua](/E:/[RedM]/[fr0st%20scripts]/rsg-bagdetect/config.lua).

### Default config

```lua
Config = {}

Config.Debug = false

Config.BagKeys = { 'accessories', 'satchels' }

Config.PocketSlots = 5
Config.PocketWeight = 4000

Config.BagsByHash = {
    [3972147053] = { label = 'Bag (Default)', slots = 20, weight = 20000 },
    [3928436241] = { label = 'Large Satchel',  slots = 30, weight = 30000 },
    [987654321]  = { label = 'Small Pouch',    slots = 12, weight = 12000 },
}
```

### Config options

- `Config.Debug`
  - Enables console logs for troubleshooting.
  - `false` = quiet mode
  - `true` = print debug logs

- `Config.BagKeys`
  - Keys checked inside `playerskins.clothes`
  - Default:
    - `accessories`
    - `satchels`

- `Config.PocketSlots`
  - Number of available slots when the satchel is off

- `Config.PocketWeight`
  - Maximum carry weight in pocket mode

- `Config.BagsByHash`
  - Maps clothing hashes to recognized satchels/bags
  - Add your own satchel hashes here if your clothing pack uses different values

## Database Notes

This resource reads:

```sql
SELECT clothes FROM playerskins WHERE citizenid = ? LIMIT 1
```

Your `playerskins` table must contain a `clothes` column with JSON clothing data.

This resource does not require an `active` column.

## Inventory Behavior

### Satchel on

- Opens normal full inventory
- Uses:

```lua
ExecuteCommand('inventory')
```

### Satchel off

- Opens limited pocket inventory
- Uses:

```lua
TriggerClientEvent('rsg-inventory:client:openInventoryLimited', src, items, {
    slots = Config.PocketSlots,
    maxweight = Config.PocketWeight
})
```

## Overflow Protection

If the satchel is off, but the player still has items in slots above the pocket limit, pocket mode is blocked.

Instead, the player is notified and full inventory opens so they can reorganize their items safely.

This prevents items from becoming inaccessible when switching from full inventory to pockets.

## Debug Mode

To enable debug logs, set:

```lua
Config.Debug = true
```

Logs include:

- inventory open decisions
- satchel state initialization
- client debug key events
- overflow behavior

## Commands

### Internal command

```text
/bagdetect:open
```

This is used internally by the script when the player presses the inventory key.

## Export

### `GetPocketConfig`

Returns the current pocket settings:

```lua
local cfg = exports['rsg-bagdetect']:GetPocketConfig()
print(cfg.slots, cfg.weight)
```

## Dependencies Declared In fxmanifest

From [fxmanifest.lua](/E:/[RedM]/[fr0st%20scripts]/rsg-bagdetect/fxmanifest.lua):

- `rsg-core`
- `oxmysql`

## File Overview

- [client.lua](/E:/[RedM]/[fr0st%20scripts]/rsg-bagdetect/client.lua)
  - Captures the inventory key and routes opening through the server

- [server.lua](/E:/[RedM]/[fr0st%20scripts]/rsg-bagdetect/server.lua)
  - Decides whether to open full inventory or pocket inventory

- [config.lua](/E:/[RedM]/[fr0st%20scripts]/rsg-bagdetect/config.lua)
  - Stores debug mode, pocket settings, and satchel hash config

- [fxmanifest.lua](/E:/[RedM]/[fr0st%20scripts]/rsg-bagdetect/fxmanifest.lua)
  - Resource manifest and dependencies

## Troubleshooting

### Pocket mode does not open when satchel is off

Check these first:

- Your wardrobe script is updating `LocalPlayer.state.has_satchel`
- The satchel is actually being removed from the player model
- The player does not still have items above slot `5`
- The limited inventory event `rsg-inventory:client:openInventoryLimited` exists and works

### Satchel is equipped but the player still gets 5 slots

Check:

- Your wardrobe/appearance resource correctly sets `has_satchel = true`
- The correct satchel hash exists in `Config.BagsByHash`
- `playerskins.clothes` contains the right data if fallback detection is needed

### Query errors involving `playerskins`

Make sure:

- The `playerskins` table exists
- `citizenid` exists
- `clothes` exists
- `clothes` contains valid JSON

### No debug output in console

Set:

```lua
Config.Debug = true
```

## Known Limitations

- Full accuracy depends on live `has_satchel` state being updated by your clothing resource
- The database fallback only helps initialize missing state, it is not a replacement for live outfit tracking
- This resource expects your inventory system to support a limited-inventory client event

## Recommended Setup

For the best results:

1. Keep `Config.Debug = false` in production.
2. Use your wardrobe resource to update `LocalPlayer.state.has_satchel` in real time.
3. Add all valid satchel hashes to `Config.BagsByHash`.
4. Make sure your limited inventory event is implemented in your inventory resource.

## License

Use, edit, and distribute this resource according to your server or repository license.

If you plan to publish this on GitHub, add your preferred license file to the repository root.
