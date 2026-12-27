-- Throwing: walk to the line, look at the board, aim and throw. Only where the player aims goes to the server.
local ANIM = 'mini@darts'
local FREE = { 199, 200, 245, 249 } -- pause menu, chat and push to talk
local cam, running = nil, false

local function camera(i)
    if cam then return end
    local _, heading = Board.at(i)
    local at = Board.point(i, -0.1928, -1.7329, 0.0263) -- the view of the game's own darts
    cam = CreateCamWithParams('DEFAULT_SCRIPTED_CAMERA', at.x, at.y, at.z, -1.3346, 0.0, heading - 1.7939, 30.0, true, 2)
    RenderScriptCams(true, true, 500, true, false)
end
local function noCamera()
    if not cam then return end
    RenderScriptCams(false, true, 500, true, false)
    DestroyCam(cam, false)
    cam = nil
end
function Darts.stopAim()
    noCamera()
    SetStreamedTextureDictAsNoLongerNeeded('Darts')
    local ped = PlayerPedId()
    for _, name in ipairs({ 'throw_idle_a', 'throw_overlay' }) do
        if IsEntityPlayingAnim(ped, ANIM, name, 3) then StopAnimTask(ped, ANIM, name, 2.0) end
    end
end

local function myTurn(seq)
    local s = Darts.state
    return s and not s.waiting and s.turn == s.side and (not seq or s.seq == seq) and s or nil
end
local function busy() return IsPauseMenuActive() or IsNuiFocused() end

-- To the line, on foot; after a moment the last bit is skipped.
local function walk(s)
    local ped = PlayerPedId()
    local to = Board.stand(s.board, s.side)
    local _, heading = Board.at(s.board)
    SetCurrentPedWeapon(ped, `WEAPON_UNARMED`, true)
    local function far() return #(vector2(to.x, to.y) - vector2(GetEntityCoords(ped).x, GetEntityCoords(ped).y)) end
    if far() > 0.25 then
        TaskGoStraightToCoord(ped, to.x, to.y, to.z + 1.0, 1.0, 3500, heading, 0.1)
        local till = GetGameTimer() + 3500
        while far() > 0.25 and GetGameTimer() < till and myTurn() do Wait(50) end
        if not myTurn() then return end
        ClearPedTasks(ped)
        if far() > 0.25 then SetEntityCoords(ped, to.x, to.y, to.z, false, false, false, false) end
    end
    SetEntityHeading(ped, heading)
end

local function dict()
    RequestAnimDict(ANIM)
    RequestStreamedTextureDict('Darts', false)
    local till = GetGameTimer() + 3000
    while not (HasAnimDictLoaded(ANIM) and HasStreamedTextureDictLoaded('Darts')) and GetGameTimer() < till do Wait(20) end
end

local function clamp(v, max) return math.max(-max, math.min(max, v)) end

-- Others who stand in front of the board are not shown to the player who throws.
local function clearView(i)
    local at = Board.point(i, 0.0, -1.2, 0.0)
    local me = PlayerId()
    for _, p in ipairs(GetActivePlayers()) do
        local ped = GetPlayerPed(p)
        if p ~= me and #(GetEntityCoords(ped) - at) < 2.5 then SetEntityLocallyInvisible(ped) end
    end
end

-- One dart. Returns when it is thrown, or when it is no longer this player's turn.
local function aimOne(seq)
    local A = Config.Aim
    local x, z = (math.random() - 0.5) * 0.2, (math.random() - 0.5) * 0.2
    local p1, p2, p3, p4 = math.random() * 6.3, math.random() * 6.3, math.random() * 6.3, math.random() * 6.3
    local start, sway, steadyTill, leaveAt, wasBusy = GetGameTimer(), 1.0, nil, nil, true
    local ped = PlayerPedId()
    if HasAnimDictLoaded(ANIM) then TaskPlayAnim(ped, ANIM, 'throw_idle_a', 4.0, -4.0, -1, 1, 0.0, false, false, false) end
    while true do
        Wait(0)
        local s = myTurn(seq)
        if not s or s.pause then return end
        local now, dt = GetGameTimer(), GetFrameTime()
        DisableAllControlActions(0)
        for _, c in ipairs(FREE) do EnableControlAction(0, c, true) end
        HideHudAndRadarThisFrame()
        clearView(s.board)
        local away = busy()
        if not away then
            if IsUsingKeyboard(2) then -- the mouse; with a controller these two are the right stick
                x = x + GetDisabledControlUnboundNormal(0, 1) * A.speed
                z = z - GetDisabledControlUnboundNormal(0, 2) * A.speed
            end
            local px, pz = GetDisabledControlNormal(0, 30), GetDisabledControlNormal(0, 31) -- W A S D or the left stick
            if math.abs(px) > 0.15 then x = x + px * A.pad * dt end
            if math.abs(pz) > 0.15 then z = z - pz * A.pad * dt end
            x, z = clamp(x, 0.33), clamp(z, 0.29)
        end
        if not steadyTill and not away and IsDisabledControlJustPressed(0, 25) then steadyTill = now + A.steadyMs end
        local steady = steadyTill ~= nil and now < steadyTill
        sway = sway + ((steady and A.steady or 1.0) - sway) * math.min(1.0, dt * 8.0)
        local t = (now - start) / 1000.0
        local ax = x + A.sway * sway * (0.6 * math.sin(t * 1.3 + p1) + 0.4 * math.sin(t * 2.9 + p2))
        local az = z + A.sway * sway * (0.6 * math.sin(t * 1.1 + p3) + 0.4 * math.sin(t * 2.6 + p4))
        local w = Board.aim(s.board, ax, az)
        SetDrawOrigin(w.x, w.y, w.z, 0)
        local size = 0.061 * (0.7 + 0.3 * sway)
        if HasStreamedTextureDictLoaded('Darts') then DrawSprite('Darts', 'Dart_Reticules', 0.0, 0.0, size, size * GetAspectRatio(false), 0.0, 200, 45, 40, 255)
        else DrawRect(0.0, 0.0, 0.004, 0.004 * GetAspectRatio(false), 255, 255, 255, 255) end
        ClearDrawOrigin()

        -- Not with the click that closed the chat or a menu.
        if not away and not wasBusy and IsDisabledControlJustPressed(0, 24) then
            if HasAnimDictLoaded(ANIM) then TaskPlayAnim(ped, ANIM, 'throw_overlay', 8.0, -4.0, -1, 48, 0.0, false, false, false) end
            local res = Callback.await('throw', seq, ax, az)
            if res and res.ok then return end
            if myTurn(seq) then Darts.notify(res and res.err or 'err_generic', 'error') end
        end
        wasBusy = away
        if not away and IsDisabledControlPressed(0, 194) then
            leaveAt = leaveAt or now + 1500
            if now >= leaveAt then
                Callback.await('leave')
                return
            end
        else leaveAt = nil end
    end
end

-- Runs for as long as it is this player's turn.
function Darts.aim()
    if running or not myTurn() then return end
    running = true
    CreateThread(function()
        local ok, err = pcall(function()
            local s = myTurn()
            dict()
            if s then walk(s) end
            local done
            while true do
                s = myTurn()
                if not s then break end
                camera(s.board)
                if s.pause or s.seq == done then Wait(50) -- looking at the darts
                else
                    if done then Wait(500) end
                    done = s.seq
                    aimOne(s.seq)
                end
            end
        end)
        Darts.stopAim()
        if not ok then
            print(('[rsg-darts] %s'):format(tostring(err)))
            Wait(1000)
        end
        running = false
        Darts.aim() -- the turn may have come back meanwhile
    end)
end
