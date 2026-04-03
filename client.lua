local OPEN_CONTROL = 0xC1989F95 -- "I" open inventory control hash in RDR2

local function SLog(msg)
    if Config.Debug then
        TriggerServerEvent('rsg-bagdetect:server:debugKey', msg)
    end
end

RegisterNetEvent('rsg-bagdetect:client:openFullInventory', function()
    SLog('client: opening FULL inventory (server instructed)')
    ExecuteCommand('inventory')
end)

RegisterCommand('bagdetect:open', function()
    TriggerServerEvent('rsg-bagdetect:server:openInventoryOrPocket')
end, false)

CreateThread(function()
    SLog('client ready (capture active)')

    while true do
        Wait(0)
        DisableControlAction(0, OPEN_CONTROL, true)

        if IsDisabledControlJustReleased(0, OPEN_CONTROL) then
            ExecuteCommand('bagdetect:open')
        end
    end
end)
