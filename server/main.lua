local ESX = exports['es_extended']:getSharedObject()
local RES = GetCurrentResourceName()
local Leaders = {}   -- [jobName] = { grade = n, exact = bool, enabled = bool }

local function jobsTable()
    return (ESX.GetJobs and ESX.GetJobs()) or ESX.Jobs or {}
end

-- ───────────── Adatkezelés ─────────────
local function save()
    SaveResourceFile(RES, 'data/leaders.json', json.encode(Leaders, { indent = true }), -1)
end

local function load()
    local raw = LoadResourceFile(RES, 'data/leaders.json')
    local ok, d = pcall(json.decode, raw or '{}')
    Leaders = {}
    if ok and type(d) == 'table' then
        for name, c in pairs(d) do
            if type(name) == 'string' and type(c) == 'table' and tonumber(c.grade) then
                Leaders[name] = { grade = math.floor(tonumber(c.grade)), exact = c.exact == true, enabled = c.enabled ~= false }
            end
        end
    end
end
load()

-- a beérkező adatot a valódi ESX jobok és rangok alapján ellenőrizzük
local function sanitize(payload)
    local out, jobs = {}, jobsTable()
    for name, c in pairs(payload or {}) do
        local job = jobs[name]
        if type(name) == 'string' and job and type(c) == 'table' then
            local g = tonumber(c.grade)
            if g and job.grades and (job.grades[tostring(g)] or job.grades[g]) then
                out[name] = { grade = math.floor(g), exact = c.exact == true, enabled = c.enabled ~= false }
            end
        end
    end
    return out
end

-- ───────────── Leader ellenőrzés ─────────────
local function leaderJob(xPlayer)
    local job = xPlayer.getJob()
    local c = Leaders[job.name]
    if not c or c.enabled == false then return nil end
    local g = job.grade or 0
    if (c.exact and g == c.grade) or (not c.exact and g >= c.grade) then return job end
    return nil
end

exports('isFactionLeader', function(src)
    local x = ESX.GetPlayerFromId(src)
    return x ~= nil and leaderJob(x) ~= nil
end)
exports('getLeaderConfig', function(jobName) return Leaders[jobName] end)

-- ───────────── Társasági (society) számla ─────────────
local function getBalance(jobName, cb)
    local called = false
    local function once(v) if called then return end called = true cb(v) end
    TriggerEvent('esx_addonaccount:getSharedAccount', Config.SocietyPrefix .. jobName, function(acc)
        once(acc and acc.money or nil)
    end)
    SetTimeout(1500, function() once(nil) end)
end

RegisterNetEvent('esx_hud:requestFaction', function()
    local src = source
    local xPlayer = ESX.GetPlayerFromId(src)
    if not xPlayer then return end
    local job = leaderJob(xPlayer)
    if not job then
        TriggerClientEvent('esx_hud:faction', src, nil)
        return
    end
    getBalance(job.name, function(balance)
        TriggerClientEvent('esx_hud:faction', src, { label = job.label, balance = balance })
    end)
end)

-- ───────────── PP (users.pp) ─────────────
local ppAsked = {}

RegisterNetEvent('esx_hud:requestPP', function()
    local src = source
    local xPlayer = ESX.GetPlayerFromId(src)
    if not xPlayer then return end

    local now = GetGameTimer()
    if ppAsked[src] and now - ppAsked[src] < 3000 then return end
    ppAsked[src] = now

    local value = MySQL.scalar.await('SELECT pp FROM users WHERE identifier = ?', { xPlayer.identifier })
    TriggerClientEvent('esx_hud:pp', src, tonumber(value) or 0)
end)

AddEventHandler('playerDropped', function() ppAsked[source] = nil end)

-- ───────────── Admin panel ─────────────
local function isAdmin(src)
    local x = ESX.GetPlayerFromId(src)
    if x then
        local g = x.getGroup()
        for _, a in ipairs(Config.AdminGroups) do if a == g then return true end end
    end
    return IsPlayerAceAllowed(src, 'esx_hud.admin')
end

RegisterNetEvent('esx_hud:admin:open', function()
    local src = source
    if not isAdmin(src) then
        TriggerClientEvent('esx:showNotification', src, '~r~Nincs jogosultságod a frakció adminhoz!')
        return
    end
    local list = {}
    for name, j in pairs(jobsTable()) do
        if not Config.IgnoreJobs[name] then
            local grades = {}
            for k, g in pairs(j.grades or {}) do
                grades[#grades + 1] = { grade = tonumber(g.grade or k) or 0, label = g.label or g.name or tostring(k) }
            end
            table.sort(grades, function(a, b) return a.grade < b.grade end)
            list[#list + 1] = { name = name, label = j.label or name, grades = grades }
        end
    end
    table.sort(list, function(a, b) return a.label:lower() < b.label:lower() end)
    TriggerClientEvent('esx_hud:admin:data', src, { jobs = list, leaders = Leaders })
end)

RegisterNetEvent('esx_hud:admin:save', function(payload)
    local src = source
    if not isAdmin(src) or type(payload) ~= 'table' then return end
    Leaders = sanitize(payload.leaders)
    save()
    TriggerClientEvent('esx_hud:refreshFaction', -1)
    TriggerClientEvent('esx_hud:admin:saved', src)
    print(('[%s] Frakció leader beállítások mentve (%s)'):format(RES, GetPlayerName(src)))
end)

-- ───────────── Admin: stressz nullázása ─────────────
-- /stresszreset        -> saját magad
-- /stresszreset 12      -> a 12-es ID-jú játékos
-- /stresszreset all     -> mindenki
RegisterCommand(Config.Stress.resetCommand, function(src, args)
    -- a dohanyzas script notify-ja, ha nem fut, akkor az ESX alap
    local function notify(id, msg, tipus)
        if GetResourceState('dohanyzas') == 'started' then
            TriggerClientEvent('dohanyzas:notify', id, msg, tipus, 'Stressz')
        else
            TriggerClientEvent('esx:showNotification', id, msg)
        end
    end

    local function reply(msg, tipus)
        if src == 0 then print(('[%s] %s'):format(RES, msg))
        else notify(src, msg, tipus or 'siker') end
    end

    -- Discord napló a dohanyzas scripten keresztül
    local function log(cim, leiras, szin)
        TriggerEvent('dohanyzas:log', 'admin', cim, leiras, szin)
    end

    local function who(id)
        if id == 0 then return 'konzol' end
        local nev = (GetPlayerName(id) or 'ismeretlen'):gsub('[%*_`~|>@]', '')
        return ('**%s** (ID: %s)'):format(nev, id)
    end

    if src ~= 0 and not isAdmin(src) then
        log('Jogosulatlan próbálkozás', ('%s stresszt akart nullázni'):format(who(src)), 15680580)
        return reply('Nincs jogosultságod a stressz nullázásához!', 'hiba')
    end

    local admin = src == 0 and 'konzol' or GetPlayerName(src)

    if args[1] == 'all' then
        TriggerClientEvent('esx_hud:resetStress', -1)
        print(('[%s] %s mindenki stresszét nullázta'):format(RES, admin))
        log('Stressz nullázás', ('Admin: %s\nCél: mindenki'):format(who(src)), 15105570)
        return reply('Mindenki stressze nullázva.')
    end

    local target
    if args[1] then target = tonumber(args[1])
    elseif src ~= 0 then target = src end

    if not target or not ESX.GetPlayerFromId(target) then
        return reply(('Használat: /%s [id | all]'):format(Config.Stress.resetCommand), 'info')
    end

    TriggerClientEvent('esx_hud:resetStress', target)
    if target ~= src then
        notify(target, 'Egy admin nullázta a stresszedet.', 'info')
        reply(('%s stressze nullázva.'):format(GetPlayerName(target)))
    else
        reply('A stresszed nullázva.')
    end
    print(('[%s] %s nullázta %s stresszét'):format(RES, admin, GetPlayerName(target)))
    log('Stressz nullázás', ('Admin: %s\nCél: %s'):format(who(src), who(target)), 15105570)
end, false)
