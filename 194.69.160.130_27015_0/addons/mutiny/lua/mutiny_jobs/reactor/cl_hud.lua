-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/reactor/cl_hud.lua
MReactor = MReactor or {}

local RAD_GLOW = Material("sprites/light_glow02_add")

local function meltdownRadiation(pos)
    local C = MReactor.Config or {}
    local radius = C.MeltdownRadiationRadius or 500
    local dur = C.MeltdownRadiationTime or 14
    local t0 = CurTime()

    MReactor._mdCounter = (MReactor._mdCounter or 0) + 1
    local id = "MRMeltdownRad" .. MReactor._mdCounter

    local gtr = util.TraceLine({
        start = pos + Vector(0, 0, 40),
        endpos = pos - Vector(0, 0, 400),
        mask = MASK_SOLID_BRUSHONLY,
    })
    local gpos = gtr.Hit and gtr.HitPos or pos

    local emitter = ParticleEmitter(pos)
    timer.Create(id .. "_em", 0.15, math.ceil(dur / 0.15), function()
        if not IsValid(emitter) then return end
        for _ = 1, 4 do
            local off = Vector(math.random(-radius * 0.6, radius * 0.6), math.random(-radius * 0.6, radius * 0.6), math.random(0, 50))
            local p = emitter:Add("sprites/light_glow02_add", gpos + off)
            if p then
                p:SetVelocity(Vector(math.random(-15, 15), math.random(-15, 15), math.random(35, 95)))
                p:SetDieTime(math.Rand(2.5, 4.5))
                p:SetStartAlpha(150)
                p:SetEndAlpha(0)
                p:SetStartSize(math.random(16, 34))
                p:SetEndSize(0)
                p:SetColor(120, 255, 90)
                p:SetGravity(Vector(0, 0, 6))
                p:SetAirResistance(40)
            end
        end
    end)
    timer.Simple(dur + 1, function() if IsValid(emitter) then emitter:Finish() end end)

    hook.Add("PostDrawTranslucentRenderables", id .. "_glow", function(_, sky)
        if sky then return end
        local el = CurTime() - t0
        if el > dur then hook.Remove("PostDrawTranslucentRenderables", id .. "_glow") return end
        local fade = 1 - el / dur
        local pulse = 0.6 + 0.4 * math.sin(CurTime() * 4)
        render.SetMaterial(RAD_GLOW)
        render.DrawSprite(gpos + Vector(0, 0, 30), radius * 1.4 * pulse, radius * 1.4 * pulse, Color(110, 255, 80, 55 * fade))
    end)

    hook.Add("RenderScreenspaceEffects", id .. "_screen", function()
        local lp = LocalPlayer()
        local el = CurTime() - t0
        if not IsValid(lp) or el > dur then hook.Remove("RenderScreenspaceEffects", id .. "_screen") return end
        local d = lp:GetPos():Distance(pos)
        if d > radius then return end
        local i = (1 - d / radius) * (1 - el / dur)
        DrawColorModify({
            ["$pp_colour_addr"] = 0,
            ["$pp_colour_addg"] = 0.13 * i,
            ["$pp_colour_addb"] = 0,
            ["$pp_colour_brightness"] = 0,
            ["$pp_colour_contrast"] = 1,
            ["$pp_colour_colour"] = 1 - 0.45 * i,
            ["$pp_colour_mulr"] = 1,
            ["$pp_colour_mulg"] = 1 + 0.3 * i,
            ["$pp_colour_mulb"] = 1,
        })
    end)

    timer.Create(id .. "_geiger", 0.1, math.ceil(dur / 0.1), function()
        local lp = LocalPlayer()
        if not IsValid(lp) then return end
        local d = lp:GetPos():Distance(pos)
        if d > radius then return end
        local prox = 1 - d / radius
        if math.random() < 0.2 + prox * 0.5 then
            lp:EmitSound(math.random() < 0.5 and "player/geiger1.wav" or "player/geiger2.wav", 70, math.random(94, 108), math.Clamp(0.45 + prox * 0.55, 0.35, 1))
        end
    end)
end

local function meltdownEffect(pos)
    local ed = EffectData()
    ed:SetOrigin(pos)
    util.Effect("mutiny_meltdown", ed)

    util.ScreenShake(pos, 45, 12, 6, 1500)

    sound.Play("ambient/explosions/explode_9.wav", pos, 95, 100, 1)
    timer.Simple(0.12, function() sound.Play("ambient/explosions/explode_6.wav", pos, 92, 96, 1) end)
    timer.Simple(0.30, function() sound.Play("ambient/explosions/exp1.wav", pos, 90, 92, 1) end)

    local lp = LocalPlayer()
    if IsValid(lp) and lp:GetPos():DistToSqr(pos) < (2400 * 2400) then
        surface.PlaySound("ambient/alarms/klaxon1.wav")
    end

    meltdownRadiation(pos)
end

net.Receive("mr_meltdown", function()
    meltdownEffect(net.ReadVector())
end)

surface.CreateFont("MRWreckHead", { font = "Arial Narrow", size = 19, weight = 800, extended = true })

local function wreckCard(parent, head, body, accent)
    local card = vgui.Create("DPanel", parent)
    card:Dock(TOP)
    card:DockMargin(0, 0, 0, 8 * zclib.hM)
    card:SetTall(60 * zclib.hM)

    local txt = vgui.Create("DLabel", card)
    txt:SetWrap(true)
    txt:SetFont(zclib.GetFont("zclib_font_mediumsmall"))
    txt:SetTextColor(zclib.colors["text01"])
    txt:SetContentAlignment(7)
    txt:SetText(body)

    card.Paint = function(s, w, h)
        draw.RoundedBox(5, 0, 0, w, h, zclib.colors["black_a50"])
        surface.SetDrawColor(accent)
        surface.DrawRect(0, 0, 3, h)
        draw.SimpleText(head, "MRWreckHead", 14 * zclib.wM, 12 * zclib.hM, accent, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    end

    card.PerformLayout = function(s, w, h)
        txt:SetPos(14 * zclib.wM, 32 * zclib.hM)
        txt:SetWide(w - 28 * zclib.wM)
        txt:SizeToContentsY()
        local want = math.max(58 * zclib.hM, txt:GetTall() + 44 * zclib.hM)
        if math.abs(s:GetTall() - want) > 1 then s:SetTall(want) end
    end
    return card
end

function MReactor.OpenWreckUI(core, reason, metric, tip, owner, canDestroy)
    zclib.vgui.Page("REACTOR WRECKAGE", function(main, top)
        main:SetSize(620 * zclib.wM, 470 * zclib.hM)

        local close = zclib.vgui.ImageButton(0, 0, 50 * zclib.wM, 50 * zclib.hM, top,
            zclib.Materials.Get("close"), function() main:Close() end, false)
        close:Dock(RIGHT)
        close:DockMargin(10 * zclib.wM, 0, 0, 0)
        close.IconColor = zclib.colors["red01"]

        local content = vgui.Create("DPanel", main)
        content:Dock(FILL)
        content:DockMargin(20 * zclib.wM, 6 * zclib.hM, 20 * zclib.wM, 16 * zclib.hM)
        content.Paint = function() end

        local subtitle = vgui.Create("DPanel", content)
        subtitle:Dock(TOP)
        subtitle:SetTall(26 * zclib.hM)
        subtitle.Paint = function(s, w, h)
            draw.SimpleText("Field investigation  -  " .. (owner ~= "" and owner or "unknown operator"),
                zclib.GetFont("zclib_font_mediumsmall"), 2 * zclib.wM, h * 0.5,
                zclib.colors["ui02_grey"], TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end

        local clear = vgui.Create("DButton", content)
        clear:Dock(BOTTOM)
        clear:SetTall(42 * zclib.hM)
        clear:DockMargin(0, 12 * zclib.hM, 0, 0)
        clear:SetText("")
        clear:SetCursor(canDestroy and "hand" or "no")
        clear.hv = 0
        clear.Paint = function(s, w, h)
            local col = canDestroy and zclib.colors["red01"] or zclib.colors["ui02_grey"]
            s.hv = Lerp(FrameTime() * 10, s.hv or 0, (canDestroy and s:IsHovered()) and 1 or 0)
            zclib.util.DrawOutlinedBox(0, 0, w, h, 2, col)
            draw.RoundedBox(4, 2, 2, w - 4, h - 4, ColorAlpha(col, 22 + s.hv * 26))
            draw.SimpleText(canDestroy and "CLEAR THE WRECKAGE" or "ONLY THE OWNER CAN CLEAR THIS",
                zclib.GetFont("zclib_font_mediumsmall"), w * 0.5, h * 0.5, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        clear.DoClick = function()
            if not canDestroy then return end
            if IsValid(core) then
                net.Start("mr_wreck_destroy")
                net.WriteEntity(core)
                net.SendToServer()
            end
            zclib.vgui.PlaySound("UI/buttonclick.wav")
            main:Close()
        end

        local scroll = vgui.Create("DScrollPanel", content)
        scroll:Dock(FILL)
        scroll:DockMargin(0, 8 * zclib.hM, 0, 0)

        local cards = {
            wreckCard(scroll, "CAUSE OF FAILURE", reason, zclib.colors["red01"]),
            wreckCard(scroll, "WHAT THE GAUGES READ", metric, zclib.colors["orange01"]),
        }
        if tip and tip ~= "" then
            cards[#cards + 1] = wreckCard(scroll, "WHAT WOULD HAVE SAVED IT", tip, zclib.colors["green01"])
        end
    end)
end

net.Receive("mr_wreck", function()
    local core = net.ReadEntity()
    local reason = net.ReadString()
    local metric = net.ReadString()
    local tip = net.ReadString()
    local owner = net.ReadString()
    local canDestroy = net.ReadBool()
    MReactor.OpenWreckUI(core, reason, metric, tip, owner, canDestroy)
end)

local mrCores, mrNextScan, mrDose = {}, 0, 0

hook.Add("OnEntityCreated", "MRRadGeiger.Track", function(ent)
    if IsValid(ent) and ent:GetClass() == "mutiny_reactor_core" then mrCores[ent] = true end
end)
hook.Add("EntityRemoved", "MRRadGeiger.Track", function(ent)
    mrCores[ent] = nil
end)
for _, ent in ipairs(ents.FindByClass("mutiny_reactor_core")) do
    mrCores[ent] = true
end

local function localDose()
    local lp = LocalPlayer()
    if not IsValid(lp) then return 0 end
    local rad = (MReactor.Config and MReactor.Config.RadReleaseRadius) or 360
    local best = 0
    for core in pairs(mrCores) do
        if not IsValid(core) then
            mrCores[core] = nil
        elseif core.GetRadLevel then
            local lvl = core:GetRadLevel()
            if lvl > 0.02 then
                local d = lp:GetPos():Distance(core:LocalToWorld(core:OBBCenter()))
                if d < rad then
                    local dose = lvl * (1 - d / rad)
                    if dose > best then best = dose end
                end
            end
        end
    end
    return best
end

hook.Add("Think", "MRRadGeiger", function()
    local now = CurTime()
    if now >= mrNextScan or now < mrNextScan - 1 then
        mrNextScan = now + 0.1
        mrDose = next(mrCores) and localDose() or 0
    end
    local dose = mrDose
    if dose <= 0.02 then
        MReactor._radWarned = false
        return
    end
    if not MReactor._radWarned and dose > 0.15 then
        MReactor._radWarned = true
        surface.PlaySound("ambient/alarms/klaxon1.wav")
    end
    if now >= (MReactor._radNextClick or 0) then
        local interval = math.Clamp(0.5 - dose * 0.46, 0.04, 0.5)
        MReactor._radNextClick = now + interval * (0.45 + math.random())
        local lp = LocalPlayer()
        if IsValid(lp) then
            lp:EmitSound(math.random() < 0.5 and "player/geiger1.wav" or "player/geiger2.wav", 70, math.random(94, 108), math.Clamp(0.4 + dose * 0.6, 0.3, 1))
        end
    end
end)


