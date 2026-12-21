Config = {}

Config.EditCommand = 'hud'          -- testreszabó panel megnyitása

-- ───────── Frakció számla / leader rendszer ─────────
Config.FactionAdminCommand = 'frakcioadmin'      -- admin panel (leader rangok beállítása)
Config.AdminGroups = { 'owner', 'coowner' }   -- ESX csoportok (ACE: add_ace group.admin esx_hud.admin allow)
Config.SocietyPrefix = 'society_'                -- esx_addonaccount számla neve: society_<job>
Config.FactionRefresh = 15000                    -- ms: a leader HUD-on a számlaegyenleg frissítése
Config.PPRefresh = 10000                          -- ms: a PP frissítése a HUD-on (users.pp)
Config.IgnoreJobs = { unemployed = true, butcher = true, fisherman = true ,fueler = true,lumberjack = true, miner = true ,reporter = true,slaughterer = true, tailor = true ,}        -- ezek nem jelennek meg az admin panelben

-- Minimap kezelés hibakereséshez:
Config.ManageMinimap  = true        -- false: a script egyáltalán nem nyúl a minimaphoz (GTA alap viselkedés)
Config.HideDefaultBars = true       -- false: a minimap alatti alap élet/páncél csík nem lesz elrejtve

Config.Keys = {
    belt       = 'B',               -- biztonsági öv
    cruise     = 'CAPITAL',         -- tempomat ki/be (CapsLock)
    cruiseUp   = 'PAGEUP',          -- tempomat sebesség +
    cruiseDown = 'PAGEDOWN',        -- tempomat sebesség -
}

-- Hangerő szintek (pma-voice proximity távolság alapján): <=1. suttog, <=2. normál, e fölött kiabál
Config.Voice = { ranges = { 3.0, 7.0 }, defaultRange = 7.0 }

-- Járműosztályok, ahol nincs öv (8 motor, 13 bicikli, 14 hajó, 15 helikopter, 16 repülő)
Config.NoSeatbeltClasses = { [8] = true, [13] = true, [14] = true, [15] = true, [16] = true }
-- Járműosztályok, ahol nincs tempomat
Config.NoCruiseClasses   = { [13] = true, [14] = true, [15] = true, [16] = true }

Config.Seatbelt = {
    minSpeed      = 50.0,   -- km/h: e fölött repülhet ki a játékos öv nélkül
    crashDrop     = 5.0,    -- m/s: ennyi hirtelen sebességesés (ütközés) kell a kirepüléshez
    reminder      = true,   -- sípolás, ha nincs bekötve
    reminderSpeed = 25.0    -- km/h
}

Config.Cruise = { minSpeed = 30.0, maxSpeed = 250.0, step = 5.0 } -- km/h

-- ───────── Stressz ─────────
Config.Stress = {
    shake = {
        enabled   = true,
        threshold = 80,               -- e fölött rázkódik a képernyő
        minPower  = 0.15,             -- erősség a küszöbnél
        maxPower  = 0.60,             -- erősség 100 stressznél
        type      = 'SKY_DIVING_SHAKE',
    },
    resetCommand   = 'heal2', -- admin parancs: /stresszreset [id | all]
    shootGain      = 0.2,    -- ennyi stressz / lövés
    shootCooldown  = 250,    -- ms: sorozatlövésnél ennyi időnként számít egyszer
    driveMinSpeed  = 150.0,  -- km/h: e fölött a sofőr stresszes lesz
    driveGain      = 0.5,    -- stressz / mp a fenti sebesség fölött
    fastSpeed      = 170.0,  -- km/h
    fastGain       = 1.0,    -- stressz / mp e fölött
    crashGain      = 8.0,    -- ütközés
    passiveDecay   = 0.0,    -- magától csökkenés / mp (0: csak a cigi viszi le)
    -- ezek a "fegyverek" nem növelik a stresszt
    ignoreWeapons  = { 'WEAPON_STUNGUN', 'WEAPON_FIREEXTINGUISHER', 'WEAPON_PETROLCAN', 'WEAPON_SNOWBALL' },
    -- járműosztályok, ahol a sebesség nem stresszel (13 bicikli, 14 hajó, 15 heli, 16 repülő)
    ignoreClasses  = { [13] = true, [14] = true, [15] = true, [16] = true },
}

-- Alapbeállítások (a játékos a /hud panelen felülírhatja, KVP-ben tárolódik nála)
Config.Defaults = {
    style = 'circle',       -- circle | bar
    unit = 'kmh',           -- kmh | mph
    font = 'sans',          -- sans | mono | condensed
    scale = 1.0,
    opacity = 1.0,
    showValues = false,
    glass = true,
    glassOpacity = 0.30,
    textColor = '#ffffff',
    currency = '$',
    minimap = 'vehicle',    -- always | vehicle | never
    items = {
        health  = { on = true, color = '#ff4d5e', auto = false },
        armor   = { on = true, color = '#4da6ff', auto = true },
        hunger  = { on = true, color = '#ffb23e', auto = false },
        thirst  = { on = true, color = '#3ec8ff', auto = false },
        stress  = { on = true, color = '#b57bff', auto = false },
        stamina = { on = true, color = '#9be15d', auto = true },
        oxygen  = { on = true, color = '#7fe3ff', auto = true },
        voice   = { on = true, color = '#ffffff' },
        money   = { on = true, color = '#7ee787' },
        bank    = { on = true, color = '#79c0ff' },
        faction = { on = true, color = '#ffd166' },
        pp      = { on = true, color = '#ff9df0' },
        job     = { on = true, color = '#ffffff' },
        id      = { on = true, color = '#9aa4b8' },
        street  = { on = true, color = '#ffffff' },
        compass = { on = true, color = '#ffffff' },
        time    = { on = true, color = '#9aa4b8' },
        speed   = { on = true, color = '#ffffff' },
        rpm     = { on = true, color = '#ffffff' },
        gear    = { on = true, color = '#ffffff' },
        fuel    = { on = true, color = '#ffb23e' },
        engine  = { on = true, color = '#ffffff' },
        lights  = { on = true, color = '#ffe08a' },
        lock    = { on = true, color = '#ffffff' },
        belt    = { on = true, color = '#7ee787' },
        cruise  = { on = true, color = '#7ee787' },
        weapon  = { on = true, color = '#ffffff' },
    },
    groups = {              -- x,y: a képernyő %-ában (bal felső sarok)
        status   = { on = true, x = 18.0, y = 93.0, scale = 1.0, dir = 'row' }, -- dir: row (vízszintes) | col (függőleges)
        info     = { on = true, x = 86.0, y = 2.0,  scale = 1.0 },
        location = { on = true, x = 40.0, y = 1.5,  scale = 1.0 },
        vehicle  = { on = true, x = 72.0, y = 76.0, scale = 1.0 },
        weapon   = { on = true, x = 90.0, y = 92.0, scale = 1.0 },
    }
}
