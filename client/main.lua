-- Shows a puzzle and waits for its end. Keys only, the mouse is not needed.
local game -- { id, wait }: the puzzle on the screen
local BANK = 'DLC_24-2/DLC_24-2_Circuit_Hack'
local SOUNDS = { circuit = 'DLC_24-2_Hack_Circuit_Board', password = 'DLC_24-2_Hack_Password' }
local NAMES = { Nav = true, Move_Circuit_Up = true, Move_Circuit_Down = true, Test = true, Error = true, Set_Char = true, Remove_Char = true, Bad_Guess = true, Success = true, Fail = true }

local function close(how)
    local g = game
    if not g then return end
    game = nil
    SetNuiFocusKeepInput(false)
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
    ReleaseNamedScriptAudioBank(BANK)
    g.wait:resolve(how or 'stopped')
end

-- id: from the server export Create. opts (optional): { at = where the puzzle is, reach = metres the player may move away from it }.
-- Returns 'solved', 'failed' or 'stopped'. This is only what the player saw: the server has to ask Result.
local function play(id, opts)
    opts = type(opts) == 'table' and opts or {}
    close('stopped')
    local res = Callback.await('open', id)
    if not res or not res.ok or game then return 'stopped' end
    local g = { id = id, kind = res.kind, wait = promise.new() }
    game = g
    local at, reach = opts.at or GetEntityCoords(PlayerPedId()), tonumber(opts.reach) or Config.Reach
    RequestScriptAudioBank(BANK, false, -1)
    res.action, res.labels = 'open', LocaleTable()
    SendNUIMessage(res)
    SetNuiFocus(true, false)
    SetNuiFocusKeepInput(true)
    CreateThread(function()
        while game == g do
            DisableAllControlActions(0)
            EnableControlAction(0, 249, true) -- push-to-talk
            EnableControlAction(0, 1, true)
            EnableControlAction(0, 2, true)
            local ped = PlayerPedId()
            local pos = GetEntityCoords(ped)
            if IsEntityDead(ped) or IsPedRagdoll(ped) or #(vector2(pos.x, pos.y) - vector2(at.x, at.y)) > reach then close('stopped') end
            Wait(0)
        end
    end)
    return Citizen.Await(g.wait)
end
exports('Play', play)
exports('Stop', function() close('stopped') end)
exports('IsPlaying', function() return game ~= nil end)

RegisterNUICallback('try', function(d, cb)
    local g = game
    cb(g and type(d) == 'table' and Callback.await('try', g.id, d.value) or { ok = false })
end)
RegisterNUICallback('end', function(d, cb)
    cb({})
    local how = type(d) == 'table' and d.how
    close((how == 'solved' or how == 'failed') and how or 'stopped')
end)
RegisterNUICallback('sound', function(d, cb)
    cb({})
    if game and type(d) == 'table' and NAMES[d.name] then PlaySoundFrontend(-1, d.name, SOUNDS[game.kind], true) end
end)

RegisterNetEvent('rsg-puzzles:client:practise', function(id)
    local how = play(id)
    exports['rsg-core']:Notify({ description = L('test_' .. how), type = how == 'solved' and 'success' or 'info', icon = 'info' })
end)

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() then close('stopped') end
end)
