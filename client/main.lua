local ESX = exports['es_extended']:getSharedObject()
local KVP = 'esx_hud:settings'

local PlayerData = {}
local status = { hunger = 100, thirst = 100 }
local minimapMode = Config.Defaults.minimap
local editing = false

local belt, cruise, cruiseSpeed = false, false, 0.0

local function nui(m) SendNUIMessage(m) end
local function toast(t) nui({ action = 'toast', text = t }) end

-- ───────────── Frakció számla (csak leadernek) ─────────────
local faction = nil
local function requestFaction() TriggerServerEvent('esx_hud:requestFaction') end
RegisterNetEvent('esx_hud:faction', function(f) faction = f end)
RegisterNetEvent('esx_hud:refreshFaction', requestFaction)
CreateThread(function()
    while not ESX.IsPlayerLoaded() do Wait(1000) end
    while true do
        requestFaction()
        Wait(Config.FactionRefresh)
    end
end)

-- ───────────── PP ─────────────
local pp = nil
RegisterNetEvent('esx_hud:pp', function(value) pp = value end)
RegisterNetEvent('esx:playerLoaded', function() pp = nil end)
CreateThread(function()
    while true do
        if ESX.IsPlayerLoaded() then
            TriggerServerEvent('esx_hud:requestPP')
            Wait(Config.PPRefresh)
        else
            Wait(1000)
        end
    end
end)

-- ───────────── ESX adatok ─────────────
CreateThread(function()
    while not ESX.IsPlayerLoaded() do Wait(500) end
    PlayerData = ESX.GetPlayerData()
end)
RegisterNetEvent('esx:playerLoaded', function(xPlayer) PlayerData = xPlayer end)
RegisterNetEvent('esx:setJob', function(job) PlayerData.job = job faction = nil requestFaction() end)
RegisterNetEvent('esx:setAccountMoney', function(acc)
    for i, a in ipairs(PlayerData.accounts or {}) do
        if a.name == acc.name then PlayerData.accounts[i] = acc end
    end
end)

AddEventHandler('esx_status:onTick', function(data)
    for _, s in ipairs(data) do
        if s.name == 'hunger' then status.hunger = s.percent
        elseif s.name == 'thirst' then status.thirst = s.percent end
    end
end)

local function account(name)
    for _, a in ipairs(PlayerData.accounts or {}) do
        if a.name == name then return a.money end
    end
    return 0
end

-- ───────────── Stressz ─────────────
local stress = 0.0
local stressKey = nil -- karakterenként mentve

local function setStress(v)
    stress = math.max(0.0, math.min(100.0, v + 0.0))
end
local function addStress(v) setStress(stress + (tonumber(v) or 0)) end
local function removeStress(v) setStress(stress - (tonumber(v) or 0)) end

RegisterNetEvent('esx_hud:resetStress', function()
    setStress(0)
    if stressKey then SetResourceKvp(stressKey, '0.0') end
end)

exports('addStress', addStress)
exports('removeStress', removeStress)
exports('getStress', function() return stress end)

local function loadStress(identifier)
    stressKey = 'esx_hud:stress:' .. (identifier or 'default')
    setStress(tonumber(GetResourceKvpString(stressKey)) or 0)
end

CreateThread(function() -- betöltés és mentés
    while not ESX.IsPlayerLoaded() do Wait(500) end
    loadStress(ESX.GetPlayerData().identifier)
    while true do
        Wait(5000)
        SetResourceKvp(stressKey, tostring(stress))
    end
end)
RegisterNetEvent('esx:playerLoaded', function(xPlayer) loadStress(xPlayer.identifier) end)
AddEventHandler('esx:onPlayerDeath', function() setStress(0) end)

CreateThread(function() -- képernyőrázkódás magas stressznél
    local cfg = Config.Stress.shake
    if not cfg.enabled then return end
    local shaking = false
    while true do
        Wait(500)
        if stress > cfg.threshold and not IsEntityDead(PlayerPedId()) then
            local ratio = math.min(1.0, (stress - cfg.threshold) / math.max(1, 100 - cfg.threshold))
            local power = cfg.minPower + (cfg.maxPower - cfg.minPower) * ratio
            -- ha más (pl. robbanás) leállította, újraindítjuk
            if not shaking or not IsGameplayCamShaking() then
                ShakeGameplayCam(cfg.type, power + 0.0)
                shaking = true
            end
            SetGameplayCamShakeAmplitude(power + 0.0)
        elseif shaking then
            StopGameplayCamShaking(true)
            shaking = false
        end
    end
end)

CreateThread(function() -- lövés
    local ignore = {}
    for _, name in ipairs(Config.Stress.ignoreWeapons) do ignore[GetHashKey(name)] = true end
    local last = 0
    while true do
        local ped = PlayerPedId()
        if IsPedArmed(ped, 6) then -- lőfegyver vagy robbanószer
            Wait(0)
            if IsPedShooting(ped) and not ignore[GetSelectedPedWeapon(ped)] then
                local now = GetGameTimer()
                if now - last >= Config.Stress.shootCooldown then
                    last = now
                    addStress(Config.Stress.shootGain)
                end
            end
        else
            Wait(250)
        end
    end
end)

CreateThread(function() -- gyors vezetés
    local S = Config.Stress
    while true do
        Wait(1000)
        local ped = PlayerPedId()
        local veh = GetVehiclePedIsIn(ped, false)
        local gain = 0.0
        if veh ~= 0 and GetPedInVehicleSeat(veh, -1) == ped and not S.ignoreClasses[GetVehicleClass(veh)] then
            local kmh = GetEntitySpeed(veh) * 3.6
            if kmh > S.fastSpeed then gain = S.fastGain
            elseif kmh > S.driveMinSpeed then gain = S.driveGain end
        end
        if gain > 0 then addStress(gain)
        elseif S.passiveDecay > 0 then removeStress(S.passiveDecay) end
    end
end)

-- ───────────── Segédek ─────────────
local function clamp(v, a, b) return math.max(a, math.min(b, v)) end
local DIRS = { 'É', 'ÉK', 'K', 'DK', 'D', 'DNy', 'Ny', 'ÉNy' }
local street, zone, lastStreet = '', '', 0
local UNARMED = GetHashKey('WEAPON_UNARMED')

local function getFuel(veh)
    local s = Entity(veh).state.fuel
    if s then return s end
    return GetVehicleFuelLevel(veh)
end

local function voice()
    local st = LocalPlayer.state.proximity
    local dist = (st and st.distance) or Config.Voice.defaultRange
    local lvl = dist <= Config.Voice.ranges[1] and 1 or (dist <= Config.Voice.ranges[2] and 2 or 3)
    return { lvl = lvl, talking = NetworkIsPlayerTalking(PlayerId()), radio = (LocalPlayer.state.radioChannel or 0) > 0 }
end

-- ───────────── Adatküldés a HUD-nak ─────────────
local lastJson = ''
local function tick()
    do
        local ped = PlayerPedId()
        local pid = PlayerId()
        local veh = GetVehiclePedIsIn(ped, false)
        local inVeh = veh ~= 0

        local maxhp = GetEntityMaxHealth(ped) - 100
        local health = IsEntityDead(ped) and 0 or (maxhp > 0 and clamp((GetEntityHealth(ped) - 100) / maxhp * 100, 0, 100) or 0)
        local oxygen = IsPedSwimmingUnderWater(ped) and clamp(GetPlayerUnderwaterTimeRemaining(pid) * 10, 0, 100) or 100

        local now = GetGameTimer()
        if now - lastStreet > 1000 then
            lastStreet = now
            local c = GetEntityCoords(ped)
            local h1 = GetStreetNameAtCoord(c.x, c.y, c.z)
            street = GetStreetNameFromHashKey(h1)
            zone = GetLabelText(GetNameOfZone(c.x, c.y, c.z))
        end
        local heading = (360.0 - GetGameplayCamRot(0).z) % 360.0

        local data = {
            hidden = IsPauseMenuActive(),
            health = math.floor(health), armor = GetPedArmour(ped),
            hunger = math.floor(status.hunger), thirst = math.floor(status.thirst),
            stress = math.floor(stress),
            stamina = math.floor(100 - GetPlayerSprintStaminaRemaining(pid)),
            oxygen = math.floor(oxygen),
            voice = voice(),
            money = account('money'), bank = account('bank'),
            job = PlayerData.job and (PlayerData.job.label .. (PlayerData.job.grade_label and PlayerData.job.grade_label ~= '' and (' · ' .. PlayerData.job.grade_label) or '')) or '',
            id = GetPlayerServerId(pid),
            faction = faction,
            pp = pp,
            street = street, zone = zone,
            deg = math.floor(heading), dir = DIRS[math.floor((heading + 22.5) / 45.0) % 8 + 1],
            time = ('%02d:%02d'):format(GetClockHours(), GetClockMinutes()),
            inVeh = inVeh, armed = false,
        }

        local _, w = GetCurrentPedWeapon(ped, true)
        if w ~= UNARMED and IsPedArmed(ped, 4) then
            local _, clip = GetAmmoInClip(ped, w)
            data.armed = true
            data.ammo = { clip = clip, total = math.max(0, GetAmmoInPedWeapon(ped, w) - clip) }
        end

        if inVeh then
            local class = GetVehicleClass(veh)
            local spd = GetEntitySpeed(veh)
            local vel = GetEntitySpeedVector(veh, true)
            local gear = GetVehicleCurrentGear(veh)
            local g = gear
            if vel.y < -0.5 then g = 'R' elseif gear == 0 then g = 'N' end
            local _, lOn, hOn = GetVehicleLightsState(veh)
            data.veh = {
                speed = math.floor(spd * 3.6), rpm = GetVehicleCurrentRpm(veh), gear = g,
                fuel = math.floor(getFuel(veh)),
                engineOn = GetIsVehicleEngineRunning(veh),
                engineHp = math.floor(clamp(GetVehicleEngineHealth(veh) / 10, 0, 100)),
                lights = hOn == 1 and 2 or (lOn == 1 and 1 or 0),
                locked = GetVehicleDoorLockStatus(veh) >= 2,
                beltable = not Config.NoSeatbeltClasses[class], belt = belt,
                cruise = cruise, cruiseSpeed = math.floor(cruiseSpeed * 3.6 + 0.5),
                cruisable = not Config.NoCruiseClasses[class],
            }
        end

        local j = json.encode(data)
        if j ~= lastJson then lastJson = j nui({ action = 'update', data = data }) end
        return inVeh and 60 or 250
    end
end

CreateThread(function()
    local lastErr
    while true do
        local ok, w = pcall(tick)
        if not ok then
            if w ~= lastErr then lastErr = w print('^1[esx_hud] hiba:^7 ' .. tostring(w)) end
            w = 1000
        end
        Wait(w or 250)
    end
end)

-- Minimap láthatóság
CreateThread(function()
    if not Config.ManageMinimap then return end
    local last
    local lastSet = 0
    while true do
        local want = minimapMode == 'always' or (minimapMode == 'vehicle' and IsPedInAnyVehicle(PlayerPedId(), false))
        local now = GetGameTimer()
        if want ~= last or now - lastSet > 500 then
            DisplayRadar(want)
            last, lastSet = want, now
        end
        Wait(100)
    end
end)

-- ───────────── Alap HUD elemek elrejtése ─────────────
CreateThread(function()
    while true do
        HideHudComponentThisFrame(3) HideHudComponentThisFrame(4) HideHudComponentThisFrame(6)
        HideHudComponentThisFrame(7) HideHudComponentThisFrame(8) HideHudComponentThisFrame(9)
        HideHudComponentThisFrame(13)
        Wait(0)
    end
end)

local function reinitMinimap()
    SetRadarBigmapEnabled(true, false)
    Wait(0)
    SetRadarBigmapEnabled(false, false)
end

CreateThread(function() -- minimap alatti élet/páncél csík elrejtése
    if not Config.HideDefaultBars then return end
    local mm = RequestScaleformMovie('minimap')
    reinitMinimap() -- enélkül a minimap eltűnhet / üres maradhat
    while true do
        Wait(0)
        BeginScaleformMovieMethod(mm, 'SETUP_HEALTH_ARMOUR')
        ScaleformMovieMethodAddParamInt(3)
        EndScaleformMovieMethod()
    end
end)

RegisterCommand('minimapfix', function() CreateThread(reinitMinimap) end, false)

-- ───────────── Öv + tempomat ─────────────
local function stopCruise(veh)
    if not cruise then return end
    cruise = false
    if veh and veh ~= 0 and DoesEntityExist(veh) then SetVehicleMaxSpeed(veh, 0.0) end
    toast('Tempomat kikapcsolva')
end

CreateThread(function()
    local prevSpeed, prevVel, lastCheck, lastBeep, airSince = 0.0, vector3(0, 0, 0), 0, 0, 0
    while true do
        local ped = PlayerPedId()
        local veh = GetVehiclePedIsIn(ped, false)
        if veh ~= 0 then
            Wait(0)
            local class = GetVehicleClass(veh)
            local speed = GetEntitySpeed(veh)
            local now = GetGameTimer()
            local beltable = not Config.NoSeatbeltClasses[class]

            if beltable then
                SetPedConfigFlag(ped, 32, false) -- natív kirepülés tiltva, saját logika kezeli
                if belt and not IsEntityOnFire(veh) then DisableControlAction(0, 75, true) end
                if not belt and Config.Seatbelt.reminder and speed * 3.6 > Config.Seatbelt.reminderSpeed and now - lastBeep > 4000 then
                    lastBeep = now
                    PlaySoundFrontend(-1, 'Beep_Red', 'DLC_HEIST_HACKING_SNAKE_SOUNDS', true)
                end
            else
                belt = false
            end

            if now - lastCheck >= 100 then
                local drop = prevSpeed - speed
                if drop > Config.Seatbelt.crashDrop and HasEntityCollidedWithAnything(veh)
                    and not Config.Stress.ignoreClasses[class] then
                    addStress(Config.Stress.crashGain)
                end
                if beltable and not belt and prevSpeed > Config.Seatbelt.minSpeed / 3.6
                    and drop > Config.Seatbelt.crashDrop and HasEntityCollidedWithAnything(veh) then
                    local c, f = GetEntityCoords(ped), GetEntityForwardVector(veh)
                    SetEntityCoords(ped, c.x + f.x, c.y + f.y, c.z - 0.47, true, true, true)
                    SetEntityVelocity(ped, prevVel.x, prevVel.y, prevVel.z)
                    Wait(1)
                    SetPedToRagdoll(ped, 5500, 5500, 0, false, false, false)
                elseif cruise and drop > 4.0 then
                    stopCruise(veh)
                end
                prevSpeed, prevVel, lastCheck = speed, GetEntityVelocity(veh), now
            end

            if cruise then
                if IsEntityInAir(veh) then
                    if airSince == 0 then airSince = now end
                else airSince = 0 end
                local fwd = GetEntitySpeedVector(veh, true).y
                if GetPedInVehicleSeat(veh, -1) ~= ped or not GetIsVehicleEngineRunning(veh)
                    or IsControlPressed(0, 72) or IsControlPressed(0, 76) or fwd < 1.0
                    or (airSince ~= 0 and now - airSince > 500) then
                    stopCruise(veh)
                else
                    SetVehicleMaxSpeed(veh, cruiseSpeed)
                    if speed < cruiseSpeed - 0.3 and not IsControlPressed(0, 71) then
                        SetVehicleForwardSpeed(veh, math.min(speed + 0.08, cruiseSpeed))
                    end
                end
            end
        else
            if belt then belt = false end
            if cruise then stopCruise(0) end
            Wait(300)
        end
    end
end)

RegisterCommand('hud_belt', function()
    local veh = GetVehiclePedIsIn(PlayerPedId(), false)
    if veh == 0 or Config.NoSeatbeltClasses[GetVehicleClass(veh)] then return end
    belt = not belt
    PlaySoundFrontend(-1, 'NAV_UP_DOWN', 'HUD_FRONTEND_DEFAULT_SOUNDSET', true)
    toast(belt and 'Biztonsági öv bekötve' or 'Biztonsági öv kioldva')
end, false)
RegisterKeyMapping('hud_belt', 'HUD: biztonsági öv', 'keyboard', Config.Keys.belt)

RegisterCommand('hud_cruise', function()
    local ped = PlayerPedId()
    local veh = GetVehiclePedIsIn(ped, false)
    if veh == 0 or GetPedInVehicleSeat(veh, -1) ~= ped or Config.NoCruiseClasses[GetVehicleClass(veh)] then return end
    if cruise then stopCruise(veh) return end
    local sp = GetEntitySpeed(veh)
    if sp * 3.6 < Config.Cruise.minSpeed then toast(('Tempomat: min. %d km/h kell'):format(Config.Cruise.minSpeed)) return end
    cruiseSpeed, cruise = sp, true
    toast('Tempomat bekapcsolva')
end, false)
RegisterKeyMapping('hud_cruise', 'HUD: tempomat', 'keyboard', Config.Keys.cruise)

local function adjustCruise(dir)
    if not cruise then return end
    local v = clamp(cruiseSpeed * 3.6 + dir * Config.Cruise.step, Config.Cruise.minSpeed, Config.Cruise.maxSpeed)
    cruiseSpeed = v / 3.6
end
RegisterCommand('hud_cruise_up', function() adjustCruise(1) end, false)
RegisterCommand('hud_cruise_down', function() adjustCruise(-1) end, false)
RegisterKeyMapping('hud_cruise_up', 'HUD: tempomat +', 'keyboard', Config.Keys.cruiseUp)
RegisterKeyMapping('hud_cruise_down', 'HUD: tempomat -', 'keyboard', Config.Keys.cruiseDown)

exports('isSeatbeltOn', function() return belt end)
exports('isCruiseOn', function() return cruise end)

-- ───────────── Testreszabás ─────────────
RegisterCommand(Config.EditCommand, function()
    editing = true
    SetNuiFocus(true, true)
    nui({ action = 'edit', show = true })
end, false)

RegisterNUICallback('ready', function(_, cb)
    local raw = GetResourceKvpString(KVP)
    local saved = raw and json.decode(raw) or nil
    if saved and saved.minimap then minimapMode = saved.minimap else minimapMode = Config.Defaults.minimap end
    cb({ defaults = Config.Defaults, settings = saved })
end)

RegisterNUICallback('save', function(d, cb)
    if d and d.settings then
        SetResourceKvp(KVP, json.encode(d.settings))
        minimapMode = d.settings.minimap or Config.Defaults.minimap
    end
    cb(1)
end)

RegisterNUICallback('close', function(_, cb)
    editing = false
    SetNuiFocus(false, false)
    cb(1)
end)

-- ───────────── Frakció admin panel (leader rangok) ─────────────
local fadminOpen = false

RegisterCommand(Config.FactionAdminCommand, function()
    TriggerServerEvent('esx_hud:admin:open')
end, false)

RegisterNetEvent('esx_hud:admin:data', function(payload)
    fadminOpen = true
    SetNuiFocus(true, true)
    SetNuiFocusKeepInput(false)
    nui({ action = 'fadmin', jobs = payload.jobs, leaders = payload.leaders })
end)

RegisterNetEvent('esx_hud:admin:saved', function() nui({ action = 'fadminSaved' }) end)

RegisterNUICallback('fadminSave', function(d, cb)
    TriggerServerEvent('esx_hud:admin:save', d)
    cb(1)
end)

RegisterNUICallback('fadminClose', function(_, cb)
    fadminOpen = false
    SetNuiFocus(false, false)
    cb(1)
end)
