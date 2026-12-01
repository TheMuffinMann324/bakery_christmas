-- Start and stop.
local RES = GetCurrentResourceName()

CreateThread(function()
    while not NetworkIsSessionStarted() do Wait(200) end
    Wait(500)
    TriggerServerEvent(RES .. ':server:ready')
end)

for name, text in pairs({ crown = 'Take your paper crown off', advent = 'Hold up your advent calendar, or get one', claim = 'Collect Christmas prizes you had no room for' }) do
    if Config.Commands[name] ~= '' then TriggerEvent('chat:addSuggestion', '/' .. Config.Commands[name], text) end
end

AddEventHandler('onResourceStop', function(name)
    if name ~= RES then return end
    if Nui.admin then SetNuiFocus(false, false) end
    World.stopAll(PlayerPedId())
end)
