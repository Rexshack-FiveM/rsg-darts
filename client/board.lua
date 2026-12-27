-- The boards and the darts in them. Everybody near a board sees the darts; nothing here is a networked object.
Board = {}
local BOARD, DARTS = `prop_dart_bd_cab_01`, { `prop_dart_1`, `prop_dart_2` }
local LINE = vector3(-0.0035, -2.3055, 0.099) -- where a dart leaves the hand, seen from the board (darts.c)
local DEPTH, HALF = -0.15, 0.08               -- how far the middle of a dart is in front of the board, and half its length
local SPEED = 8.5                             -- metres a second
local SOUNDS = { bull = 'DARTS_HIT_BULLSEYE_MASTER', triple = 'DARTS_SCORE_TRIPLE_MASTER', double = 'DARTS_SCORE_DOUBLE_MASTER' }
local found, hung, stuck = {}, {}, {} -- [board] = the game's own board; one we hung up; darts in it

-- Place and direction of a board: of the real one when it is there.
function Board.at(i)
    local ent = found[i] or hung[i]
    if ent and DoesEntityExist(ent) then return GetEntityCoords(ent), GetEntityHeading(ent) end
    return Config.Boards[i].coords, Config.Boards[i].heading
end
-- A point seen from the board: x to the right of the player who faces it, y away from the player, z up.
function Board.point(i, x, y, z)
    local at, heading = Board.at(i)
    local h = math.rad(heading)
    local c, s = math.cos(h), math.sin(h)
    return vector3(at.x + x * c - y * s, at.y + x * s + y * c, at.z + z)
end
function Board.aim(i, x, z) return Board.point(i, x, DEPTH, z) end
-- Where the two players stand: feet on the floor behind the line.
function Board.stand(i, side) return Board.point(i, side == 1 and -0.4 or 0.5, -2.337, -1.7272) end

function Board.load(model)
    if not IsModelInCdimage(model) then return false end
    RequestModel(model)
    local till = GetGameTimer() + 5000
    while not HasModelLoaded(model) do
        if GetGameTimer() > till then return false end
        Wait(20)
    end
    return true
end

function Board.sweep(i)
    for _, o in ipairs(stuck[i] or {}) do if DoesEntityExist(o) then DeleteEntity(o) end end
    stuck[i] = nil
end

local function throw(i, side, x, z, ring)
    local model = DARTS[side] or DARTS[1]
    if not Board.load(model) then return end
    RequestScriptAudioBank('SCRIPT\\DARTS', false, -1)
    local _, heading = Board.at(i)
    -- The dart points from the hand to where it lands.
    local slope = (x - LINE.x) / (DEPTH - LINE.y)
    local tx = x - slope * HALF
    local from, to = Board.point(i, LINE.x, LINE.y, LINE.z), Board.point(i, tx, DEPTH, z)
    local dart = CreateObjectNoOffset(model, from.x, from.y, from.z, false, false, false)
    SetModelAsNoLongerNeeded(model)
    if not dart or dart == 0 then return end
    stuck[i] = stuck[i] or {}
    stuck[i][#stuck[i] + 1] = dart
    SetEntityCollision(dart, false, false)
    FreezeEntityPosition(dart, true)
    local turn, spin = heading - math.deg(math.atan(slope)), math.random() * 90.0
    PlaySoundFromCoord(-1, 'DARTS_THROW_DART_MASTER', from.x, from.y, from.z, 0, false, 0, false)
    local start, long = GetGameTimer(), #(to - from) / SPEED * 1000.0
    while true do
        local f = math.min(1.0, (GetGameTimer() - start) / long)
        if not DoesEntityExist(dart) then return end
        local p = from + (to - from) * f
        SetEntityCoordsNoOffset(dart, p.x, p.y, p.z, false, false, false)
        SetEntityRotation(dart, 90.0, spin + f * 250.0, turn, 0, true)
        if f >= 1.0 then break end
        Wait(0)
    end
    PlaySoundFromCoord(-1, 'DARTS_HIT_DART_MASTER', to.x, to.y, to.z, 0, false, 0, false)
    PlaySoundFromCoord(-1, SOUNDS[ring] or (math.abs(x) > 0.3 or math.abs(z) > 0.3) and 'DARTS_HIT_WALL_MASTER' or 'DARTS_HIT_BOARD_MASTER', to.x, to.y, to.z, 0, false, 0, false)
end
RegisterNetEvent('rsg-darts:client:dart', function(i, side, x, z, ring)
    if Config.Boards[i] then CreateThread(function() throw(i, side, x, z, ring) end) end
end)
RegisterNetEvent('rsg-darts:client:sweep', function(i) Board.sweep(i) end)

-- Looks for the boards near the player, and hangs one up where the game has none.
CreateThread(function()
    local missing = {}
    while true do
        Wait(1500)
        local pos = GetEntityCoords(PlayerPedId())
        for i, b in ipairs(Config.Boards) do
            local far = #(pos - b.coords)
            if far > 60.0 then
                if hung[i] and DoesEntityExist(hung[i]) then DeleteEntity(hung[i]) end
                found[i], hung[i], missing[i] = nil, nil, 0
                if stuck[i] then Board.sweep(i) end
            elseif far < 15.0 and not hung[i] and not (found[i] and DoesEntityExist(found[i])) then
                local ent = GetClosestObjectOfType(b.coords.x, b.coords.y, b.coords.z, 3.0, BOARD, false, false, false)
                if ent ~= 0 then found[i], missing[i] = ent, 0
                else
                    found[i], missing[i] = nil, (missing[i] or 0) + 1
                    if missing[i] >= 4 and Board.load(BOARD) then -- the room had time to appear
                        local o = CreateObjectNoOffset(BOARD, b.coords.x, b.coords.y, b.coords.z, false, false, false)
                        SetEntityHeading(o, b.heading)
                        FreezeEntityPosition(o, true)
                        SetModelAsNoLongerNeeded(BOARD)
                        hung[i] = o
                    end
                end
            end
        end
    end
end)
AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    for i in ipairs(Config.Boards) do
        Board.sweep(i)
        if hung[i] and DoesEntityExist(hung[i]) then DeleteEntity(hung[i]) end
    end
end)
