-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_casino/cabinets/sh_config.lua
MutinyCabinets = MutinyCabinets or {}
local C = MutinyCabinets.Config or {}
MutinyCabinets.Config = C

function MutinyCabinets.CanOwn(ply)
    if not IsValid(ply) or not ply:IsPlayer() then return false end
    if TEAM_CASINO and ply:Team() == TEAM_CASINO then return true end
    local extras = JobCreator and JobCreator.JobCache and JobCreator.JobCache[ply:Team()]
    if not istable(extras) then return false end
    for _, id in ipairs(extras) do
        if id == "CasinoCabinet" then return true end
    end
    return false
end

C.Model = "models/mutiny/cabinet/cabinet_v3.mdl"
C.FallbackModel = "models/props_c17/consolebox01a.mdl"

C.Screen = { pos = Vector(8.22, -15.5, 62.2), w = 31, h = 17.4375, res = { 960, 540 } }
C.Screen.render = { 1920, 1080 }
C.Topper = { pos = Vector(8.26, -14.8, 72.8), w = 29.6, h = 5.6 }
C.Strips = { x = 8.24, y = 16.32, w = 0.16, top = 63, bottom = 43.8 }
C.Seat = { pos = Vector(35, 0, 14), yaw = 90 }
C.View = { pos = Vector(40, 0, 58), target = Vector(8.2, 0, 53.5), fov = 65 }

C.SpectateRange = 1400
C.DrawRange = 2200
C.PoolSize = 4
C.SpectateRender = { 1280, 720 }
C.ScreenBudget = {
    tiers = { { fps = 40, screens = 1 }, { fps = 55, screens = 2 }, { fps = 75, screens = 4 } },
    margin = 4, up = 8, upAfter = 8, downAfter = 6, settle = 5,
    cooldown = 30, maxCooldown = 300, release = 20, create = 3, grace = 6, block = 900, retry = 12, blame = 60,
}
C.UseRange = 110
C.Audio = { max = 0.8, near = 80, far = 640, occluded = 0.3, duck = 0.25, pan = 0.8, interval = 0.1, settle = 0.75 }

C.Games = {
    gatorhunters2 = { panel = "UnifiedGambling.Game.GatorHunters2" },
    legiftgrabber = { panel = "UnifiedGambling.Game.LeGiftGrabber" },
    planesxmas = { panel = "UnifiedGambling.Game.PlanesXmas" },
    lepharaoh = { panel = "UnifiedGambling.Game.LePharaoh" },
    bigbass = { panel = "UnifiedGambling.Game.BigBass" },
    ganjasnail = { panel = "UnifiedGambling.Game.GanjaSnail" },
    olympus = { panel = "UnifiedGambling.Game.Olympus" },
    leprechaun = { panel = "UnifiedGambling.Game.LePrechaun" },
    levampire = { panel = "UnifiedGambling.Game.LeVampire" },
    lefisherman = { panel = "UnifiedGambling.Game.LeFisherman" },
    duelatdawn = { panel = "UnifiedGambling.Game.DuelAtDawn" },
    sweetrush = { panel = "UnifiedGambling.Game.SweetRush" },
    miamimayhem = { panel = "UnifiedGambling.Game.MiamiMayhem" },
    dragonshoard = { panel = "UnifiedGambling.Game.DragonsHoard" },
    moremummy = { panel = "UnifiedGambling.Game.MoreMummy" },
    plinko_halloween = { panel = "UnifiedGambling.Game.PlinkoHalloween" },
    fishingtime = { panel = "UnifiedGambling.Game.FishingTime" },
    aviamasters = { panel = "UnifiedGambling.Game.Aviamasters" },
    lesahur = {
        panel = "UnifiedGambling.Game.LeSahur",
        spectate = "https://planes.mty.gg/lebandit/cabinet-slots-20261029/index.spectate-74b2860c8f63.html?spectate=1",
        feed = "SahurSpectate",
        js = {
            resume = "window.SahurResumeRendering&&window.SahurResumeRendering();",
            pause = "window.SahurPauseRendering&&window.SahurPauseRendering();",
            fps = "window.SahurSetMaxRenderFps&&window.SahurSetMaxRenderFps(%d);",
            audio = "window.CabinetAudio&&window.CabinetAudio(%.4f,%.2f);"
        }
    }
}

C.ReplayPages = {
    lepharaoh = "https://planes.mty.gg/lepharaoh/cabinet-slots-20261029/cabinet20261029-index-ca03db3c64ce.html?spectate=1",
    leprechaun = "https://planes.mty.gg/leprechaun/cabinet-slots-20261029/cabinet20261029-index-469902ce490b.html",
    levampire = "https://planes.mty.gg/levampire/cabinet-slots-20261029/cabinet20261029-index-7fce4a86f145.html",
    lefisherman = "https://planes.mty.gg/lefisherman/cabinet-slots-20261029/cabinet20261029-index-7f4418c5780d.html",
    bigbass = "https://planes.mty.gg/bigbass/cabinet-slots-20261029/cabinet20261029-index-4226ee530bb7.html",
    ganjasnail = "https://planes.mty.gg/ganjasnail/cabinet-slots-20261029/cabinet20261029-index-0d6c3d8d8bdb.html?sessionID=cabinet&rgs_url=mty.rgs&lang=en&currency=USD&device=desktop",
    miamimayhem = "https://planes.mty.gg/miamimayhem/cabinet-slots-20261029/cabinet20261029-index-29bfa8777054.html",
    olympus = "https://planes.mty.gg/olympus/cabinet-slots-20261029/cabinet20261029-index-aef13f974bc8.html",
    sweetrush = "https://planes.mty.gg/sweetrush/cabinet-slots-20261029/cabinet20261029-index-1ac687c0f92d.html",
    duelatdawn = "https://planes.mty.gg/duelatdawn/cabinet-slots-20261029/cabinet20261029-index-db454f0d69fe.html?test=1",
    dragonshoard = "https://planes.mty.gg/dragon59-perf-20261005-r1/cabinet-slots-20261029/cabinet20261029-index-53fa86ee451d.html",
    moremummy = "https://planes.mty.gg/pharaoh-loadfix-20261010-r1/cabinet-slots-20261029/cabinet20261029-index-7e1b9a7fc3f7.html",
    fishingtime = "https://planes.mty.gg/fishingtime/releases/20261003-notify-r1/cabinet20261029-index-28a8c005247b.html?gmod=1",
    plinko_halloween = "https://planes.mty.gg/plinko-halloween/releases/20261005-perf-dev-r3/cabinet20261029-index-14e4cdb86eb4.html",
    aviamasters = "https://planes.mty.gg/aviamasters/releases/20261018-p2h-35c15571/cabinet20261029-index-9083585e3c3d.html",
}

for id, url in pairs(C.ReplayPages) do
    local game = C.Games[id]
    game.spectate, game.feed = url, "CabinetReplay"
    game.continuous = id == "fishingtime"
    game.js = {
        resume = "window.CabinetResume&&window.CabinetResume();",
        pause = "window.CabinetPause&&window.CabinetPause();",
        fps = "window.CabinetSetMaxRenderFps&&window.CabinetSetMaxRenderFps(%d);",
        audio = "window.CabinetAudio&&window.CabinetAudio(%.4f,%.2f);"
    }
end

C.Order = { "gatorhunters2", "legiftgrabber", "planesxmas", "lepharaoh", "lesahur", "bigbass", "ganjasnail", "olympus", "leprechaun", "levampire", "lefisherman", "duelatdawn", "sweetrush", "miamimayhem", "dragonshoard", "moremummy", "plinko_halloween", "fishingtime", "aviamasters" }

