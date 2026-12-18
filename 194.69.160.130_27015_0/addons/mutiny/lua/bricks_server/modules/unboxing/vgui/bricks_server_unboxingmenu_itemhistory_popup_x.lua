-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/vgui/bricks_server_unboxingmenu_itemhistory_popup_x.lua
local LocalPlayer = LocalPlayer

local OpenPopups = {}

local PANEL = {}

local function Scale(n) return BRICKS_SERVER.Func.XScale(n) end

local TYPE_INFO = {
    unbox       = { label = "UNBOXED",     color = Color(120, 220, 150) },
    trade       = { label = "TRADED",      color = Color(110, 175, 255) },
    market_sale = { label = "MARKET SALE", color = Color(240, 190, 90)  },
}

local function typeInfo(t)
    return TYPE_INFO[t] or { label = string.upper(t or "MOVED"), color = Color(170, 170, 170) }
end

local function resolveName(id, name)
    if isstring(name) and name ~= "" then return name end
    if isstring(id) and id ~= "" then
        local p = player.GetBySteamID64(id)
        if IsValid(p) then return p:Nick() end
    end
    return "Unknown"
end

local function fitText(text, font, maxW)
    surface.SetFont(font)
    if surface.GetTextSize(text) <= maxW then return text end
    while #text > 1 and surface.GetTextSize(text .. "..") > maxW do
        text = string.sub(text, 1, #text - 1)
    end
    return text .. ".."
end


function PANEL:Init()
    self.name = "NIL"
    self.rarity = "NIL"
    self.config = {}
    self.events = nil
    self.loading = true
end

function PANEL:CreatePopout()
    self.panelWide, self.panelTall = self:GetWide(), self:GetTall()
    self.popoutWide, self.popoutTall = self.panelWide * 0.42, self.panelTall * 0.92

    self.popoutPanel = BRICKS_SERVER.Func.CreatePopoutPanel(self, self.panelWide, self.panelTall, self.popoutWide, self.popoutTall)
    self.popoutPanel.Paint = function(s, w, h)
        draw.RoundedBox(5, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(2))
    end
    self.popoutPanel.OnRemove = function() self:Remove() end

    self.mainPanel = TDLib("XeninUI.Panel", self.popoutPanel)
    self.mainPanel:Stick(FILL)

    local rarityCol = BRICKS_SERVER.Func.GetRarityColor(self.rarityinfo)

    self.header = TDLib("XeninUI.Panel", self.mainPanel)
    self.header:Stick(TOP)
    self.header:SetTall(Scale(78))
    self.header:DockMargin(Scale(18), Scale(18), Scale(18), Scale(8))
    self.header.Paint = function(s, w, h)
        draw.RoundedBox(5, 0, 0, w, h, ColorAlpha(rarityCol, 26))
        surface.SetDrawColor(rarityCol.r, rarityCol.g, rarityCol.b, 255)
        surface.DrawRect(0, 0, Scale(3), h)

        draw.SimpleText("TRADE HISTORY", "BRS_X_Unboxing_12", Scale(16), Scale(13), Color(180, 180, 180), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(fitText(self.name, "BRS_X_Unboxing_20", w - Scale(32)), "BRS_X_Unboxing_20", Scale(16), Scale(36), color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(self.rarity, "BRS_X_Unboxing_14", Scale(16), Scale(58), rarityCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    self.buttons = TDLib("XeninUI.Panel", self.mainPanel)
    self.buttons:Stick(BOTTOM)
    self.buttons:SetTall(Scale(40))
    self.buttons:DockMargin(Scale(18), Scale(4), Scale(18), Scale(18))

    self.closeButton = TDLib("DButton", self.buttons)
    self.closeButton:Stick(FILL)
    self.closeButton:SetText("")
    self.closeButton.changeAlpha = 0
    self.closeButton.Paint = BRICKS_SERVER.UNBOXING.Func.PaintCloseButton
    self.closeButton.DoClick = self.popoutPanel.ClosePopout

    self.ownerPanel = TDLib("XeninUI.Panel", self.mainPanel)
    self.ownerPanel:Stick(BOTTOM)
    self.ownerPanel:SetTall(Scale(58))
    self.ownerPanel:DockMargin(Scale(18), Scale(4), Scale(18), Scale(4))
    self.ownerPanel.Paint = function(s, w, h)
        draw.RoundedBox(5, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(3))
        local oc = BRICKS_SERVER.Func.GetRarityColor(self.rarityinfo)
        surface.SetDrawColor(oc.r, oc.g, oc.b, 255)
        surface.DrawRect(0, 0, Scale(3), h)
        draw.SimpleText("CURRENT OWNER", "BRS_X_Unboxing_12", Scale(56), Scale(15), Color(180, 180, 180), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(s.ownerName or "—", "BRS_X_Unboxing_16", Scale(56), Scale(36), color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    self.ownerAvatar = vgui.Create("bricks_server_circle_avatar", self.ownerPanel)
    self.ownerAvatar:SetVisible(false)
    self.ownerPanel.PerformLayout = function(s, w, h)
        self.ownerAvatar:SetSize(Scale(36), Scale(36))
        self.ownerAvatar:SetPos(Scale(12), (h - Scale(36)) / 2)
    end

    self.scrollPanel = TDLib("DScrollPanel", self.mainPanel)
    self.scrollPanel:Stick(FILL)
    self.scrollPanel:DockMargin(Scale(18), 0, Scale(14), Scale(4))

    local vbar = self.scrollPanel:GetVBar()
    vbar:SetWide(Scale(5))
    vbar:SetHideButtons(true)
    vbar.Paint = function() end
    vbar.btnGrip.Paint = function(s, w, h)
        draw.RoundedBox(Scale(3), Scale(1), 0, w - Scale(2), h, BRICKS_SERVER.Func.GetTheme(5))
    end

    self.scrollPanel.Paint = function(s, w, h)
        if self.loading then
            XeninUI:DrawLoadingCircle(w / 2, Scale(60), 20, color_white)
        elseif self.events and #self.events == 0 then
            draw.SimpleText("No trade history for this item yet.", "BRS_X_Unboxing_14", w / 2, Scale(50), Color(170, 170, 170), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
        end
    end

    self:RequestData()
end

function PANEL:CreateEventRow(ev)
    local info = typeInfo(ev.type)
    local isMulti = ev.from_id ~= "" or ev.type ~= "unbox"

    local row = vgui.Create("DPanel", self.scrollPanel)
    row:Dock(TOP)
    row:DockMargin(0, 0, 0, Scale(7))
    row:SetTall(Scale(62))

    local fromName = resolveName(ev.from_id, ev.from_name)
    local toName = resolveName(ev.to_id, ev.to_name)
    local timeStr = ev.ts > 0 and (string.NiceTime(os.time() - ev.ts) .. " ago") or ""
    local priceStr = (ev.type == "market_sale" and ev.price > 0) and BRICKS_SERVER.UNBOXING.Func.FormatCurrency(ev.price) or nil

    local avSize = Scale(26)
    local px = Scale(12)

    if not isMulti then
        local av = vgui.Create("bricks_server_circle_avatar", row)
        av:SetSize(avSize, avSize)
        av:SetSteamID(ev.to_id ~= "" and ev.to_id or "0", 64)
        row.av1 = av
        row.PerformLayout = function(s)
            av:SetPos(px, (s:GetTall() + Scale(14) - avSize) / 2)
        end
    else
        local av1 = vgui.Create("bricks_server_circle_avatar", row)
        av1:SetSize(avSize, avSize)
        av1:SetSteamID(ev.from_id ~= "" and ev.from_id or "0", 64)

        local av2 = vgui.Create("bricks_server_circle_avatar", row)
        av2:SetSize(avSize, avSize)
        av2:SetSteamID(ev.to_id ~= "" and ev.to_id or "0", 64)

        row.av1, row.av2 = av1, av2
        row.PerformLayout = function(s)
            local y = (s:GetTall() + Scale(14) - avSize) / 2
            av1:SetPos(s:GetWide() / 2 - Scale(10) - avSize, y)
            av2:SetPos(s:GetWide() / 2 + Scale(10), y)
        end
    end

    row.Paint = function(s, w, h)
        draw.RoundedBox(5, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(3))
        surface.SetDrawColor(info.color.r, info.color.g, info.color.b, 255)
        surface.DrawRect(0, 0, Scale(3), h)

        draw.SimpleText(info.label, "BRS_X_Unboxing_12", px, Scale(11), info.color, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        if timeStr ~= "" then
            draw.SimpleText(timeStr, "BRS_X_Unboxing_12", w - Scale(12), Scale(11), Color(150, 150, 150), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end

        local nameY = Scale(40)
        local nx = px + avSize + Scale(8)

        if not isMulti then
            draw.SimpleText(fitText(toName, "BRS_X_Unboxing_14", w - nx - Scale(12)), "BRS_X_Unboxing_14", nx, nameY, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        else
            local midX = w / 2
            local fromRight = midX - Scale(10) - avSize - Scale(8)
            local fromMaxW = fromRight - px
            draw.SimpleText(fitText(fromName, "BRS_X_Unboxing_14", fromMaxW), "BRS_X_Unboxing_14", fromRight, nameY, Color(210, 210, 210), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

            BRICKS_SERVER.UNBOXING.Func.DrawArrow(midX, nameY, Scale(9), Color(150, 150, 150))

            local tnx = midX + Scale(10) + avSize + Scale(8)
            local toMaxW = w - tnx - Scale(12) - (priceStr and Scale(72) or 0)
            draw.SimpleText(fitText(toName, "BRS_X_Unboxing_14", toMaxW), "BRS_X_Unboxing_14", tnx, nameY, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

            if priceStr then
                draw.SimpleText(priceStr, "BRS_X_Unboxing_14", w - Scale(12), nameY, Color(120, 220, 150), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            end
        end
    end

    return row
end

function PANEL:BuildList()
    if not IsValid(self.scrollPanel) then return end

    for _, c in ipairs(self.scrollPanel:GetCanvas():GetChildren()) do
        if IsValid(c) then c:Remove() end
    end

    local events = self.events or {}

    local spacer = vgui.Create("DPanel", self.scrollPanel)
    spacer:Dock(TOP)
    spacer:SetTall(Scale(2))
    spacer.Paint = function() end

    for _, ev in ipairs(events) do
        self:CreateEventRow(ev)
    end

    local owner = events[#events]
    if owner then
        self.ownerPanel.ownerName = resolveName(owner.to_id, owner.to_name)
        if owner.to_id ~= "" then
            self.ownerAvatar:SetSteamID(owner.to_id, 64)
            self.ownerAvatar:SetVisible(true)
        end
    else
        self.ownerPanel.ownerName = "—"
    end
end

function PANEL:RequestData()
    self.loading = true
    self.events = nil

    if not self.key then
        self.loading = false
        self.events = {}
        return
    end

    OpenPopups[self.key] = OpenPopups[self.key] or {}
    table.insert(OpenPopups[self.key], self)

    net.Start("BRS.Net.RequestItemHistory")
        net.WriteString(self.key)
    net.SendToServer()
end

function PANEL:OnRemove()
    if not self.key or not OpenPopups[self.key] then return end
    for i, p in ipairs(OpenPopups[self.key]) do
        if p == self then
            table.remove(OpenPopups[self.key], i)
            break
        end
    end
    if #OpenPopups[self.key] == 0 then OpenPopups[self.key] = nil end
end

net.Receive("BRS.Net.SendItemHistory", function()
    local globalKey = net.ReadString()
    local count = net.ReadUInt(16)

    local events = {}
    for i = 1, count do
        events[i] = {
            ts        = net.ReadUInt(32),
            type      = net.ReadString(),
            from_id   = net.ReadString(),
            from_name = net.ReadString(),
            to_id     = net.ReadString(),
            to_name   = net.ReadString(),
            price     = net.ReadDouble(),
        }
    end

    local list = OpenPopups[globalKey]
    if not list then return end
    for _, p in ipairs(list) do
        if IsValid(p) then
            p.loading = false
            p.events = events
            p:BuildList()
        end
    end
end)

function PANEL:FillPanel(itemTable, _, _, globalKey)
    self.key = globalKey
    self.name = itemTable and itemTable.Name or "NIL"
    self.rarity = itemTable and itemTable.Rarity or "NIL"
    self.config = itemTable
    self.rarityinfo = BRICKS_SERVER.Func.GetRarityInfo(self.rarity)
end

function PANEL:Paint(w, h) end

vgui.Register("bricks_server_unboxingmenu_itemhistory_popup_x", PANEL, "DPanel")

