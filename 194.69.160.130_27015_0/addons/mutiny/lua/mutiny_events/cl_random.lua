-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/cl_random.lua
local PlyMeta = FindMetaTable("Player")
local PlySteamID = PlyMeta.SteamID
local IsValid = IsValid
local LocalPlayer = LocalPlayer
local CurTime = CurTime
local ipairs = ipairs
local pairs = pairs
local math_max = math.max

local ffActiveZone = nil
local ffisActive = false
local FFleaderboardData = {}
local zoneRadius = 750
local waitStart = 0
local eventStart = 0

local ffZoneColor = Color(255, 0, 0, 100)
local ffZoneQuads = nil

local function BuildFFAZoneCache(zoneVec)
    local thickness = 300
    local radius = zoneRadius or 1000
    local steps = 50
    local center = zoneVec + Vector(0, 0, thickness / 2)
    local bottom = zoneVec - Vector(0, 0, thickness / 2)
    local te1, te2, be1, be2 = {}, {}, {}, {}
    for i = 0, steps - 1 do
        local angle1 = (i / steps) * math.pi * 2
        local angle2 = ((i + 1) / steps) * math.pi * 2
        local x1 = math.cos(angle1) * radius
        local y1 = math.sin(angle1) * radius
        local x2 = math.cos(angle2) * radius
        local y2 = math.sin(angle2) * radius
        te1[i] = center + Vector(x1, y1, 0)
        te2[i] = center + Vector(x2, y2, 0)
        be1[i] = bottom + Vector(x1, y1, 0)
        be2[i] = bottom + Vector(x2, y2, 0)
    end
    local quads = {}
    for i = 0, steps - 1 do quads[#quads + 1] = {center, te1[i], te2[i], center} end
    for i = 0, steps - 1 do quads[#quads + 1] = {bottom, be1[i], be2[i], bottom} end
    for i = 0, steps - 1 do quads[#quads + 1] = {te1[i], be1[i], be2[i], te2[i]} end
    for i = 0, steps - 1 do quads[#quads + 1] = {te1[i], center, center, te2[i]} end
    for i = 0, steps - 1 do quads[#quads + 1] = {be1[i], bottom, bottom, be2[i]} end
    for i = 0, steps - 1 do quads[#quads + 1] = {be1[i], te1[i], te2[i], be2[i]} end
    ffZoneQuads = quads
end

net.Receive("FFAEventZones", function()
    ffActiveZone = net.ReadVector()
    ffisActive = net.ReadBool()
    eventStart = CurTime()

    if not ffisActive then
        ffActiveZone = nil
        ffZoneQuads = nil
    else
        BuildFFAZoneCache(ffActiveZone)
    end
end)

hook.Add("PostDrawTranslucentRenderables", "FFAEvent_DrawZone", function(bDepth, bSkybox)
    if not ffZoneQuads then return end
    if bDepth or bSkybox then return end

    render.SetColorMaterial()

    for i = 1, #ffZoneQuads do
        local q = ffZoneQuads[i]
        render.DrawQuad(q[1], q[2], q[3], q[4], ffZoneColor)
    end
end)

local FFALeaderboardPanels = {}
local FFleaderboardData = {}

local rankColors = {
    Color(255, 215, 0),
    Color(192, 192, 192),
    Color(205, 127, 50)
}

local function CalculateRanks(leaderboard)
    local ranks = {}
    local currentRank = 1
    for i, data in ipairs(leaderboard) do
        if i > 1 and data.kills < leaderboard[i - 1].kills then
            currentRank = currentRank + 1
        end
        ranks[data.steamID] = currentRank
    end

    return ranks
end

local eventDuration = 300

local function CreatePlayerTile(parent, data, rank, xPos, yPos)
    local tile = vgui.Create("DPanel", parent)
    tile:SetSize(60, 80)
    tile:SetPos(xPos, yPos)
    tile:SetMouseInputEnabled(false)

    tile.Paint = function(self, w, h)
        local rankColor = rankColors[rank] or Color(50, 50, 50, 200)
        ehud:PaintBlur(self, 0, 0, w, h)

        surface.SetMaterial(ehud.Materials["gradient"])
        surface.SetDrawColor(rankColor)
        surface.DrawTexturedRectRotated(w * 0.5, h, h, w + 1, 90)

        draw.RoundedBox(4, 2, 2, w - 4, h - 4, Color(0, 0, 0, 200))

        local rankSuffix = (rank == 1 and "st" or rank == 2 and "nd" or rank == 3 and "rd" or "th")
        draw.SimpleText(rank .. rankSuffix, "JobCreator:10", w / 2, 5, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
    end

    local avatar = vgui.Create("bricks_server_rounded_avatar", tile)
    avatar:SetSize(40, 40)
    avatar:SetPos(10, 20)
    avatar:SetSteamID(util.SteamIDTo64(data.steamID), 64)

    local kills = vgui.Create("DLabel", tile)
    kills:SetFont("JobCreator:12")
    kills:SetPos(0, 65)
    kills:SetSize(60, 15)
    kills:SetText(data.kills .. " Kills")
    kills:SetContentAlignment(5)
    kills:SetTextColor(Color(255, 255, 255))

    return tile
end

local function CreateLeaderboard()
    local localPlayerSteamID = PlySteamID(LocalPlayer())

    if FFALeaderboardPanels then
        for _, panel in ipairs(FFALeaderboardPanels) do
            if IsValid(panel) then
                panel:Remove()
            end
        end
    end
    FFALeaderboardPanels = {}

    local ranks = CalculateRanks(FFleaderboardData)

    local margin = 10
    local screenWidth, screenHeight = ScrW(), ScrH()

    local header = vgui.Create("DPanel")
    header:SetSize(350, 80)
    header:SetPos(margin, screenHeight - 260)
    header:SetMouseInputEnabled(false)
    header.Paint = function(self, w, h)
        ehud:PaintBlur(self, 0, 0, w, h)

        surface.SetMaterial(ehud.Materials["gradient"])
        surface.SetDrawColor(Color(255,0,0))
        surface.DrawTexturedRectRotated(w * 0.5, h, h, w + 1, 90)
        draw.RoundedBox(8, 0, 0, w, h, Color(0, 0, 0, 200))
        draw.SimpleText("Free for All", "JobCreator:30", w / 2, 10, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)

        local timeLeft = math.max(0, eventStart + eventDuration - CurTime())
        draw.SimpleText("Time Left: " .. string.FormattedTime(timeLeft, "%02i:%02i"), "JobCreator:20", w / 2, 40, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
    end
    table.insert(FFALeaderboardPanels, header)

    local yOffset = screenHeight - 170
    local xOffset = margin

    local tileWidth = 100
    local tileHeight = 120
    local padding = 15

    local displayedPlayers = 0

    for _, data in ipairs(FFleaderboardData) do
        local rank = ranks[data.steamID]
        if rank <= 3 then
            local xPos = xOffset + displayedPlayers * (tileWidth + padding)
            local tile = CreatePlayerTile(nil, data, rank, xPos, yOffset)
            table.insert(FFALeaderboardPanels, tile)
            displayedPlayers = displayedPlayers + 1
        end
    end

    local localPlayerRank = ranks[localPlayerSteamID]

    if localPlayerRank and localPlayerRank > 3 then
        local localPlayerData = nil
        for _, data in ipairs(FFleaderboardData) do
            if data.steamID == localPlayerSteamID then
                localPlayerData = data
                break
            end
        end

        if localPlayerData then
            local yPos = yOffset + tileHeight + padding + 5
            local tile = CreatePlayerTile(nil, localPlayerData, localPlayerRank, xOffset, yPos)
            table.insert(FFALeaderboardPanels, tile)
        end
    end
end

net.Receive("FFAEventStart", function()
    waitStart = CurTime()
end)

net.Receive("FFAEventLeaderboard", function()
    FFleaderboardData = net.ReadTable()
    CreateLeaderboard()
end)

net.Receive("FFAEventEnd", function()
    for _, panel in ipairs(FFALeaderboardPanels) do
        if IsValid(panel) then
            panel:Remove()
        end
    end
    FFALeaderboardPanels = {}
end)

do
    local FrameTime = FrameTime
    local math_Rand = math.Rand
    local math_random = math.random
    local math_sin = math.sin
    local math_cos = math.cos
    local math_pi = math.pi
    local math_floor = math.floor
    local math_sqrt = math.sqrt
    local math_atan2 = math.atan2
    local math_deg = math.deg
    local math_Clamp = math.Clamp
    local math_min = math.min
    local table_insert = table.insert
    local table_remove = table.remove

    local function ss() return ScrH() / 1080 end

    local function HB_RegenFonts()
        local s = ss()
        surface.CreateFont("HB.Huge", {font = "Nunito Black", size = math_floor(150 * s), weight = 900, antialias = true})
        surface.CreateFont("HB.HugeGlow", {font = "Nunito Black", size = math_floor(150 * s), weight = 900, antialias = true, blursize = math_floor(14 * s)})
        surface.CreateFont("HB.Sub", {font = "Nunito Bold", size = math_floor(78 * s), weight = 800, antialias = true})
        surface.CreateFont("HB.SubGlow", {font = "Nunito Bold", size = math_floor(78 * s), weight = 800, antialias = true, blursize = math_floor(9 * s)})
        surface.CreateFont("HB.Sm", {font = "Nunito SemiBold", size = math_floor(30 * s), weight = 600, antialias = true})
        surface.CreateFont("HB.Tag", {font = "Nunito Bold", size = math_floor(22 * s), weight = 700, antialias = true})
        surface.CreateFont("HB.Tiny", {font = "Nunito Regular", size = math_floor(18 * s), weight = 500, antialias = true})
    end
    HB_RegenFonts()
    hook.Add("OnScreenSizeChanged", "HB.Fonts", HB_RegenFonts)

    local matGlow = Material("sprites/light_glow02_add")
    local matGrad = Material("gui/gradient")
    local matGradUp = Material("gui/gradient_up")
    local matGradDown = Material("gui/gradient_down")

    local PALETTES = {
        warm  = {Color(255,80,80), Color(255,150,60), Color(255,210,80), Color(255,255,200), Color(255,110,180)},
        cold  = {Color(80,200,255), Color(120,140,255), Color(180,90,255), Color(200,255,255), Color(60,255,200)},
        gold  = {Color(255,215,0), Color(255,180,40), Color(255,140,40), Color(255,240,180), Color(255,110,80)},
        purple= {Color(200,80,255), Color(160,50,255), Color(255,100,220), Color(120,50,255), Color(255,255,255)},
        green = {Color(50,220,100), Color(80,240,130), Color(120,240,80), Color(200,255,120), Color(255,255,255)},
        wild  = {Color(255,70,100), Color(255,140,60), Color(255,210,60), Color(120,240,110), Color(80,200,255), Color(170,110,255), Color(255,105,220), Color(255,255,255)},
    }

    local DURATION = 100
    local T_PROLOGUE = 0
    local T_BUILD = 4
    local T_HEAVY = 22
    local T_SILENCE = 28
    local T_FLASH = 30
    local T_TITLE_LUCK = 42
    local T_TITLE_PRINTER = 53
    local T_TITLE_CASES = 64
    local T_TITLE_SALE = 75
    local T_FINALE = 86
    local T_FADE = 96

    local HB_VOLUME_SCALE = 0.1

    local HB = {
        active = false,
        startTime = 0,
        duration = DURATION,
        rockets = {},
        sparks = {},
        embers = {},
        rings = {},
        flashes = {},
        streaks = {},
        pillars = {},
        soundsPlayed = {},
        nextRocket = 0,
        nextEmber = 0,
        nextPillar = 0,
        shake = 0,
        boomQueue = {},
    }

    local function easeOutCubic(t) return 1 - (1 - t) ^ 3 end
    local function easeOutQuint(t) return 1 - (1 - t) ^ 5 end
    local function easeOutBack(t) local c1=1.70158; local c3=c1+1; return 1 + c3*(t-1)^3 + c1*(t-1)^2 end
    local function easeInOutCubic(t) if t < 0.5 then return 4*t*t*t else return 1 - (-2*t+2)^3 / 2 end end

    local function pickFrom(pal) return pal[math_random(#pal)] end

    local function pushFlash(strength, life, c)
        table_insert(HB.flashes, {born = CurTime(), life = life, strength = strength, color = c or Color(255,240,220)})
    end

    local function pushStreak(life, c, ang, w)
        table_insert(HB.streaks, {born = CurTime(), life = life, color = c, ang = ang or math_Rand(-12, 12), w = w or 1})
    end

    local function pushPillar(x, c, life)
        table_insert(HB.pillars, {x = x, born = CurTime(), life = life or 0.55, color = c})
    end

    local function addShake(amt)
        HB.shake = math_min(28, HB.shake + amt)
    end

    local function emitSound(path, vol, pitch)
        if not path then return end
        local lp = LocalPlayer()
        if not IsValid(lp) then return end
        local v = math_Clamp(((vol or 100) / 100) * HB_VOLUME_SCALE, 0, 1)
        if v <= 0 then return end
        lp:EmitSound(path, 75, pitch or 100, v, CHAN_AUTO)
    end

    local function queueBoom(at, vol, pitch, alt)
        table_insert(HB.boomQueue, {at = at, vol = vol or 80, pitch = pitch or math_random(85, 105), alt = alt})
    end

    local function spawnSpark(x, y, vx, vy, color, life, opt)
        opt = opt or {}
        table_insert(HB.sparks, {
            x = x, y = y, vx = vx, vy = vy,
            gravity = opt.gravity or 360,
            drag = opt.drag or 0.55,
            born = CurTime(),
            life = life or math_Rand(0.9, 1.6),
            size = opt.size or math_Rand(2.4, 4.5) * ss(),
            color = color or pickFrom(PALETTES.wild),
            twinkle = opt.twinkle,
            trail = opt.trail ~= false,
            fadeColor = opt.fadeColor,
        })
    end

    local function burstRadial(x, y, count, color, opt)
        opt = opt or {}
        local power = opt.power or math_Rand(290, 430)
        for i = 1, count do
            local a = math_Rand(0, math_pi * 2)
            local sp = power * math_Rand(0.55, 1.05)
            local c = opt.varyColor and pickFrom(opt.palette or PALETTES.wild) or color
            spawnSpark(x, y, math_cos(a) * sp, math_sin(a) * sp, c, math_Rand(1.0, 1.8), {
                gravity = opt.gravity or 360,
                size = math_Rand(2.6, 4.8) * ss(),
                twinkle = math_random() < 0.3,
                trail = true,
                fadeColor = opt.fadeColor,
            })
        end
        table_insert(HB.rings, {x = x, y = y, born = CurTime(), life = 0.55, color = color, radiusMax = 200 * ss()})
    end

    local function burstRing(x, y, count, color)
        local r = math_Rand(280, 420)
        for i = 1, count do
            local a = (i / count) * math_pi * 2 + math_Rand(-0.04, 0.04)
            spawnSpark(x, y, math_cos(a) * r, math_sin(a) * r, color, math_Rand(1.2, 1.7), {
                gravity = 300,
                size = math_Rand(3, 4.6) * ss(),
                twinkle = true, trail = true,
            })
        end
        table_insert(HB.rings, {x = x, y = y, born = CurTime(), life = 0.6, color = color, radiusMax = 240 * ss()})
    end

    local function burstWillow(x, y, count, color)
        for i = 1, count do
            local a = math_Rand(0, math_pi * 2)
            local sp = math_Rand(170, 310)
            spawnSpark(x, y, math_cos(a) * sp, math_sin(a) * sp - 60, color, math_Rand(2.1, 3.1), {
                gravity = 110,
                drag = 0.42,
                size = math_Rand(2, 3.4) * ss(),
                twinkle = math_random() < 0.55,
                trail = true,
                fadeColor = Color(255, 120, 40),
            })
        end
    end

    local function burstHeart(x, y, count, color)
        for i = 1, count do
            local t = (i / count) * math_pi * 2
            local hx = 16 * math_sin(t)^3
            local hy = -(13 * math_cos(t) - 5 * math_cos(2*t) - 2 * math_cos(3*t) - math_cos(4*t))
            local sp = math_Rand(19, 25)
            spawnSpark(x, y, hx * sp, hy * sp, color, math_Rand(1.5, 2.1), {
                gravity = 260,
                size = math_Rand(3, 4.2) * ss(),
                twinkle = math_random() < 0.3,
                trail = true,
            })
        end
        table_insert(HB.rings, {x = x, y = y, born = CurTime(), life = 0.45, color = color, radiusMax = 140 * ss()})
    end

    local function burstDouble(x, y, _, color)
        burstRadial(x, y, 36, color, {power = math_Rand(220, 320)})
        timer.Simple(0.36, function()
            if not HB.active then return end
            for i = 0, 5 do
                local a = (i / 6) * math_pi * 2 + math_Rand(-0.2, 0.2)
                local dx = math_cos(a) * 70 * ss()
                local dy = math_sin(a) * 70 * ss()
                burstRadial(x + dx, y + dy, 16, pickFrom(PALETTES.wild), {power = math_Rand(140, 220)})
            end
            pushFlash(0.32, 0.22, color)
        end)
    end

    local BURSTS = {burstRadial, burstRing, burstWillow, burstDouble, burstHeart}

    local function launchRocket(opt)
        opt = opt or {}
        local sw, sh = ScrW(), ScrH()
        local burstY = opt.burstY or math_Rand(sh * 0.12, sh * 0.42)
        local startX = opt.startX or math_Rand(sw * 0.06, sw * 0.94)
        table_insert(HB.rockets, {
            x = startX,
            y = sh + 30,
            vx = opt.vx or math_Rand(-40, 40),
            vy = opt.vy or -math_Rand(740, 1120),
            gravity = opt.gravity or 320,
            burstY = burstY,
            color = opt.color or pickFrom(opt.palette or PALETTES.wild),
            palette = opt.palette,
            burstFn = opt.burstFn,
            bigBurst = opt.bigBurst,
            mega = opt.mega,
            born = CurTime(),
            trail = {},
        })
    end

    local function megaBurst(x, y, palette)
        palette = palette or PALETTES.wild
        addShake(14)
        pushFlash(1.0, 0.5, Color(255, 250, 235))
        pushStreak(0.8, Color(255, 240, 210), math_Rand(-8, 8), 1.4)
        pushStreak(0.6, Color(255, 200, 180), math_Rand(-30, -10), 0.7)
        pushStreak(0.6, Color(255, 220, 200), math_Rand(10, 30), 0.7)
        for i = 1, 7 do
            local dx = math_Rand(-260, 260) * ss()
            local dy = math_Rand(-180, 100) * ss()
            timer.Simple(i * 0.08, function()
                if not HB.active then return end
                burstRadial(x + dx, y + dy, 70, pickFrom(palette), {power = math_Rand(320, 460), varyColor = true, palette = palette})
                pushFlash(0.45, 0.22, pickFrom(palette))
                emitSound("ambient/explosions/explode_" .. math_random(1, 9) .. ".wav", 95, math_random(75, 95))
                addShake(3)
            end)
        end
        timer.Simple(0.9, function()
            if not HB.active then return end
            burstRing(x, y, 60, Color(255, 245, 220))
            burstWillow(x, y, 50, pickFrom(palette))
            emitSound("ambient/explosions/explode_9.wav", 100, 80)
        end)
    end

    local function explodeRocket(r)
        local x, y = r.x, r.y
        if r.mega then
            megaBurst(x, y, r.palette)
            return
        end
        if r.bigBurst then
            for i = 1, 4 do
                local dx = math_Rand(-110, 110) * ss()
                local dy = math_Rand(-70, 50) * ss()
                timer.Simple(i * 0.09, function()
                    if not HB.active then return end
                    burstRadial(x + dx, y + dy, 48, pickFrom(r.palette or PALETTES.wild), {power = math_Rand(280, 400), varyColor = true, palette = r.palette})
                    pushFlash(0.32, 0.18, Color(255, 240, 220))
                    emitSound("ambient/explosions/explode_" .. math_random(1, 6) .. ".wav", 78, math_random(85, 105))
                    addShake(2)
                end)
            end
            return
        end
        local fn = r.burstFn or BURSTS[math_random(#BURSTS)]
        fn(x, y, math_random(40, 70), r.color)
        pushFlash(0.22, 0.16, r.color)
        pushPillar(x, r.color, 0.45)
        emitSound("ambient/explosions/explode_" .. math_random(1, 9) .. ".wav", 70, math_random(85, 115))
        addShake(1.6)
    end

    local function HB_Clear()
        HB.active = false
        HB.rockets = {}
        HB.sparks = {}
        HB.embers = {}
        HB.rings = {}
        HB.flashes = {}
        HB.streaks = {}
        HB.pillars = {}
        HB.soundsPlayed = {}
        HB.boomQueue = {}
        HB.shake = 0
        HB.triggeredSilence = nil
        HB.triggeredFlash = nil
        HB.triggeredLuck = nil
        HB.triggeredPrinter = nil
        HB.triggeredCases = nil
        HB.triggeredSale = nil
        HB.triggeredFinale = nil
    end

    local SOUND_CUES

    local function HB_Start(duration, offset)
        HB_Clear()
        offset = offset or 0
        HB.active = true
        HB.duration = duration or DURATION
        HB.startTime = CurTime() - offset
        HB.nextRocket = CurTime() + 0.5
        HB.nextEmber = CurTime() + 1
        HB.nextPillar = CurTime()
        if offset >= T_SILENCE then HB.triggeredSilence = true end
        if offset >= T_FLASH then HB.triggeredFlash = true end
        if offset >= T_TITLE_LUCK then HB.triggeredLuck = true end
        if offset >= T_TITLE_PRINTER then HB.triggeredPrinter = true end
        if offset >= T_TITLE_CASES then HB.triggeredCases = true end
        if offset >= T_TITLE_SALE then HB.triggeredSale = true end
        if offset >= T_FINALE then HB.triggeredFinale = true end
        if SOUND_CUES then
            for i, cue in ipairs(SOUND_CUES) do
                if cue.at <= offset then HB.soundsPlayed[i] = true end
            end
        end
        if offset < 2 then
            emitSound("ambient/levels/canals/windchime2.wav", 35, 80)
        end
    end

    net.Receive("HarrysBirthday.Begin", function()
        local duration = net.ReadFloat()
        local offset = net.ReadFloat()
        HB_Start(duration, offset)
    end)

    net.Receive("HarrysBirthday.Stop", function()
        HB_Clear()
    end)

    local CARD_BIRTHDAY = {
        kicker = "MAY 20TH",
        line1 = "HARRY'S",
        line2 = "BIRTHDAY",
        sub = "the server is celebrating",
        palette = PALETTES.wild,
        glow = Color(255, 200, 80),
        line1Color = Color(255, 240, 230),
        line2Color = Color(255, 180, 60),
        kickerColor = Color(255, 220, 180),
    }
    local CARD_LUCK = {
        kicker = "GIFT 01",
        line1 = "4× CASE",
        line2 = "LUCK",
        sub = "rare drops hit four times harder",
        palette = PALETTES.purple,
        glow = Color(200, 100, 255),
        line1Color = Color(255, 230, 255),
        line2Color = Color(200, 120, 255),
        kickerColor = Color(220, 180, 255),
    }
    local CARD_PRINTER = {
        kicker = "GIFT 02",
        line1 = "PRINTER",
        line2 = "BOOST",
        sub = "every printer is running hot",
        palette = PALETTES.green,
        glow = Color(80, 230, 130),
        line1Color = Color(220, 255, 230),
        line2Color = Color(110, 240, 140),
        kickerColor = Color(180, 255, 200),
    }
    local CARD_CASES = {
        kicker = "GIFT 03",
        line1 = "SEVEN LIMITED",
        line2 = "CASES",
        sub = "delivered to your inventory",
        palette = PALETTES.gold,
        glow = Color(255, 200, 60),
        line1Color = Color(255, 245, 210),
        line2Color = Color(255, 200, 80),
        kickerColor = Color(255, 220, 160),
        cycle = {"2× Ethereal", "Anniversary", "Spooky", "Summer", "Easter", "Festive"},
    }
    local CARD_SALE = {
        kicker = "GIFT 04",
        line1 = "25% OFF",
        line2 = "STORE SALE",
        sub = "every package, every perk",
        palette = PALETTES.cold,
        glow = Color(80, 200, 255),
        line1Color = Color(220, 245, 255),
        line2Color = Color(120, 200, 255),
        kickerColor = Color(190, 230, 255),
    }

    local function getCard(elapsed)
        if elapsed >= T_TITLE_SALE and elapsed < T_FINALE then return CARD_SALE, elapsed - T_TITLE_SALE, T_FINALE - T_TITLE_SALE end
        if elapsed >= T_TITLE_CASES and elapsed < T_TITLE_SALE then return CARD_CASES, elapsed - T_TITLE_CASES, T_TITLE_SALE - T_TITLE_CASES end
        if elapsed >= T_TITLE_PRINTER and elapsed < T_TITLE_CASES then return CARD_PRINTER, elapsed - T_TITLE_PRINTER, T_TITLE_CASES - T_TITLE_PRINTER end
        if elapsed >= T_TITLE_LUCK and elapsed < T_TITLE_PRINTER then return CARD_LUCK, elapsed - T_TITLE_LUCK, T_TITLE_PRINTER - T_TITLE_LUCK end
        if elapsed >= T_FLASH and elapsed < T_TITLE_LUCK then return CARD_BIRTHDAY, elapsed - T_FLASH, T_TITLE_LUCK - T_FLASH end
        return nil
    end

    local function ambientSpawn(elapsed, dt)
        local ct = CurTime()
        if elapsed > T_FADE then return end

        local rate
        if elapsed < T_BUILD then
            rate = 0
            if elapsed > 1.5 and math_random() < dt * 1.2 then
                local sw = ScrW()
                table_insert(HB.embers, {
                    x = math_Rand(sw * 0.1, sw * 0.9),
                    y = math_Rand(ScrH() * 0.4, ScrH() * 0.75),
                    vx = math_Rand(-12, 12), vy = math_Rand(-25, -8),
                    born = ct, life = math_Rand(2.5, 4),
                    size = math_Rand(2, 4) * ss(),
                    color = pickFrom(PALETTES.warm),
                    alpha = 0, targetAlpha = math_Rand(120, 200),
                })
            end
        elseif elapsed < T_HEAVY then
            local progress = (elapsed - T_BUILD) / (T_HEAVY - T_BUILD)
            rate = 0.45 + progress * 1.3
        elseif elapsed < T_SILENCE then
            rate = 2.6
        elseif elapsed < T_FLASH then
            rate = 0
        elseif elapsed < T_TITLE_LUCK then
            rate = 1.7
        elseif elapsed < T_FINALE then
            rate = 1.3
        elseif elapsed < T_FADE then
            rate = 4.5
        else
            rate = 0
        end

        if rate > 0 and ct >= HB.nextRocket then
            local n = elapsed >= T_FINALE and math_random(2, 4) or 1
            for i = 1, n do
                local opt = {}
                if elapsed >= T_FINALE then
                    opt.bigBurst = math_random() < 0.35
                    opt.palette = PALETTES.wild
                elseif elapsed >= T_FLASH then
                    local card = getCard(elapsed)
                    if card then opt.palette = card.palette end
                    opt.bigBurst = math_random() < 0.22
                elseif elapsed >= T_HEAVY then
                    opt.bigBurst = math_random() < 0.3
                end
                launchRocket(opt)
            end
            HB.nextRocket = ct + (1 / rate) * math_Rand(0.7, 1.3)
        end

        if ct >= HB.nextEmber then
            HB.nextEmber = ct + math_Rand(0.5, 1.4)
            if elapsed > T_BUILD and elapsed < T_FADE then
                local sw, sh = ScrW(), ScrH()
                local card = getCard(elapsed)
                local pal = (card and card.palette) or PALETTES.warm
                for i = 1, math_random(2, 5) do
                    table_insert(HB.embers, {
                        x = math_Rand(0, sw),
                        y = math_Rand(sh * 0.45, sh * 0.95),
                        vx = math_Rand(-18, 18), vy = math_Rand(-40, -10),
                        born = ct, life = math_Rand(2.5, 5.5),
                        size = math_Rand(2.4, 5) * ss(),
                        color = pickFrom(pal),
                        alpha = 0, targetAlpha = math_Rand(120, 220),
                        drift = math_Rand(0, math_pi * 2),
                        driftSpeed = math_Rand(1.2, 2.6),
                        driftAmp = math_Rand(18, 50) * ss(),
                    })
                end
            end
        end
    end

    SOUND_CUES = {
        {at = T_BUILD + 0.1, sound = "ambient/levels/canals/windchime2.wav", vol = 45, pitch = 95},
        {at = T_HEAVY - 4, sound = "ambient/atmosphere/thunder1.wav", vol = 55, pitch = 90},
        {at = T_HEAVY + 1, sound = "ambient/atmosphere/thunder2.wav", vol = 70, pitch = 85},
        {at = T_SILENCE - 0.2, sound = "ambient/atmosphere/cave_hit1.wav", vol = 90, pitch = 70},
        {at = T_SILENCE + 0.3, sound = "ambient/atmosphere/thunder3.wav", vol = 95, pitch = 60},
        {at = T_FLASH - 0.05, sound = "ambient/explosions/explode_9.wav", vol = 100, pitch = 75},
        {at = T_FLASH + 0.08, sound = "ambient/levels/citadel/zapper_explode1.wav", vol = 95, pitch = 105},
        {at = T_TITLE_LUCK - 0.05, sound = "garrysmod/save_load4.wav", vol = 80, pitch = 110},
        {at = T_TITLE_PRINTER - 0.05, sound = "garrysmod/save_load4.wav", vol = 80, pitch = 130},
        {at = T_TITLE_CASES - 0.05, sound = "garrysmod/save_load4.wav", vol = 80, pitch = 150},
        {at = T_TITLE_SALE - 0.05, sound = "garrysmod/save_load4.wav", vol = 80, pitch = 170},
        {at = T_FINALE - 0.1, sound = "ambient/atmosphere/thunder1.wav", vol = 85, pitch = 90},
    }

    local function processSounds(elapsed)
        for i, cue in ipairs(SOUND_CUES) do
            if not HB.soundsPlayed[i] and elapsed >= cue.at then
                HB.soundsPlayed[i] = true
                emitSound(cue.sound, cue.vol, cue.pitch)
            end
        end
    end

    local function phaseTriggers(elapsed, dt)
        if elapsed >= T_SILENCE and elapsed < T_SILENCE + dt + 0.01 and not HB.triggeredSilence then
            HB.triggeredSilence = true
            HB.sparks = {}
            HB.rings = {}
        end
        if elapsed >= T_FLASH and not HB.triggeredFlash then
            HB.triggeredFlash = true
            local sw, sh = ScrW(), ScrH()
            megaBurst(sw / 2, sh * 0.45, PALETTES.wild)
            for i = 1, 6 do
                timer.Simple(i * 0.13, function()
                    if not HB.active then return end
                    launchRocket({startX = math_Rand(sw * 0.1, sw * 0.9), bigBurst = true, palette = PALETTES.wild})
                end)
            end
        end
        if elapsed >= T_TITLE_LUCK and not HB.triggeredLuck then
            HB.triggeredLuck = true
            local sw, sh = ScrW(), ScrH()
            for i = 1, 3 do
                timer.Simple(i * 0.08, function()
                    if not HB.active then return end
                    burstRadial(math_Rand(sw * 0.25, sw * 0.75), math_Rand(sh * 0.25, sh * 0.45), 60, pickFrom(PALETTES.purple), {varyColor = true, palette = PALETTES.purple, power = 380})
                end)
            end
            pushFlash(0.7, 0.5, Color(180, 90, 255))
            pushStreak(0.7, Color(220, 160, 255), math_Rand(-10, 10), 1.1)
            addShake(8)
        end
        if elapsed >= T_TITLE_PRINTER and not HB.triggeredPrinter then
            HB.triggeredPrinter = true
            local sw, sh = ScrW(), ScrH()
            for i = 1, 3 do
                timer.Simple(i * 0.08, function()
                    if not HB.active then return end
                    burstRadial(math_Rand(sw * 0.25, sw * 0.75), math_Rand(sh * 0.25, sh * 0.45), 60, pickFrom(PALETTES.green), {varyColor = true, palette = PALETTES.green, power = 380})
                end)
            end
            pushFlash(0.7, 0.5, Color(80, 230, 130))
            pushStreak(0.7, Color(160, 255, 180), math_Rand(-10, 10), 1.1)
            addShake(8)
        end
        if elapsed >= T_TITLE_CASES and not HB.triggeredCases then
            HB.triggeredCases = true
            local sw, sh = ScrW(), ScrH()
            for i = 1, 5 do
                timer.Simple(i * 0.12, function()
                    if not HB.active then return end
                    burstRadial(math_Rand(sw * 0.2, sw * 0.8), math_Rand(sh * 0.2, sh * 0.45), 55, pickFrom(PALETTES.gold), {varyColor = true, palette = PALETTES.gold, power = 360})
                end)
            end
            pushFlash(0.7, 0.6, Color(255, 200, 80))
            pushStreak(0.8, Color(255, 230, 180), math_Rand(-10, 10), 1.2)
            addShake(10)
        end
        if elapsed >= T_TITLE_SALE and not HB.triggeredSale then
            HB.triggeredSale = true
            local sw, sh = ScrW(), ScrH()
            for i = 1, 3 do
                timer.Simple(i * 0.09, function()
                    if not HB.active then return end
                    burstRadial(math_Rand(sw * 0.22, sw * 0.78), math_Rand(sh * 0.22, sh * 0.45), 58, pickFrom(PALETTES.cold), {varyColor = true, palette = PALETTES.cold, power = 380})
                end)
            end
            pushFlash(0.7, 0.5, Color(100, 200, 255))
            pushStreak(0.7, Color(180, 220, 255), math_Rand(-10, 10), 1.1)
            addShake(8)
        end
        if elapsed >= T_FINALE and not HB.triggeredFinale then
            HB.triggeredFinale = true
            local sw, sh = ScrW(), ScrH()
            for i = 1, 4 do
                timer.Simple(i * 0.18, function()
                    if not HB.active then return end
                    launchRocket({startX = sw * (0.18 + i * 0.18), mega = true, palette = PALETTES.wild})
                end)
            end
        end
    end

    local function updateRockets(dt)
        for i = #HB.rockets, 1, -1 do
            local r = HB.rockets[i]
            r.vy = r.vy + r.gravity * dt
            r.x = r.x + r.vx * dt
            r.y = r.y + r.vy * dt
            table_insert(r.trail, 1, {x = r.x, y = r.y, t = CurTime()})
            if #r.trail > 8 then table_remove(r.trail) end
            if r.vy >= -60 or r.y <= r.burstY then
                explodeRocket(r)
                table_remove(HB.rockets, i)
            end
        end
    end

    local function drawRockets()
        for _, r in ipairs(HB.rockets) do
            for j, t in ipairs(r.trail) do
                local a = (1 - j / #r.trail) * 255
                local sz = (5 - j * 0.4) * ss()
                if sz < 0.5 then sz = 0.5 end
                surface.SetMaterial(matGlow)
                surface.SetDrawColor(r.color.r, r.color.g, r.color.b, a * 0.7)
                surface.DrawTexturedRect(t.x - sz, t.y - sz, sz * 2, sz * 2)
            end
            local hs = 7 * ss()
            surface.SetMaterial(matGlow)
            surface.SetDrawColor(255, 240, 200, 255)
            surface.DrawTexturedRect(r.x - hs, r.y - hs, hs * 2, hs * 2)
            surface.SetDrawColor(r.color.r, r.color.g, r.color.b, 180)
            surface.DrawTexturedRect(r.x - hs * 1.6, r.y - hs * 1.6, hs * 3.2, hs * 3.2)
        end
    end

    local function updateAndDrawSparks(dt)
        local ct = CurTime()
        local trailLen = 0.055
        for i = #HB.sparks, 1, -1 do
            local s = HB.sparks[i]
            local age = ct - s.born
            if age > s.life then
                table_remove(HB.sparks, i)
            else
                s.vx = s.vx * (1 - dt * s.drag)
                s.vy = s.vy + s.gravity * dt
                s.x = s.x + s.vx * dt
                s.y = s.y + s.vy * dt
                local p = age / s.life
                local alpha = 255 * math_Clamp(1 - p ^ 2.2, 0, 1)
                if s.twinkle then
                    alpha = alpha * (0.45 + 0.55 * math_sin(ct * 22 + s.x * 0.05))
                end
                local cr, cg, cb = s.color.r, s.color.g, s.color.b
                if s.fadeColor then
                    cr = cr + (s.fadeColor.r - cr) * p
                    cg = cg + (s.fadeColor.g - cg) * p
                    cb = cb + (s.fadeColor.b - cb) * p
                end
                if s.trail then
                    local x2 = s.x - s.vx * trailLen
                    local y2 = s.y - s.vy * trailLen
                    local dx = s.x - x2
                    local dy = s.y - y2
                    local d = math_sqrt(dx * dx + dy * dy)
                    if d > 1 then
                        local mx = (s.x + x2) * 0.5
                        local my = (s.y + y2) * 0.5
                        local ang = math_deg(math_atan2(dy, dx))
                        surface.SetMaterial(matGlow)
                        surface.SetDrawColor(cr, cg, cb, alpha * 0.55)
                        surface.DrawTexturedRectRotated(mx, my, d + s.size * 4, s.size * 2.6, ang)
                    end
                end
                surface.SetMaterial(matGlow)
                surface.SetDrawColor(255, 250, 230, alpha * 0.8)
                surface.DrawTexturedRect(s.x - s.size, s.y - s.size, s.size * 2, s.size * 2)
                surface.SetDrawColor(cr, cg, cb, alpha)
                surface.DrawTexturedRect(s.x - s.size * 1.8, s.y - s.size * 1.8, s.size * 3.6, s.size * 3.6)
            end
        end
    end

    local function updateAndDrawEmbers(dt)
        local ct = CurTime()
        for i = #HB.embers, 1, -1 do
            local e = HB.embers[i]
            local age = ct - e.born
            if age > e.life then
                table_remove(HB.embers, i)
            else
                e.y = e.y + e.vy * dt
                e.x = e.x + e.vx * dt + (e.driftAmp and math_sin(ct * (e.driftSpeed or 1.6) + (e.drift or 0)) * e.driftAmp * dt or 0)
                local fadeIn = math_Clamp(age / 0.7, 0, 1)
                local fadeOut = math_Clamp((e.life - age) / 1.5, 0, 1)
                local a = e.targetAlpha * fadeIn * fadeOut
                local pulse = 0.75 + 0.25 * math_sin(ct * 4 + (e.drift or 0))
                local sz = e.size * pulse
                surface.SetMaterial(matGlow)
                surface.SetDrawColor(e.color.r, e.color.g, e.color.b, a)
                surface.DrawTexturedRect(e.x - sz, e.y - sz, sz * 2, sz * 2)
            end
        end
    end

    local function drawRings()
        local ct = CurTime()
        for i = #HB.rings, 1, -1 do
            local r = HB.rings[i]
            local age = ct - r.born
            if age > r.life then
                table_remove(HB.rings, i)
            else
                local p = age / r.life
                local rad = r.radiusMax * easeOutCubic(p)
                local a = (1 - p) * 140
                local segs = 36
                surface.SetDrawColor(r.color.r, r.color.g, r.color.b, a)
                for s = 0, segs - 1 do
                    local a1 = (s / segs) * math_pi * 2
                    local a2 = ((s + 1) / segs) * math_pi * 2
                    surface.DrawLine(r.x + math_cos(a1) * rad, r.y + math_sin(a1) * rad,
                                     r.x + math_cos(a2) * rad, r.y + math_sin(a2) * rad)
                end
            end
        end
    end

    local function drawPillars()
        local ct = CurTime()
        local sh = ScrH()
        for i = #HB.pillars, 1, -1 do
            local p = HB.pillars[i]
            local age = ct - p.born
            if age > p.life then
                table_remove(HB.pillars, i)
            else
                local prog = age / p.life
                local a = (1 - prog) * 80
                local w = 70 * ss() * (0.6 + 0.4 * (1 - prog))
                surface.SetMaterial(matGradDown)
                surface.SetDrawColor(p.color.r, p.color.g, p.color.b, a)
                surface.DrawTexturedRect(p.x - w / 2, 0, w, sh)
            end
        end
    end

    local function drawFlashes()
        local ct = CurTime()
        local sw, sh = ScrW(), ScrH()
        for i = #HB.flashes, 1, -1 do
            local f = HB.flashes[i]
            local age = ct - f.born
            if age > f.life then
                table_remove(HB.flashes, i)
            else
                local p = 1 - (age / f.life)
                local a = p ^ 1.4 * 255 * f.strength
                surface.SetDrawColor(f.color.r, f.color.g, f.color.b, a)
                surface.DrawRect(0, 0, sw, sh)
            end
        end
    end

    local function drawStreaks()
        local ct = CurTime()
        local sw, sh = ScrW(), ScrH()
        for i = #HB.streaks, 1, -1 do
            local st = HB.streaks[i]
            local age = ct - st.born
            if age > st.life then
                table_remove(HB.streaks, i)
            else
                local p = age / st.life
                local a = (1 - p) ^ 1.6 * 220
                local w = sw * 1.4
                local h = 18 * ss() * st.w * (0.7 + 0.3 * (1 - p))
                surface.SetMaterial(matGlow)
                surface.SetDrawColor(st.color.r, st.color.g, st.color.b, a)
                surface.DrawTexturedRectRotated(sw / 2, sh / 2, w, h, st.ang)
                surface.DrawTexturedRectRotated(sw / 2, sh / 2, w * 0.7, h * 0.3, st.ang)
            end
        end
    end

    local function drawAmbientOverlay(elapsed)
        local sw, sh = ScrW(), ScrH()

        local darken = 0
        if elapsed >= T_BUILD and elapsed < T_HEAVY then
            darken = 30 * easeOutCubic((elapsed - T_BUILD) / (T_HEAVY - T_BUILD))
        elseif elapsed >= T_HEAVY and elapsed < T_SILENCE then
            darken = 30 + 70 * easeOutCubic((elapsed - T_HEAVY) / (T_SILENCE - T_HEAVY))
        elseif elapsed >= T_SILENCE and elapsed < T_FLASH then
            darken = 100 + 60 * ((elapsed - T_SILENCE) / (T_FLASH - T_SILENCE))
        elseif elapsed >= T_FLASH and elapsed < T_FADE then
            darken = 110
        elseif elapsed >= T_FADE then
            darken = 110 * (1 - (elapsed - T_FADE) / (HB.duration - T_FADE))
        end
        if darken > 0 then
            surface.SetDrawColor(0, 0, 0, darken)
            surface.DrawRect(0, 0, sw, sh)
        end

        if elapsed >= T_BUILD then
            local card = getCard(elapsed)
            local tint = card and card.glow or Color(255, 180, 100)
            local vAlpha = math_Clamp(20 + (darken - 30) * 0.6, 0, 90)
            surface.SetMaterial(matGrad)
            surface.SetDrawColor(tint.r, tint.g, tint.b, vAlpha)
            surface.DrawTexturedRect(0, 0, sw * 0.22, sh)
            surface.DrawTexturedRectRotated(sw - sw * 0.11, sh / 2, sw * 0.22, sh, 180)
            surface.SetMaterial(matGradUp)
            surface.SetDrawColor(tint.r, tint.g, tint.b, vAlpha * 0.6)
            surface.DrawTexturedRect(0, sh * 0.6, sw, sh * 0.4)
        end
    end

    local function drawCard(card, t, dur)
        local sw, sh = ScrW(), ScrH()
        local sscale = ss()
        local cx, cy = sw / 2, sh / 2

        local inDur = 1.1
        local outDur = 0.9
        local hold = dur - inDur - outDur
        local appear, leaving

        if t < inDur then
            appear = t / inDur
            leaving = 0
        elseif t < inDur + hold then
            appear = 1
            leaving = 0
        else
            appear = 1
            leaving = math_Clamp((t - inDur - hold) / outDur, 0, 1)
        end

        local easedIn = easeOutQuint(appear)
        local easedOut = easeInOutCubic(leaving)
        local overall = easedIn * (1 - easedOut)

        local globalAlpha = 255 * overall
        if globalAlpha < 1 then return end

        local kickerY = cy - 200 * sscale + (1 - easedIn) * 40 * sscale
        local kickerA = globalAlpha * 0.85
        local kickerW = 220 * sscale * easeOutCubic(appear)
        surface.SetDrawColor(card.kickerColor.r, card.kickerColor.g, card.kickerColor.b, kickerA * 0.6)
        surface.DrawRect(cx - kickerW / 2, kickerY + 22 * sscale, kickerW, 1 * sscale)
        surface.SetDrawColor(card.kickerColor.r, card.kickerColor.g, card.kickerColor.b, kickerA * 0.3)
        surface.DrawRect(cx - kickerW / 2 - 6 * sscale, kickerY + 24 * sscale, kickerW + 12 * sscale, 1 * sscale)
        draw.SimpleText(card.kicker, "HB.Tag", cx, kickerY, Color(card.kickerColor.r, card.kickerColor.g, card.kickerColor.b, kickerA), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        local line1Y = cy - 70 * sscale
        local line2Y = cy + 50 * sscale

        local line1Slide = (1 - easedIn) * -120 * sscale
        local line2Slide = (1 - easeOutBack(appear)) * 80 * sscale

        local g = card.glow
        local c1 = card.line1Color
        local c2 = card.line2Color

        draw.SimpleText(card.line1, "HB.SubGlow", cx + line1Slide, line1Y, Color(g.r, g.g, g.b, globalAlpha * 0.55), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText(card.line1, "HB.Sub", cx + line1Slide + 2, line1Y + 2, Color(0, 0, 0, globalAlpha * 0.6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText(card.line1, "HB.Sub", cx + line1Slide, line1Y, Color(c1.r, c1.g, c1.b, globalAlpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        draw.SimpleText(card.line2, "HB.HugeGlow", cx, line2Y + line2Slide, Color(g.r, g.g, g.b, globalAlpha * 0.55), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText(card.line2, "HB.HugeGlow", cx, line2Y + line2Slide, Color(g.r, g.g, g.b, globalAlpha * 0.3), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText(card.line2, "HB.Huge", cx + 3, line2Y + line2Slide + 3, Color(0, 0, 0, globalAlpha * 0.6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText(card.line2, "HB.Huge", cx, line2Y + line2Slide, Color(c2.r, c2.g, c2.b, globalAlpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        local shimDelay = 1.4
        if t > shimDelay then
            local shimCycle = 4.5
            local shimSweep = 1.6
            local shimPhase = (t - shimDelay) % shimCycle
            if shimPhase < shimSweep then
                local shimP = shimPhase / shimSweep
                surface.SetFont("HB.Huge")
                local tw, th = surface.GetTextSize(card.line2)
                local tl = cx - tw / 2
                local tr = cx + tw / 2
                local tt = line2Y + line2Slide - th / 2
                local tb = line2Y + line2Slide + th / 2
                local bandM = 70 * sscale
                local bandX = tl - bandM + shimP * (tw + bandM * 2)
                local layers = {
                    {44, 0.18, 255, 250, 230},
                    {20, 0.32, 255, 255, 245},
                    {7,  0.5,  255, 255, 255},
                }
                for li = 1, 3 do
                    local lw = layers[li][1] * sscale
                    local la = layers[li][2]
                    local lr, lg, lb = layers[li][3], layers[li][4], layers[li][5]
                    local sl = math_floor(math_min(tl, math_min(tr, bandX - lw)))
                    if sl < tl then sl = tl end
                    if bandX - lw > sl then sl = math_floor(bandX - lw) end
                    local sr = math_floor(math_min(tr, bandX + lw))
                    if sr > sl then
                        render.SetScissorRect(sl, math_floor(tt), sr, math_floor(tb), true)
                        draw.SimpleText(card.line2, "HB.Huge", cx, line2Y + line2Slide, Color(lr, lg, lb, globalAlpha * la), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                        render.SetScissorRect(0, 0, 0, 0, false)
                    end
                end
            end
        end

        local underlineY = line2Y + line2Slide + 90 * sscale
        local ulW = easeOutCubic(appear) * 320 * sscale * (1 - easedOut)
        surface.SetDrawColor(c2.r, c2.g, c2.b, globalAlpha * 0.85)
        surface.DrawRect(cx - ulW, underlineY, ulW * 2, 2 * sscale)
        surface.SetDrawColor(c2.r, c2.g, c2.b, globalAlpha * 0.3)
        surface.DrawRect(cx - ulW * 0.72, underlineY + 4 * sscale, ulW * 1.44, 1 * sscale)

        if t > inDur + 0.2 then
            local sp = math_Clamp((t - inDur - 0.2) / 0.6, 0, 1)
            local subY = underlineY + 28 * sscale + (1 - sp) * 18 * sscale
            local subA = sp * globalAlpha
            local subText = card.sub
            if card.cycle then
                local idx = math_floor((t - inDur) / 1.7) % #card.cycle + 1
                subText = card.cycle[idx] .. " Case  •  " .. card.sub
            end
            draw.SimpleText(subText, "HB.Sm", cx + 1, subY + 1, Color(0, 0, 0, subA * 0.55), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText(subText, "HB.Sm", cx, subY, Color(255, 255, 255, subA), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end

    local function drawCountdown(elapsed)
        if elapsed < T_BUILD + 6 or elapsed >= T_FLASH then return end
        local sw, sh = ScrW(), ScrH()
        local a = 200
        if elapsed >= T_SILENCE then
            a = 255 * (1 - (elapsed - T_SILENCE) / (T_FLASH - T_SILENCE))
        end
        local phrase
        if elapsed < T_HEAVY then
            phrase = "•  S O M E T H I N G   B I G   I S   C O M I N G  •"
        elseif elapsed < T_SILENCE then
            phrase = "•  H O L D   O N  •"
        else
            phrase = ""
        end
        if phrase ~= "" then
            draw.SimpleText(phrase, "HB.Tag", sw / 2 + 1, sh * 0.18 + 1, Color(0, 0, 0, a * 0.5), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText(phrase, "HB.Tag", sw / 2, sh * 0.18, Color(255, 220, 180, a * 0.95), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end

    hook.Add("HUDPaint", "HB.Render", function()
        if not HB.active then return end
        local ct = CurTime()
        local dt = FrameTime()
        local elapsed = ct - HB.startTime
        if elapsed >= HB.duration + 1 then
            HB_Clear()
            return
        end

        ambientSpawn(elapsed, dt)
        processSounds(elapsed)
        phaseTriggers(elapsed, dt)
        updateRockets(dt)

        HB.shake = math.max(0, HB.shake - dt * 60)
        local shakeX = (HB.shake > 0) and math_Rand(-HB.shake, HB.shake) or 0
        local shakeY = (HB.shake > 0) and math_Rand(-HB.shake, HB.shake) * 0.6 or 0

        local m
        if shakeX ~= 0 or shakeY ~= 0 then
            m = Matrix()
            m:Translate(Vector(shakeX, shakeY, 0))
            cam.PushModelMatrix(m)
        end

        drawAmbientOverlay(elapsed)
        drawPillars()
        drawRings()
        updateAndDrawEmbers(dt)
        drawRockets()
        updateAndDrawSparks(dt)
        drawStreaks()
        drawFlashes()
        drawCountdown(elapsed)

        local card, t, dur = getCard(elapsed)
        if card then drawCard(card, t, dur) end

        if m then cam.PopModelMatrix() end
    end)
end

