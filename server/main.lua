-- Darts. The server owns the games, the bets and the score. A player's game only says where it aims; see server/match.lua.
-- This file: helpers, games that wait for a second player, and what players ask for.
Darts = {
    core = exports['rsg-core'],
    open = {},   -- [board] = { id, board, src, name, bet, legs, sets, till }: waits for an opponent
    games = {},  -- [board] = the game that is being played, see match.lua
    where = {},  -- [src] = the open game or the game they are in
    nextId = 0,
}
local D, core = Darts, Darts.core
local GENERIC = { ok = false, err = 'err_generic' }

local function fail(err, arg) return { ok = false, err = err, arg = arg } end
function D.notify(src, key, kind, ...) core:Notify(src, { description = L(key, ...), type = kind or 'info', icon = 'star' }) end
function D.name(src)
    local d = core:GetPlayerData(src)
    local ci = d and d.charinfo or {}
    return (('%s %s'):format(ci.firstname or '', ci.lastname or ''):gsub('^%s+', ''):gsub('%s+$', '')):sub(1, 60)
end
-- Metres from a player to a board, or nil when the player is not in the same world.
function D.distance(src, board)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 or GetPlayerRoutingBucket(src) ~= 0 then return end
    return #(GetEntityCoords(ped) - Config.Boards[board].coords)
end
-- An event for everybody near a board.
function D.near(board, event, ...)
    for _, id in ipairs(GetPlayers()) do
        id = tonumber(id)
        local far = D.distance(id, board)
        if far and far <= Config.WatchRange then TriggerClientEvent(event, id, board, ...) end
    end
end
local function int(v, min, max)
    v = math.tointeger(v)
    return v and v >= min and v <= max and v or nil
end
local function has(list, v)
    for _, x in ipairs(list) do if x == v then return true end end
    return false
end
local function held(src)
    if GetResourceState('rsg-police') ~= 'started' then return false end
    local ok, yes = pcall(function() return exports['rsg-police']:IsCuffed(src) or exports['rsg-police']:IsJailed(src) end)
    return ok and yes == true
end
-- Whether this player can start a game at this board now. Returns what is wrong, or nil.
local function unfit(src, board)
    if not core:GetCitizenId(src) or core:IsDead(src) ~= false then return 'err_now' end
    if held(src) then return 'err_cuffed' end
    local far = D.distance(src, board)
    if not far or far > 6.0 then return 'err_far' end
end

---------------------------------------------------------------- games that wait for a second player
function D.close(o, key)
    if D.open[o.board] ~= o then return end
    D.open[o.board] = nil
    if D.where[o.src] == o then D.where[o.src] = nil end
    TriggerClientEvent('rsg-darts:client:state', o.src, nil)
    if key then D.notify(o.src, key, 'info') end
end

Callback.register('page', function(src, board)
    board = int(board, 1, #Config.Boards)
    if not board then return GENERIC end
    local o = D.open[board]
    return { ok = true, board = board, name = Config.Boards[board].name, money = core:GetMoney(src, Config.PayWith) or 0, playing = D.games[board] ~= nil,
        open = o and { id = o.id, name = o.name, bet = o.bet, legs = o.legs, sets = o.sets, mine = o.src == src } or nil }
end)

Callback.register('host', function(src, board, bet, legs, sets)
    board, bet = int(board, 1, #Config.Boards), int(bet, 0, Config.MaxBet)
    if not board or not has(Config.Legs, legs) or not has(Config.Sets, sets) then return GENERIC end
    if not bet then return fail('err_bet', Config.MaxBet) end
    if D.where[src] then return fail('err_busy') end
    if D.open[board] or D.games[board] then return fail('err_taken') end
    local bad = unfit(src, board)
    if bad then return fail(bad) end
    if bet > (core:GetMoney(src, Config.PayWith) or 0) then return fail('err_money') end
    D.nextId = D.nextId + 1
    local o = { id = D.nextId, board = board, src = src, name = D.name(src), bet = bet, legs = legs, sets = sets, till = os.time() + Config.WaitMinutes * 60 }
    D.open[board], D.where[src] = o, o
    TriggerClientEvent('rsg-darts:client:state', src, { board = board, waiting = true, bet = bet, legsTo = legs, setsTo = sets, left = Config.WaitMinutes * 60000 })
    for _, id in ipairs(GetPlayers()) do
        id = tonumber(id)
        local far = id ~= src and core:GetCitizenId(id) and D.distance(id, board)
        if far and far <= Config.AnnounceRange then D.notify(id, bet > 0 and 'announce_bet' or 'announce', 'info', o.name, bet) end
    end
    return { ok = true }
end)

-- The id is that of the offer this player saw, so the bet cannot change under their hands.
Callback.register('join', function(src, board, id)
    board = int(board, 1, #Config.Boards)
    local o = board and D.open[board]
    if not o or o.id ~= id then return fail('err_gone') end
    if D.where[src] then return fail('err_busy') end
    local bad = unfit(src, board)
    if bad then return fail(bad) end
    if o.bet > (core:GetMoney(src, Config.PayWith) or 0) then return fail('err_money') end
    if unfit(o.src, board) then return fail('err_host') end -- walked away for a moment
    if o.bet > 0 then
        if not core:RemoveMoney(o.src, Config.PayWith, o.bet, 'transfer:darts') then
            D.close(o, 'host_money')
            return fail('err_gone')
        end
        if not core:RemoveMoney(src, Config.PayWith, o.bet, 'transfer:darts') then
            core:AddMoney(o.src, Config.PayWith, o.bet, 'transfer:darts_back')
            return fail('err_money')
        end
    end
    D.open[board] = nil
    D.begin(board, { o.src, src }, o.bet, o.legs, o.sets)
    return { ok = true }
end)

Callback.register('practice', function(src, board)
    board = int(board, 1, #Config.Boards)
    if not board or not Config.Practice then return GENERIC end
    if D.where[src] then return fail('err_busy') end
    if D.open[board] or D.games[board] then return fail('err_taken') end
    local bad = unfit(src, board)
    if bad then return fail(bad) end
    D.begin(board, { src }, 0, 1, 1)
    return { ok = true }
end)

-- Stops waiting, or gives up the game.
Callback.register('leave', function(src)
    local o = D.where[src]
    if not o then return fail('err_none') end
    if o.sides then D.quit(o, src, 'left') else D.close(o) end
    return { ok = true }
end)

Callback.register('throw', function(src, seq, x, z)
    local m = D.where[src]
    if not m or not m.sides then return GENERIC end
    return D.throw(m, src, seq, x, z)
end)

---------------------------------------------------------------- twice a second: time limits and players who walked away
CreateThread(function()
    while true do
        Wait(500)
        local now, open, games = os.time(), {}, {}
        for _, o in pairs(D.open) do open[#open + 1] = o end
        for _, m in pairs(D.games) do games[#games + 1] = m end
        for _, o in ipairs(open) do
            local far = D.distance(o.src, o.board)
            if now > o.till then D.close(o, 'nobody_came')
            elseif not far or far > Config.WaitRange then D.close(o, 'wait_left') end
        end
        for _, m in ipairs(games) do
            local ok, err = pcall(D.tick, m)
            if not ok then print(('^1[rsg-darts] %s^0'):format(tostring(err))) end
        end
    end
end)

---------------------------------------------------------------- coming and going
local function gone(src)
    local o = D.where[src]
    if not o then return end
    if o.sides then D.quit(o, src, 'gone') else D.close(o) end
    D.where[src] = nil
end
AddEventHandler('rsg-core:server:playerUnloaded', function(src) gone(src) end)
AddEventHandler('playerDropped', function() gone(source) end)
AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    for _, m in pairs(D.games) do D.refund(m) end
end)

exports('IsPlaying', function(src)
    local o = D.where[tonumber(src)]
    return o ~= nil and o.sides ~= nil
end)
