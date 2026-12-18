-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/organs/cl_world.lua
local MO = MUTINY_ORGANS
local CFG = MO.Config

local IsValid = IsValid
local CurTime = CurTime
local RealTime = RealTime
local math = math
local draw = draw
local surface = surface

MO.Handlers = MO.Handlers or {}

function MO.On(op, fn)
    MO.Handlers[op] = MO.Handlers[op] or {}
    local list = MO.Handlers[op]
    local source = debug.getinfo(fn, "S").short_src
    for i, entry in ipairs(list) do
        if entry.source == source then
            list[i] = { source = source, fn = fn }
            return
        end
    end
    list[#list + 1] = { source = source, fn = fn }
end

net.Receive("MutinyOrgans.S", function()
    local op = net.ReadUInt(4)
    local data = net.ReadTable()
    for _, entry in ipairs(MO.Handlers[op] or {}) do
        local ok, err = pcall(entry.fn, data)
        if not ok then ErrorNoHalt("[Organs] " .. tostring(err) .. "\n") end
    end
end)

local C = {
    Text = Color(255, 255, 255),
    Body = Color(220, 220, 220),
    Muted = Color(150, 150, 150),
    Faint = Color(105, 105, 105),
    Red = Color(230, 58, 64),
    Heat = Color(255, 140, 45),
    Money = Color(46, 204, 113),
    Stage = Color(24, 24, 24),
    Floor = Color(36, 36, 36),
    Panel = Color(20, 20, 20, 225),
}

local MUI = MutinyUI
local S, Font, Number = MUI.S, MUI.Font, MUI.Number

function MO.Cash(value)
    return DarkRP.formatMoney(math.floor(Number(value)))
end

function MO.GradeColor(q)
    if q >= 0.92 then return C.Money end
    if q >= 0.75 then return C.Body end
    if q >= 0.55 then return C.Heat end
    return C.Red
end

function MO.SetButton(btn, label, kind)
    if btn.Label ~= label then btn.Label = label end
    if btn.Kind ~= kind then btn:SetKind(kind) end
end


surface.CreateFont("MutinyOrgans.Sign", { font = "Roboto", size = 64, weight = 700, antialias = true })
surface.CreateFont("MutinyOrgans.SignBody", { font = "Roboto", size = 38, weight = 500, antialias = true })
surface.CreateFont("MutinyOrgans.SignSmall", { font = "Roboto", size = 30, weight = 500, antialias = true })

local SHADOW = Color(0, 0, 0, 230)

local function Sign(text, font, y, col)
    draw.SimpleText(text, font, 3, y + 3, SHADOW, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
    draw.SimpleText(text, font, 0, y, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
end

local function Bar3D(x, y, w, h, frac, col)
    draw.RoundedBox(h / 2, x, y, w, h, C.Floor)
    frac = math.Clamp(frac or 0, 0, 1)
    if frac > 0.002 then draw.RoundedBox(h / 2, x, y, math.max(h, w * frac), h, col) end
end

local function ListTaken(mask)
    local names = {}
    for _, key in ipairs(MO.Order) do
        local def = MO.Organs[key]
        if bit.band(mask, def.bit) ~= 0 then names[#names + 1] = string.lower(def.name) end
    end
    if #names == 0 then return nil end
    if #names == 1 then return names[1] end
    return table.concat(names, ", ", 1, #names - 1) .. " and " .. names[#names]
end

local function PatientBody()
    local lp = LocalPlayer()
    if not IsValid(lp) then return end
    local body = lp:GetObserverTarget()
    if not IsValid(body) or body:GetClass() ~= "prop_ragdoll" then return end
    local tbl = body:GetNW2Entity("MOTable")
    if IsValid(tbl) and tbl.GetPhase then return body, tbl end
end

MO.PatientBody = PatientBody

local look = { yaw = 0, pitch = 0 }
local blindUntil = 0
local painAt = 0

hook.Add("CalcView", "MutinyOrgans.PatientView", function(ply, origin, angles, fov)
    local body, tbl = PatientBody()
    if not body then
        look.yaw, look.pitch = 0, 0
        return
    end
    local pos, ang
    local att = body:LookupAttachment("eyes")
    local data = att and att > 0 and body:GetAttachment(att)
    if data then
        pos, ang = data.Pos, Angle(data.Ang.p, data.Ang.y, data.Ang.r)
    else
        pos = tbl:LocalToWorld(Vector(24, 0, tbl:OBBMaxs().z + CFG.BodyLift + 4))
        ang = Angle(-89, tbl:GetAngles().y + 180, 0)
    end
    ang:RotateAroundAxis(ang:Up(), -look.yaw)
    ang:RotateAroundAxis(ang:Right(), -look.pitch)
    return { origin = pos + ang:Forward() * 2.5, angles = ang, fov = fov, znear = 3, drawviewer = false }
end)

hook.Add("InputMouseApply", "MutinyOrgans.PatientLook", function(cmd, x, y)
    if not PatientBody() then return end
    look.yaw = math.Clamp(look.yaw + x * 0.03, -60, 60)
    look.pitch = math.Clamp(look.pitch + y * 0.03, -40, 40)
    return true
end)

local beat

timer.Create("MutinyOrgans.Heartbeat", 0.25, 0, function()
    local body, tbl = PatientBody()
    if body and tbl:GetPhase() == MO.Phase.alive then
        local lp = LocalPlayer()
        if not beat then beat = CreateSound(lp, "player/heartbeat1.wav") end
        local blood = math.Clamp(tbl:GetBlood(), 0, 100)
        if not beat:IsPlaying() then beat:PlayEx(0.55, 100) end
        beat:ChangePitch(math.Round(Lerp(blood / 100, 165, 96)), 0.25)
        beat:ChangeVolume(Lerp(blood / 100, 0.9, 0.45), 0.25)
    elseif beat then
        beat:Stop()
        beat = nil
    end
end)

MO.On(MO.S.BLIND, function(data)
    blindUntil = RealTime() + math.max(0, tonumber(data.seconds) or 0)
end)

MO.On(MO.S.EVENT, function(data)
    if data.kind ~= "pain" then return end
    painAt = RealTime()
    if PatientBody() then util.ScreenShake(LocalPlayer():GetPos(), 4, 20, 0.4, 64) end
end)

hook.Add("HUDPaint", "MutinyOrgans.PatientHUD", function()
    local sw, sh = ScrW(), ScrH()
    local now = RealTime()
    local pain = math.Clamp(1 - (now - painAt) / 0.6, 0, 1)
    local blind = blindUntil > now
    if blind then
        surface.SetDrawColor(0, 0, 0, 252)
        surface.DrawRect(0, 0, sw, sh)
        draw.SimpleText("You can't see anything", Font(18, 120), sw / 2, sh * 0.42, C.Faint, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    if pain > 0 then
        surface.SetDrawColor(150, 0, 0, 90 * pain)
        surface.DrawRect(0, 0, sw, sh)
    end
    local body, tbl = PatientBody()
    if not body then return end
    local phase = tbl:GetPhase()
    local w, h = S(500), S(118)
    local x, y = sw / 2 - w / 2, sh - h - S(60)
    draw.RoundedBox(S(8), x, y, w, h, C.Panel)
    local pad = S(16)
    local title, sub, subCol = "Strapped to an operating table", nil, C.Muted
    local rescuer = tbl:GetRescuer()
    if phase ~= MO.Phase.alive then
        title, sub, subCol = "You're dead", "They're still working on what's left of you", C.Red
    elseif IsValid(rescuer) then
        sub, subCol = rescuer:Nick() .. " is cutting you loose", C.Money
    else
        sub = "The straps give in " .. MO.Clock(tbl:GetReleaseAt() - CurTime()) .. ". Anyone can cut you free"
    end
    draw.SimpleText(title, Font(20, 120), x + pad, y + S(14), C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    draw.SimpleText(sub, Font(14, 120), x + pad, y + S(42), subCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    if phase == MO.Phase.alive then
        local blood = math.Clamp(tbl:GetBlood(), 0, 100)
        if IsValid(rescuer) then
            local left = tbl:GetRescueEnd() - CurTime()
            Bar3D(x + pad, y + S(70), w - pad * 2, S(8), 1 - left / CFG.RescueSeconds, C.Money)
        else
            draw.SimpleText("Blood", Font(13, 120), x + pad, y + S(66), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
            draw.SimpleText(blood .. "%", Font(13, 120), x + w - pad, y + S(66), blood < 35 and C.Red or C.Body, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
            Bar3D(x + pad, y + S(84), w - pad * 2, S(8), blood / 100, blood < 35 and C.Red or C.Heat)
        end
    end
    local taken = ListTaken(tbl:GetTaken())
    local working = tbl:GetWorking()
    local line = working ~= "" and ("They're cutting out your " .. string.lower(working)) or taken and ("They took your " .. taken) or nil
    if line then draw.SimpleText(line, Font(13, 120), x + pad, y + h - S(10), C.Red, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM) end
end)

local function Billboard(pos)
    return Angle(0, LocalPlayer():EyeAngles().y - 90, 90)
end

function MO.DrawTable(ent)
    local lp = LocalPlayer()
    if not IsValid(lp) then return end
    if not IsValid(ent.MOPlate) then
        local plate = ClientsideModel(CFG.PlateModel, RENDERGROUP_OPAQUE)
        if IsValid(plate) then
            plate:SetNoDraw(true)
            ent.MOPlate = plate
        end
    end
    local plate = ent.MOPlate
    if IsValid(plate) then
        plate:SetPos(ent:LocalToWorld(Vector(0, 0, ent:OBBMaxs().z + 0.2)))
        plate:SetAngles(ent:LocalToWorldAngles(Angle(0, 90, 0)))
        plate:SetupBones()
        plate:DrawModel()
    end
    local phase = ent:GetPhase()
    local body = ent:GetBody()
    if IsValid(body) then
        if not body.MOColorSet then
            body.MOColorSet = true
            local col = body:GetNW2Vector("MOColor", Vector(1, 1, 1))
            body.GetPlayerColor = function() return col end
        end
    end
    local dist = lp:GetPos():DistToSqr(ent:GetPos())
    if phase ~= MO.Phase.empty and dist < 2250000 then
        local dl = DynamicLight(ent:EntIndex())
        if dl then
            dl.pos = ent:LocalToWorld(Vector(0, 0, 80))
            dl.r, dl.g, dl.b = 205, 222, 255
            dl.brightness = 1
            dl.Decay = 800
            dl.Size = 210
            dl.DieTime = CurTime() + 0.25
        end
    end
    if dist > 250000 or IsValid(body) and lp:GetObserverTarget() == body then return end
    local owner = ent:Getowning_ent()
    local mine = owner == lp
    local now = CurTime()
    local pos = ent:LocalToWorld(Vector(0, 0, ent:OBBMaxs().z + 58))
    cam.Start3D2D(pos, Billboard(pos), 0.08)
    local w = 760
    local x = -w / 2
    if phase == MO.Phase.empty then
        Sign(mine and "Your operating table" or IsValid(owner) and (owner:Nick() .. "'s operating table") or "Operating table", "MutinyOrgans.Sign", 30, C.Text)
        Sign(mine and "Drop a knocked out body on it" or "Nobody on it right now", "MutinyOrgans.SignBody", 112, C.Muted)
    elseif phase == MO.Phase.alive then
        Sign(ent:GetPatientName(), "MutinyOrgans.Sign", 20, C.Text)
        local rescuer = ent:GetRescuer()
        if IsValid(rescuer) then
            Sign(rescuer == lp and "Cutting the straps" or (rescuer:Nick() .. " is cutting the straps"), "MutinyOrgans.SignBody", 98, C.Money)
            Bar3D(x + 40, 160, w - 80, 22, 1 - (ent:GetRescueEnd() - now) / CFG.RescueSeconds, C.Money)
        else
            local working = ent:GetWorking()
            Sign(working ~= "" and ("Having their " .. string.lower(working) .. " removed") or ("Straps give in " .. MO.Clock(ent:GetReleaseAt() - now)), "MutinyOrgans.SignBody", 98, working ~= "" and C.Red or C.Heat)
            Sign(mine and "Press E to operate" or "Hold E to cut them loose", "MutinyOrgans.SignSmall", 158, C.Muted)
        end
    elseif phase == MO.Phase.dead then
        Sign(ent:GetPatientName() .. "'s body", "MutinyOrgans.Sign", 20, C.Text)
        Sign("Goes off in " .. MO.Clock(ent:GetDecayEnd() - now), "MutinyOrgans.SignBody", 98, C.Red)
        local f = math.Clamp((now - ent:GetDeathAt()) / CFG.DecaySeconds, 0, 1)
        Bar3D(x + 40, 160, w - 80, 22, 1 - f, C.Red)
    else
        Sign("Picked clean", "MutinyOrgans.Sign", 30, C.Muted)
        Sign(mine and "Press E to dispose of what's left" or "The flies can have the rest", "MutinyOrgans.SignBody", 112, C.Muted)
    end
    local hp = ent:GetTableHealth()
    if hp > 0 and hp < CFG.TableHealth then Bar3D(x + 40, 200, w - 80, 10, hp / CFG.TableHealth, hp / CFG.TableHealth < 0.35 and C.Red or C.Muted) end
    cam.End3D2D()
end

function MO.DrawOrgan(ent)
    local key = ent:GetOrgan()
    local def = MO.Organs[key]
    if not def then return end
    if not IsValid(ent.MOBlob) then
        local blob = ClientsideModel(CFG.BlobModel, RENDERGROUP_OPAQUE)
        if not IsValid(blob) then return end
        blob:SetNoDraw(true)
        blob:SetMaterial("models/flesh")
        local jar = ent:OBBMaxs() - ent:OBBMins()
        local size = blob:OBBMaxs() - blob:OBBMins()
        local scale = math.min(jar.x, jar.y) * 0.62 / math.max(size.x, size.y, 0.1)
        local m = Matrix()
        m:Scale(Vector(scale, scale, math.min(scale, jar.z * 0.6 / math.max(size.z, 0.1))))
        blob:EnableMatrix("RenderMultiply", m)
        ent.MOBlob = blob
        ent.MOBlobLift = jar.z * 0.12
    end
    local blob = ent.MOBlob
    blob:SetPos(ent:LocalToWorld(ent:OBBCenter() - Vector(0, 0, ent.MOBlobLift or 0)))
    blob:SetAngles(ent:GetAngles())
    blob:SetupBones()
    local col = def.color
    render.SetColorModulation(col.r / 255, col.g / 255, col.b / 255)
    blob:DrawModel()
    render.SetColorModulation(1, 1, 1)
end

function MO.DrawOrganLabel(ent)
    local lp = LocalPlayer()
    if not IsValid(lp) or lp:GetPos():DistToSqr(ent:GetPos()) > 40000 then return end
    local def = MO.Organs[ent:GetOrgan()]
    if not def then return end
    local data = { organ = ent:GetOrgan(), v = ent:GetValue(), t = ent:GetHarvested() }
    local pos = ent:GetPos() + Vector(0, 0, ent:OBBMaxs().z + 10)
    cam.Start3D2D(pos, Billboard(pos), 0.05)
    Sign(def.name .. ", " .. string.lower(MO.Grade(ent:GetQuality())), "MutinyOrgans.SignBody", 10, C.Text)
    Sign(DarkRP.formatMoney(MO.SaleValue(data, os.time())), "MutinyOrgans.SignBody", 58, C.Money)
    Sign("Press E to pick up", "MutinyOrgans.SignSmall", 102, C.Muted)
    cam.End3D2D()
end

function MO.DrawBroker(ent)
    local lp = LocalPlayer()
    if not IsValid(lp) or lp:GetPos():DistToSqr(ent:GetPos()) > 360000 then return end
    local pos = ent:GetPos() + Vector(0, 0, 84)
    cam.Start3D2D(pos, Billboard(pos), 0.1)
    draw.SimpleText("Organ Broker", "MutinyOrgans.Sign", 0, 0, Color(205, 60, 66), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
    draw.SimpleText("Doc Marrow buys fresh organs. No questions.", "MutinyOrgans.SignSmall", 0, 64, C.Body, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
    cam.End3D2D()
end

