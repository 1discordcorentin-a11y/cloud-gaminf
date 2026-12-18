-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/comp/cl_buymenu.lua
local EntMeta = FindMetaTable("Entity")
local PlyMeta = FindMetaTable("Player")
local EntEntIndex = EntMeta.EntIndex
local PlyArmor = PlyMeta.Armor
local PlyGetWeapons = PlyMeta.GetWeapons
local PlyChatPrint = PlyMeta.ChatPrint

local LerpCol = MutinyComp.LerpColor

MutinyComp.WeaponSilhouettes = MutinyComp.WeaponSilhouettes or {}

local SIL_W, SIL_H = 256, 128
local bakeQueue = {}
local bakeQueued = {}

local function GetWeaponModelPath(class)
    local wepTbl = weapons.GetStored(class)
    if wepTbl then
        local mdl = wepTbl.WorldModel
        if isstring(mdl) and mdl ~= "" then
            return mdl
        end
    end

    local sent = scripted_ents.GetStored(class)
    if sent and sent.t and isstring(sent.t.Model) and sent.t.Model ~= "" then
        return sent.t.Model
    end

    return nil
end

local JITTER = {
    {x = 0.125, y = 0.375}, {x = -0.125, y = -0.375},
    {x = 0.375, y = -0.125}, {x = -0.375, y = 0.125},
    {x = 0.125, y = -0.375}, {x = -0.125, y = 0.375},
    {x = 0.375, y = 0.125}, {x = -0.375, y = -0.125}
}

local KEV_SIZE = 128

local function ArcPoints(pts, cx, cy, r, a0, a1, segs)
    for i = 0, segs do
        local a = math.rad(a0 + (a1 - a0) * (i / segs))
        table.insert(pts, {x = cx + math.cos(a) * r, y = cy + math.sin(a) * r})
    end
end

local function RoundedRectPoly(x, y, w, h, r)
    local pts = {}
    ArcPoints(pts, x + r, y + r, r, 180, 270, 6)
    ArcPoints(pts, x + w - r, y + r, r, 270, 360, 6)
    ArcPoints(pts, x + w - r, y + h - r, r, 0, 90, 6)
    ArcPoints(pts, x + r, y + h - r, r, 90, 180, 6)
    return pts
end

local function EllipsePoly(cx, cy, rx, ry)
    local pts = {}
    for i = 0, 27 do
        local a = math.rad(i * (360 / 28))
        table.insert(pts, {x = cx + math.cos(a) * rx, y = cy + math.sin(a) * ry})
    end
    return pts
end

local function DrawPolyJittered(pts, jx, jy)
    local moved = {}
    for i, p in ipairs(pts) do
        moved[i] = {x = p.x + jx, y = p.y + jy}
    end
    surface.DrawPoly(moved)
end

local function BakeKevlarIcon()
    local s = KEV_SIZE
    local torso = RoundedRectPoly(0.16 * s, 0.26 * s, 0.68 * s, 0.62 * s, 0.10 * s)
    local strapL = RoundedRectPoly(0.24 * s, 0.10 * s, 0.135 * s, 0.24 * s, 0.04 * s)
    local strapR = RoundedRectPoly(0.625 * s, 0.10 * s, 0.135 * s, 0.24 * s, 0.04 * s)
    local neck = EllipsePoly(0.5 * s, 0.12 * s, 0.135 * s, 0.16 * s)
    local seam = {
        {x = 0.492 * s, y = 0.34 * s}, {x = 0.508 * s, y = 0.34 * s},
        {x = 0.508 * s, y = 0.82 * s}, {x = 0.492 * s, y = 0.82 * s}
    }

    local rtName = "mutinycomp_sil_kevlar"
    local tex = GetRenderTarget(rtName, s, s)

    render.PushRenderTarget(tex)
    render.Clear(0, 0, 0, 255, true, true)
    cam.Start2D()
    draw.NoTexture()

    render.OverrideBlend(true, BLEND_ONE, BLEND_ONE, BLENDFUNC_ADD)
    surface.SetDrawColor(64, 64, 64, 255)
    for i = 1, 4 do
        local j = JITTER[i]
        DrawPolyJittered(torso, j.x, j.y)
        DrawPolyJittered(strapL, j.x, j.y)
        DrawPolyJittered(strapR, j.x, j.y)
    end

    render.OverrideBlend(true, BLEND_ONE, BLEND_ONE, BLENDFUNC_REVERSE_SUBTRACT)
    surface.SetDrawColor(64, 64, 64, 255)
    for i = 1, 4 do
        local j = JITTER[i]
        DrawPolyJittered(neck, j.x, j.y)
        DrawPolyJittered(seam, j.x, j.y)
    end

    render.OverrideBlend(false)
    cam.End2D()
    render.PopRenderTarget()

    local mat = CreateMaterial(rtName .. "_m", "UnlitGeneric", {
        ["$basetexture"] = tex:GetName(),
        ["$additive"] = 1,
        ["$vertexcolor"] = 1,
        ["$vertexalpha"] = 1
    })

    MutinyComp.WeaponSilhouettes.item_kevlar = mat
end

local function BakeSilhouette(class)
    if class == "item_kevlar" then
        BakeKevlarIcon()
        return
    end

    local mdl = GetWeaponModelPath(class)
    if not mdl then
        MutinyComp.WeaponSilhouettes[class] = false
        return
    end

    local csm = ClientsideModel(mdl, RENDERGROUP_OPAQUE)
    if not IsValid(csm) then
        MutinyComp.WeaponSilhouettes[class] = false
        return
    end

    csm:SetNoDraw(true)
    csm:SetMaterial("models/debug/debugwhite")
    csm:SetPos(Vector(0, 0, 0))
    csm:SetAngles(Angle(0, 0, 0))
    csm:SetupBones()

    local mn, mx = csm:GetModelBounds()
    if not mn or not mx then
        csm:Remove()
        MutinyComp.WeaponSilhouettes[class] = false
        return
    end

    local center = (mn + mx) / 2
    local ex = mx - mn

    local sideAxis = ex.x >= ex.y and Vector(0, 1, 0) or Vector(1, 0, 0)
    local horizontalHalf = math.max(ex.x >= ex.y and ex.x or ex.y, 1) / 2
    local depthHalf = math.max(ex.x >= ex.y and ex.y or ex.x, 1) / 2
    local vertHalf = math.max(ex.z, 1) / 2

    local fovH = 22
    local tanH = math.tan(math.rad(fovH / 2))
    local tanV = tanH * (SIL_H / SIL_W)
    local dist = math.max(horizontalHalf / (tanH * 0.86), vertHalf / (tanV * 0.78)) + depthHalf + 2

    local camPos = center + sideAxis * dist
    local camAng = (center - camPos):Angle()

    local rtName = "mutinycomp_sil_" .. util.CRC(class)
    local tex = GetRenderTarget(rtName, SIL_W, SIL_H)

    local right = camAng:Right()
    local up = camAng:Up()
    local pxW = (2 * dist * tanH) / SIL_W
    local pxH = (2 * dist * tanV) / SIL_H
    local basePos = csm:GetPos()

    render.PushRenderTarget(tex)
    render.Clear(0, 0, 0, 255, true, true)
    cam.Start3D(camPos, camAng, fovH, 0, 0, SIL_W, SIL_H, 1, dist + horizontalHalf + depthHalf + 64)
    render.SuppressEngineLighting(true)
    render.OverrideDepthEnable(true, false)
    render.OverrideBlend(true, BLEND_ONE, BLEND_ONE, BLENDFUNC_ADD)
    render.SetColorModulation(0.125, 0.125, 0.125)
    for _, j in ipairs(JITTER) do
        csm:SetPos(basePos + right * (j.x * pxW) + up * (j.y * pxH))
        csm:SetupBones()
        csm:DrawModel()
    end
    render.SetColorModulation(1, 1, 1)
    render.OverrideBlend(false)
    render.OverrideDepthEnable(false, false)
    render.SuppressEngineLighting(false)
    cam.End3D()
    render.PopRenderTarget()

    csm:Remove()

    local mat = CreateMaterial(rtName .. "_m", "UnlitGeneric", {
        ["$basetexture"] = tex:GetName(),
        ["$additive"] = 1,
        ["$vertexcolor"] = 1,
        ["$vertexalpha"] = 1
    })

    MutinyComp.WeaponSilhouettes[class] = mat
end

local function QueueSilhouette(class)
    if MutinyComp.WeaponSilhouettes[class] ~= nil then return end
    if bakeQueued[class] then return end
    bakeQueued[class] = true
    table.insert(bakeQueue, class)
end

hook.Add("PreRender", "MutinyComp_SilhouetteBaker", function()
    if #bakeQueue == 0 then return end
    for i = 1, 3 do
        local class = table.remove(bakeQueue, 1)
        if not class then break end
        bakeQueued[class] = nil
        if MutinyComp.WeaponSilhouettes[class] == nil then
            BakeSilhouette(class)
        end
    end
end)

local CATEGORIES = {
    {id = "pistols", name = "PISTOLS"},
    {id = "smgs", name = "SMGS"},
    {id = "rifles", name = "RIFLES"},
    {id = "snipers", name = "SNIPERS"},
    {id = "heavy", name = "HEAVY"},
    {id = "equipment", name = "EQUIPMENT"}
}

local PANEL = {}

function PANEL:Init()
    self:SetKeyboardInputEnabled(true)

    self.OwnedState = {}
    self.NextStateUpdate = 0
    self.NextCloseKey = CurTime() + 0.35

    for _, cat in ipairs(CATEGORIES) do
        for _, weapon in ipairs(MutinyComp.Weapons[cat.id] or {}) do
            QueueSilhouette(weapon.class)
        end
    end

    self.TeamColor = MutinyComp.GetTeamColor(MutinyComp.GetLocalTeam())

    self.Header = self:Add("Panel")
    self.Header:Dock(TOP)
    self.Header:SetTall(52)
    self.Header:DockMargin(12, 6, 12, 4)
    self.Header.Paint = function(pnl, w, h)
        draw.RoundedBox(8, 0, 0, w, h, MutinyComp.Colors.backgroundLight)
        draw.RoundedBox(8, 0, 0, w, h, ColorAlpha(self.TeamColor, 16))
        draw.RoundedBoxEx(8, 0, 0, 4, h, self.TeamColor, true, false, true, false)

        local myMoney = MutinyComp.PlayerMoney[EntEntIndex(LocalPlayer())] or MutinyComp.Config.StartMoney
        MutinyComp.ShadowText("BALANCE", "MutinyComp.TextTiny", 16, h / 2 - 10, MutinyComp.Colors.textMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        MutinyComp.ShadowText("$" .. myMoney, "MutinyComp.Header", 16, h / 2 + 9, MutinyComp.Colors.money, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        MutinyComp.ShadowText("Left click to buy. Right click to refund during buy time.", "MutinyComp.TextSmall", w / 2, h / 2, MutinyComp.Colors.textDark, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        local buyTimeLeft = math.max(0, MutinyComp.State.buyTimeEnd - CurTime())
        local timeColor = buyTimeLeft > 5 and MutinyComp.Colors.text or MutinyComp.Colors.error

        MutinyComp.ShadowText("BUY TIME", "MutinyComp.TextTiny", w - 74, h / 2 - 10, MutinyComp.Colors.textMuted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        MutinyComp.ShadowText(math.ceil(buyTimeLeft) .. "s", "MutinyComp.Header", w - 74, h / 2 + 9, timeColor, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

        local frac = math.Clamp(buyTimeLeft / (MutinyComp.Config.BuyTime or 30), 0, 1)
        local barH = h - 20
        draw.RoundedBox(3, w - 60, 10, 8, barH, MutinyComp.Colors.background)
        draw.RoundedBox(3, w - 60, 10 + barH * (1 - frac), 8, barH * frac, timeColor)

        local team = MutinyComp.GetLocalTeam()
        local teamColor = MutinyComp.GetTeamColor(team)
        draw.RoundedBox(3, w - 40, 10, 26, barH, ColorAlpha(teamColor, 40))
        MutinyComp.ShadowText(MutinyComp.GetTeamShortName and MutinyComp.GetTeamShortName(team) or string.upper(string.sub(team, 1, 1)), "MutinyComp.Text", w - 27, h / 2, teamColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    self.Content = self:Add("Panel")
    self.Content:Dock(FILL)
    self.Content:DockMargin(12, 2, 12, 10)

    self:BuildColumns()
end

function PANEL:GetCardState(weapon)
    local state = self.OwnedState[weapon.class]
    if not state then
        state = {}
        self.OwnedState[weapon.class] = state
    end
    return state
end

function PANEL:RefreshStates()
    local ply = LocalPlayer()
    if not IsValid(ply) then return end

    local round = MutinyComp.State.currentRound or 0
    if self.LastRound == nil then
        self.LastRound = round
    elseif round ~= self.LastRound then
        ply.MutinyCompClientPurchases = nil
        self.LastRound = round
    end

    local myMoney = MutinyComp.PlayerMoney[EntEntIndex(ply)] or MutinyComp.Config.StartMoney
    local held = {}
    local clips = {}
    for _, wep in ipairs(PlyGetWeapons(ply)) do
        if IsValid(wep) then
            held[wep:GetClass()] = true
            clips[wep:GetClass()] = wep:Clip1()
        end
    end

    for _, cat in ipairs(CATEGORIES) do
        for _, weapon in ipairs(MutinyComp.Weapons[cat.id] or {}) do
            local state = self:GetCardState(weapon)

            state.canAfford = myMoney >= weapon.price
            state.owned = false
            state.atMax = false

            if weapon.class == "item_kevlar" then
                state.owned = PlyArmor(ply) >= 100
            elseif weapon.maxOwned then
                state.owned = held[weapon.class] or false
                state.atMax = (clips[weapon.class] or 0) >= weapon.maxOwned
            else
                state.owned = held[weapon.class] or false
            end

            local purchases = ply.MutinyCompClientPurchases or {}
            state.refundable = state.owned and purchases[weapon.class] == MutinyComp.State.currentRound
        end
    end
end

function PANEL:BuildColumns()
    local team = MutinyComp.GetLocalTeam()

    for colIndex, cat in ipairs(CATEGORIES) do
        local col = self.Content:Add("Panel")
        col:Dock(LEFT)
        col:DockMargin(colIndex == 1 and 0 or 6, 0, 0, 0)
        col.CatId = cat.id
        col.Paint = nil

        local header = col:Add("Panel")
        header:Dock(TOP)
        header:SetTall(24)
        header.Paint = function(pnl, w, h)
            draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(self.TeamColor, 24))
            draw.RoundedBoxEx(4, 0, 0, 3, h, self.TeamColor, true, false, true, false)
            MutinyComp.ShadowText(cat.name, "MutinyComp.TextSmall", w / 2, h / 2, MutinyComp.Colors.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end

        local grid = col:Add("Panel")
        grid:Dock(FILL)
        grid:DockMargin(0, 4, 0, 0)
        grid.Cards = {}

        for _, weapon in ipairs(MutinyComp.Weapons[cat.id] or {}) do
            local hidden = (weapon.attackerOnly and team ~= "attackers") or (weapon.defenderOnly and team ~= "defenders")
            if not hidden then
                local card = grid:Add("DButton")
                card:SetText("")
                card.WeaponData = weapon
                card.HoverAmount = 0
                card.Menu = self
                table.insert(grid.Cards, card)

                card.Paint = function(pnl, w, h)
                    local state = self.OwnedState[weapon.class] or {}
                    local canBuy = state.canAfford and not (weapon.class == "item_kevlar" and state.owned) and not state.atMax

                    local baseCol = MutinyComp.Colors.backgroundLight
                    if not state.canAfford then
                        baseCol = Color(38, 30, 30)
                    end
                    local hoverCol = canBuy and ColorAlpha(self.TeamColor, 60) or Color(55, 40, 40)
                    draw.RoundedBox(6, 0, 0, w, h, LerpCol(pnl.HoverAmount, baseCol, hoverCol))

                    if state.owned and (weapon.class == "item_kevlar" or not weapon.maxOwned) then
                        draw.RoundedBoxEx(6, 0, 0, 3, h, MutinyComp.Colors.success, true, false, true, false)
                    elseif state.owned and weapon.maxOwned then
                        draw.RoundedBoxEx(6, 0, 0, 3, h, state.atMax and MutinyComp.Colors.warning or MutinyComp.Colors.success, true, false, true, false)
                    end

                    local silY = 4
                    local silH = math.max(h - 40, 0)
                    local silCol = state.canAfford and 255 or 110

                    if silH >= 14 then
                        local mat = MutinyComp.WeaponSilhouettes[weapon.class]
                        if mat and mat ~= false then
                            surface.SetMaterial(mat)
                            surface.SetDrawColor(silCol, silCol, silCol, 255)
                            if weapon.class == "item_kevlar" then
                                local sz = silH * 0.92
                                surface.DrawTexturedRect(w / 2 - sz / 2, silY + (silH - sz) / 2, sz, sz)
                            else
                                local silW = math.min(w - 10, silH * 2)
                                surface.DrawTexturedRect(w / 2 - silW / 2, silY + (silH - silW / 2) / 2, silW, silW / 2)
                            end
                        else
                            MutinyComp.ShadowText("...", "MutinyComp.Text", w / 2, silY + silH / 2, MutinyComp.Colors.textDark, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                        end
                    end

                    local nameCol = state.canAfford and MutinyComp.Colors.text or MutinyComp.Colors.textMuted
                    MutinyComp.ShadowText(weapon.name, "MutinyComp.TextTiny", w / 2, h - 26, nameCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

                    local priceText = weapon.price == 0 and "FREE" or "$" .. weapon.price
                    local priceCol = state.canAfford and MutinyComp.Colors.money or MutinyComp.Colors.error
                    if state.refundable and pnl:IsHovered() then
                        MutinyComp.ShadowText("SELL +$" .. weapon.price, "MutinyComp.TextTiny", w / 2, h - 11, MutinyComp.Colors.warning, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                    elseif state.atMax then
                        MutinyComp.ShadowText("MAX", "MutinyComp.TextTiny", w / 2, h - 11, MutinyComp.Colors.warning, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                    elseif weapon.class == "item_kevlar" and state.owned then
                        MutinyComp.ShadowText("OWNED", "MutinyComp.TextTiny", w / 2, h - 11, MutinyComp.Colors.success, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                    else
                        MutinyComp.ShadowText(priceText, "MutinyComp.TextTiny", w / 2, h - 11, priceCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                    end
                end

                card.Think = function(pnl)
                    local target = pnl:IsHovered() and 1 or 0
                    pnl.HoverAmount = math.Approach(pnl.HoverAmount, target, FrameTime() * 8)
                end

                card.OnCursorEntered = function()
                    surface.PlaySound("UI/buttonrollover.wav")
                end

                card.DoClick = function(pnl)
                    self:TryBuy(weapon)
                end

                card.DoRightClick = function(pnl)
                    self:TryRefund(weapon)
                end
            end
        end

        grid.PerformLayout = function(pnl, w, h)
            local count = #pnl.Cards
            if count == 0 then return end

            local perRow = 2
            local gap = 4
            local cardW = (w - gap * (perRow - 1)) / perRow
            local rows = math.ceil(count / perRow)
            local cardH = math.min((h - gap * (rows - 1)) / rows, 108)

            for i, card in ipairs(pnl.Cards) do
                local row = math.floor((i - 1) / perRow)
                local colIdx = (i - 1) % perRow
                card:SetPos(colIdx * (cardW + gap), row * (cardH + gap))
                card:SetSize(cardW, cardH)
            end
        end
    end

    self.Content.PerformLayout = function(pnl, w, h)
        local cols = pnl:GetChildren()
        local visible = {}
        for _, c in ipairs(cols) do
            if c.CatId then table.insert(visible, c) end
        end
        local gap = 6
        local colW = (w - gap * (#visible - 1)) / math.max(1, #visible)
        for _, c in ipairs(visible) do
            c:SetWide(colW)
        end
    end

    self:RefreshStates()
end

function PANEL:TryBuy(weapon)
    local ply = LocalPlayer()
    local buyTimeLeft = MutinyComp.State.buyTimeEnd - CurTime()

    if buyTimeLeft <= 0 then
        PlyChatPrint(ply, "{red MUTINY Battles |} {orange Buy time has ended!}")
        surface.PlaySound("buttons/button10.wav")
        return
    end

    local myMoney = MutinyComp.PlayerMoney[EntEntIndex(ply)] or MutinyComp.Config.StartMoney
    if myMoney < weapon.price then
        PlyChatPrint(ply, "{red MUTINY Battles |} {orange Not enough money!}")
        surface.PlaySound("buttons/button10.wav")
        return
    end

    if weapon.class == "item_kevlar" and PlyArmor(ply) >= 100 then
        PlyChatPrint(ply, "{red MUTINY Battles |} {orange You already have full armor!}")
        surface.PlaySound("buttons/button10.wav")
        return
    end

    local state = self.OwnedState[weapon.class]
    if state and state.atMax then
        surface.PlaySound("buttons/button10.wav")
        return
    end

    net.Start("MutinyComp.BuyWeapon")
    net.WriteString(weapon.class)
    net.SendToServer()

    if weapon.class ~= "item_kevlar" then
        ply.MutinyCompClientPurchases = ply.MutinyCompClientPurchases or {}
        ply.MutinyCompClientPurchases[weapon.class] = MutinyComp.State.currentRound
    end

    surface.PlaySound("buttons/button9.wav")
    self.NextStateUpdate = 0
end

function PANEL:TryRefund(weapon)
    local ply = LocalPlayer()
    if weapon.class == "item_kevlar" then return end

    local state = self.OwnedState[weapon.class]
    if not state or not state.refundable then
        surface.PlaySound("buttons/button10.wav")
        return
    end

    local buyTimeLeft = MutinyComp.State.buyTimeEnd - CurTime()
    if buyTimeLeft <= 0 then
        PlyChatPrint(ply, "{red MUTINY Battles |} {orange Buy time has ended!}")
        surface.PlaySound("buttons/button10.wav")
        return
    end

    net.Start("MutinyComp.RefundWeapon")
    net.WriteString(weapon.class)
    net.SendToServer()

    if ply.MutinyCompClientPurchases then
        ply.MutinyCompClientPurchases[weapon.class] = nil
    end

    surface.PlaySound("buttons/button9.wav")
    self.NextStateUpdate = 0
end

function PANEL:Think()
    if CurTime() >= self.NextStateUpdate then
        self.NextStateUpdate = CurTime() + 0.15
        self:RefreshStates()
    end

    if CurTime() >= self.NextCloseKey and (input.IsKeyDown(KEY_B) or input.IsKeyDown(KEY_ESCAPE)) then
        self:Remove()
        return
    end
end

function PANEL:OnKeyCodePressed(key)
    if key == KEY_B or key == KEY_ESCAPE then
        self:Remove()
        return true
    end
end

vgui.Register("MutinyComp.BuyMenu", PANEL, "XeninUI.Frame")

function MutinyComp.OpenBuyMenu()
    if IsValid(MutinyComp.UI.BuyMenu) then
        MutinyComp.UI.BuyMenu:Remove()
        return
    end

    if not MutinyComp.State.roundActive then return end
    if not MutinyComp.IsInTeam() then return end

    local team = MutinyComp.GetLocalTeam()
    if team == "spectators" then return end

    local buyTimeLeft = MutinyComp.State.buyTimeEnd - CurTime()
    if buyTimeLeft <= 0 then
        PlyChatPrint(LocalPlayer(), "{red MUTINY Battles |} {orange Buy time has ended!}")
        return
    end

    local ss = math.max(ScrH() / 1080, 0.6)
    local frame = vgui.Create("MutinyComp.BuyMenu")
    frame:SetSize(math.min(1500 * ss, ScrW() - 40), math.min(830 * ss, ScrH() - 40))
    frame:Center()
    frame:SetTitle("BUY MENU")
    frame:MakePopup()

    MutinyComp.UI.BuyMenu = frame

    timer.Create("MutinyComp_BuyMenuClose", 0.5, 0, function()
        if not IsValid(frame) then
            timer.Remove("MutinyComp_BuyMenuClose")
            return
        end

        local timeLeft = MutinyComp.State.buyTimeEnd - CurTime()
        if timeLeft <= 0 then
            frame:Remove()
            timer.Remove("MutinyComp_BuyMenuClose")
            PlyChatPrint(LocalPlayer(), "{red MUTINY Battles |} {orange Buy time has ended!}")
        end
    end)
end

