-- oink.industries
-- lua source: addons/mutiny/lua/zclib/generic/sh_vgui.lua
zclib = zclib or {}
zclib.vgui = zclib.vgui or {}

MutinyDrugs = MutinyDrugs or {}

local function OwnLabel(label)
    return function() return label end
end

MutinyDrugs.Carry = {
    zgo2_weedbranch = { name = "Weed branch", own = function(ent) if ent.GetIsDried and ent:GetIsDried() then return "Clip by hand" end end },
    zgo2_crate = { name = "Crate", own = OwnLabel("Take a branch") },
    zgo2_jar = { name = "Jar", own = OwnLabel("Split") },
    zgo2_pot = { name = "Pot" },
    zgo2_lamp = { name = "Lamp", own = OwnLabel("Lamp controls") },
    zgo2_battery = { name = "Battery" },
    zgo2_bulb = { name = "Bulb" },
    zgo2_motor = { name = "Motor" },
    zgo2_fuel = { name = "Fuel" },
    zgo2_weedblock = { name = "Weed block", own = OwnLabel("Split") },
    zmlab2_item_acid = { name = "Acid" },
    zmlab2_item_methylamine = { name = "Methylamine" },
    zmlab2_item_aluminium = { name = "Aluminium" },
    zmlab2_item_lox = { name = "Liquid oxygen" },
    zmlab2_item_frezzertray = { name = "Tray", own = function(ent) local s = ent.GetProcessState and ent:GetProcessState() if s == 2 or s == 3 then return "Break ice" end end },
    zmlab2_item_crate = { name = "Crate" },
    zmlab2_item_meth = { name = "Meth", own = OwnLabel("Use") },
    zmlab2_item_autobreaker = { name = "Ice breaker" },
}

function MutinyDrugs.IsMeth(ent)
    return string.sub(ent:GetClass(), 1, 7) == "zmlab2_"
end

function MutinyDrugs.CanMove(ply, ent)
    if not IsValid(ply) or not IsValid(ent) then return false end
    if not MutinyDrugs.Carry[ent:GetClass()] then return false end
    if IsValid(ent:GetParent()) or ent:GetNoDraw() then return false end
    if zclib.Player.IsOwner(ply, ent) then return true end

    return MutinyDrugs.IsMeth(ent) and zmlab2 ~= nil and zmlab2.config ~= nil and zmlab2.config.SharedEquipment == true
end

if SERVER then

    util.AddNetworkString("zclib_vgui_forceclose")
    function zclib.vgui.ForceClose(ply,identifier)

    	net.Start("zclib_vgui_forceclose")
        net.WriteUInt(identifier,32)
    	net.Send(ply)
    end

    function zclib.vgui.ForceCloseAll(identifier)
        net.Start("zclib_vgui_forceclose")
        net.WriteUInt(identifier,32)
        net.Broadcast()
    end

    util.AddNetworkString("mty_drugs_send")
else
    function zclib.vgui.ForceClose(identifier)
        if IsValid(zclib_main_panel) then

            if identifier and zclib_main_panel[identifier] == nil then return end

            zclib_main_panel:Close()
        end
    end

    net.Receive("zclib_vgui_forceclose", function(len)
        local identifier = net.ReadUInt(32)
        zclib.vgui.ForceClose(identifier)
    end)

    local EntMeta = FindMetaTable("Entity")
    local AngMeta = FindMetaTable("Angle")
    local EntGetPos = EntMeta.GetPos
    local EntAlive = EntMeta.Alive
    local AngRight = AngMeta.Right
    local EntEyeAngles = EntMeta.EyeAngles

    local PROMPT_BG = Color(13, 13, 13, 220)
    local KEY_BG = Color(255, 255, 255, 20)
    local SHADOW = Color(0, 0, 0, 200)
    local MUTED = Color(255, 255, 255, 150)
    local ACCENT = Color(158, 53, 210)
    local GOOD = Color(30, 215, 96)
    local inkCol = Color(255, 255, 255, 255)
    local barCol = Color(255, 255, 255, 255)
    local WASH = Material("gui/gradient_up")

    local function Scale()
        return MutinyHUD and MutinyHUD.DesignScale and MutinyHUD.DesignScale() or ScrH() / 1080
    end

    local function Font(size, ss)
        return "JobCreator:" .. math.Clamp(math.Round(size * ss), 6, 100)
    end

    local function TextW(text, font)
        surface.SetFont(font)
        return (surface.GetTextSize(text))
    end

    local function Fade(col, alpha)
        inkCol.r, inkCol.g, inkCol.b = col.r, col.g, col.b
        inkCol.a = (col.a or 255) * alpha
        return inkCol
    end

    local function ShadowText(text, font, x, y, col, alpha, ss, align)
        local o = math.max(1, math.Round(2 * ss))
        SHADOW.a = 200 * alpha
        draw.SimpleText(text, font, x + o, y + o, SHADOW, align or TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(text, font, x, y, Fade(col, alpha), align or TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    local function KeyCapW(text, font, ss)
        return math.max(math.Round(24 * ss), TextW(text, font) + math.Round(14 * ss))
    end

    local function KeyCap(text, font, x, cy, alpha, ss)
        local w = KeyCapW(text, font, ss)
        local h = math.Round(24 * ss)
        KEY_BG.a = 20 * alpha
        draw.RoundedBox(math.Round(5 * ss), x, math.Round(cy - h / 2), w, h, KEY_BG)
        draw.SimpleText(text, font, x + w / 2, cy, Fade(color_white, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        return w
    end

    local function SegmentsW(segments, keyFont, textFont, ss)
        local gap, pairGap = math.Round(8 * ss), math.Round(20 * ss)
        local w = 0
        for i, seg in ipairs(segments) do
            if i > 1 then w = w + pairGap end
            w = w + KeyCapW(seg[1], keyFont, ss) + gap + TextW(seg[2], textFont)
        end
        return w
    end

    local function DrawSegments(segments, x, cy, keyFont, textFont, alpha, ss)
        local gap, pairGap = math.Round(8 * ss), math.Round(20 * ss)
        for i, seg in ipairs(segments) do
            if i > 1 then x = x + pairGap end
            x = x + KeyCap(seg[1], keyFont, x, cy, alpha, ss) + gap
            ShadowText(seg[2], textFont, x, cy, seg[3] or color_white, alpha, ss)
            x = x + TextW(seg[2], textFont)
        end
    end

    function MutinyDrugs.Prompt(segments, cx, cy, accent, alpha, plate)
        local ss = Scale()
        local keyFont, textFont = Font(13, ss), Font(16, ss)
        local inner = SegmentsW(segments, keyFont, textFont, ss)

        if plate then
            local pad = math.Round(12 * ss)
            local h = math.Round(36 * ss)
            local w = inner + pad * 2
            local x, y = math.Round(cx - w / 2), math.Round(cy - h / 2)

            local col = accent or ACCENT

            if MutinyHUD and MutinyHUD.Blur then MutinyHUD.Blur(x, y, w, h) end
            surface.SetDrawColor(col.r, col.g, col.b, (col.a or 255) * 0.3 * alpha)
            surface.SetMaterial(WASH)
            surface.DrawTexturedRectUV(x, y, w, h, 0, 0.004, 1, 0.996)
            PROMPT_BG.a = 220 * alpha
            draw.RoundedBoxEx(math.Round(8 * ss), x, y, w, h, PROMPT_BG, true, true, false, false)
            if MutinyHUD and MutinyHUD.SeasonPattern then MutinyHUD.SeasonPattern(x, y, w, h, ss, 6 * alpha) end

            barCol.r, barCol.g, barCol.b, barCol.a = col.r, col.g, col.b, 255 * alpha
            local t = math.max(1, math.Round(2 * ss))
            draw.RoundedBox(0, x, y + h - t, w, t, barCol)

            DrawSegments(segments, x + pad, y + (h - t) / 2, keyFont, textFont, alpha, ss)
        else
            DrawSegments(segments, math.Round(cx - inner / 2), cy, keyFont, textFont, alpha, ss)
        end
    end

    zclib.PointerSystem = zclib.PointerSystem or {}
    zclib.PointerSystem.Data = zclib.PointerSystem.Data or {}

    local IsLeftClickDown = false
    local IsRightClickDown = false

    local function ClearDummy()
        if IsValid(zclib.PointerSystem.Data.PreviewModel) then
            zclib.ClientModel.Remove(zclib.PointerSystem.Data.PreviewModel)
            zclib.PointerSystem.Data.PreviewModel = nil
        end
    end

    local function CreateDummy(pos, model)
        ClearDummy()
        local ent = zclib.ClientModel.AddProp()
        if not IsValid(ent) then return end
        ent:SetPos(pos)
        ent:SetModel(model)
        ent:SetAngles(angle_zero)
        ent:Spawn()

        ent:SetRenderMode(RENDERMODE_TRANSCOLOR)
        zclib.PointerSystem.Data.PreviewModel = ent
    end

    function zclib.PointerSystem.Start(Machine,OnInit,OnLeftClick,MainLogic,HUDLogic,OnRightClick,PostDrawTranslucentRenderables,OnClose)
        zclib.Debug("zclib.PointerSystem.Start")

        ClearDummy()

        zclib.PointerSystem.Data.From = Machine

        zclib.PointerSystem.Data.HUDLogic = HUDLogic

        pcall(OnInit)

        zclib.PointerSystem.Data.OnLeftClick = OnLeftClick

        zclib.PointerSystem.Data.OnRightClick = OnRightClick

        zclib.PointerSystem.Data.OnClose = OnClose

        zclib.PointerSystem.Data.PostDrawTranslucentRenderables = PostDrawTranslucentRenderables

        zclib.PointerSystem.Data.MainLogic = MainLogic

        IsLeftClickDown = input.IsMouseDown(MOUSE_LEFT)
        IsRightClickDown = input.IsMouseDown(MOUSE_RIGHT)

        zclib.PointerSystem.StartHook()
    end

    function zclib.PointerSystem.Stop()
        zclib.Debug("zclib.PointerSystem.Stop")

        ClearDummy()

        local OnClose = zclib.PointerSystem.Data.OnClose
        zclib.PointerSystem.Data.OnClose = nil
        if OnClose then pcall(OnClose) end

        zclib.PointerSystem.FinishHook()

        zclib.PointerSystem.Data = {}
    end

    function zclib.PointerSystem.StartHook()

        local ply = LocalPlayer()

        zclib.Hook.Remove("Think", "PointerSystem")
        zclib.Hook.Add("Think", "PointerSystem", function()
            zclib.PointerSystem.MainLogic(ply)
            IsLeftClickDown = input.IsMouseDown(MOUSE_LEFT)
            IsRightClickDown = input.IsMouseDown(MOUSE_RIGHT)
        end)

        zclib.Hook.Remove(zclib.PointerSystem.Data.RenderHook2D or "HUDPaint", "PointerSystem")
        zclib.Hook.Add(zclib.PointerSystem.Data.RenderHook2D or "HUDPaint", "PointerSystem", function()
            zclib.PointerSystem.Paint()
        end)

        zclib.Hook.Remove("PostDrawTranslucentRenderables", "PointerSystem")
        zclib.Hook.Add("PostDrawTranslucentRenderables", "PointerSystem", function(depth, bDrawingSkybox, isDraw3DSkybox)
            if isDraw3DSkybox == false then zclib.PointerSystem.PostDrawTranslucentRenderables() end
        end)
    end

    function zclib.PointerSystem.FinishHook()
        zclib.Hook.Remove("Think", "PointerSystem")
        zclib.Hook.Remove(zclib.PointerSystem.Data.RenderHook2D or "HUDPaint", "PointerSystem")
        zclib.Hook.Remove("PostDrawTranslucentRenderables", "PointerSystem")
    end

    local LinePoints = nil
    local gravity = Vector(0, 0, -3)
    local damping = 0.9
    local Length = 10
    local promptSegments = { { "", "" }, { "", "Cancel", MUTED } }

    local function DrawRope()
        local Data = zclib.PointerSystem.Data
        if not Data.From or not Data.Pos then
            LinePoints = nil
            return
        end

        local r_start = Data.RopeStart

        if IsValid(Data.From) then
            if isentity(Data.From) then
                r_start = Data.RopeStart or EntGetPos(Data.From)
            else
                r_start = Data.RopeStart or Data.From
            end
        end

        if not r_start then return end

        if LinePoints == nil then
            LinePoints = zclib.Rope.Setup(Length, r_start)
        end

        if LinePoints and table.Count(LinePoints) > 0 then
            zclib.Rope.Update(LinePoints, r_start, Data.Pos, Length, gravity, damping)
        end

        zclib.Rope.Draw(LinePoints, r_start, Data.Pos, Length, zclib.Materials.Get("beam01"), zclib.Materials.Get("glow01"), Data.MainColor or ACCENT)
    end

    function zclib.PointerSystem.Paint()
        local Data = zclib.PointerSystem.Data

        DrawRope()

        promptSegments[1][1] = "Click"
        promptSegments[1][2] = tostring(Data.ActionName or "Confirm")
        promptSegments[2][1] = "Right click"
        promptSegments[2][2] = tostring(Data.CancelName or "Cancel")

        MutinyDrugs.Prompt(promptSegments, ScrW() / 2, ScrH() * 0.8, Data.MainColor, 1, true)

        if Data.HUDLogic then pcall(Data.HUDLogic) end
    end

    function zclib.PointerSystem.PostDrawTranslucentRenderables()
        local Data = zclib.PointerSystem.Data

        if Data and IsValid(Data.PreviewModel) and Data.PreviewModel:GetNoDraw() == false then
            local col = Data.MainColor or ACCENT
            render.MaterialOverride(zclib.Materials.Get("highlight"))
            render.SetColorModulation(col.r / 255, col.g / 255, col.b / 255)
            Data.PreviewModel:DrawModel()
            render.MaterialOverride()
            render.SetColorModulation(1, 1, 1)
        end

        if Data and Data.PostDrawTranslucentRenderables then pcall(Data.PostDrawTranslucentRenderables) end
    end

    local NextAction = CurTime()
    function zclib.PointerSystem.Wait()
        NextAction = CurTime() + 0.25
    end

    local function LeftClick(func)
        if IsLeftClickDown == false and input.IsMouseDown(MOUSE_LEFT) == true then
            IsLeftClickDown = true

            pcall(func)

            zclib.PointerSystem.Wait()
        end
    end

    local function RightClick(func)
        if IsRightClickDown == false and input.IsMouseDown(MOUSE_RIGHT) == true then
            IsRightClickDown = true

            if zclib.PointerSystem.Data.OnRightClick then pcall(zclib.PointerSystem.Data.OnRightClick) end

            pcall(func)

            zclib.PointerSystem.Wait()
        end
    end

    function zclib.PointerSystem.MainLogic(ply)

        if not IsValid(ply) or EntAlive(ply) == false then
            zclib.PointerSystem.Stop()
            return
        end

        if not zclib.PointerSystem.Data.From then
            zclib.PointerSystem.Stop()
            return
        end

        RightClick(function()
            zclib.PointerSystem.Stop()
            surface.PlaySound("UI/buttonclickrelease.wav")
        end)

        if not zclib.PointerSystem.Data.From then return end

        local c_trace = zclib.util.TraceLine({
            start = ply:EyePos(),
            endpos = ply:EyePos() + EntEyeAngles(ply):Forward() * 10000,
            filter = {ply,zclib.PointerSystem.Data.Ignore}
        }, "PointerSystemPointer")

        zclib.PointerSystem.Data.Hit = c_trace.Hit

        if c_trace.Hit then

            zclib.PointerSystem.Data.Pos = c_trace.HitPos
            zclib.PointerSystem.Data.HitEntity = c_trace.Entity
            zclib.PointerSystem.Data.HitNormal = c_trace.HitNormal

            if c_trace.HitNormal then
                zclib.PointerSystem.Data.Ang = c_trace.HitNormal:Angle()
                zclib.PointerSystem.Data.Ang:RotateAroundAxis(AngRight(zclib.PointerSystem.Data.Ang),-90)
            end
        else
            zclib.PointerSystem.Data.Pos = nil
            zclib.PointerSystem.Data.HitEntity = nil
        end

        if NextAction > CurTime() then return end

        if not IsValid(zclib.PointerSystem.Data.PreviewModel) and zclib.PointerSystem.Data.Pos then
            CreateDummy(zclib.PointerSystem.Data.Pos, zclib.PointerSystem.Data.ModelOverwrite or "models/props_junk/PopCan01a.mdl")
            return
        end

        if zclib.PointerSystem.Data.Pos == nil then return end
        if zclib.PointerSystem.Data.Ang == nil then return end

        pcall(zclib.PointerSystem.Data.MainLogic)

        LeftClick(function()
            pcall(zclib.PointerSystem.Data.OnLeftClick)
        end)
    end

    if zclib.PointerSystem.Data.From and zclib.Hook then
        zclib.PointerSystem.StartHook()
    end

    local Send = MutinyDrugs.Send or {}
    MutinyDrugs.Send = Send

    function Send.Choose()
        local hit = zclib.PointerSystem.Data.HitEntity
        if not Send.List or not IsValid(hit) then return end

        local parent = hit:GetParent()
        for _, t in ipairs(Send.List) do
            if IsValid(t.ent) and (t.ent == hit or t.ent == parent) then return t end
        end
    end

    function Send.Start(item, list)
        if not zclib.PointerSystem or not zclib.ClientModel then return end

        local carry = MutinyDrugs.Carry[item:GetClass()]
        local name = string.lower(carry and carry.name or "item")

        zclib.PointerSystem.Start(item, function()
            local Data = zclib.PointerSystem.Data
            Data.MainColor = ACCENT
            Data.ActionName = "Aim at a machine"
            Data.CancelName = "Cancel"
            Data.Ignore = item
            Send.Item, Send.List, Send.Pick, Send.Name = item, list, nil, name
        end, function()
            local pick = Send.Pick
            if not pick or not IsValid(pick.ent) or not IsValid(Send.Item) then return end

            net.Start("mty_drugs_send")
            net.WriteEntity(Send.Item)
            net.WriteEntity(pick.ent)
            net.SendToServer()

            surface.PlaySound("UI/buttonclick.wav")
            zclib.PointerSystem.Stop()
        end, function()
            local Data = zclib.PointerSystem.Data

            if not IsValid(Send.Item) or IsValid(Send.Item:GetParent()) or Send.Item:GetNoDraw() then
                zclib.PointerSystem.Stop()
                return
            end

            local pick = Send.Choose()
            Send.Pick = pick

            local pm = Data.PreviewModel
            if pick then
                Data.MainColor = GOOD
                Data.ActionName = "Send " .. Send.Name .. " to " .. string.lower(pick.label)

                if IsValid(pm) then
                    local mdl = pick.ent:GetModel()
                    if mdl and pm:GetModel() ~= mdl then pm:SetModel(mdl) end
                    pm:SetPos(pick.ent:GetPos())
                    pm:SetAngles(pick.ent:GetAngles())
                    pm:SetNoDraw(false)
                end
            else
                Data.MainColor = ACCENT
                Data.ActionName = "Aim at a machine"
                if IsValid(pm) then pm:SetNoDraw(true) end
            end
        end, nil, nil, nil, function()
            Send.Item, Send.List, Send.Pick = nil, nil, nil
            hook.Remove("CreateMove", "MutinyDrugs.SendBlock")
        end)

        hook.Add("CreateMove", "MutinyDrugs.SendBlock", function(cmd)
            if not Send.Item or zclib.PointerSystem.Data.From ~= Send.Item then
                hook.Remove("CreateMove", "MutinyDrugs.SendBlock")
                return
            end
            if cmd:KeyDown(IN_ATTACK) then cmd:RemoveKey(IN_ATTACK) end
            if cmd:KeyDown(IN_ATTACK2) then cmd:RemoveKey(IN_ATTACK2) end
        end)
    end

    net.Receive("mty_drugs_send", function()
        local item = net.ReadEntity()
        local count = net.ReadUInt(5)
        local list = {}

        for i = 1, count do
            local ent = net.ReadEntity()
            local label = net.ReadString()
            if IsValid(ent) then list[#list + 1] = { ent = ent, label = label } end
        end

        if IsValid(item) and #list > 0 then Send.Start(item, list) end
    end)

    local hintAlpha = 0
    local hintSegments = {}
    local USE_RANGE = 110 * 110

    local function HintTarget(lp)
        if not lp:Alive() or vgui.CursorVisible() then return end
        if zclib.PointerSystem.Data and zclib.PointerSystem.Data.From then return end

        local tr = lp:GetEyeTrace()
        local ent = tr.Entity
        if not IsValid(ent) or not MutinyDrugs.Carry[ent:GetClass()] then return end
        if tr.HitPos:DistToSqr(lp:EyePos()) > USE_RANGE then return end
        if not MutinyDrugs.CanMove(lp, ent) then return end

        return ent
    end

    function MutinyDrugs.PaintHint()
        local lp = LocalPlayer()
        if not IsValid(lp) then return end

        local ent = HintTarget(lp)
        hintAlpha = Lerp(FrameTime() * 12, hintAlpha, ent and 1 or 0)
        if hintAlpha < 0.02 then return end

        if ent then
            local carry = MutinyDrugs.Carry[ent:GetClass()]
            local own = carry.own and carry.own(ent)

            for i = #hintSegments, 1, -1 do hintSegments[i] = nil end

            if own then
                hintSegments[1] = { "E", own }
                hintSegments[2] = { "Shift E", "Send to a machine" }
            else
                hintSegments[1] = { "E", "Send to a machine" }
            end
        end

        if #hintSegments > 0 then
            MutinyDrugs.Prompt(hintSegments, ScrW() / 2, ScrH() * 0.58, nil, hintAlpha, false)
        end
    end

    hook.Add("HUDPaint", "MutinyDrugs.SendHint", function()
        MutinyDrugs.PaintHint()
    end)
end

