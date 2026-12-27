-- One game: who begins, the darts, legs and sets, and the bet.
local D, core = Darts, Darts.core
local BETWEEN, LONG = 2600, 4500 -- ms to look at the board after a turn, and after a leg

-- What the players see. say: the last thing that happened, as a locale key with its values.
local function send(m)
    local names = {}
    for i, s in ipairs(m.sides) do names[i] = s.name end
    for i, s in ipairs(m.sides) do
        TriggerClientEvent('rsg-darts:client:state', s.src, { board = m.board, side = i, names = names, points = m.left, legs = m.legs, sets = m.sets, legsTo = m.legsTo, setsTo = m.setsTo,
            bet = m.bet, phase = m.phase, turn = m.turn, seq = m.seq, pause = m.pause == true, darts = m.darts, say = m.say, left = m.pause and 0 or math.max(0, m.deadline - GetGameTimer()) })
    end
end
local function ready(m)
    m.pause = false
    m.seq = m.seq + 1
    m.deadline = GetGameTimer() + Config.ShotSeconds * 1000
end
-- Something that happens a little later, unless the game is over by then.
local function later(m, ms, fn)
    m.pause = true
    SetTimeout(ms, function()
        if D.games[m.board] ~= m then return end
        fn()
        send(m)
    end)
end
local function sweep(m)
    m.darts = {}
    D.near(m.board, 'rsg-darts:client:sweep')
end
local function turnOf(m, side)
    sweep(m)
    m.turn, m.start = side, m.left[side]
    ready(m)
end
local function other(m) return #m.sides == 1 and 1 or 3 - m.turn end

function D.begin(board, list, bet, legs, sets)
    local m = { board = board, sides = {}, bet = bet, legsTo = legs, setsTo = sets, turn = 1, seq = 0, left = {}, legs = {}, sets = {}, late = {}, darts = {}, begins = 1,
        phase = #list == 2 and 'bull' or 'play', near = {} }
    for i, src in ipairs(list) do
        m.sides[i] = { src = src, cid = core:GetCitizenId(src), name = D.name(src) }
        m.left[i], m.legs[i], m.sets[i], m.late[i] = Config.Points, 0, 0, 0
        D.where[src] = m
    end
    D.games[board] = m
    m.say = { m.phase == 'bull' and 'say_bull' or 'say_practice' }
    turnOf(m, 1)
    m.deadline = m.deadline + 5000 -- time to walk to the line
    send(m)
end

local function over(m)
    D.games[m.board] = nil
    for _, s in ipairs(m.sides) do
        if D.where[s.src] == m then D.where[s.src] = nil end
    end
    SetTimeout(4000, function() if not D.games[m.board] then D.near(m.board, 'rsg-darts:client:sweep') end end)
end
function D.refund(m)
    if m.paid then return end
    m.paid = true
    if m.bet > 0 then for _, s in ipairs(m.sides) do core:PayCharacter(s.cid, Config.PayWith, m.bet, 'transfer:darts_back') end end
end

-- why: nil for a game that was played to the end, else how the other one lost: 'left', 'gone', 'late', 'far'.
local function finish(m, side, why)
    if D.games[m.board] ~= m then return end
    over(m)
    local w, l = m.sides[side], m.sides[3 - side]
    if m.bet > 0 and not m.paid then
        m.paid = true
        core:PayCharacter(w.cid, Config.PayWith, m.bet * 2, 'transfer:darts')
    end
    local score = ('%d:%d'):format(m.sets[side], m.sets[3 - side])
    if m.setsTo == 1 then score = ('%d:%d'):format(m.legs[side], m.legs[3 - side]) end
    for _, s in ipairs(m.sides) do TriggerClientEvent('rsg-darts:client:over', s.src, { won = s == w, why = why, name = s == w and l.name or w.name, pot = m.bet * 2, bet = m.bet, score = score }) end
    if Config.LogResults and m.bet >= math.max(1, Config.LogMinimum) then
        core:Log('darts', 'result', { src = w.src, title = 'Darts game won', level = 'info', fields = { { name = 'Beaten', value = ('%s (%s)'):format(l.name, l.cid) },
            { name = 'Won', value = '$' .. m.bet }, { name = 'Place', value = Config.Boards[m.board].name }, { name = 'Result', value = why and 'opponent gave up' or score } } })
    end
end

function D.quit(m, src, why)
    for i, s in ipairs(m.sides) do
        if s.src == src then
            if #m.sides == 2 then return finish(m, 3 - i, why) end
            over(m)
            if why ~= 'gone' then TriggerClientEvent('rsg-darts:client:over', src, { practice = true }) end
            return
        end
    end
end

local function newLeg(m)
    for i in ipairs(m.sides) do m.left[i] = Config.Points end
    m.begins = #m.sides == 1 and 1 or 3 - m.begins -- they take turns at beginning
    turnOf(m, m.begins)
end

-- The dart that decides who begins: nearest to the middle.
local function bull(m, d)
    m.near[m.turn] = d
    if m.turn == 1 then return later(m, BETWEEN, function() turnOf(m, 2) end) end
    m.begins = m.near[2] < m.near[1] and 2 or 1
    m.say = { 'say_begins', m.sides[m.begins].name }
    later(m, BETWEEN, function()
        m.phase = 'play'
        turnOf(m, m.begins)
    end)
end

local function wonLeg(m)
    local side, name = m.turn, m.sides[m.turn].name
    m.left[side] = 0
    m.legs[side] = m.legs[side] + 1
    if #m.sides == 1 then
        over(m)
        TriggerClientEvent('rsg-darts:client:over', m.sides[1].src, { practice = true, darts = m.thrown })
        return
    end
    m.say = { 'say_leg', name }
    if m.legs[side] >= m.legsTo then
        m.sets[side] = m.sets[side] + 1
        if m.sets[side] >= m.setsTo then return finish(m, side) end
        m.say = { 'say_set', name }
        later(m, LONG, function() m.legs = { 0, 0 } newLeg(m) end)
    else
        later(m, LONG, function() newLeg(m) end)
    end
end

local function count(m, points, ring, n, d)
    m.darts[#m.darts + 1] = { points = points, ring = ring, n = n }
    if m.phase == 'bull' then return bull(m, d) end
    m.thrown = (m.thrown or 0) + 1
    local side = m.turn
    local rest, what = Score.take(m.left[side], points, ring)
    if what == 'won' then return wonLeg(m) end
    if what == 'bust' then
        m.left[side] = m.start
        m.say = { 'say_bust', m.sides[side].name }
    else
        m.left[side] = rest
        if #m.darts < 3 then
            m.say = nil
            return ready(m)
        end
        m.say = { m.start - rest == 180 and 'say_180' or 'say_scored', m.sides[side].name, m.start - rest }
    end
    later(m, BETWEEN, function() turnOf(m, other(m)) end)
end

-- x and z: where this player aims, in metres from the middle. Where the dart lands is decided here.
function D.throw(m, src, seq, x, z)
    local s = m.sides[m.turn]
    if s.src ~= src or m.pause or seq ~= m.seq then return { ok = false, err = 'err_turn' } end
    if type(x) ~= 'number' or type(z) ~= 'number' or not (math.abs(x) <= 0.4 and math.abs(z) <= 0.4) then -- also for nan. The game never sends this
        if GetResourceState('rsg-anticheat') == 'started' then exports['rsg-anticheat']:Flag(src, 'darts_aim', 'Aim outside the board', 2) end
        return { ok = false, err = 'err_generic' }
    end
    local now = GetGameTimer()
    if m.last and now - m.last < 600 then return { ok = false, err = 'err_wait' } end
    local far = D.distance(src, m.board)
    if core:IsDead(src) ~= false or not far or far > 5.0 then return { ok = false, err = 'err_far' } end
    m.last = now
    m.late[m.turn] = 0
    x, z = x + Score.scatter(Config.Scatter), z + Score.scatter(Config.Scatter)
    local points, ring, n, d = Score.of(x, z)
    D.near(m.board, 'rsg-darts:client:dart', m.turn, x, z, ring)
    count(m, points, ring, n, d)
    if D.games[m.board] == m then send(m) end
    return { ok = true }
end

function D.tick(m)
    for _, s in ipairs(m.sides) do
        local far = D.distance(s.src, m.board)
        if not far or far > Config.PlayRange or core:IsDead(s.src) ~= false then return D.quit(m, s.src, 'far') end
    end
    if m.pause or GetGameTimer() < m.deadline then return end
    m.late[m.turn] = m.late[m.turn] + 1
    if m.late[m.turn] >= Config.MaxTimeouts then return D.quit(m, m.sides[m.turn].src, 'late') end
    D.notify(m.sides[m.turn].src, 'too_late', 'warn')
    count(m, 0, 'miss', 0, 9.0)
    if D.games[m.board] == m then send(m) end
end
