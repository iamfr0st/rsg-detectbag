-- rsg-bagdetect/server.lua
-- DROP-IN FULL UPDATE

-- Server-only guard
if not IsDuplicityVersion() then return end

local RSGCore = exports['rsg-core']:GetCoreObject()

local POCKET_SLOTS  = Config.PocketSlots or 5
local POCKET_WEIGHT = Config.PocketWeight or 4000

local function slog(msg)
    if Config.Debug then
        print(('[rsg-bagdetect] %s'):format(msg))
    end
end

local function normalizeHash(value)
    if value == nil then return nil end

    local valueType = type(value)
    if valueType == 'number' then
        return value
    end

    if valueType == 'string' then
        return tonumber(value)
    end

    if valueType ~= 'table' then
        return nil
    end

    local candidates = {
        value.hash,
        value.item,
        value.drawable,
        value.componentHash,
        value.model,
        value.value,
        value[1]
    }

    for i = 1, #candidates do
        local candidate = tonumber(candidates[i])
        if candidate then
            return candidate
        end
    end

    return nil
end

local function getSatchelFromClothes(clothes)
    if type(clothes) ~= 'table' then
        return false, nil, nil
    end

    for i = 1, #(Config.BagKeys or {}) do
        local key = Config.BagKeys[i]
        local hash = normalizeHash(clothes[key])
        local bagInfo = hash and Config.BagsByHash[hash]
        if bagInfo then
            return true, hash, bagInfo
        end
    end

    return false, nil, nil
end

local function getSatchelStateFromSkin(citizenId)
    if not citizenId then
        return nil
    end

    local row = MySQL.single.await(
        'SELECT clothes FROM playerskins WHERE citizenid = ? LIMIT 1',
        { citizenId }
    )

    if not row or not row.clothes then
        return nil
    end

    local decoded = json.decode(row.clothes)
    if not decoded then
        return nil
    end

    return getSatchelFromClothes(decoded)
end

local function resolveHasSatchel(src, ply)
    local stateBag = Player(src).state
    local liveState = stateBag.has_satchel
    if liveState ~= nil then
        return (liveState == true), nil, nil
    end

    local detectedHasSatchel, detectedHash, detectedBag = getSatchelStateFromSkin(ply.PlayerData.citizenid)
    if detectedHasSatchel ~= nil then
        stateBag:set('has_satchel', detectedHasSatchel, true)
        slog(('satchel state initialized from skin src=%s detected=%s hash=%s'):format(
            src,
            tostring(detectedHasSatchel),
            tostring(detectedHash or 'nil')
        ))
        return detectedHasSatchel, detectedHash, detectedBag
    end

    return false, nil, nil
end

-- Debug helper (optional)
RegisterNetEvent('rsg-bagdetect:server:debugKey', function(label)
    if not Config.Debug then return end

    local src = source
    print(('[rsg-bagdetect] %s | src=%s (%s)'):format(
        tostring(label),
        tostring(src),
        GetPlayerName(src) or 'unknown'
    ))
end)

-- =========================================
-- ONLY OPEN ENTRYPOINT FROM CLIENT
-- =========================================
RegisterNetEvent('rsg-bagdetect:server:openInventoryOrPocket', function()
    local src = source
    local ply = RSGCore.Functions.GetPlayer(src)
    if not ply then return end

    -- Prevent re-open spam if already open
    if Player(src).state.inv_busy then
        slog(('open blocked: inv_busy true | src=%s'):format(src))
        return
    end

    local hasSatchel, satchelHash = resolveHasSatchel(src, ply)

    -- If satchel ON -> open normal inventory (single panel "player")
    if hasSatchel then
        slog(('open FULL inventory src=%s hasSatchel=true hash=%s'):format(
            src,
            tostring(satchelHash or 'nil')
        ))
        TriggerClientEvent('rsg-bagdetect:client:openFullInventory', src)
        return
    end

    -- Satchel OFF -> pockets mode (single panel, limited slots)
    -- Overflow guard: if any item exists beyond pocket slots, fall back to FULL
    local items = ply.PlayerData.items or {}
    for slot, item in pairs(items) do
        if item and tonumber(slot) and tonumber(slot) > POCKET_SLOTS then
            TriggerClientEvent('ox_lib:notify', src, {
                title = 'Inventory',
                description = ('Pockets mode is %d slots. You currently have items beyond slot %d.\nOpening full inventory so you can reorganize.'):format(POCKET_SLOTS, POCKET_SLOTS),
                type = 'warning',
                duration = 7000
            })

            slog(('pockets overflow -> opening FULL instead | src=%s cid=%s'):format(
                src, ply.PlayerData.citizenid or 'n/a'
            ))

            TriggerClientEvent('rsg-bagdetect:client:openFullInventory', src)
            return
        end
    end

    -- Mark busy before opening UI (so command spamming doesn't re-open)
    Player(src).state.inv_busy = true

    -- Optional decay check if Inventory global exists (present in rsg-inventory server)
    if Inventory and Inventory.CheckPlayerItemsDecay then
        Inventory.CheckPlayerItemsDecay(ply)
    end

    slog(('open POCKETS inventory src=%s cid=%s slots=%d weight=%d (liveHasSatchel=false)'):format(
        src,
        ply.PlayerData.citizenid or 'n/a',
        POCKET_SLOTS,
        POCKET_WEIGHT
    ))

    -- Single-panel open (no stash / no "other" inventory)
    -- NOTE: You must have the matching client event implemented:
    -- RegisterNetEvent('rsg-inventory:client:openInventoryLimited', ...)
    TriggerClientEvent('rsg-inventory:client:openInventoryLimited', src, ply.PlayerData.items, {
        slots = POCKET_SLOTS,
        maxweight = POCKET_WEIGHT
    })
end)

-- =========================================
-- OPTIONAL: SYNC EXPORT/CALLBACKS (if you use them elsewhere)
-- =========================================
exports('GetPocketConfig', function()
    return { slots = POCKET_SLOTS, weight = POCKET_WEIGHT }
end)
