-- The page at a board, the score on the screen and the way to a game. The server decides everything that matters.
Darts = { state = nil }               -- state: what the server last said about the game this player is in
local page, opening = nil, false      -- page: the board the page is open for
local blips, zones = {}, {}
local loggedIn = exports['rsg-core']:GetPlayerData() ~= nil
local GENERIC = { ok = false, err = 'err_generic' }

function Darts.notify(key, kind, ...) exports['rsg-core']:Notify({ description = L(key, ...), type = kind, icon = 'star' }) end
local function useTarget() return Config.UseTarget and GetResourceState('rsg-target') == 'started' end
local function playing() return Darts.state ~= nil and not Darts.state.waiting end

---------------------------------------------------------------- the page and the mouse
local function closePage()
    if not page then return end
    page = nil
    SetNuiFocusKeepInput(false)
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
end
local function open(i)
    if page or opening or not loggedIn or playing() or IsPauseMenuActive() or IsNuiFocused() or IsEntityDead(PlayerPedId()) then return end
    opening = true
    local res = Callback.await('page', i) or GENERIC
    opening = false
    if not res.ok then return Darts.notify(res.err, 'error') end
    if page or playing() or IsNuiFocused() then return end
    page = i
    SetNuiFocus(true, true)
    SetNuiFocusKeepInput(true)
    SendNUIMessage({ action = 'open', labels = LocaleTable(), data = res,
        config = { maxBet = Config.MaxBet, bet = math.min(Config.DefaultBet, Config.MaxBet), legs = Config.Legs, sets = Config.Sets, points = Config.Points, double = Config.DoubleOut, practice = Config.Practice } })
    CreateThread(function()
        while page do
            DisableAllControlActions(0)
            EnableControlAction(0, 249, true) -- push to talk
            if IsEntityDead(PlayerPedId()) or playing() then closePage() end
            Wait(0)
        end
    end)
end

RegisterNUICallback('close', function(_, cb) cb({}) closePage() end)
local ASKS = { page = {}, host = { 'bet', 'legs', 'sets' }, join = { 'id' }, practice = {}, leave = {} }
for name, f in pairs(ASKS) do
    RegisterNUICallback(name, function(d, cb)
        if not page or type(d) ~= 'table' then return cb(GENERIC) end
        local res = Callback.await(name, page, d[f[1] or ''], d[f[2] or ''], d[f[3] or '']) or GENERIC
        cb(res)
        if res.ok and name ~= 'page' then closePage() end
    end)
end

---------------------------------------------------------------- the boards
local function forgetZones()
    if GetResourceState('rsg-target') == 'started' then for _, z in pairs(zones) do exports['rsg-target']:removeZone(z) end end
    zones = {}
end
local function makeZones()
    if next(zones) or not useTarget() then return end
    for i, b in ipairs(Config.Boards) do
        zones[i] = exports['rsg-target']:addSphereZone({ coords = b.coords, radius = 0.6, name = 'rsg-darts:' .. b.id, options = { {
            name = 'darts_' .. b.id, label = L('target'), icon = 'fa-solid fa-bullseye', distance = 4.0,
            canInteract = function() return not page and not playing() end, onSelect = function() CreateThread(function() open(i) end) end } } })
    end
end
AddEventHandler('onClientResourceStop', function(res) if res == 'rsg-target' then zones = {} end end)

local function prompt()
    BeginTextCommandDisplayHelp('STRING')
    AddTextComponentSubstringPlayerName(L('prompt'))
    EndTextCommandDisplayHelp(0, false, true, -1)
end
CreateThread(function()
    for i, b in ipairs(Config.Blip and Config.Boards or {}) do
        blips[i] = AddBlipForCoord(b.coords.x, b.coords.y, b.coords.z)
        SetBlipSprite(blips[i], Config.Blip.sprite)
        SetBlipColour(blips[i], Config.Blip.colour)
        SetBlipScale(blips[i], Config.Blip.scale)
        SetBlipAsShortRange(blips[i], true)
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentSubstringPlayerName(L('blip'))
        EndTextCommandSetBlipName(blips[i])
    end
    while true do
        local wait = 1000
        makeZones()
        if loggedIn and not useTarget() and not page and not playing() then
            local pos = GetEntityCoords(PlayerPedId())
            for i, b in ipairs(Config.Boards) do
                local far = #(pos - b.coords)
                if far < 15.0 then wait = math.min(wait, 250) end
                if far < 3.5 then
                    wait = 0
                    prompt()
                    if IsControlJustPressed(0, 38) then CreateThread(function() open(i) end) end
                end
            end
        end
        Wait(wait)
    end
end)

---------------------------------------------------------------- what the server says
local paused = false
function Darts.panel()
    SendNUIMessage({ action = 'panel', labels = LocaleTable(), position = Config.PanelPosition, state = Darts.state, command = Config.LeaveCommand })
end
RegisterNetEvent('rsg-darts:client:state', function(s)
    local was = Darts.state
    Darts.state = s
    if s and not s.waiting then
        closePage()
        local mine = s.turn == s.side
        if mine and #s.names == 2 and (not was or was.waiting or was.turn ~= s.turn) then
            PlaySoundFrontend(-1, 'SELECT', 'HUD_FRONTEND_DEFAULT_SOUNDSET', true)
        end
    end
    Darts.panel()
    Darts.aim()
end)
RegisterNetEvent('rsg-darts:client:over', function(r)
    Darts.state = nil
    Darts.panel()
    if r.practice then return Darts.notify(r.darts and 'practice_done' or 'practice_end', r.darts and 'success' or 'info', r.darts) end
    if r.won then
        PlaySoundFrontend(-1, 'TENNIS_POINT_WON', 'HUD_AWARDS', true)
        if r.why then Darts.notify('won_gave_up', 'success', r.name) else Darts.notify('won', 'success', r.name, r.score) end
        if r.pot > 0 then Darts.notify('won_pot', 'success', r.pot) end
    else
        local why = r.why == 'late' and 'lost_late' or r.why == 'far' and 'lost_far' or r.why and 'lost_left'
        if why then Darts.notify(why, 'warn') else Darts.notify('lost', 'warn', r.name) end
        if r.bet > 0 then Darts.notify('lost_bet', 'warn', r.bet) end
    end
end)
CreateThread(function() -- the score makes room for the pause menu
    while true do
        Wait(300)
        local now = Darts.state ~= nil and IsPauseMenuActive()
        if now ~= paused then
            paused = now
            SendNUIMessage({ action = 'hide', hidden = paused })
        end
    end
end)
if Config.LeaveCommand then
    RegisterCommand(Config.LeaveCommand, function()
        local res = Callback.await('leave') or GENERIC
        if not res.ok then Darts.notify(res.err, 'error') end
    end, false)
end

---------------------------------------------------------------- coming and going
local function clean()
    closePage()
    Darts.state = nil
    Darts.panel()
end
AddEventHandler('rsg-core:client:dataChanged', function(data)
    local was = loggedIn
    loggedIn = data ~= nil and data ~= false
    if was and not loggedIn then clean() end
end)
AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    clean()
    Darts.stopAim()
    forgetZones()
    for _, b in pairs(blips) do RemoveBlip(b) end
end)
