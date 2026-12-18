-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/reactor/cl_world.lua
MReactor = MReactor or {}
MReactor.UI = MReactor.UI or {}

local UI = MReactor.UI

local glowMat = Material("sprites/light_glow02_add")

local TONE = {
    idle = Color(188, 194, 202),
    ok   = Color(46, 204, 113),
    warn = Color(230, 170, 60),
    trip = Color(255, 65, 67),
}

local OH_TEXT = Color(236, 240, 241)
local OH_HIGHLIGHT = Color(76, 82, 85)
local OH_SHADOW = Color(0, 0, 0, 240)

local ohFonts = { small = "MROH.Small", std = "MROH.Standard", big = "MROH.Big" }
local ohLastH = 0

local function ohEnsure()
    if istable(TLib) and TLib.TextShadow and TLib.KeyTooltip then
        ohFonts.small, ohFonts.std, ohFonts.big = "TLib.Small", "TLib.Standard", "TLib.Big"
        return true
    end
    ohFonts.small, ohFonts.std, ohFonts.big = "MROH.Small", "MROH.Standard", "MROH.Big"
    local h = ScrH()
    if ohLastH ~= h then
        ohLastH = h
        surface.CreateFont("MROH.Small", { font = "Open Sans SemiBold", size = math.ceil(h * 0.02), weight = 600, antialias = true })
        surface.CreateFont("MROH.Standard", { font = "Open Sans SemiBold", size = math.ceil(h * 0.024), weight = 600, antialias = true })
        surface.CreateFont("MROH.Big", { font = "Open Sans Bold", size = math.ceil(h * 0.026), weight = 800, antialias = true })
    end
    return false
end

local function ohText(text, font, x, y, col, ax, ay)
    draw.SimpleText(text, font, x + 2, y + 2, OH_SHADOW, ax, ay)
    draw.SimpleText(text, font, x, y, col, ax, ay)
end

local ohKeys = {}
hook.Add("OnScreenSizeChanged", "MReactor_OHKeys", function() ohKeys = {} end)

local function ohKeyTooltip(useTLib, key, text, x, y)
    if useTLib then
        TLib:KeyTooltip(key, text, x, y)
        return
    end
    local kt = ohKeys[key]
    if not kt then
        surface.SetFont(ohFonts.big)
        local kw, kh = surface.GetTextSize(key)
        ohKeys[key] = { w = kw + kh * 0.5, h = kh * 0.8 }
        return
    end
    draw.RoundedBox(kt.h * 0.25, x - kt.w * 0.5, y - kt.h * 0.5 + 3, kt.w, kt.h, OH_HIGHLIGHT)
    draw.RoundedBox(kt.h * 0.25, x - kt.w * 0.5 + 1, y - kt.h * 0.5 + 1, kt.w - 2, kt.h - 1, OH_TEXT)
    draw.SimpleText(key, ohFonts.big, x, y + 1, OH_HIGHLIGHT, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    if text then
        ohText(text, ohFonts.std, x + kt.w * 0.5 + 6, y, OH_TEXT, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
end

function UI.WorldReadout(ent, o)
    local lp = LocalPlayer()
    if not IsValid(lp) then return end

    local maxD = o.maxDist or 560
    local d2 = ent:GetPos():DistToSqr(EyePos())
    if d2 > maxD * maxD then return end

    local useTLib = ohEnsure()
    local off = math.ceil(ScrH() * 0.02)
    local zoff = o.zoff or (ent:OBBMaxs().z + 6)
    local scr = ent:LocalToWorld(Vector(0, 0, zoff)):ToScreen()
    if not scr.visible then return end

    local tone = TONE[o.tone] or TONE.idle
    local statusCol = tone
    if o.flash and math.sin(CurTime() * 7.5) <= -0.3 then
        statusCol = ColorAlpha(tone, 110)
    end

    local title = string.upper(o.title or "")
    local status = string.upper(o.status or "")
    local sub = (o.sub and o.sub ~= "") and string.upper(o.sub) or nil

    cam.Start2D()
    local ok, err = pcall(function()
        if useTLib then
            TLib:TextShadow(title, ohFonts.small, scr.x, scr.y - off * 2, OH_TEXT, 1, 1)
            TLib:TextShadow(status, ohFonts.big, scr.x, scr.y - off, statusCol, 1, 1)
            if sub then
                TLib:TextShadow(sub, ohFonts.small, scr.x, scr.y, OH_TEXT, 1, 1)
            end
        else
            ohText(title, ohFonts.small, scr.x, scr.y - off * 2, OH_TEXT, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            ohText(status, ohFonts.big, scr.x, scr.y - off, statusCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            if sub then
                ohText(sub, ohFonts.small, scr.x, scr.y, OH_TEXT, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
        end
        if o.keys then
            local hintD = o.hintDist or 240
            if d2 < hintD * hintD then
                local y = sub and (scr.y + off + math.floor(off * 0.2)) or (scr.y + math.floor(off * 0.4))
                for i = 1, #o.keys do
                    local k = o.keys[i]
                    ohKeyTooltip(useTLib, k.key, k.text, scr.x, y + (i - 1) * math.ceil(off * 1.15))
                end
            end
        end
    end)
    cam.End2D()

    if not ok and (UI._readoutErrT or 0) < CurTime() then
        UI._readoutErrT = CurTime() + 5
        ErrorNoHalt("[MUTINY Reactor] WorldReadout draw error: " .. tostring(err) .. "\n")
    end
end

local function manageSound(ent, key, path, shouldPlay, vol, pitch)
    if shouldPlay then
        if not ent[key] then
            ent[key] = CreateSound(ent, path)
            if ent[key] then ent[key]:Play() end
        end
        if ent[key] then
            ent[key]:ChangeVolume(vol, 0.2)
            if pitch then ent[key]:ChangePitch(pitch, 0.2) end
        end
    else
        if ent[key] then
            ent[key]:Stop()
            ent[key] = nil
        end
    end
end

function UI.CoreSound(core)
    local lp = LocalPlayer()
    if not IsValid(lp) then return end
    local d2 = core:GetPos():DistToSqr(lp:GetPos())
    local power = core:GetPowerFrac()
    local alarm = core:GetAlarmLevel()
    local voidf = core:GetVoidFrac()
    local cav = core:GetCavitation()
    local flow = core:GetCoolantFlow()

    local audible = d2 < (2600 * 2600)
    manageSound(core, "HumSound", "ambient/machines/wall_loop1.wav",
        audible and power > 0.02, math.Clamp(power, 0, 1) * 0.55,
        88 + math.Clamp(power, 0, 1.3) * 55 + math.Clamp(voidf, 0, 1) * 25)
    manageSound(core, "CoolantSound", "ambient/machines/machine1_loop1.wav",
        audible and flow > 0.03, math.Clamp(flow, 0, 1) * 0.4, 70 + math.Clamp(flow, 0, 1.2) * 40)
    manageSound(core, "CavSound", "ambient/machines/combine_shield_loop3.wav",
        audible and cav > 0.04, math.Clamp(cav, 0, 1) * 0.6, 115 + math.Clamp(cav, 0, 1) * 60)
    local annunMuted = MReactor.UI and MReactor.UI.Annun and MReactor.UI.Annun.muteBuzzer
    manageSound(core, "AlarmSound", "ambient/alarms/apc_alarm_loop1.wav",
        d2 < (4200 * 4200) and alarm >= 2 and not annunMuted, 0.5)

    local now = CurTime()
    local dpow = 0
    if core._lastPwrT then
        local dt2 = now - core._lastPwrT
        if dt2 > 0 then dpow = (power - (core._lastPwr or power)) / dt2 end
    end
    core._lastPwr = power
    core._lastPwrT = now

    local rad = core:GetRadLevel()
    if audible and rad > 0.04 then
        local rint = math.Clamp(0.5 - rad * 0.4, 0.07, 0.5) * (0.55 + math.random() * 0.9)
        if now - (core._radSndT or 0) >= rint then
            core._radSndT = now
            sound.Play(math.random() < 0.5 and "player/geiger1.wav" or "player/geiger2.wav",
                core:GetPos(), 64, math.random(82, 96), math.Clamp(0.4 + rad * 0.6, 0.35, 1))
        end
    end

    local state = core:GetReactorState()
    if audible and (power > 0.001 or state == MReactor.STATE_ONLINE) then
        local interval = math.Clamp(0.9 / (0.25 + power * 1.6 + math.abs(dpow) * 10), 0.05, 1.3)
        if now - (core._clickT or 0) >= interval then
            core._clickT = now
            sound.Play("buttons/blip1.wav", core:GetPos(), 58, math.Clamp(150 + dpow * 220 + power * 25, 80, 255), 0.3)
        end
    end

    if state == MReactor.STATE_SCRAM and dpow > 0.04 and power > 0.05 then
        core._spikeUntil = now + 0.5
        if now - (core._spikePlayed or 0) > 1 then
            core._spikePlayed = now
            sound.Play("ambient/energy/zap9.wav", core:GetPos(), 72, 100, 0.7)
        end
    end
end

local GLOW_STOPS = {
    { 0.00, 60, 116, 188 },
    { 0.35, 64, 176, 150 },
    { 0.70, 232, 162, 64 },
    { 1.00, 255, 96, 44 },
    { 1.30, 255, 60, 38 },
}

local function rampHeat(t)
    for i = 1, #GLOW_STOPS - 1 do
        local a, b = GLOW_STOPS[i], GLOW_STOPS[i + 1]
        if t <= b[1] then
            local f = (t - a[1]) / (b[1] - a[1])
            return Color(Lerp(f, a[2], b[2]), Lerp(f, a[3], b[3]), Lerp(f, a[4], b[4]))
        end
    end
    local e = GLOW_STOPS[#GLOW_STOPS]
    return Color(e[2], e[3], e[4])
end

local stripMat = Material("models/mutiny_reactor/coreglow")

function UI.CoreStripColor(core)
    local power = core:GetPowerFrac()
    local alarm = core:GetAlarmLevel()
    local rad = core:GetRadLevel()
    local ct = CurTime()

    local heat = math.Clamp(power, 0, 1.3)
    local col = rampHeat(heat)
    local gain

    if power < 0.02 and alarm < 1 and rad <= 0.05 then
        col = Color(64, 104, 168)
        gain = 0.26 + 0.05 * math.sin(ct * 1.4)
    else
        gain = 0.5 + 0.5 * math.min(heat, 1) + 0.07 * math.sin(ct * (2 + heat * 3))
    end

    if rad > 0.05 then
        local rf = math.Clamp(rad, 0, 1) * 0.75
        col = Color(Lerp(rf, col.r, 100), Lerp(rf, col.g, 235), Lerp(rf, col.b, 80))
        gain = math.max(gain, 0.5 + rad * 0.5)
    end

    if alarm >= 2 then
        col = Color(255, 58, 42)
        gain = 0.5 + 0.75 * math.abs(math.sin(ct * 9))
    elseif alarm >= 1 then
        col = Color(Lerp(0.65, col.r, 238), Lerp(0.65, col.g, 158), Lerp(0.65, col.b, 56))
        gain = math.max(gain, 0.45 + 0.4 * (0.5 + 0.5 * math.abs(math.sin(ct * 4))))
    end

    if ct < (core._spikeUntil or 0) then
        local fp = 0.5 + 0.5 * math.sin(ct * 30)
        col = Color(255, Lerp(fp, 66, 238), Lerp(fp, 48, 225))
        gain = 1.1 + 0.3 * fp
    end

    return col, gain
end

function UI.CoreStrip(core)
    local col, gain = UI.CoreStripColor(core)
    core._stripCol = col
    core._stripGain = gain
    stripMat:SetVector("$color", Vector(col.r / 255 * gain, col.g / 255 * gain, col.b / 255 * gain))
end

function UI.CoreStripLight(core)
    local lp = LocalPlayer()
    if not IsValid(lp) then return end
    local col = core._stripCol
    if not col then return end

    local power = core:GetPowerFrac()
    local alarm = core:GetAlarmLevel()
    local rad = core:GetRadLevel()
    local ct = CurTime()
    if power < 0.02 and alarm < 1 and rad <= 0.04 and ct >= (core._spikeUntil or 0) then return end

    local pos = core:LocalToWorld(Vector(0, 0, MReactor.CoreBandZ or 2))
    if pos:DistToSqr(lp:GetPos()) > (1900 * 1900) then return end

    local gain = core._stripGain or 0.5
    local dl = DynamicLight(core:EntIndex())
    if dl then
        dl.pos = pos
        dl.r, dl.g, dl.b = col.r, col.g, col.b
        dl.brightness = (alarm >= 2 and 3.4 or (alarm >= 1 and 2.2 or (0.4 + power * 1.8))) * math.max(gain, 0.4)
        dl.size = 220 + power * 300 + (alarm >= 2 and 160 or 0) + (rad > 0.04 and rad * 180 or 0)
        dl.decay = 1000
        dl.dietime = ct + 0.2
    end
end

function UI.DrawVane(core)
    if not IsValid(core.VaneModel) then
        core.VaneModel = ClientsideModel("models/mutiny_reactor/reactor_vane.mdl", RENDERGROUP_OPAQUE)
        if IsValid(core.VaneModel) then core.VaneModel:SetNoDraw(true) end
    end
    local v = core.VaneModel
    if not IsValid(v) then return end

    local flow = core:GetCoolantFlow()
    local power = core:GetPowerFrac()
    core._vaneAng = ((core._vaneAng or 0) + FrameTime() * (flow * 760 + power * 140)) % 360

    local top = core:LocalToWorld(Vector(0, 0, (MReactor.FuelPortTopZ or 47) + 1))
    local ang = core:GetAngles()
    ang:RotateAroundAxis(core:GetUp(), core._vaneAng)
    v:SetPos(top)
    v:SetAngles(ang)
    v:SetupBones()
    v:DrawModel()
end

function UI.DrawWreck(core)
    local lp = LocalPlayer()
    if not IsValid(lp) then return end
    local pos = core:LocalToWorld(core:OBBCenter())
    local d2 = pos:DistToSqr(lp:GetPos())
    if d2 > (1700 * 1700) then return end

    local ct = CurTime()
    local flick = 0.55 + 0.45 * math.abs(math.sin(ct * 6.5) * math.sin(ct * 3.1))
    local glowPos = core:LocalToWorld(Vector(0, 0, core:OBBMaxs().z * 0.5))

    render.SetMaterial(glowMat)
    render.DrawSprite(glowPos, 64 + 26 * flick, 64 + 26 * flick, Color(255, 70 + 50 * flick, 18, 140))

    local dl = DynamicLight(core:EntIndex())
    if dl then
        dl.pos = glowPos
        dl.r, dl.g, dl.b = 255, 95, 28
        dl.brightness = 1.1 + 0.7 * flick
        dl.size = 250 + 70 * flick
        dl.decay = 1000
        dl.dietime = ct + 0.2
    end
end

function UI.CoreEmit(core, wrecked)
    local lp = LocalPlayer()
    if not IsValid(lp) then return end
    local d2 = core:GetPos():DistToSqr(lp:GetPos())

    if d2 > (3000 * 3000) then
        if core.Emitter then core.Emitter:Finish(); core.Emitter = nil end
        if core.FireSound then core.FireSound:Stop(); core.FireSound = nil end
        return
    end

    if not IsValid(core.Emitter) then core.Emitter = ParticleEmitter(core:GetPos()) end
    local em = core.Emitter
    if not IsValid(em) then core.Emitter = nil return end
    em:SetPos(core:GetPos())
    local now = CurTime()
    local topZ = core:OBBMaxs().z

    if wrecked then
        if not core.FireSound then
            core.FireSound = CreateSound(core, "ambient/fire/fire_med_loop1.wav")
            if core.FireSound then core.FireSound:Play() end
        end
        if core.FireSound then core.FireSound:ChangeVolume(d2 < (1400 * 1400) and 0.5 or 0.25, 0.4) end

        if now - (core._emT or 0) > 0.045 then
            core._emT = now
            local sp = core:LocalToWorld(Vector(math.Rand(-12, 12), math.Rand(-12, 12), topZ * 0.6))
            local p = em:Add("particle/particle_smokegrenade", sp)
            if p then
                p:SetVelocity(Vector(math.Rand(-6, 6), math.Rand(-6, 6), math.Rand(22, 44)))
                p:SetDieTime(math.Rand(2.8, 4.6))
                p:SetStartAlpha(205); p:SetEndAlpha(0)
                p:SetStartSize(math.Rand(20, 30)); p:SetEndSize(math.Rand(80, 120))
                p:SetRoll(math.Rand(0, 6)); p:SetRollDelta(math.Rand(-1, 1))
                local g = math.random(16, 34)
                p:SetColor(g, g, g)
                p:SetAirResistance(42); p:SetGravity(Vector(0, 0, 7))
            end
            if math.random() < 0.45 then
                local e = em:Add("effects/yellowflare", core:LocalToWorld(Vector(math.Rand(-10, 10), math.Rand(-10, 10), topZ * 0.45)))
                if e then
                    e:SetVelocity(Vector(math.Rand(-12, 12), math.Rand(-12, 12), math.Rand(34, 78)))
                    e:SetDieTime(math.Rand(0.6, 1.5)); e:SetStartAlpha(255); e:SetEndAlpha(0)
                    e:SetStartSize(math.Rand(2, 5)); e:SetEndSize(0)
                    e:SetColor(255, 140, 40); e:SetGravity(Vector(0, 0, -18))
                end
            end
        end
        return
    end

    if core.FireSound then core.FireSound:Stop(); core.FireSound = nil end

    local rad = core:GetRadLevel()
    if rad > 0.05 and now - (core._radEmT or 0) > math.max(0.025, 0.09 - rad * 0.06) then
        core._radEmT = now
        local sp = core:LocalToWorld(Vector(math.Rand(-14, 14), math.Rand(-14, 14), topZ * 0.72))
        local p = em:Add("particle/particle_smokegrenade", sp)
        if p then
            p:SetVelocity(Vector(math.Rand(-7, 7), math.Rand(-7, 7), math.Rand(18, 38)))
            p:SetDieTime(math.Rand(1.7, 3.0))
            p:SetStartAlpha(math.Clamp(80 + rad * 110, 0, 200))
            p:SetEndAlpha(0)
            p:SetStartSize(math.Rand(10, 18)); p:SetEndSize(math.Rand(48, 80))
            p:SetRoll(math.Rand(0, 6)); p:SetRollDelta(math.Rand(-1.2, 1.2))
            p:SetColor(118, 222, 88)
            p:SetAirResistance(55); p:SetGravity(Vector(0, 0, 9))
        end
    end

    local power = core:GetPowerFrac()
    local voidf = core:GetVoidFrac()
    local flow = core:GetCoolantFlow()
    local rate = math.Clamp(power * 0.7 + voidf * 0.7 + flow * 0.25, 0, 1.2)
    if rate > 0.06 and now - (core._emT or 0) > math.max(0.03, 0.13 - rate * 0.09) then
        core._emT = now
        local sp = core:LocalToWorld(Vector(math.Rand(-9, 9), math.Rand(-9, 9), topZ + 2))
        local p = em:Add("particle/particle_smokegrenade", sp)
        if p then
            p:SetVelocity(Vector(math.Rand(-4, 4), math.Rand(-4, 4), math.Rand(16, 28) + rate * 38))
            p:SetDieTime(math.Rand(1.0, 1.9))
            p:SetStartAlpha(math.Clamp(40 + rate * 70, 0, 150))
            p:SetEndAlpha(0)
            p:SetStartSize(math.Rand(7, 13)); p:SetEndSize(math.Rand(32, 52))
            p:SetRoll(math.Rand(0, 6)); p:SetRollDelta(math.Rand(-1, 1))
            p:SetColor(224, 229, 235)
            p:SetAirResistance(64); p:SetGravity(Vector(0, 0, 14))
        end
    end
end

function UI.SpinRotor(ent, key, speed, offset, axis)
    if not IsValid(ent[key]) then
        ent[key] = ClientsideModel("models/mutiny_reactor/reactor_rotor.mdl", RENDERGROUP_OPAQUE)
        if IsValid(ent[key]) then ent[key]:SetNoDraw(true) end
    end
    local r = ent[key]
    if not IsValid(r) then return end
    ent._rotAng = ((ent._rotAng or 0) + FrameTime() * speed) % 360
    local ax = axis or ent:GetUp()
    local ang = ax:Angle()
    ang:RotateAroundAxis(ang:Right(), -90)
    ang:RotateAroundAxis(ax, ent._rotAng)
    r:SetPos(ent:LocalToWorld(offset or Vector(0, 0, ent:OBBMaxs().z + 2)))
    r:SetAngles(ang)
    r:SetupBones()
    r:DrawModel()
end

function UI.MachineEmit(ent, active, distress, isGen)
    local lp = LocalPlayer()
    if not IsValid(lp) then return end
    local d2 = ent:GetPos():DistToSqr(lp:GetPos())
    if not active or d2 > (2800 * 2800) then
        if ent.Emitter then ent.Emitter:Finish(); ent.Emitter = nil end
        return
    end
    if not IsValid(ent.Emitter) then ent.Emitter = ParticleEmitter(ent:GetPos()) end
    local em = ent.Emitter
    if not IsValid(em) then ent.Emitter = nil return end
    em:SetPos(ent:GetPos())
    local now = CurTime()
    local topZ = ent:OBBMaxs().z

    if isGen then
        if now - (ent._exT or 0) > math.max(0.05, 0.13 - distress * 0.08) then
            ent._exT = now
            local pos = ent:LocalToWorld(Vector(math.Rand(-6, 6), math.Rand(-6, 6), topZ + 2))
            local p = em:Add("particle/particle_smokegrenade", pos)
            if p then
                p:SetVelocity(Vector(math.Rand(-3, 3), math.Rand(-3, 3), math.Rand(26, 42)))
                p:SetDieTime(math.Rand(1.0, 2.0))
                p:SetStartAlpha(110 + distress * 90); p:SetEndAlpha(0)
                p:SetStartSize(math.Rand(6, 11)); p:SetEndSize(math.Rand(28, 48))
                p:SetRoll(math.Rand(0, 6)); p:SetRollDelta(math.Rand(-1, 1))
                local g = distress > 0.4 and math.random(20, 42) or math.random(72, 105)
                p:SetColor(g, g, g)
                p:SetAirResistance(50); p:SetGravity(Vector(0, 0, 8))
            end
        end
        if distress > 0.4 and now - (ent._spkT or 0) > 0.08 then
            ent._spkT = now
            local pos = ent:LocalToWorld(Vector(math.Rand(-10, 10), math.Rand(-10, 10), topZ * 0.5))
            local e = em:Add("effects/yellowflare", pos)
            if e then
                e:SetVelocity(Vector(math.Rand(-30, 30), math.Rand(-30, 30), math.Rand(10, 50)))
                e:SetDieTime(math.Rand(0.3, 0.7)); e:SetStartAlpha(255); e:SetEndAlpha(0)
                e:SetStartSize(math.Rand(2, 4)); e:SetEndSize(0); e:SetColor(255, 200, 80)
                e:SetGravity(Vector(0, 0, -200))
            end
        end
    else
        if distress > 0.12 and now - (ent._stT or 0) > math.max(0.04, 0.16 - distress * 0.12) then
            ent._stT = now
            local pos = ent:LocalToWorld(Vector(math.Rand(-8, 8), math.Rand(-8, 8), topZ + 1))
            local p = em:Add("particle/particle_smokegrenade", pos)
            if p then
                p:SetVelocity(Vector(math.Rand(-5, 5), math.Rand(-5, 5), math.Rand(14, 28) + distress * 30))
                p:SetDieTime(math.Rand(0.8, 1.6))
                p:SetStartAlpha(math.Clamp(40 + distress * 120, 0, 200)); p:SetEndAlpha(0)
                p:SetStartSize(math.Rand(5, 10)); p:SetEndSize(math.Rand(24, 44))
                p:SetRoll(math.Rand(0, 6)); p:SetRollDelta(math.Rand(-1, 1))
                p:SetColor(228, 232, 236)
                p:SetAirResistance(60); p:SetGravity(Vector(0, 0, 14))
            end
        end
    end
end

function UI.PanelSound(panel)
    local lp = LocalPlayer()
    if not IsValid(lp) then return end
    local d2 = panel:GetPos():DistToSqr(lp:GetPos())
    local alarm = panel:GetAlarmLevel()
    local audible = d2 < (2400 * 2400)
    local annun = MReactor.UI and MReactor.UI.Annun
    if annun and alarm > (panel._lastAlarmSeen or 0) then annun.muteBuzzer = false end
    panel._lastAlarmSeen = alarm
    local muted = annun and annun.muteBuzzer
    manageSound(panel, "AlarmSound", "ambient/alarms/apc_alarm_loop1.wav",
        audible and alarm >= 1 and not muted, alarm >= 2 and 0.7 or 0.35, alarm >= 2 and 130 or 100)
end

function UI.DrawPanel(panel)
    local lp = LocalPlayer()
    if not IsValid(lp) then return end
    local d2 = panel:GetPos():DistToSqr(lp:GetPos())
    if d2 > (1500 * 1500) then return end

    local alarm = panel:GetAlarmLevel()
    local ct = CurTime()
    local top = panel:LocalToWorld(Vector(0, 0, panel:OBBMaxs().z + 6))

    if alarm > 0 then
        local fast = alarm >= 2
        local pulse = 0.3 + 0.7 * math.abs(math.sin(ct * (fast and 10 or 5)))
        local bc = fast and Color(255, 40, 30, 255 * pulse) or Color(240, 160, 50, 220 * pulse)
        render.SetMaterial(glowMat)
        render.DrawSprite(top, 26 + 14 * pulse, 26 + 14 * pulse, bc)
    end

    if not (MReactor.UI and MReactor.UI.WorldReadout) then return end

    local core = panel:GetReactor()
    local stateNum = IsValid(core) and core:GetReactorState() or 0
    local stateName = MReactor.StateNames[stateNum] or "OFFLINE"
    local power = IsValid(core) and core:GetPowerFrac() or 0

    local rated = (MReactor.Config and MReactor.Config.RatedPowerMW) or 3200
    local slots = (MReactor.Config and MReactor.Config.Econ and MReactor.Config.Econ.FuelRodSlots) or 8
    local rods = IsValid(core) and core:GetFuelRods() or 0

    local tone, flash = "idle", false
    if alarm >= 2 then
        tone, flash = "trip", true
    elseif alarm >= 1 then
        tone = "warn"
    elseif stateNum == MReactor.STATE_ONLINE then
        tone = "ok"
    elseif stateNum == MReactor.STATE_SCRAM then
        tone = "warn"
    end

    MReactor.UI.WorldReadout(panel, {
        title = "REACTOR CONTROL",
        status = stateName,
        sub = math.Round(power * rated) .. " MWt  (" .. rods .. "/" .. slots .. ")",
        tone = tone,
        flash = flash,
        zoff = panel:OBBMaxs().z + 8,
        keys = {
            { key = "E", text = "open control panel" },
        },
    })
end

UI.RodInserts = UI.RodInserts or {}

function UI.StartRodInsert(core, slot, fromPos, fromAng)
    local mdl = ClientsideModel("models/mutiny_reactor/fuel_rod.mdl", RENDERGROUP_OPAQUE)
    if not IsValid(mdl) then return end
    mdl:SetPos(fromPos)
    mdl:SetAngles(fromAng)
    UI.RodInserts[#UI.RodInserts + 1] = {
        core = core, slot = slot, fromPos = fromPos, fromAng = fromAng,
        mdl = mdl, t0 = CurTime(), dur = 0.95,
    }
    local lp = LocalPlayer()
    if IsValid(lp) and fromPos:DistToSqr(lp:GetPos()) < (2400 * 2400) then
        sound.Play("ambient/materials/scrape1.wav", fromPos, 58, 135, 0.45)
    end
end

local function finishInsert(e)
    if IsValid(e.mdl) then e.mdl:Remove() end
    local core = e.core
    if not IsValid(core) then return end
    local at = core:LocalToWorld(MReactor.FuelPortLocal(e.slot))
    sound.Play("physics/metal/metal_box_impact_hard2.wav", at, 66, math.random(96, 112), 0.7)
    sound.Play("ambient/machines/steam_release_1.wav", at, 52, 100, 0.45)
    local em = ParticleEmitter(at)
    if not IsValid(em) then return end
    for _ = 1, 9 do
        local p = em:Add("particle/particle_smokegrenade", at + VectorRand() * 4)
        if p then
            p:SetVelocity(Vector(math.Rand(-10, 10), math.Rand(-10, 10), math.Rand(18, 42)))
            p:SetDieTime(math.Rand(0.5, 1.1))
            p:SetStartAlpha(115); p:SetEndAlpha(0)
            p:SetStartSize(math.Rand(4, 8)); p:SetEndSize(math.Rand(18, 32))
            p:SetRoll(math.Rand(0, 6)); p:SetRollDelta(math.Rand(-1, 1))
            p:SetColor(220, 224, 230)
            p:SetGravity(Vector(0, 0, 12)); p:SetAirResistance(60)
        end
    end
    em:Finish()
end

hook.Add("Think", "mr_rod_inserts", function()
    local list = UI.RodInserts
    if #list == 0 then return end
    local now = CurTime()
    for i = #list, 1, -1 do
        local e = list[i]
        if not IsValid(e.mdl) or not IsValid(e.core) then
            if IsValid(e.mdl) then e.mdl:Remove() end
            table.remove(list, i)
        else
            local t = (now - e.t0) / e.dur
            if t >= 1 then
                finishInsert(e)
                table.remove(list, i)
            else
                local core = e.core
                local portTop = core:LocalToWorld(MReactor.FuelPortLocal(e.slot)) + core:GetUp() * 20
                local seated = core:LocalToWorld(MReactor.FuelSeatLocal(e.slot))
                local upAng = core:GetAngles()
                local pos, ang
                if t < 0.45 then
                    local f = t / 0.45
                    f = f * f * (3 - 2 * f)
                    pos = LerpVector(f, e.fromPos, portTop)
                    ang = LerpAngle(f, e.fromAng, upAng)
                else
                    local f = (t - 0.45) / 0.55
                    f = f * f * (3 - 2 * f)
                    pos = LerpVector(f, portTop, seated)
                    ang = upAng
                end
                e.mdl:SetPos(pos)
                e.mdl:SetAngles(ang)
                e.mdl:SetupBones()
            end
        end
    end
end)

hook.Add("PreDrawViewModel", "MRViewmodelStateGuard", function()
    render.SetColorModulation(1, 1, 1)
    render.SetBlend(1)
    render.OverrideColorWriteEnable(false)
    render.OverrideAlphaWriteEnable(false)
    if render.OverrideBlend then render.OverrideBlend(false) end
    if render.SetScissorRect then render.SetScissorRect(0, 0, 0, 0, false) end
end)

local EMIT_CLASSES = {
    mutiny_reactor_core = true,
    mutiny_reactor_pump = true,
    mutiny_reactor_gen = true,
}

hook.Add("EntityRemoved", "mr_world_emitters", function(ent)
    if not EMIT_CLASSES[ent:GetClass()] then return end
    if IsValid(ent.Emitter) then ent.Emitter:Finish() end
    ent.Emitter = nil
    if ent.FireSound then ent.FireSound:Stop() ent.FireSound = nil end
end)

