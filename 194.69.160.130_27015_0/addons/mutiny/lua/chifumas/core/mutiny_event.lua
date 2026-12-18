-- oink.industries
-- lua source: addons/mutiny/lua/chifumas/core/mutiny_event.lua
if CHIFUMAS_LOADED then return end
if not CLIENT then return end

MutinyEvent = MutinyEvent or {}

local IsValid = IsValid
local CurTime = CurTime
local FrameTime = FrameTime
local ScrW = ScrW
local ScrH = ScrH
local Lerp = Lerp
local table_insert = table.insert
local table_remove = table.remove
local math_Rand = math.Rand
local math_random = math.random
local math_sin = math.sin
local math_floor = math.floor

local function ss() return ScrH() / 1080 end

local function regenFonts()
    local s = ss()
    surface.CreateFont("MutinyEvent.Title", {
        font = "Nunito Bold",
        size = math.Round(72 * s),
        weight = 800,
        antialias = true,
    })
    surface.CreateFont("MutinyEvent.TitleGlow", {
        font = "Nunito Bold",
        size = math.Round(72 * s),
        weight = 800,
        antialias = true,
        blursize = math.Round(8 * s),
    })
    surface.CreateFont("MutinyEvent.Subtitle", {
        font = "Nunito Regular",
        size = math.Round(26 * s),
        weight = 500,
        antialias = true,
    })
end
regenFonts()
hook.Add("OnScreenSizeChanged", "MutinyEvent.Fonts", regenFonts)

local mat_glow = Material("sprites/light_glow02_add")
local mat_gradient = Material("gui/gradient")

local DEFAULT_PALETTE = {
    Color(255, 215, 0),
    Color(255, 185, 15),
    Color(255, 165, 0),
    Color(255, 100, 60),
    Color(180, 80, 255),
    Color(80, 180, 255),
    Color(50, 220, 100),
    Color(255, 105, 180),
    Color(255, 255, 255),
}

local easeOutCubic = function(t) return 1 - (1 - t) ^ 3 end
local easeOutQuint = function(t) return 1 - (1 - t) ^ 5 end

local active = {}
local confetti = {}
local sparkles = {}
local embers = {}

function MutinyEvent.IsActive()
    return active.event ~= nil
end

local function spawnConfetti(palette, cx, cy, count, spread)
    spread = spread or 1
    for i = 1, count do
        local angle = math_Rand(0, math.pi * 2)
        local speed = math_Rand(150, 650) * spread
        table_insert(confetti, {
            x = cx + math_Rand(-100, 100) * ss(),
            y = cy + math_Rand(-50, 50) * ss(),
            vx = math.cos(angle) * speed,
            vy = math.sin(angle) * speed - math_Rand(200, 500),
            gravity = math_Rand(300, 550),
            rot = math_Rand(0, 360),
            rotSpd = math_Rand(-400, 400),
            w = math_Rand(6, 14) * ss(),
            h = math_Rand(4, 9) * ss(),
            color = palette[math_random(#palette)],
            alpha = 255,
            born = CurTime(),
            life = math_Rand(4, 7),
        })
    end
end

local function spawnConfettiSide(palette, side, count)
    local scrw, scrh = ScrW(), ScrH()
    local sx = side == "left" and (scrw * 0.1) or (scrw * 0.9)
    local dir = side == "left" and 1 or -1
    for i = 1, count do
        table_insert(confetti, {
            x = sx + math_Rand(-30, 30) * ss(),
            y = scrh * math_Rand(0.2, 0.6),
            vx = dir * math_Rand(150, 450),
            vy = math_Rand(-400, -150),
            gravity = math_Rand(300, 500),
            rot = math_Rand(0, 360),
            rotSpd = math_Rand(-400, 400),
            w = math_Rand(6, 14) * ss(),
            h = math_Rand(4, 9) * ss(),
            color = palette[math_random(#palette)],
            alpha = 255,
            born = CurTime(),
            life = math_Rand(4, 6),
        })
    end
end

local function spawnConfettiRain(palette, count)
    local scrw = ScrW()
    for i = 1, count do
        table_insert(confetti, {
            x = math_Rand(0, scrw),
            y = -math_Rand(10, 80) * ss(),
            vx = math_Rand(-30, 30),
            vy = math_Rand(20, 80),
            gravity = math_Rand(200, 400),
            rot = math_Rand(0, 360),
            rotSpd = math_Rand(-300, 300),
            w = math_Rand(5, 12) * ss(),
            h = math_Rand(3, 8) * ss(),
            color = palette[math_random(#palette)],
            alpha = 255,
            born = CurTime(),
            life = math_Rand(3, 5),
        })
    end
end

local function spawnSparkles(color, cx, cy, count)
    for i = 1, count do
        table_insert(sparkles, {
            x = math_Rand(cx - ScrW() * 0.4, cx + ScrW() * 0.4),
            y = ScrH() + math_Rand(0, 40) * ss(),
            vy = math_Rand(-100, -280),
            vx = math_Rand(-15, 15),
            size = math_Rand(2, 6) * ss(),
            alpha = 255,
            born = CurTime(),
            life = math_Rand(1.5, 3.0),
            color = Color(color.r, color.g, color.b),
        })
    end
end

local function spawnStars(color, cx, cy, count)
    for i = 1, count do
        table_insert(sparkles, {
            x = math_Rand(cx - ScrW() * 0.4, cx + ScrW() * 0.4),
            y = math_Rand(cy - ScrH() * 0.3, cy + ScrH() * 0.3),
            vy = math_Rand(-10, -30),
            vx = 0,
            size = math_Rand(3, 7) * ss(),
            alpha = 255,
            born = CurTime(),
            life = math_Rand(0.6, 1.4),
            color = Color(math.min(255, color.r + 30), math.min(255, color.g + 30), math.min(255, color.b + 30)),
            isStar = true,
        })
    end
end

local function spawnEmbers(color, cx, cy, count)
    for i = 1, count do
        table_insert(embers, {
            x = math_Rand(cx - ScrW() * 0.3, cx + ScrW() * 0.3),
            y = math_Rand(cy + 50 * ss(), cy + ScrH() * 0.4),
            vy = math_Rand(-40, -90),
            vx = math_Rand(-15, 15),
            size = math_Rand(3, 8) * ss(),
            alpha = 0,
            targetAlpha = math_Rand(120, 220),
            born = CurTime(),
            life = math_Rand(3, 6),
            drift = math_Rand(0, math.pi * 2),
            driftSpeed = math_Rand(1.5, 3),
            driftAmp = math_Rand(20, 50) * ss(),
            color = Color(color.r, color.g, color.b),
        })
    end
end

local iconCache = {}
local function getIcon(path)
    if not path or path == "" then return nil end
    if iconCache[path] then return iconCache[path] end
    local mat = Material(path, "smooth")
    iconCache[path] = mat
    return mat
end

function MutinyEvent.Show(opts)
    opts = opts or {}
    local color = opts.color or Color(255, 215, 0)

    active.event = opts
    active.startTime = CurTime()
    active.title = tostring(opts.title or "Event")
    active.subtitle = opts.subtitle and tostring(opts.subtitle) or nil
    active.color = color
    active.glowColor = opts.glowColor or color
    active.intensity = math.Clamp(tonumber(opts.intensity) or 1, 0.2, 2.5)
    active.holdTime = math.max(tonumber(opts.holdTime) or 6, 1)
    active.palette = opts.confettiPalette or DEFAULT_PALETTE
    active.icon = getIcon(opts.icon)
    active.iconColor = opts.iconColor or Color(255, 255, 255)
    active.burstPhase = 0

    confetti = {}
    sparkles = {}
    embers = {}

    if opts.sound ~= "" then
        surface.PlaySound(opts.sound or "garrysmod/content_downloaded.wav")
    end

    hook.Run("MutinyEvent.Started", opts)
end

local TIMING = {
    BUILDUP = 3.0,
    FLASH = 3.0,
    REVEAL = 3.3,
    BURST2 = 5.5,
    BURST3 = 7.5,
}

hook.Add("HUDPaint", "MutinyEvent.Render", function()
    if MutinyComp and MutinyComp.IsParticipant and MutinyComp.IsParticipant() then return end
    local ct = CurTime()
    local dt = FrameTime()

    for i = #sparkles, 1, -1 do
        local s = sparkles[i]
        local age = ct - s.born
        if age > s.life then
            table_remove(sparkles, i)
        else
            s.y = s.y + s.vy * dt
            s.x = s.x + (s.vx or 0) * dt
            local lifeRatio = age / s.life
            s.alpha = 255 * math.Clamp(1 - lifeRatio ^ 2, 0, 1)
            if s.isStar then
                local pulse = math_sin(ct * 12 + s.x * 0.1) * 0.5 + 0.5
                local sz = s.size * (0.5 + pulse * 0.8)
                surface.SetMaterial(mat_glow)
                surface.SetDrawColor(s.color.r, s.color.g, s.color.b, s.alpha * 0.8)
                surface.DrawTexturedRect(s.x - sz, s.y - sz, sz * 2, sz * 2)
            else
                draw.NoTexture()
                local pulse = 1 + math_sin(ct * 8 + s.x) * 0.3
                local sz = s.size * pulse
                surface.SetDrawColor(s.color.r, s.color.g, s.color.b, s.alpha)
                surface.DrawTexturedRectRotated(s.x, s.y, sz, sz, 45)
            end
        end
    end

    for i = #embers, 1, -1 do
        local e = embers[i]
        local age = ct - e.born
        if age > e.life then
            table_remove(embers, i)
        else
            e.y = e.y + e.vy * dt
            e.x = e.x + e.vx * dt + math_sin(ct * e.driftSpeed + e.drift) * e.driftAmp * dt
            local fadeIn = math.Clamp(age / 0.8, 0, 1)
            local fadeOut = math.Clamp((e.life - age) / 1.5, 0, 1)
            e.alpha = e.targetAlpha * fadeIn * fadeOut
            local pulse = math_sin(ct * 4 + e.drift) * 0.2 + 0.8
            local sz = e.size * pulse
            surface.SetMaterial(mat_glow)
            surface.SetDrawColor(e.color.r, e.color.g, e.color.b, e.alpha)
            surface.DrawTexturedRect(e.x - sz, e.y - sz, sz * 2, sz * 2)
        end
    end

    for i = #confetti, 1, -1 do
        local c = confetti[i]
        local age = ct - c.born
        if age > c.life then
            table_remove(confetti, i)
        else
            c.vx = c.vx * (1 - dt * 1.2)
            c.vy = c.vy + c.gravity * dt
            c.x = c.x + c.vx * dt
            c.y = c.y + c.vy * dt
            c.rot = c.rot + c.rotSpd * dt
            c.alpha = age > c.life - 1.5 and 255 * ((c.life - age) / 1.5) or 255
            draw.NoTexture()
            surface.SetDrawColor(c.color.r, c.color.g, c.color.b, c.alpha)
            surface.DrawTexturedRectRotated(c.x, c.y, c.w, c.h * math.abs(math.cos(math.rad(c.rot))), c.rot * 0.3)
        end
    end

    if not active.event then return end

    local elapsed = ct - active.startTime
    local mult = active.intensity
    local scrw, scrh = ScrW(), ScrH()
    local cx, cy = scrw / 2, scrh / 2
    local sscale = ss()

    local FADE = active.holdTime + 1.5
    if elapsed > FADE then
        active.event = nil
        hook.Run("MutinyEvent.Ended")
        return
    end

    local color = active.color
    local glowColor = active.glowColor
    local globalAlpha = elapsed > active.holdTime and 1 - easeOutCubic((elapsed - active.holdTime) / 1.5) or 1

    if elapsed < TIMING.BUILDUP then
        local p = elapsed / TIMING.BUILDUP
        local ep = easeOutCubic(p)
        surface.SetDrawColor(0, 0, 0, ep * 170)
        surface.DrawRect(0, 0, scrw, scrh)
        local sparkleRate = p * p * (4 + 2 * mult)
        for i = 1, math_floor(sparkleRate) + 1 do
            if math_random() < 0.6 then
                spawnSparkles(color, cx, cy, 1)
            end
        end
        local glowSize = ep * 250 * sscale
        surface.SetMaterial(mat_glow)
        surface.SetDrawColor(glowColor.r, glowColor.g, glowColor.b, ep * 50)
        surface.DrawTexturedRect(cx - glowSize, cy - glowSize, glowSize * 2, glowSize * 2)
    end

    if elapsed >= TIMING.FLASH and elapsed < TIMING.FLASH + 0.5 then
        local fp = (elapsed - TIMING.FLASH) / 0.5
        local flashAlpha = (1 - fp ^ 1.5) * 220
        surface.SetDrawColor(255, 240, 220, flashAlpha)
        surface.DrawRect(0, 0, scrw, scrh)
    end

    if elapsed >= TIMING.FLASH and active.burstPhase == 0 then
        active.burstPhase = 1
        spawnConfetti(active.palette, cx, cy, math_floor(200 * mult), 1)
        spawnConfettiSide(active.palette, "left", math_floor(40 * mult))
        spawnConfettiSide(active.palette, "right", math_floor(40 * mult))
        spawnStars(color, cx, cy, math_floor(20 * mult))
        spawnEmbers(color, cx, cy, math_floor(25 * mult))
        if active.event.popSound ~= "" then
            surface.PlaySound(active.event.popSound or "garrysmod/balloon_pop_cute.wav")
        end
    end

    if elapsed >= TIMING.BURST2 and active.burstPhase == 1 then
        active.burstPhase = 2
        spawnConfettiRain(active.palette, math_floor(60 * mult))
        spawnConfettiSide(active.palette, "left", math_floor(25 * mult))
        spawnConfettiSide(active.palette, "right", math_floor(25 * mult))
        spawnStars(color, cx, cy, math_floor(12 * mult))
        spawnEmbers(color, cx, cy, math_floor(10 * mult))
    end

    if elapsed >= TIMING.BURST3 and active.burstPhase == 2 then
        active.burstPhase = 3
        spawnConfettiRain(active.palette, math_floor(50 * mult))
        spawnStars(color, cx, cy, math_floor(10 * mult))
        spawnEmbers(color, cx, cy, math_floor(8 * mult))
    end

    if elapsed >= TIMING.FLASH and elapsed < active.holdTime then
        if math_random() < 0.5 * mult * dt * 60 then
            spawnConfettiRain(active.palette, 2)
        end
        if math_random() < 0.15 * mult * dt * 60 then
            spawnEmbers(color, cx, cy, 1)
        end
    end

    if elapsed >= TIMING.BUILDUP then
        surface.SetDrawColor(0, 0, 0, 150 * globalAlpha)
        surface.DrawRect(0, 0, scrw, scrh)

        local edgeW = scrw * 0.15
        surface.SetMaterial(mat_gradient)
        surface.SetDrawColor(color.r, color.g, color.b, 40 * globalAlpha)
        surface.DrawTexturedRect(0, 0, edgeW, scrh)
        surface.DrawTexturedRectRotated(scrw - edgeW / 2, scrh / 2, edgeW, scrh, 180)
    end

    if elapsed >= TIMING.REVEAL then
        local tp = math.Clamp((elapsed - TIMING.REVEAL) / 0.7, 0, 1)
        local ep = easeOutQuint(tp)
        local textAlpha = ep * 255 * globalAlpha
        local titleY = cy - 30 * sscale + (1 - ep) * 50 * sscale

        if active.icon then
            local iconSize = 64 * sscale * (0.5 + ep * 0.5)
            local iconY = titleY - 100 * sscale - iconSize / 2
            surface.SetMaterial(mat_glow)
            surface.SetDrawColor(glowColor.r, glowColor.g, glowColor.b, textAlpha * 0.5)
            surface.DrawTexturedRect(cx - iconSize, iconY - iconSize / 2, iconSize * 2, iconSize * 2)
            surface.SetMaterial(active.icon)
            surface.SetDrawColor(active.iconColor.r, active.iconColor.g, active.iconColor.b, textAlpha)
            surface.DrawTexturedRect(cx - iconSize / 2, iconY, iconSize, iconSize)
        end

        draw.SimpleText(active.title, "MutinyEvent.TitleGlow", cx, titleY, Color(glowColor.r, glowColor.g, glowColor.b, textAlpha * 0.6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText(active.title, "MutinyEvent.TitleGlow", cx, titleY, Color(glowColor.r, glowColor.g, glowColor.b, textAlpha * 0.3), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText(active.title, "MutinyEvent.Title", cx + 2, titleY + 2, Color(0, 0, 0, textAlpha * 0.6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText(active.title, "MutinyEvent.Title", cx, titleY, Color(color.r, color.g, color.b, textAlpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        local lineP = math.Clamp((elapsed - TIMING.REVEAL) / 1.0, 0, 1)
        local lineW = easeOutCubic(lineP) * 260 * sscale
        local lineAlpha = 180 * globalAlpha
        surface.SetDrawColor(color.r, color.g, color.b, lineAlpha)
        surface.DrawRect(cx - lineW, titleY + 40 * sscale, lineW * 2, 2 * sscale)
        surface.SetDrawColor(color.r, color.g, color.b, lineAlpha * 0.3)
        surface.DrawRect(cx - lineW * 0.7, titleY + 44 * sscale, lineW * 1.4, 1 * sscale)

        local shimCycle = 10.0
        local shimSweep = 1.8
        local shimDelay = 2.0
        local shimElapsed = math.max(0, ct - active.startTime - TIMING.REVEAL - shimDelay)
        if shimElapsed > 0 then
            local shimPhase = math.fmod(shimElapsed, shimCycle)
            if shimPhase < shimSweep then
                local shimP = shimPhase / shimSweep
                surface.SetFont("MutinyEvent.Title")
                local tw, th = surface.GetTextSize(active.title)
                local tl = cx - tw / 2
                local tr = cx + tw / 2
                local tt = titleY - th / 2
                local tb = titleY + 46 * sscale
                local bandMargin = 60 * sscale
                local bandX = tl - bandMargin + shimP * (tw + bandMargin * 2)

                local layers = {
                    {40, 0.15, 255, 250, 230},
                    {18, 0.25, 255, 255, 245},
                    {6, 0.38, 255, 255, 255},
                }
                for li = 1, 3 do
                    local lw = layers[li][1] * sscale
                    local la = layers[li][2]
                    local lr, lg, lb = layers[li][3], layers[li][4], layers[li][5]
                    local sl = math_floor(math.max(tl, bandX - lw))
                    local sr = math.ceil(math.min(tr, bandX + lw))
                    if sr > sl then
                        render.SetScissorRect(sl, math_floor(tt), sr, math.ceil(tb), true)
                        draw.SimpleText(active.title, "MutinyEvent.Title", cx, titleY, Color(lr, lg, lb, textAlpha * la), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                        surface.SetDrawColor(lr, lg, lb, lineAlpha * la)
                        surface.DrawRect(cx - lineW, titleY + 40 * sscale, lineW * 2, 2 * sscale)
                        render.SetScissorRect(0, 0, 0, 0, false)
                    end
                end
            end
        end

        if elapsed > TIMING.REVEAL + 0.4 and active.subtitle then
            local sp = math.Clamp((elapsed - TIMING.REVEAL - 0.4) / 0.5, 0, 1)
            local sep = easeOutCubic(sp)
            local subAlpha = sep * 255 * globalAlpha
            local subY = titleY + 58 * sscale + (1 - sep) * 20 * sscale
            draw.SimpleText(active.subtitle, "MutinyEvent.Subtitle", cx + 1, subY + 1, Color(0, 0, 0, subAlpha * 0.5), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText(active.subtitle, "MutinyEvent.Subtitle", cx, subY, Color(255, 255, 255, subAlpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end
end)

local PALETTES = {}

PALETTES.gold = {
    Color(255, 215, 0), Color(255, 185, 15), Color(255, 165, 0), Color(255, 100, 60),
    Color(180, 80, 255), Color(80, 180, 255), Color(50, 220, 100), Color(255, 105, 180), Color(255, 255, 255),
}
PALETTES.purple = {
    Color(200, 80, 255), Color(160, 50, 255), Color(255, 100, 220), Color(120, 50, 255),
    Color(255, 150, 255), Color(80, 180, 255), Color(255, 215, 0), Color(255, 255, 255), Color(180, 130, 255),
}
PALETTES.green = {
    Color(50, 220, 100), Color(80, 240, 130), Color(120, 240, 80), Color(200, 255, 120),
    Color(255, 255, 255), Color(160, 240, 200), Color(255, 200, 100),
}
PALETTES.blue = {
    Color(80, 180, 255), Color(120, 200, 255), Color(160, 220, 255), Color(50, 140, 240),
    Color(255, 255, 255), Color(180, 220, 255), Color(60, 100, 220),
}

function MutinyEvent.Palette(name)
    return PALETTES[name] or PALETTES.gold
end

net.Receive("MutinyEvent.Show", function()
    local data = net.ReadTable()
    if not data or type(data) ~= "table" then return end
    if data.color and not IsColor(data.color) then
        data.color = Color(data.color.r or 255, data.color.g or 255, data.color.b or 255)
    end
    if data.glowColor and not IsColor(data.glowColor) then
        data.glowColor = Color(data.glowColor.r or 255, data.glowColor.g or 255, data.glowColor.b or 255)
    end
    if data.iconColor and not IsColor(data.iconColor) then
        data.iconColor = Color(data.iconColor.r or 255, data.iconColor.g or 255, data.iconColor.b or 255)
    end
    if data.palette and PALETTES[data.palette] then
        data.confettiPalette = PALETTES[data.palette]
    end
    MutinyEvent.Show(data)
end)

