-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/nukedefusal/cl_effects.lua
local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer
local CurTime = CurTime
local EyeAngles = EyeAngles
local math_sin = math.sin
local math_cos = math.cos
local math_pi = math.pi

local NUKE_SKY_MAT = Material("models/props_combine/portalball001_sheet")
local NUKE_SMOKE_MAT = Material("particle/particle_smokegrenade")

local NUKE_SKY_QUADS = {}
do
    local segments = 32
    local r = 10000
    for i = 0, segments do
        for j = 0, segments / 2 do
            local theta1 = (i / segments) * math_pi * 2
            local theta2 = ((i + 1) / segments) * math_pi * 2
            local phi1 = (j / (segments / 2)) * math_pi

            local v1 = Vector(
                r * math_sin(phi1) * math_cos(theta1),
                r * math_sin(phi1) * math_sin(theta1),
                r * math_cos(phi1)
            )
            local v2 = Vector(
                r * math_sin(phi1) * math_cos(theta2),
                r * math_sin(phi1) * math_sin(theta2),
                r * math_cos(phi1)
            )

            NUKE_SKY_QUADS[#NUKE_SKY_QUADS + 1] = {
                v1 = v1,
                v2 = v2,
                v1s = v1 * 0.9,
                v2s = v2 * 0.9,
                i = i,
                j = j
            }
        end
    end
end

local NUKE_SKY_SPRITES = {}
do
    for i = 1, 50 do
        NUKE_SKY_SPRITES[i] = {
            angBase = (i / 50) * math_pi * 2,
            radius = 3000 + math_sin(i * 0.7) * 1000,
            size = 5000 + math_sin(i * 0.3) * 2000,
            g = 90 + math_sin(i * 1.3) * 20,
            hPhase = i * 0.5,
            rPhase = i
        }
    end
end

local NUKE_SKY_QUAD_COLOR = Color(200, 120, 60, 200)
local NUKE_SKY_SPRITE_COLOR = Color(140, 90, 50, 150)
local NUKE_SKY_SPRITE_POS = Vector(0, 0, 0)

function NUKEDEFUSAL:ShowDetonationEffects()
    local flash = vgui.Create("DPanel")
    flash:SetSize(ScrW(), ScrH())
    flash:SetPos(0, 0)
    flash:SetZPos(9999)
    flash:SetMouseInputEnabled(false)

    flash.StartTime = CurTime()
    flash.Duration = 10

    function flash:Paint(w, h)
        local elapsed = CurTime() - self.StartTime

        if elapsed < 0.5 then
            local alpha = 255
            surface.SetDrawColor(255, 255, 255, alpha)
            surface.DrawRect(0, 0, w, h)
        elseif elapsed < 2 then
            local progress = (elapsed - 0.5) / 1.5
            local alpha = Lerp(progress, 255, 50)
            surface.SetDrawColor(255, 200, 150, alpha)
            surface.DrawRect(0, 0, w, h)
        elseif elapsed < self.Duration then
            local alpha = Lerp((elapsed - 2) / (self.Duration - 2), 50, 0)
            surface.SetDrawColor(255, 200, 150, alpha)
            surface.DrawRect(0, 0, w, h)
        else
            self:Remove()
        end
    end

    surface.PlaySound("ambient/explosions/explode_9.wav")
    timer.Simple(0.1, function()
        surface.PlaySound("ambient/explosions/explode_6.wav")
    end)
    timer.Simple(0.2, function()
        surface.PlaySound("ambient/explosions/exp1.wav")
    end)

    util.ScreenShake(EntGetPos(LocalPlayer()), 50, 20, 8, 99999)

    timer.Simple(0.5, function()
        NUKEDEFUSAL:CreateEnhancedMushroomCloud()
        surface.PlaySound("ambient/alarms/citadel_alert_loop2.wav")
    end)

    NUKEDEFUSAL:CreateShockwaveEffect()

    NUKEDEFUSAL:CreateNuclearAtmosphere()

    NUKEDEFUSAL:CreateNuclearSkybox()
end

function NUKEDEFUSAL:CreateEnhancedMushroomCloud()
    if not self.DefusalLocation then return end

    local pos = self.DefusalLocation.pos
    local emitter = ParticleEmitter(pos)
    if not emitter then return end

    self.NukeEmitter = emitter

    for i = 1, 200 do
        local particle = emitter:Add("particles/flamelet" .. math.random(1, 5), pos)
        if particle then
            local vel = VectorRand() * 3000
            vel.z = math.abs(vel.z) * 0.5
            particle:SetVelocity(vel)
            particle:SetDieTime(math.Rand(5, 10))
            particle:SetStartAlpha(255)
            particle:SetEndAlpha(0)
            particle:SetStartSize(math.random(500, 800))
            particle:SetEndSize(math.random(1500, 2000))
            particle:SetColor(255, math.random(150, 200), math.random(50, 100))
            particle:SetGravity(Vector(0, 0, 200))
            particle:SetCollide(false)
            particle:SetAirResistance(100)
        end
    end

    timer.Create("NUKEDEFUSAL.GroundSmoke", 0.5, 40, function()
        if not IsValid(emitter) then
            timer.Remove("NUKEDEFUSAL.GroundSmoke")
            return
        end

        for i = 0, 360, 20 do
            local angle = math.rad(i)
            local offset = Vector(math.cos(angle) * 200, math.sin(angle) * 200, 0)

            local particle = emitter:Add("particle/smokesprites_000" .. math.random(1, 9), pos + offset)
            if particle then
                particle:SetVelocity(offset * 5 + Vector(0, 0, 50))
                particle:SetDieTime(math.Rand(30, 40))
                particle:SetStartAlpha(150)
                particle:SetEndAlpha(0)
                particle:SetStartSize(300)
                particle:SetEndSize(1200)
                particle:SetRoll(math.Rand(0, 360))
                particle:SetRollDelta(math.Rand(-0.2, 0.2))
                particle:SetColor(80, 80, 80)
                particle:SetGravity(Vector(0, 0, 30))
                particle:SetAirResistance(50)
            end
        end
    end)

    local columnHeight = 0
    timer.Create("NUKEDEFUSAL.RisingColumn", 0.1, 1200, function()
        if not IsValid(emitter) then
            timer.Remove("NUKEDEFUSAL.RisingColumn")
            return
        end

        columnHeight = math.min(columnHeight + 50, 6000)
        local radius = math.sin(columnHeight * 0.0001) * 300 + 200

        for j = 1, 3 do
            local angle = math.random() * math.pi * 2
            local offset = Vector(math.cos(angle) * radius, math.sin(angle) * radius, 0)
            local particle = emitter:Add("particle/smokesprites_000" .. math.random(1, 9), pos + Vector(0, 0, columnHeight) + offset)

            if particle then
                particle:SetVelocity(Vector(math.random(-100, 100), math.random(-100, 100), 600))
                particle:SetDieTime(math.Rand(40, 60))
                particle:SetStartAlpha(200)
                particle:SetEndAlpha(0)
                particle:SetStartSize(400)
                particle:SetEndSize(1000)
                particle:SetRoll(math.Rand(0, 360))
                particle:SetRollDelta(math.Rand(-0.5, 0.5))
                particle:SetColor(70, 70, 70)
                particle:SetGravity(Vector(0, 0, -10))
                particle:SetAirResistance(100)
            end
        end
    end)

    timer.Create("NUKEDEFUSAL.MushroomCap", 4, 30, function()
        if not IsValid(emitter) then
            timer.Remove("NUKEDEFUSAL.MushroomCap")
            return
        end

        for i = 1, 50 do
            local angle = math.random() * math.pi * 2
            local radius = math.random(300, 1200)
            local height = 5000 + math.random(-500, 500)
            local pos_offset = Vector(math.cos(angle) * radius, math.sin(angle) * radius, height)

            local particle = emitter:Add("particle/smokesprites_000" .. math.random(1, 9), pos + pos_offset)
            if particle then
                local vel = VectorRand() * 200
                vel.z = math.random(-50, 20)
                particle:SetVelocity(vel)
                particle:SetDieTime(math.Rand(50, 70))
                particle:SetStartAlpha(200)
                particle:SetEndAlpha(0)
                particle:SetStartSize(600)
                particle:SetEndSize(1800)
                particle:SetRoll(math.Rand(0, 360))
                particle:SetRollDelta(math.Rand(-0.2, 0.2))
                particle:SetColor(60, 60, 60)
                particle:SetGravity(Vector(0, 0, -20))
                particle:SetAirResistance(50)
            end
        end
    end)

    timer.Create("NUKEDEFUSAL.Debris", 1, 120, function()
        if not IsValid(emitter) then
            timer.Remove("NUKEDEFUSAL.Debris")
            return
        end

        for i = 1, 5 do
            local particle = emitter:Add("particle/particle_smokegrenade", pos + VectorRand() * 1000)
            if particle then
                local vel = VectorRand() * 1000
                vel.z = math.abs(vel.z) * 0.5
                particle:SetVelocity(vel)
                particle:SetDieTime(math.Rand(20, 30))
                particle:SetStartAlpha(200)
                particle:SetEndAlpha(0)
                particle:SetStartSize(150)
                particle:SetEndSize(500)
                particle:SetRoll(math.Rand(0, 360))
                particle:SetColor(120, 100, 80)
                particle:SetGravity(Vector(0, 0, -200))
                particle:SetAirResistance(200)
                particle:SetCollide(true)
                particle:SetBounce(0.3)
            end
        end
    end)

    timer.Simple(125, function()
        timer.Remove("NUKEDEFUSAL.GroundSmoke")
        timer.Remove("NUKEDEFUSAL.RisingColumn")
        timer.Remove("NUKEDEFUSAL.MushroomCap")
        timer.Remove("NUKEDEFUSAL.Debris")

        if IsValid(emitter) then
            emitter:Finish()
        end
    end)
end

function NUKEDEFUSAL:CreateShockwaveEffect()
    if not self.DefusalLocation then return end

    local pos = self.DefusalLocation.pos

    for i = 1, 8 do
        timer.Simple(i * 0.15, function()
            local effectdata = EffectData()
            effectdata:SetOrigin(pos)
            effectdata:SetScale(2000 * i)
            effectdata:SetMagnitude(20)
            effectdata:SetRadius(2000 * i)
            util.Effect("Explosion", effectdata)

            local emitter = ParticleEmitter(pos)
            if emitter then
                for j = 0, 360, 10 do
                    local angle = math.rad(j)
                    local dir = Vector(math.cos(angle), math.sin(angle), 0)

                    local particle = emitter:Add("particle/particle_smokegrenade", pos + dir * (200 * i))
                    if particle then
                        particle:SetVelocity(dir * 1500 + Vector(0, 0, 200))
                        particle:SetDieTime(math.Rand(3, 5))
                        particle:SetStartAlpha(255)
                        particle:SetEndAlpha(0)
                        particle:SetStartSize(100)
                        particle:SetEndSize(500)
                        particle:SetRoll(math.Rand(0, 360))
                        particle:SetColor(130, 110, 90)
                        particle:SetGravity(Vector(0, 0, -600))
                        particle:SetAirResistance(300)
                    end
                end
                emitter:Finish()
            end
        end)
    end
end

function NUKEDEFUSAL:CreateNuclearSkybox()
    local startTime = CurTime()
    local duration = 120

    hook.Add("RenderScreenspaceEffects", "NUKEDEFUSAL.NuclearSky", function()
        local elapsed = CurTime() - startTime
        if elapsed > duration then
            hook.Remove("RenderScreenspaceEffects", "NUKEDEFUSAL.NuclearSky")
            return
        end

        local intensity = 1
        if elapsed < 5 then
            intensity = elapsed / 5
        elseif elapsed > duration - 10 then
            intensity = (duration - elapsed) / 10
        end

        local tab = {
            ["$pp_colour_addr"] = 0.15 * intensity,
            ["$pp_colour_addg"] = 0.08 * intensity,
            ["$pp_colour_addb"] = 0,
            ["$pp_colour_brightness"] = -0.2 * intensity,
            ["$pp_colour_contrast"] = 1 + 0.3 * intensity,
            ["$pp_colour_colour"] = 1 - 0.4 * intensity,
            ["$pp_colour_mulr"] = 0.9 * intensity,
            ["$pp_colour_mulg"] = 0.5 * intensity,
            ["$pp_colour_mulb"] = 0.2 * intensity
        }

        DrawColorModify(tab)

        DrawBloom(0.5 * intensity, 3 * intensity, 9, 9, 1, 1, 1, 0.5, 0.3)
    end)

    timer.Simple(3, function()
        local fogStart = 300
        local fogEnd = 5000
        local fogDensity = 0.95

        hook.Add("SetupWorldFog", "NUKEDEFUSAL.NuclearFog", function()
            local elapsed = CurTime() - startTime
            if elapsed > duration then
                hook.Remove("SetupWorldFog", "NUKEDEFUSAL.NuclearFog")
                return true
            end
            if MutinyBackrooms and MutinyBackrooms.Client and MutinyBackrooms.Client.active then return end

            local intensity = 1
            if elapsed < 10 then
                intensity = elapsed / 10
            elseif elapsed > duration - 10 then
                intensity = (duration - elapsed) / 10
            end

            render.FogMode(MATERIAL_FOG_LINEAR)
            render.FogStart(fogStart * (1 - intensity * 0.5))
            render.FogEnd(fogEnd * (1 - intensity * 0.3))
            render.FogMaxDensity(fogDensity * intensity)

            local pulse = math.sin(CurTime() * 0.3) * 0.5 + 0.5
            local r = 200 + 55 * pulse
            local g = 140 + 30 * pulse
            local b = 80
            render.FogColor(r, g, b)

            return true
        end)

        hook.Add("SetupSkyboxFog", "NUKEDEFUSAL.NuclearSkyboxFog", function(scale)
            local elapsed = CurTime() - startTime
            if elapsed > duration then
                hook.Remove("SetupSkyboxFog", "NUKEDEFUSAL.NuclearSkyboxFog")
                return true
            end

            render.FogMode(MATERIAL_FOG_LINEAR)
            render.FogStart(0)
            render.FogEnd(1000 * scale)
            render.FogMaxDensity(1)
            render.FogColor(220, 150, 80)

            return true
        end)
    end)

    hook.Add("PostDrawSkyBox", "NUKEDEFUSAL.NuclearSkyOverride", function()
        local elapsed = CurTime() - startTime
        if elapsed > duration then
            hook.Remove("PostDrawSkyBox", "NUKEDEFUSAL.NuclearSkyOverride")
            return
        end

        local intensity = 1
        if elapsed < 5 then
            intensity = elapsed / 5
        elseif elapsed > duration - 10 then
            intensity = (duration - elapsed) / 10
        end

        local ct = CurTime()

        cam.Start3D(Vector(0, 0, 0), EyeAngles())
            render.SetMaterial(NUKE_SKY_MAT)

            local quadColor = NUKE_SKY_QUAD_COLOR
            local quadAlpha = 200 * intensity
            for k = 1, #NUKE_SKY_QUADS do
                local q = NUKE_SKY_QUADS[k]
                quadColor.r = 200 + 55 * math_sin(ct * 0.2 + q.i)
                quadColor.g = 120 + 30 * math_sin(ct * 0.3 + q.j)
                quadColor.a = quadAlpha
                render.DrawQuad(q.v1, q.v2, q.v2s, q.v1s, quadColor)
            end

            render.SetMaterial(NUKE_SMOKE_MAT)

            local spriteColor = NUKE_SKY_SPRITE_COLOR
            local spritePos = NUKE_SKY_SPRITE_POS
            local spriteAlpha = 150 * intensity
            local ctAng = ct * 0.02
            local ctH = ct * 0.1
            local ctR = ct * 0.5
            for k = 1, #NUKE_SKY_SPRITES do
                local s = NUKE_SKY_SPRITES[k]
                local ang = s.angBase + ctAng
                spritePos.x = math_cos(ang) * s.radius
                spritePos.y = math_sin(ang) * s.radius
                spritePos.z = 800 + math_sin(s.hPhase + ctH) * 300
                spriteColor.r = 140 + math_sin(s.rPhase + ctR) * 40
                spriteColor.g = s.g
                spriteColor.a = spriteAlpha
                render.DrawSprite(spritePos, s.size, s.size, spriteColor)
            end
        cam.End3D()
    end)

    hook.Add("Think", "NUKEDEFUSAL.NuclearLighting", function()
        local elapsed = CurTime() - startTime
        if elapsed > duration then
            hook.Remove("Think", "NUKEDEFUSAL.NuclearLighting")
            return
        end

        local intensity = 1
        if elapsed < 5 then
            intensity = elapsed / 5
        elseif elapsed > duration - 10 then
            intensity = (duration - elapsed) / 10
        end

        local pulse = math.sin(CurTime() * 2) * 0.2 + 0.8
        local r = 0.9 * pulse
        local g = 0.5 * pulse
        local b = 0.3

        render.SetLightingOrigin(EntGetPos(LocalPlayer()))
        render.ResetModelLighting(r * intensity, g * intensity, b * intensity)
        render.SetColorModulation(1, 0.7, 0.5)
    end)

    hook.Add("PreDrawSkyBox", "NUKEDEFUSAL.DarkenSky", function()
        local elapsed = CurTime() - startTime
        if elapsed > duration then
            hook.Remove("PreDrawSkyBox", "NUKEDEFUSAL.DarkenSky")
            return
        end

        render.OverrideDepthEnable(true, false)
        cam.Start3D(Vector(0, 0, 0), EyeAngles())
            render.SetMaterial(Material("models/debug/debugwhite"))
            render.DrawBox(Vector(0, 0, 0), Angle(0, 0, 0), Vector(-20000, -20000, -20000), Vector(20000, 20000, 20000), Color(20, 15, 10, 200))
        cam.End3D()
        render.OverrideDepthEnable(false, false)
    end)
end

function NUKEDEFUSAL:CreateNuclearAtmosphere()
    local emitter = ParticleEmitter(EntGetPos(LocalPlayer()))
    if not emitter then return end

    timer.Create("NUKEDEFUSAL.AshEffect", 0.1, 1200, function()
        if not IsValid(emitter) then
            timer.Remove("NUKEDEFUSAL.AshEffect")
            return
        end

        local ply = LocalPlayer()
        for i = 1, 8 do
            local pos = EntGetPos(ply) + Vector(math.random(-2000, 2000), math.random(-2000, 2000), math.random(0, 1000))
            local particle = emitter:Add("particle/snow", pos)

            if particle then
                particle:SetVelocity(Vector(math.random(-100, 100), math.random(-100, 100), math.random(-150, -50)))
                particle:SetDieTime(math.Rand(8, 15))
                particle:SetStartAlpha(150)
                particle:SetEndAlpha(0)
                particle:SetStartSize(math.random(3, 8))
                particle:SetEndSize(math.random(8, 15))
                particle:SetColor(70, 65, 60)
                particle:SetGravity(Vector(0, 0, -80))
                particle:SetCollide(true)
                particle:SetBounce(0.2)
            end
        end
    end)

    timer.Create("NUKEDEFUSAL.RadioactiveParticles", 0.3, 400, function()
        if not IsValid(emitter) then
            timer.Remove("NUKEDEFUSAL.RadioactiveParticles")
            return
        end

        local ply = LocalPlayer()
        for i = 1, 15 do
            local pos = EntGetPos(ply) + Vector(math.random(-3000, 3000), math.random(-3000, 3000), math.random(100, 2000))
            local particle = emitter:Add("sprites/light_glow02_add", pos)

            if particle then
                particle:SetVelocity(VectorRand() * 100)
                particle:SetDieTime(math.Rand(5, 10))
                particle:SetStartAlpha(150)
                particle:SetEndAlpha(0)
                particle:SetStartSize(math.random(10, 25))
                particle:SetEndSize(0)
                particle:SetColor(255, 180, 80)
                particle:SetGravity(Vector(0, 0, -20))
                particle:SetAirResistance(100)
            end
        end
    end)

    timer.Simple(125, function()
        if IsValid(emitter) then
            emitter:Finish()
        end
    end)

    timer.Simple(3, function()
        local fog = vgui.Create("DPanel")
        fog:SetSize(ScrW(), ScrH())
        fog:SetPos(0, 0)
        fog:SetMouseInputEnabled(false)
        fog.StartTime = CurTime()

        function fog:Paint(w, h)
            local elapsed = CurTime() - self.StartTime
            if elapsed > 117 then
                self:Remove()
                return
            end

            local alpha = math.min(elapsed / 10, 1) * 50
            if elapsed > 107 then
                alpha = alpha * (1 - (elapsed - 107) / 10)
            end

            local pulse = math.sin(CurTime() * 0.2) * 10
            surface.SetDrawColor(120, 90, 60, alpha + pulse)
            surface.DrawRect(0, 0, w, h)
        end
    end)

    timer.Simple(30, function()
        surface.PlaySound("ambient/alarms/citadel_alert_loop2.wav")
    end)

    timer.Create("NUKEDEFUSAL.Interference", 5, 40, function()
        if math.random() > 0.5 then
            local static = vgui.Create("DPanel")
            static:SetSize(ScrW(), ScrH())
            static:SetPos(0, 0)
            static:SetMouseInputEnabled(false)
            static.StartTime = CurTime()

            function static:Paint(w, h)
                local elapsed = CurTime() - self.StartTime
                if elapsed > 0.03 then
                    self:Remove()
                    return
                end

                for i = 1, 5 do
                    local y = math.random(0, h)
                    local alpha = math.random(10, 30)
                    surface.SetDrawColor(255, 255, 255, alpha)
                    surface.DrawLine(0, y, w, y)
                end
            end
        end
    end)
end

local N = NUKEDEFUSAL
local TV = N.TV or {}
N.TV = TV

if TV.Halt then pcall(TV.Halt) end

hook.Remove("PostDrawTranslucentRenderables", "NUKEDEFUSAL.TVBlips")

TV.broken = nil
TV.rendering = false
TV.S = nil
TV.look = "thermal"

local TV_LEN = 30
local WIDE_END, POD_END, BAY_END = 8.6, 18.4, 23.4
local CUT = 0.22
local CUTS = { WIDE_END, POD_END, BAY_END }
local DOORS_AT, DOORS_DONE, RELEASE = 18.9, 20.1, 20.8
local ALT = 5200
local SPEED = 300
local LEAD = 1800
local OUT_LEN, ABORT_LEN, STOP_LEN = 1.8, 2.6, 0.6
local FEED_FPS = 24
local RT_W, RT_H = 1280, 720
local OFF_FLAG = "NUKEDEFUSAL.TVOff"
local CITY = Vector(0, -3000, 0)
local UP = Vector(0, 0, 1)
local BOMB_MODELS = { "models/failure/mk6/mk6.mdl", "models/props_phx/ww2bomb.mdl" }
local DOOR_MODEL = "models/props_phx/construct/metal_plate2x4.mdl"
local DOOR_W = 95.4
local DOOR_Z = 125
local BOMB_Z = 101
local BOMB_SCALE = Vector(0.75, 0.75, 0.75)
local BAY_FOV = 70
local NOSE_YAW = 0

local LOOKS = {
    thermal = {
        bright = true,
        hot = true,
        label = "WHOT",
        haze = { 112, 114, 118 },
        fogStart = 2400,
        fogEnd = 15000,
        fogMax = 0.8,
        grade = {
            ["$pp_colour_addr"] = 0,
            ["$pp_colour_addg"] = 0,
            ["$pp_colour_addb"] = 0,
            ["$pp_colour_brightness"] = -0.04,
            ["$pp_colour_contrast"] = 1.5,
            ["$pp_colour_colour"] = 0,
            ["$pp_colour_mulr"] = 0,
            ["$pp_colour_mulg"] = 0,
            ["$pp_colour_mulb"] = 0,
        },
    },
    lowlight = {
        bright = false,
        hot = false,
        label = "TV",
        haze = { 26, 30, 28 },
        fogStart = 3000,
        fogEnd = 16000,
        fogMax = 0.65,
        grade = {
            ["$pp_colour_addr"] = 0,
            ["$pp_colour_addg"] = 0.015,
            ["$pp_colour_addb"] = 0,
            ["$pp_colour_brightness"] = 0.07,
            ["$pp_colour_contrast"] = 2.3,
            ["$pp_colour_colour"] = 0.12,
            ["$pp_colour_mulr"] = 0,
            ["$pp_colour_mulg"] = 0,
            ["$pp_colour_mulb"] = 0,
        },
    },
}

local TV_GLOW = Material("sprites/light_glow02_add")
local HOT = Material("models/debug/debugwhite")
local EDGE_L = Material("vgui/gradient-l")
local EDGE_R = Material("vgui/gradient-r")
local EDGE_U = Material("vgui/gradient-u")
local EDGE_D = Material("vgui/gradient-d")
local NOISE = CreateMaterial("mutiny_nuke_tv_noise", "UnlitGeneric", { ["$basetexture"] = "effects/security_noise2", ["$vertexcolor"] = "1", ["$vertexalpha"] = "1", ["$ignorez"] = "1" })

local tvWhite = Color(255, 255, 255)
local tvRed = Color(255, 72, 56)
local tvTone = Color(255, 255, 255, 255)
local tvShade = Color(0, 0, 0, 255)

local view = { x = 0, y = 0, w = RT_W, h = RT_H, drawviewmodel = false, drawhud = false, drawmonitors = false, dopostprocess = false, bloomtone = false, znear = 6, zfar = 30000 }

local function Smooth(a, b, x)
    local k = math.Clamp((x - a) / (b - a), 0, 1)
    return k * k * (3 - 2 * k)
end

local function Hash(a, b)
    local x = math.sin(a * 12.9898 + (b or 0) * 78.233) * 43758.5453
    return x - math.floor(x)
end

function TV.Fail(err)
    if TV.broken then return end

    TV.broken = tostring(err)
    TV.rendering = false
    ErrorNoHalt("[NukeDefusal] tv: " .. TV.broken .. "\n")
end

local function Look()
    return LOOKS[TV.look] or LOOKS.thermal
end

local function Targets()
    if TV.scene then return end

    TV.scene = GetRenderTargetEx("mutiny_nuke_tv2_scene", RT_W, RT_H, RT_SIZE_LITERAL, MATERIAL_RT_DEPTH_SEPARATE, bit.bor(4, 8), 0, IMAGE_FORMAT_RGBA8888)
    TV.graded = GetRenderTargetEx("mutiny_nuke_tv2_graded", RT_W, RT_H, RT_SIZE_LITERAL, MATERIAL_RT_DEPTH_NONE, bit.bor(4, 8), 0, IMAGE_FORMAT_RGBA8888)
    TV.gradeMat = CreateMaterial("mutiny_nuke_tv2_grade", "g_colourmodify", { ["$fbtexture"] = TV.scene:GetName(), ["$ignorez"] = "1" })
    TV.feedMat = CreateMaterial("mutiny_nuke_tv2_feed", "UnlitGeneric", { ["$basetexture"] = TV.graded:GetName(), ["$vertexcolor"] = "1", ["$vertexalpha"] = "1", ["$ignorez"] = "1" })
end

local function PlanePos(S, t, out)
    local d = LEAD + SPEED * (RELEASE - t)
    out:SetUnpacked(S.site.x + S.away.x * d, S.site.y + S.away.y * d, S.alt)
    return out
end

local function BombPos(S, t, out)
    local u = math.Clamp((t - RELEASE) / (TV_LEN - RELEASE), 0, 1)
    local d = LEAD * (1 - u)
    local drop = S.fall * u ^ 1.4
    out:SetUnpacked(S.site.x + S.away.x * d, S.site.y + S.away.y * d, S.alt - BOMB_Z - drop)
    return out, u
end

local function Aim(v, target, dp, dy, roll)
    local a = (target - v.origin):Angle()
    v.angles:SetUnpacked(a.p + dp, a.y + dy, roll)
end

local function Shot(S, t, v)
    local P = PlanePos(S, t, S.plane)
    local frame = math.floor(t * FEED_FPS)

    if t < WIDE_END then
        local k = Smooth(0, WIDE_END, t)
        v.kind = "wide"
        v.origin:SetUnpacked(P.x + S.fwd.x * 40, P.y + S.fwd.y * 40, P.z - 30)
        S.aim:SetUnpacked(S.site.x + S.fwd.x * 900 * (1 - k), S.site.y + S.fwd.y * 900 * (1 - k), S.site.z)
        Aim(v, S.aim, math.sin(t * 0.7) * 0.5, math.sin(t * 0.43) * 0.7, math.sin(t * 0.5) * 2.4)
        v.fov = Lerp(k, 64, 52)
    elseif t < POD_END then
        local k = Smooth(WIDE_END + 0.6, POD_END - 0.8, t)
        v.kind = "pod"
        v.origin:SetUnpacked(P.x, P.y, P.z - 25)
        S.aim:SetUnpacked(S.site.x + math.cos(t * 0.6) * 30 * (1 - k), S.site.y + math.sin(t * 0.5) * 30 * (1 - k), S.site.z + 20)
        Aim(v, S.aim, (Hash(frame, 1) - 0.5) * 0.04, (Hash(frame, 2) - 0.5) * 0.04, 0)
        v.fov = Lerp(k, 15, 5.5)
    elseif t < BAY_END then
        local buzz = t >= RELEASE and t < RELEASE + 0.4 and 1.4 or 0.35
        v.kind = "bay"
        v.origin:SetUnpacked(P.x + (Hash(frame, 3) - 0.5) * buzz, P.y + (Hash(frame, 4) - 0.5) * buzz, P.z + (Hash(frame, 5) - 0.5) * buzz)
        v.angles:SetUnpacked(90, S.yaw, 0)
        v.fov = BAY_FOV
    else
        local B, u = BombPos(S, t, S.bomb3)
        local shake = 0.08 + 0.7 * u * u
        v.kind = "drop"
        v.origin:SetUnpacked(B.x, B.y, B.z)
        Aim(v, S.site, math.sin(t * 3.1) * 0.9 * (1 - u) + (Hash(frame, 6) - 0.5) * shake, math.sin(t * 2.3) * 1.3 * (1 - u) + (Hash(frame, 7) - 0.5) * shake, math.sin(t * 1.1) * 5)
        v.fov = 52
        v.u = u
    end

    return v
end

local function Project(v, p, w, h)
    local d = p - v.origin
    local f, r, u = v.angles:Forward(), v.angles:Right(), v.angles:Up()
    local z = d:Dot(f)
    if z <= 1 then return end

    local tv = math.tan(math.rad(v.fov) * 0.5) * 0.75
    local th = tv * w / h

    return 0.5 + d:Dot(r) / z / (2 * th), 0.5 - d:Dot(u) / z / (2 * tv)
end

local function DrawBay(S, t, v)
    local O = v.origin
    local F, R = S.fwd, S.right
    local open = Smooth(DOORS_AT, DOORS_DONE, t)

    render.ClearDepth()
    cam.Start3D(O, v.angles, BAY_FOV, 0, 0, RT_W, RT_H, 2, 8000)
    render.SuppressEngineLighting(true)
    render.SetColorModulation(1, 1, 1)
    render.SetBlend(1)

    local lamp = 0.1 + 0.32 * open
    local side = 0.06 + 0.55 * open
    render.ResetModelLighting(0.04, 0.04, 0.04)
    render.SetModelLighting(BOX_TOP, lamp, lamp, lamp)
    render.SetModelLighting(BOX_BOTTOM, 0.12 + 1.1 * open, 0.12 + 1.1 * open, 0.12 + 1.1 * open)
    render.SetModelLighting(BOX_LEFT, side, side, side)
    render.SetModelLighting(BOX_RIGHT, side, side, side)
    render.SetModelLighting(BOX_FRONT, side * 0.7, side * 0.7, side * 0.7)
    render.SetModelLighting(BOX_BACK, side * 0.7, side * 0.7, side * 0.7)

    local a = math.rad(104 * open)
    local ca, sa = math.cos(a), math.sin(a)

    for i, s in ipairs({ -1, 1 }) do
        local door = S.doors[i]

        if IsValid(door) then
            local d = R * (-s * ca) - UP * sa
            local n = UP * ca - R * (s * sa)
            local hinge = O + R * (s * DOOR_W) - UP * DOOR_Z
            door:SetPos(hinge + d * (DOOR_W * 0.5))
            door:SetAngles(d:AngleEx(n))
            door:SetupBones()
            door:DrawModel()
        end
    end

    local bomb = S.bomb

    if IsValid(bomb) then
        local pos
        local tilt, swing = 0, 0

        if t < RELEASE then
            pos = O - UP * BOMB_Z + F * (math.sin(t * 4.1) * 0.4)
        else
            local u
            pos, u = BombPos(S, t, S.bomb3)
            local fall = t - RELEASE
            tilt = math.min(fall * 9, 40)
            swing = math.sin(fall * 2.4) * (2 + fall * 3)
        end

        bomb:SetPos(pos)
        bomb:SetAngles(Angle(tilt, S.yaw + NOSE_YAW + swing, math.sin(t * 1.7) * 2))
        bomb:SetupBones()
        bomb:DrawModel()
    end

    render.SuppressEngineLighting(false)
    cam.End3D()
end

local function Grade(look)
    render.PushRenderTarget(TV.graded)

    for key, value in pairs(look.grade) do
        TV.gradeMat:SetFloat(key, value)
    end

    render.SetMaterial(TV.gradeMat)
    render.DrawScreenQuad()
    render.PopRenderTarget()
end

function TV.RenderFrame(S, t)
    Targets()

    local look = Look()
    local v = Shot(S, t, S.view)

    view.origin, view.angles, view.fov = v.origin, v.angles, v.fov
    view.zfar = look.fogEnd + 1500
    TV.fog = look
    TV.hot = look.hot

    render.SetShadowsDisabled(true)
    render.PushFlashlightMode(false)
    render.PushRenderTarget(TV.scene)
    render.Clear(look.haze[1], look.haze[2], look.haze[3], 255, true, true)

    if look.bright then render.SetLightingMode(1) end

    TV.rendering = true
    local ok, err = pcall(render.RenderView, view)
    TV.rendering = false
    render.SetLightingMode(0)
    render.MaterialOverride()

    if ok and v.kind == "bay" then
        ok, err = pcall(DrawBay, S, t, v)
        render.SuppressEngineLighting(false)
    end

    render.PopRenderTarget()
    render.PopFlashlightMode()
    render.SetShadowsDisabled(false)

    if not ok then error(err, 0) end

    Grade(look)
    S.frames = S.frames + 1
end

local function HotBodies()
    render.MaterialOverride(HOT)
    render.SuppressEngineLighting(true)
    render.SetColorModulation(1, 1, 1)

    for _, ply in ipairs(player.GetAll()) do
        if IsValid(ply) and ply:Alive() and not ply:IsDormant() and not ply:GetNoDraw() then
            ply:DrawModel()
        end
    end

    render.SuppressEngineLighting(false)
    render.MaterialOverride()
end

hook.Add("PostDrawOpaqueRenderables", "NUKEDEFUSAL.TVHot", function(depth, sky)
    if not TV.rendering or not TV.hot or depth or sky then return end

    local ok, err = pcall(HotBodies)

    if not ok then
        render.SuppressEngineLighting(false)
        render.MaterialOverride()
        TV.Fail(err)
    end
end)

hook.Add("ShouldDrawLocalPlayer", "NUKEDEFUSAL.TV", function()
    if TV.rendering then return true end
end)

hook.Add("PreDrawSkyBox", "NUKEDEFUSAL.TV", function()
    if TV.rendering then return true end
end)

hook.Add("SetupWorldFog", "NUKEDEFUSAL.TV", function()
    if not TV.rendering then return end

    local f = TV.fog

    if f then
        render.FogMode(MATERIAL_FOG_LINEAR)
        render.FogStart(f.fogStart)
        render.FogEnd(f.fogEnd)
        render.FogMaxDensity(f.fogMax)
        render.FogColor(f.haze[1], f.haze[2], f.haze[3])
    else
        render.FogMode(MATERIAL_FOG_NONE)
    end

    return true
end)

hook.Add("SetupSkyboxFog", "NUKEDEFUSAL.TV", function()
    if TV.rendering then
        render.FogMode(MATERIAL_FOG_NONE)
        return true
    end
end)

local function StaticAt(t)
    local static = 0
    if t < 0.4 then static = 1 - t / 0.4 end

    for _, at in ipairs(CUTS) do
        if t >= at and t < at + CUT then static = 1 end
    end

    return static
end

hook.Add("PostRender", "NUKEDEFUSAL.TV", function()
    local S = TV.S
    if not S or TV.broken or S.impactAt or S.abortAt then return end
    if gui.IsGameUIVisible() then return end

    local real = RealTime()
    local fps = N.UI.Flashy() and FEED_FPS or FEED_FPS * 0.5
    if real < (S.nextFrame or 0) - 0.009 then return end

    local t = CurTime() - S.start
    if t >= TV_LEN or StaticAt(t) >= 1 then return end

    S.nextFrame = real + 1 / fps

    local ok, err = pcall(TV.RenderFrame, S, math.max(t, 0))
    if not ok then TV.Fail(err) end
end)

local fontsMade = {}

local function Font(px, bold)
    px = math.max(9, math.Round(px))
    local name = "MutinyNuke.TV2." .. px .. (bold and "b" or "")

    if not fontsMade[name] then
        fontsMade[name] = true
        surface.CreateFont(name, { font = "Roboto Condensed", size = px, weight = bold and 700 or 500, antialias = true, extended = true })
    end

    return name
end

local function Text(str, font, x, y, a, ax, ay, col)
    col = col or tvWhite
    tvShade.a = 170 * a
    draw.SimpleText(str, font, x + 1, y + 1, tvShade, ax, ay)
    tvTone.r, tvTone.g, tvTone.b, tvTone.a = col.r, col.g, col.b, 255 * a
    draw.SimpleText(str, font, x, y, tvTone, ax, ay)
end

local function Noise(x, y, w, h, alpha, scale)
    surface.SetMaterial(NOISE)
    surface.SetDrawColor(255, 255, 255, alpha)

    local u, v = math.random(), math.random()
    surface.DrawTexturedRectUV(x, y, w, h, u, v, u + w / (256 * scale), v + h / (256 * scale))
end

local function Static(x, y, w, h, a)
    if a <= 0 then return end
    if not N.UI.Flashy() then a = a * 0.5 end

    surface.SetDrawColor(0, 0, 0, 255 * math.min(1, a * 1.4))
    surface.DrawRect(x, y, w, h)
    Noise(x, y, w, h, 255 * a, 0.8)

    local band = (RealTime() * 0.7) % 1
    surface.SetDrawColor(255, 255, 255, 30 * a)
    surface.DrawRect(x, y + band * h, w, h * 0.06)
end

local function Scanlines(x, y, w, h)
    local step = math.max(2, math.Round(h / 180))
    surface.SetDrawColor(0, 0, 0, 26)

    for yy = y, y + h, step do
        surface.DrawRect(x, yy, w, 1)
    end
end

local function Vignette(x, y, w, h)
    local bw, bh = math.Round(w * 0.16), math.Round(h * 0.2)
    surface.SetDrawColor(0, 0, 0, 130)
    surface.SetMaterial(EDGE_L)
    surface.DrawTexturedRect(x, y, bw, h)
    surface.SetMaterial(EDGE_R)
    surface.DrawTexturedRect(x + w - bw, y, bw, h)
    surface.SetMaterial(EDGE_U)
    surface.DrawTexturedRect(x, y, w, bh)
    surface.SetMaterial(EDGE_D)
    surface.DrawTexturedRect(x, y + h - bh, w, bh)
end

local function Glitch(S, x, y, w, h, mat)
    local amount = 0

    if S.abortAt then
        amount = 1
    elseif S.jam and S.jam() then
        amount = 0.5
    end

    local slot = math.floor(RealTime() * 18)
    if amount <= 0 and Hash(slot, 3) > 0.988 then amount = 0.35 end
    if amount <= 0 then return end
    if not N.UI.Flashy() then amount = amount * 0.5 end

    surface.SetMaterial(mat)
    surface.SetDrawColor(255, 255, 255, 255)

    for i = 1, math.ceil(4 * amount) do
        local v0 = Hash(slot, i * 5)
        local bh = 0.01 + 0.05 * Hash(slot, i * 7)
        local shift = (Hash(slot, i * 11) - 0.5) * 0.1 * amount
        surface.DrawTexturedRectUV(x + shift * w, y + v0 * h, w, bh * h, 0, v0, 1, v0 + bh)
    end
end

local function Corners(x, y, w, h, len, th)
    surface.DrawRect(x, y, len, th)
    surface.DrawRect(x, y, th, len)
    surface.DrawRect(x + w - len, y, len, th)
    surface.DrawRect(x + w - th, y, th, len)
    surface.DrawRect(x, y + h - th, len, th)
    surface.DrawRect(x, y + h - len, th, len)
    surface.DrawRect(x + w - len, y + h - th, len, th)
    surface.DrawRect(x + w - th, y + h - len, th, len)
end

local function Overlay(S, v, t, now, x, y, w, h)
    local k = h / 360
    local th = math.max(1, math.Round(k))
    local m = math.Round(12 * k)
    local look = Look()
    local small, mid, big = Font(10 * k), Font(11.5 * k), Font(14 * k, true)
    local cx, cy = x + w * 0.5, y + h * 0.5
    local left = math.max(0, TV_LEN - t)

    surface.SetDrawColor(255, 255, 255, 190)
    Corners(x + m, y + m, w - 2 * m, h - 2 * m, math.Round(16 * k), th)

    local mode
    if v.kind == "wide" then
        mode = look.label .. "  WFOV"
    elseif v.kind == "pod" then
        mode = look.label .. "  NFOV  " .. string.format("%.1fX", 64 / v.fov)
    elseif v.kind == "bay" then
        mode = "BAY CAM 2"
    else
        mode = "WPN  SEEKER"
    end

    local tx, ty = x + m * 2, y + m * 2
    local rx = x + w - m * 2
    local by = y + h - m * 2
    Text(mode, mid, tx, ty, 0.95, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

    local height = math.max(0, v.origin.z - S.site.z)
    Text("ALT " .. string.Comma(math.floor(height * 6 / 10) * 10), mid, rx, ty, 0.95, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)

    if v.kind == "drop" then
        local vs = S.fall * (0.08 + 1.84 * (v.u or 0)) / (TV_LEN - RELEASE) * 6 * 0.6
        Text("VS -" .. string.Comma(math.floor(vs / 10) * 10), small, rx, ty + 15 * k, 0.8, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
    else
        Text("GS " .. math.floor(410 + math.sin(t * 0.9) * 3), small, rx, ty + 15 * k, 0.8, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
    end

    if S.name ~= "" then
        Text("TGT  " .. string.upper(S.name), small, tx, by, 0.85, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
    end

    Text(string.format("IMPACT %d:%04.1f", math.floor(left / 60), left % 60), big, rx, by, 1, TEXT_ALIGN_RIGHT, TEXT_ALIGN_BOTTOM)

    if S.jam and S.jam() and (now % 0.6) < 0.4 then
        Text("INTERFERENCE", small, cx, ty, 1, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP, tvRed)
    end

    local px, py = Project(v, S.site, w, h)
    local sx, sy = px and x + px * w, py and y + py * h

    if v.kind == "wide" then
        local g, l = 4 * k, 8 * k
        surface.SetDrawColor(255, 255, 255, 200)
        surface.DrawRect(cx - g - l, cy - th * 0.5, l, th)
        surface.DrawRect(cx + g, cy - th * 0.5, l, th)
        surface.DrawRect(cx - th * 0.5, cy - g - l, th, l)
        surface.DrawRect(cx - th * 0.5, cy + g, th, l)

        if sx and sx > x + m and sx < x + w - m and sy > y + m and sy < y + h - m then
            local s = 7 * k
            surface.SetDrawColor(255, 255, 255, 230)
            surface.DrawLine(sx, sy - s, sx + s, sy)
            surface.DrawLine(sx + s, sy, sx, sy + s)
            surface.DrawLine(sx, sy + s, sx - s, sy)
            surface.DrawLine(sx - s, sy, sx, sy - s)
            Text("TGT", small, sx + s + 4 * k, sy, 0.9, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    elseif v.kind == "pod" then
        local g = 26 * k
        surface.SetDrawColor(255, 255, 255, 150)
        surface.DrawRect(x + m * 3, cy - th * 0.5, cx - g - x - m * 3, th)
        surface.DrawRect(cx + g, cy - th * 0.5, x + w - m * 3 - cx - g, th)
        surface.DrawRect(cx - th * 0.5, y + m * 3, th, cy - g - y - m * 3)
        surface.DrawRect(cx - th * 0.5, cy + g, th, y + h - m * 3 - cy - g)

        if sx then
            local s, tick = 18 * k, 6 * k
            surface.SetDrawColor(255, 255, 255, 235)
            Corners(sx - s, sy - s, s * 2, s * 2, tick, th)

            if (now % 0.8) < 0.55 then
                Text("TRK", small, sx, sy + s + 3 * k, 0.9, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
            end
        end
    elseif v.kind == "bay" then
        local status = t < DOORS_AT and "DOORS CLOSED" or (t < RELEASE and "DOORS OPEN" or "WEAPON AWAY")
        local a = (t >= RELEASE and (now % 0.5) > 0.25) and 0.35 or 0.95
        Text(status, mid, cx, by, a, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)
    else
        local s, tick = 14 * k, 5 * k
        surface.SetDrawColor(255, 255, 255, 220)
        Corners(cx - s, cy - s, s * 2, s * 2, tick, th)
        surface.DrawRect(cx - th * 0.5, cy - th * 0.5, th, th)
    end
end

local function ImpactFx(S, e, x, y, w, h, k)
    if e < 0.14 then
        if N.UI.Flashy() then
            surface.SetDrawColor(255, 255, 255, 255)
        else
            surface.SetDrawColor(0, 0, 0, 255)
        end

        surface.DrawRect(x, y, w, h)
        return
    end

    Static(x, y, w, h, 1)

    local a = 1 - math.Clamp((e - (OUT_LEN - 0.35)) / 0.35, 0, 1)
    Text("NO SIGNAL", Font(20 * k, true), x + w * 0.5, y + h * 0.5, a, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

local function Aborted(S, e, x, y, w, h, k)
    if S.abortKind ~= "defused" then
        Static(x, y, w, h, 0.4 + 0.6 * math.Clamp(e / 0.2, 0, 1))
        return
    end

    Static(x, y, w, h, 0.3 + 0.7 * Smooth(ABORT_LEN - 0.7, ABORT_LEN, e))

    local a = 1 - Smooth(ABORT_LEN - 0.5, ABORT_LEN, e)
    Text("STRIKE ABORTED", Font(20 * k, true), x + w * 0.5, y + h * 0.5, a, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)
    Text("The device was defused", Font(11.5 * k), x + w * 0.5, y + h * 0.5 + 4 * k, a * 0.9, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
end

function TV.PaintFrame(S, t, now, x, y, w, h)
    local k = h / 360
    local static = StaticAt(t)

    surface.SetDrawColor(6, 7, 8, 255)
    surface.DrawRect(x, y, w, h)

    if S.frames > 0 and TV.feedMat then
        local dim = S.abortAt and 140 or 255
        surface.SetMaterial(TV.feedMat)
        surface.SetDrawColor(dim, dim, dim, 255)
        surface.DrawTexturedRect(x, y, w, h)
        Glitch(S, x, y, w, h, TV.feedMat)
    else
        static = 1
    end

    Noise(x, y, w, h, 24, 1.4)
    Scanlines(x, y, w, h)
    Vignette(x, y, w, h)
    Static(x, y, w, h, static)

    if S.impactAt then
        ImpactFx(S, now - S.impactAt, x, y, w, h, k)
    elseif S.abortAt then
        Aborted(S, now - S.abortAt, x, y, w, h, k)
    elseif static < 1 then
        Overlay(S, Shot(S, math.min(t, TV_LEN - 0.001), S.paint), t, now, x, y, w, h)
    end
end

local function InsetRect(sw, sh)
    local w = math.Round(sw * 0.3)
    local h = math.Round(w * 9 / 16)
    local ss = sh / 1080
    local right, top = sw - math.Round(24 * ss), math.Round(120 * ss)
    local slot = MutinyHUD and MutinyHUD.Get and MutinyHUD.Get("xenin.pip")

    if slot and slot.w and slot.w > 0 then
        right = math.Clamp(slot.x + slot.w, w, sw)
        top = math.Clamp(slot.y, 0, sh - h)
    end

    return right - w, top, w, h
end

local function PaintFeed()
    local S = TV.S
    if not S then return end

    local now = CurTime()
    local t = now - S.start
    local x, y, w, h = InsetRect(ScrW(), ScrH())
    local e = S.mix * S.mix * (3 - 2 * S.mix)
    local slide = math.Round((1 - e) * (w * 0.15))

    x = x + slide

    surface.SetDrawColor(0, 0, 0, 150 * e)
    surface.DrawRect(x - 2, y - 2, w + 4, h + 4)

    render.SetScissorRect(x, y, x + w, y + h, true)
    TV.PaintFrame(S, math.max(t, 0), now, x, y, w, h)
    render.SetScissorRect(0, 0, 0, 0, false)

    surface.SetDrawColor(255, 255, 255, 40 * e)
    surface.DrawOutlinedRect(x, y, w, h)
end

local function MakePanel()
    local panel = vgui.Create("DPanel")
    panel:SetPos(0, 0)
    panel:SetSize(ScrW(), ScrH())
    panel:SetZPos(9000)
    panel:SetMouseInputEnabled(false)
    panel:SetKeyboardInputEnabled(false)

    function panel:Paint()
        if TV.broken then return end

        local ok, err = pcall(PaintFeed)

        if not ok then
            render.SetScissorRect(0, 0, 0, 0, false)
            TV.Fail(err)
        end
    end

    return panel
end

local function Loop(S, key, path, volume, pitch)
    local ply = LocalPlayer()
    if not IsValid(ply) or S.loops[key] then return end

    local patch = CreateSound(ply, path)
    if patch then
        patch:PlayEx(volume, pitch)
        S.loops[key] = patch
    end
end

local function StopLoops(S)
    for key, patch in pairs(S.loops) do
        patch:Stop()
        S.loops[key] = nil
    end
end

local function Play(S, path, volume, pitch)
    if N.UI and N.UI.Play then N.UI.Play(path, volume * S.vol, pitch) end
end

local function Chatter()
    return "ambient/levels/prison/radio_random" .. math.random(1, 15) .. ".wav"
end

local function Cues(S)
    return {
        { at = 0, fn = function() Play(S, "npc/overwatch/radiovoice/on3.wav", 0.6, 100) end },
        { at = 0.2, fn = function() Loop(S, "wind", "ambient/levels/canals/windmill_wind_loop1.wav", 0.12 * S.vol, 80) end },
        { at = 1.1, fn = function() Play(S, Chatter(), 0.26, 100) end },
        { at = WIDE_END, fn = function() Play(S, "buttons/blip1.wav", 0.18, 70) end },
        { at = 10.2, fn = function() Play(S, Chatter(), 0.22, 100) end },
        { at = POD_END, fn = function() Play(S, "buttons/blip1.wav", 0.18, 70) end },
        { at = DOORS_AT, fn = function() Play(S, "doors/heavy_metal_move1.wav", 0.55, 80) end },
        { at = DOORS_DONE, fn = function() Play(S, "doors/heavy_metal_stop1.wav", 0.6, 85) end },
        { at = RELEASE, fn = function()
            Play(S, "vehicles/crane/crane_magnet_release.wav", 0.8, 90)
            Play(S, "ambient/machines/machine1_hit1.wav", 0.6, 80)
        end },
        { at = BAY_END, fn = function()
            StopLoops(S)
            Play(S, "npc/combine_soldier/vo/off1.wav", 0.5, 100)
        end },
        { at = BAY_END + CUT, fn = function() Loop(S, "rush", "ambient/levels/canals/windmill_wind_loop1.wav", 0.2 * S.vol, 130) end },
        { at = TV_LEN - 2.7, fn = function() Play(S, "weapons/mortar/mortar_shell_incomming1.wav", 0.85, 100) end },
    }
end

local function Model(path)
    if not file.Exists(path, "GAME") then return end

    local mdl = ClientsideModel(path, RENDERGROUP_OPAQUE)

    if IsValid(mdl) then
        mdl:SetNoDraw(true)
        return mdl
    end
end

local function BombModel()
    for _, path in ipairs(BOMB_MODELS) do
        local mdl = Model(path)
        if mdl then return mdl end
    end
end

function TV.NewState(opts)
    local site = Vector(opts.site.x, opts.site.y, opts.site.z)
    local away = Vector(site.x - CITY.x, site.y - CITY.y, 0)
    if away:LengthSqr() < 1 then away = Vector(1, 0, 0) end
    away:Normalize()

    local turn = math.rad((opts.turn or math.Rand(-25, 25)))
    away:SetUnpacked(away.x * math.cos(turn) - away.y * math.sin(turn), away.x * math.sin(turn) + away.y * math.cos(turn), 0)

    local fwd = -away
    local yaw = fwd:Angle().y
    local S = {
        start = opts.impact - TV_LEN,
        site = site,
        away = away,
        fwd = fwd,
        right = Angle(0, yaw, 0):Right(),
        yaw = yaw,
        alt = site.z + ALT,
        name = opts.name or "",
        preview = opts.preview == true,
        progress = opts.progress,
        alive = opts.alive,
        detonated = opts.detonated,
        busy = opts.busy,
        jam = opts.jam,
        frames = 0,
        cue = 1,
        loops = {},
        mix = 0,
        plane = Vector(),
        bomb3 = Vector(),
        aim = Vector(),
        view = { origin = Vector(), angles = Angle(), fov = 60 },
        paint = { origin = Vector(), angles = Angle(), fov = 60 },
    }

    S.fall = S.alt - BOMB_Z - (site.z + 40)
    S.bomb = BombModel()

    if IsValid(S.bomb) then
        local m = Matrix()
        m:Scale(BOMB_SCALE)
        S.bomb:EnableMatrix("RenderMultiply", m)
    end

    S.doors = { Model(DOOR_MODEL), Model(DOOR_MODEL) }

    return S
end

function TV.DropState(S)
    if not S then return end

    StopLoops(S)

    if IsValid(S.panel) then S.panel:Remove() end
    if IsValid(S.bomb) then S.bomb:Remove() end

    for _, door in ipairs(S.doors or {}) do
        if IsValid(door) then door:Remove() end
    end
end

function TV.Halt()
    local S = TV.S
    TV.S = nil
    TV.rendering = false
    TV.DropState(S)
end

function TV.Start(opts)
    TV.Halt()

    if TV.broken or not opts.site or not opts.impact then return end
    if not N.UI or N.UI.Suppressed() then return end

    local S = TV.NewState(opts)
    local busy = S.busy and S.busy()

    S.vol = busy and 0.55 or 1
    S.cues = Cues(S)

    Targets()

    TV.S = S
    S.panel = MakePanel()
end

local function Abort(S, now, kind)
    S.abortAt = now
    S.abortKind = kind
    StopLoops(S)

    if kind == "defused" then
        Play(S, "npc/overwatch/radiovoice/off2.wav", 0.65, 100)
        Play(S, "buttons/combine_button_locked.wav", 0.5, 100)
    end
end

local function Impact(S, now)
    S.impactAt = now
    StopLoops(S)
    Play(S, "npc/overwatch/radiovoice/off4.wav", 0.75, 100)
end

local function Defused(S)
    if (S.lastProgress or 0) >= 0.98 then return true end

    local safe = N.SafePanel
    return IsValid(safe) and (safe.StartTime or 0) >= S.start
end

local function LiveCheck()
    if not N.Active or N.Detonated or N.PreviewLive or not N.EndTime then return end
    if GetGlobalBool(OFF_FLAG, false) then return end

    local left = N.EndTime - CurTime()
    if left > TV_LEN or left < 1.5 then return end
    if TV.firedFor == N.EndTime then return end
    if (N.DefusalProgress or 0) >= 1 then return end
    if not N.UI or N.UI.Suppressed() then return end

    TV.firedFor = N.EndTime

    local site = (N.ZonePing and N.ZonePing.groundPos) or (N.DefusalLocation and N.DefusalLocation.pos)
    if not site then return end

    TV.Start({
        impact = N.EndTime,
        site = site,
        name = N.SiteName or (N.DefusalLocation and N.DefusalLocation.name) or "",
        progress = function() return N.DefusalProgress or 0 end,
        alive = function() return N.Active and not N.PreviewLive end,
        detonated = function() return N.Detonated end,
        busy = function()
            local ply = LocalPlayer()
            return IsValid(ply) and (N.DefusingPlayer == ply or N:IsPlayerInZone(ply))
        end,
        jam = function() return IsValid(N.DefusingPlayer) end,
    })
end

local function Think()
    local S = TV.S

    if TV.broken then
        if S then TV.Halt() end
        return
    end

    if not S then
        LiveCheck()
        return
    end

    local now = CurTime()
    local t = now - S.start

    if N.UI.Suppressed() or (not S.preview and GetGlobalBool(OFF_FLAG, false)) then
        TV.Halt()
        return
    end

    while S.cue <= #S.cues and S.cues[S.cue].at <= t do
        local cue = S.cues[S.cue]
        S.cue = S.cue + 1

        if t - cue.at < 1.5 and not S.impactAt and not S.abortAt then
            cue.fn()
        end
    end

    local progress = S.progress and S.progress() or 0

    if not S.impactAt and not S.abortAt then
        if progress >= 1 then
            Abort(S, now, "defused")
        elseif S.alive and not S.alive() then
            Abort(S, now, Defused(S) and "defused" or "stopped")
        elseif t >= TV_LEN or (S.detonated and S.detonated()) then
            Impact(S, now)
        end
    end

    S.lastProgress = progress

    local wind = S.loops.wind
    if wind then
        wind:ChangeVolume((0.12 + 0.3 * Smooth(DOORS_AT, DOORS_DONE, t)) * S.vol, 0.2)
    end

    local rush = S.loops.rush
    if rush then
        rush:ChangeVolume((0.2 + 0.5 * Smooth(BAY_END, TV_LEN, t)) * S.vol, 0.1)
        rush:ChangePitch(130 + 70 * Smooth(BAY_END, TV_LEN, t), 0.1)
    end

    if not S.impactAt and not S.abortAt and t >= BAY_END + 0.4 and t < TV_LEN and now >= (S.nextTone or 0) then
        local u = math.Clamp((t - BAY_END) / (TV_LEN - BAY_END), 0, 1)
        S.nextTone = now + Lerp(u * u, 0.5, 0.08)
        Play(S, "buttons/blip1.wav", 0.14, 110 + math.floor(80 * u))
    end

    S.mix = math.Approach(S.mix, 1, FrameTime() / 0.35)

    if S.impactAt and now - S.impactAt > OUT_LEN then
        TV.Halt()
    elseif S.abortAt and now - S.abortAt > (S.abortKind == "defused" and ABORT_LEN or STOP_LEN) then
        TV.Halt()
    end
end

hook.Add("Think", "NUKEDEFUSAL.TV", function()
    if TV.broken and not TV.S then return end

    local ok, err = pcall(Think)

    if not ok then
        TV.Fail(err)
        pcall(TV.Halt)
    end
end)

local function NearestSite()
    if N.Active and N.DefusalLocation then
        return (N.ZonePing and N.ZonePing.groundPos) or N.DefusalLocation.pos, N.DefusalLocation.name
    end

    local ply = LocalPlayer()
    local best, name, bestDist

    for _, loc in ipairs(N:GetDefusalLocations()) do
        local d = ply:GetPos():DistToSqr(loc.pos)

        if not bestDist or d < bestDist then
            best, name, bestDist = loc.pos, loc.name, d
        end
    end

    if best then
        local tr = util.TraceLine({ start = best + Vector(0, 0, 100), endpos = best - Vector(0, 0, 1000), mask = MASK_SOLID_BRUSHONLY })
        best = tr.Hit and tr.HitPos or best
    end

    return best, name
end

local function Say(text)
    chat.AddText(tvRed, "[Nuke] ", Color(235, 235, 235), text)
end

concommand.Add("nuke_tv", function(_, _, args)
    local ply = LocalPlayer()
    if not IsValid(ply) or not ply:IsSuperAdmin() then return end

    local what = string.lower(args[1] or "")
    timer.Remove("NUKEDEFUSAL.TVPreview")

    if what == "stop" then
        if not TV.S or TV.S.preview then TV.Halt() end
        if N.StopDevicePreview then N:StopDevicePreview() end
        Say("Test stopped.")
        return
    end

    if TV.S and not TV.S.preview then
        Say("A real strike feed is playing right now.")
        return
    end

    TV.broken = nil
    TV.Halt()

    if N.StopDevicePreview then N:StopDevicePreview() end

    local site, name = NearestSite()

    if what == "feed" then
        if not site then return end

        TV.Start({ impact = CurTime() + TV_LEN, site = site, name = name, preview = true })
        Say("Strike feed playing on your screen only. nuke_tv stop ends it.")
        return
    end

    local lead = 12
    local ground = N.PreviewDevice and N:PreviewDevice(TV_LEN + lead, name)
    if not ground then return end

    local impact = CurTime() + TV_LEN + lead

    timer.Create("NUKEDEFUSAL.TVPreview", lead, 1, function()
        if not N.DevicePreview then return end

        TV.Start({
            impact = impact,
            site = ground,
            name = name or "",
            preview = true,
            progress = N.DevicePreviewProgress,
            alive = N.DevicePreviewAlive,
            busy = N.DevicePreviewBusy,
            jam = N.DevicePreviewBusy,
        })
    end)

    Say("The computer is in front of you and the strike feed starts in " .. lead .. " seconds. Hold E on it to test defusing. nuke_tv stop ends it.")
end)

