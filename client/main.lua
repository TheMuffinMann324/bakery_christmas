-- Start and stop.
local RES = GetCurrentResourceName()

CreateThread(function()
    while not NetworkIsSessionStarted() do Wait(200) end
    Wait(500)
    TriggerServerEvent(RES .. ':server:ready')
end)

if Config.Commands.crown ~= '' then
    TriggerEvent('chat:addSuggestion', '/' .. Config.Commands.crown, 'Take your paper crown off')
end
if Config.Commands.claim ~= '' then
    TriggerEvent('chat:addSuggestion', '/' .. Config.Commands.claim, 'Collect Christmas cracker prizes you had no room for')
end

AddEventHandler('onResourceStop', function(name)
    if name ~= RES then return end
    if Nui.admin then SetNuiFocus(false, false) end
    local ped = PlayerPedId()
    for _, clip in ipairs({ 'offer', 'table', 'tug_a', 'tug_b', 'tug_a_far', 'tug_b_far', 'win', 'lose', 'crown' }) do World.stop(ped, clip) end
end)
