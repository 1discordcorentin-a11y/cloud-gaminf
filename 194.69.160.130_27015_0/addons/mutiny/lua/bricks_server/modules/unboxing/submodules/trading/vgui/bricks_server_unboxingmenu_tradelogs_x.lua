-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/submodules/trading/vgui/bricks_server_unboxingmenu_tradelogs_x.lua
local PlyMeta = FindMetaTable("Player")
local PlyIsSuperAdmin = PlyMeta.IsSuperAdmin
local PlySteamID64 = PlyMeta.SteamID64
local LocalPlayer = LocalPlayer

local PANEL = {}

local function Scale(n) return BRICKS_SERVER.Func.XScale(n) end
local function theme(n, a) return BRICKS_SERVER.Func.GetTheme(n, a) end

local CARD = Color(41, 41, 41)
local WELL = Color(55, 55, 55)
local TEXT_MUTED = Color(150, 150, 150)
local TEXT_FAINT = Color(105, 105, 105)
local GIVE = Color(224, 104, 104)
local GET = Color(96, 196, 120)

local MAT_X = Material("xenin/x.png")

local function jf(n, b)
    return "JobCreator:" .. math.Clamp(math.Round(n * (ScrH() / 1080)), 4, 100) .. (b and "B" or "")
end

local function fitText(text, font, maxW)
    surface.SetFont(font)
    if surface.GetTextSize(text) <= maxW then return text end
    while #text > 1 and surface.GetTextSize(text .. "..") > maxW do
        local i = #text
        while i > 1 and bit.band(string.byte(text, i), 0xC0) == 0x80 do i = i - 1 end
        text = string.sub(text, 1, i - 1)
    end
    return text .. ".."
end

local function textWide(text, font)
    surface.SetFont(font)
    return (surface.GetTextSize(text))
end


local function formatCurrency(key, amount)
    local cfg = BRICKS_SERVER.DEVCONFIG.Currencies[key]
    if cfg and cfg.formatFunction then return cfg.formatFunction(amount or 0) end
    return string.Comma(math.floor(amount or 0))
end

local function decodeLog(log)
    return util.JSONToTable(log.sender_items or "[]") or {},
        util.JSONToTable(log.receiver_items or "[]") or {},
        util.JSONToTable(log.sender_currencies or "[]") or {},
        util.JSONToTable(log.receiver_currencies or "[]") or {}
end

function PANEL:Init()
    self.currentPage = 1
    self.perPage = 8
    self.totalLogs = 0
    self.logs = {}
    self.viewAll = false
    self.loading = true
end

function PANEL:RequestCount()
    net.Start("BRS.Net.RequestTradeLogCount")
    net.WriteBool(self.viewAll and PlyIsSuperAdmin(LocalPlayer()))
    net.SendToServer()
end

function PANEL:RequestLogs()
    self.loading = true
    self.logs = {}
    if IsValid(self.scrollPanel) then
        self.scrollPanel:Clear()
        self.scrollPanel:GetVBar():SetScroll(0)
    end
    net.Start("BRS.Net.RequestTradeLogs")
    net.WriteUInt(self.currentPage, 16)
    net.WriteUInt(self.perPage, 8)
    net.WriteBool(self.viewAll and PlyIsSuperAdmin(LocalPlayer()))
    net.SendToServer()
end

function PANEL:TotalPages()
    return math.max(1, math.ceil(self.totalLogs / self.perPage))
end

function PANEL:FillPanel()
    self:Clear()
    self:SetupNetReceive()

    self.F = {
        title = jf(18),
        count = jf(14),
        name = jf(16),
        date = jf(13),
        label = jf(13),
        chip = jf(14),
        page = jf(14),
        btn = jf(14),
        small = jf(13),
    }
    local F = self.F

    local pad = Scale(16)
    local accent = XeninUI.Theme.Accent

    self.header = vgui.Create("DPanel", self)
    self.header:Dock(TOP)
    self.header:SetTall(Scale(48))
    self.header:DockMargin(pad, Scale(12), pad, 0)
    self.header.Paint = function(_, w, h)
        draw.RoundedBoxEx(8, 0, 0, w, h, theme(1), true, true, false, false)
        surface.SetDrawColor(accent)
        surface.DrawRect(0, h - 2, w, 2)
        XeninUI:DrawShadowText("Trade History", F.title, Scale(14), h / 2, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER, 1, 150)
        if self.totalLogs > 0 then
            local tw = textWide("Trade History", F.title)
            draw.SimpleText("(" .. string.Comma(self.totalLogs) .. ")", F.count, Scale(14) + tw + Scale(8), h / 2, TEXT_MUTED, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    end

    self.closeBtn = vgui.Create("DButton", self.header)
    self.closeBtn:Dock(RIGHT)
    self.closeBtn:SetWide(Scale(44))
    self.closeBtn:SetText("")
    self.closeBtn.A = 0
    self.closeBtn.Paint = function(s, w, h)
        s.A = Lerp(FrameTime() * 12, s.A, s:IsHovered() and 200 or 0)
        if s.A > 1 then
            draw.RoundedBoxEx(8, 0, 0, w, h, ColorAlpha(XeninUI.Theme.Red, s.A), false, true, false, false)
        end
        surface.SetDrawColor(255, 255, 255, 255)
        surface.SetMaterial(MAT_X)
        local sz = Scale(15)
        surface.DrawTexturedRect(w / 2 - sz / 2, h / 2 - sz / 2, sz, sz)
    end
    self.closeBtn.DoClick = function() self:Remove() end

    if PlyIsSuperAdmin(LocalPlayer()) then
        self.viewAllBtn = vgui.Create("DButton", self.header)
        self.viewAllBtn:Dock(RIGHT)
        self.viewAllBtn:SetWide(Scale(150))
        self.viewAllBtn:DockMargin(0, Scale(9), Scale(8), Scale(11))
        self.viewAllBtn:SetText("")
        self.viewAllBtn.A = 0
        self.viewAllBtn.Paint = function(s, w, h)
            s.A = Lerp(FrameTime() * 12, s.A, s:IsHovered() and 1 or 0)
            if self.viewAll then
                draw.RoundedBox(h / 2, 0, 0, w, h, XeninUI.Theme.Orange)
                draw.SimpleText("Viewing: Everyone", F.small, w / 2, h / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            else
                draw.RoundedBox(h / 2, 0, 0, w, h, Color(30, 30, 30))
                if s.A > 0.01 then
                    draw.RoundedBox(h / 2, 0, 0, w, h, ColorAlpha(XeninUI.Theme.Orange, 170 * s.A))
                end
                draw.SimpleText("Viewing: You", F.small, w / 2, h / 2, s.A > 0.5 and color_white or TEXT_MUTED, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
        end
        self.viewAllBtn.DoClick = function()
            self.viewAll = not self.viewAll
            self.currentPage = 1
            self:RequestCount()
            self:RequestLogs()
        end
    end

    self.footer = vgui.Create("DPanel", self)
    self.footer:Dock(BOTTOM)
    self.footer:SetTall(Scale(36))
    self.footer:DockMargin(pad, 0, pad, pad)
    self.footer:SetVisible(false)
    self.footer.Paint = function(_, w, h)
        draw.SimpleText("Page " .. self.currentPage .. " of " .. self:TotalPages(), F.page, w / 2, h / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    local function navBtn(dock, label, canGo, go)
        local b = vgui.Create("DButton", self.footer)
        b:Dock(dock)
        b:SetWide(Scale(110))
        b:SetText("")
        local alpha = 0
        b.Paint = function(s, w, h)
            local enabled = canGo()
            if not enabled then
                draw.RoundedBox(4, 0, 0, w, h, theme(1))
                draw.SimpleText(label, F.btn, w / 2, h / 2, TEXT_FAINT, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                return
            end
            draw.RoundedBox(4, 0, 0, w, h, Color(109, 77, 213))
            if not s:IsDown() and s:IsHovered() then
                alpha = math.Clamp(alpha + 10, 0, 255)
            else
                alpha = math.Clamp(alpha - 10, 0, 255)
            end
            surface.SetAlphaMultiplier(alpha / 255)
            draw.RoundedBox(4, 0, 0, w, h, Color(158, 53, 210))
            surface.SetAlphaMultiplier(1)
            BRICKS_SERVER.Func.DrawClickCircle(s, w, h, Color(158, 53, 210), 8)
            XeninUI:DrawShadowText(label, F.btn, w / 2, h / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, 150)
        end
        b.DoClick = function()
            if not canGo() then return end
            go()
            self:RequestLogs()
        end
        return b
    end

    navBtn(LEFT, "< Prev", function() return self.currentPage > 1 end, function()
        self.currentPage = self.currentPage - 1
    end)
    navBtn(RIGHT, "Next >", function() return self.currentPage < self:TotalPages() end, function()
        self.currentPage = self.currentPage + 1
    end)

    self.scrollPanel = vgui.Create("bricks_server_scrollpanel_bar", self)
    self.scrollPanel:Dock(FILL)
    self.scrollPanel:DockMargin(pad, Scale(10), pad, pad)

    self:RequestCount()
    self:RequestLogs()
end

function PANEL:SetupNetReceive()
    net.Receive("BRS.Net.SendTradeLogCount", function()
        if not IsValid(self) then return end
        self.totalLogs = net.ReadUInt(32)
        if IsValid(self.footer) then
            self.footer:SetVisible(self:TotalPages() > 1)
        end
        if self.currentPage > self:TotalPages() then
            self.currentPage = self:TotalPages()
            self:RequestLogs()
        end
    end)

    net.Receive("BRS.Net.SendTradeLogs", function()
        if not IsValid(self) then return end
        local page = net.ReadUInt(16)
        local dataLen = net.ReadUInt(32)
        local data = net.ReadData(dataLen)
        if page ~= self.currentPage then return end
        self.logs = util.JSONToTable(util.Decompress(data) or "") or {}
        self.loading = false
        self:FillLogs()
    end)
end

function PANEL:Metrics(cardW)
    local m = {}
    m.stripe = Scale(4)
    m.pad = Scale(10)
    m.gap = Scale(6)
    m.headerH = Scale(42)
    m.wellPad = Scale(8)
    m.labelH = Scale(24)
    m.chipStrip = Scale(38)
    m.emptyH = Scale(30)
    m.bottom = Scale(10)
    m.avatar = Scale(26)

    m.wellW = math.floor((cardW - m.stripe - m.pad * 3) / 2)
    m.well1X = m.stripe + m.pad
    m.well2X = m.well1X + m.wellW + m.pad

    local innerW = m.wellW - m.wellPad * 2
    local target = Scale(96)
    m.perRow = math.Clamp(math.floor((innerW + m.gap) / (target + m.gap)), 2, 10)
    m.slotW = math.floor((innerW - (m.perRow - 1) * m.gap) / m.perRow)
    m.slotH = math.floor(m.slotW * 1.4)
    m.innerW = innerW

    return m
end

local function planSide(items, currencies, m)
    local plan = { slots = {}, chips = {} }
    local slotsY = m.wellPad + m.labelH

    for i, item in ipairs(items) do
        local col = (i - 1) % m.perRow
        local row = math.floor((i - 1) / m.perRow)
        plan.slots[#plan.slots + 1] = {
            item = item,
            x = m.wellPad + col * (m.slotW + m.gap),
            y = slotsY + row * (m.slotH + m.gap),
        }
    end

    local slotsH = 0
    if #items > 0 then
        local rows = math.ceil(#items / m.perRow)
        slotsH = rows * m.slotH + (rows - 1) * m.gap
    end

    for _, c in ipairs(currencies) do
        plan.chips[#plan.chips + 1] = formatCurrency(c.currency, c.amount)
    end

    if #items == 0 and #plan.chips == 0 then
        plan.empty = true
        slotsH = m.emptyH
    elseif #items == 0 then
        slotsH = 0
    end

    plan.slotsH = slotsH
    plan.hasChips = #plan.chips > 0
    plan.h = m.wellPad + m.labelH + slotsH + m.wellPad + (plan.hasChips and m.chipStrip or 0)
    return plan
end

function PANEL:FillLogs()
    if not IsValid(self.scrollPanel) then return end
    self.scrollPanel:Clear()
    self.scrollPanel:GetVBar():SetScroll(0)

    if #self.logs == 0 then return end

    local cardW = self.scrollPanel:GetWide() - 10
    if cardW <= 0 then cardW = self:GetWide() - Scale(32) - 10 end
    local m = self:Metrics(cardW)

    local y = 0
    for _, log in ipairs(self.logs) do
        local cardH = self:CreateLogCard(log, m, cardW, y)
        y = y + cardH + Scale(8)
    end

    local spacer = vgui.Create("DPanel", self.scrollPanel)
    spacer:SetPos(0, y - Scale(8))
    spacer:SetSize(cardW, Scale(2))
    spacer.Paint = function() end
end

local function createItemSlot(card, entry, m, ox, oy)
    local item = entry.item
    local key = item.globalKey or item.key
    local cfg = key and BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(key)

    if cfg then
        local slot = vgui.Create("bricks_server_unboxingmenu_itemslot_x", card)
        slot:SetPos(ox + entry.x, oy + entry.y)
        slot:SetSize(m.slotW, m.slotH)
        slot:FillPanel(key, item.amount or 1, {})
        return
    end

    local name = item.name or "Unknown"
    local rarity = item.rarity or ""
    local rarityCol = BRICKS_SERVER.Func.GetRarityColor(BRICKS_SERVER.Func.GetRarityInfo(rarity))
    local amount = item.amount or 1

    local tile = vgui.Create("DPanel", card)
    tile:SetPos(ox + entry.x, oy + entry.y)
    tile:SetSize(m.slotW, m.slotH)
    tile.Paint = function(_, w, h)
        draw.RoundedBox(4, 0, 0, w, h, Color(49, 49, 49))
        local ty = h * 0.2
        draw.SimpleText(rarity, "JobCreator:14", w / 2, ty - 2, rarityCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
        draw.SimpleText(fitText(name, "JobCreator:18B", w - 20), "JobCreator:18B", w / 2, ty + 2, theme(6, 75), TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)
        draw.RoundedBox(4, 4, ty + Scale(20), w - 8, Scale(2), rarityCol)
        if amount > 1 then
            local tag = string.Comma(amount) .. "X"
            surface.SetFont("JobCreator:13")
            local tw, th = surface.GetTextSize(tag)
            draw.RoundedBox(4, Scale(6), Scale(4), tw + 10, th + 4, Color(40, 40, 40))
            draw.SimpleText(tag, "JobCreator:13", Scale(6) + (tw + 10) / 2, Scale(4) + (th + 4) / 2, Color(255, 255, 255, 49), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end
end

function PANEL:CreateLogCard(log, m, cardW, cardY)
    local F = self.F
    local mySid = PlySteamID64(LocalPlayer())
    local isSender = log.sender_steamid64 == mySid
    local isReceiver = log.receiver_steamid64 == mySid
    local involved = isSender or isReceiver

    local senderName = log.sender_name or "Unknown"
    local receiverName = log.receiver_name or "Unknown"
    local senderItems, receiverItems, senderCurr, receiverCurr = decodeLog(log)
    local dateStr = os.date("%d %b %Y, %H:%M", tonumber(log.timestamp) or 0)

    local leftItems, leftCurr, rightItems, rightCurr = senderItems, senderCurr, receiverItems, receiverCurr
    local leftLabel, rightLabel, leftCol, rightCol
    local otherName, otherSid

    if involved then
        if isReceiver and not isSender then
            leftItems, leftCurr, rightItems, rightCurr = receiverItems, receiverCurr, senderItems, senderCurr
            otherName, otherSid = senderName, log.sender_steamid64
        else
            otherName, otherSid = receiverName, log.receiver_steamid64
        end
        leftLabel, rightLabel, leftCol, rightCol = "YOU GAVE", "YOU RECEIVED", GIVE, GET
    else
        leftLabel, rightLabel = string.upper(senderName) .. " GAVE", string.upper(receiverName) .. " GAVE"
        leftCol, rightCol = TEXT_MUTED, TEXT_MUTED
    end

    local leftPlan = planSide(leftItems, leftCurr, m)
    local rightPlan = planSide(rightItems, rightCurr, m)
    local wellH = math.max(leftPlan.h, rightPlan.h)
    local wellY = m.headerH
    local cardH = m.headerH + wellH + m.bottom

    local card = vgui.Create("DPanel", self.scrollPanel)
    card:SetPos(0, cardY)
    card:SetSize(cardW, cardH)

    local av1 = vgui.Create("bricks_server_circle_avatar", card)
    av1:SetSize(m.avatar, m.avatar)
    av1:SetPos(m.well1X, math.floor((m.headerH - m.avatar) / 2))

    local nameX = m.well1X + m.avatar + Scale(8)
    local name1, name2, arrowX, av2

    if involved then
        av1:SetSteamID(otherSid or "0", 64)
        name1 = otherName
    else
        av1:SetSteamID(log.sender_steamid64 or "0", 64)
        local headFree = cardW - nameX - Scale(32) - m.avatar - Scale(8) - m.pad - textWide(dateStr, F.date) - Scale(16)
        local n2Need = math.min(textWide(receiverName, F.name), math.floor(headFree / 2))
        name1 = fitText(senderName, F.name, math.max(Scale(120), headFree - n2Need))
        local n1w = textWide(name1, F.name)
        arrowX = nameX + n1w + Scale(16)
        av2 = vgui.Create("bricks_server_circle_avatar", card)
        av2:SetSize(m.avatar, m.avatar)
        av2:SetPos(arrowX + Scale(16), math.floor((m.headerH - m.avatar) / 2))
        av2:SetSteamID(log.receiver_steamid64 or "0", 64)
        name2 = receiverName
    end

    local accent = XeninUI.Theme.Accent

    local function paintWell(wx, plan, label, labelCol)
        draw.RoundedBox(8, wx, wellY, m.wellW, wellH, WELL)
        XeninUI:DrawShadowText(label, F.label, wx + m.wellPad + Scale(2), wellY + m.wellPad + m.labelH / 2 - Scale(2), labelCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER, 1, 150)
        if plan.hasChips then
            draw.RoundedBoxEx(8, wx, wellY + wellH - m.chipStrip, m.wellW, m.chipStrip, theme(1, 150), false, false, true, true)
            local cx = wx + m.wellPad
            for _, text in ipairs(plan.chips) do
                local tw = textWide(text, F.chip)
                local chipW = tw + Scale(20)
                local chipH = m.chipStrip - Scale(12)
                local cy = wellY + wellH - m.chipStrip + Scale(6)
                draw.RoundedBox(8, cx, cy, chipW, chipH, theme(3))
                draw.SimpleText(text, F.chip, cx + chipW / 2, cy + chipH / 2, Color(255, 255, 255, 220), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                cx = cx + chipW + m.gap
            end
        end
        if plan.empty then
            draw.SimpleText("Nothing", F.small, wx + m.wellW / 2, wellY + m.wellPad + m.labelH + m.emptyH / 2, TEXT_FAINT, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end

    card.Paint = function(_, w, h)
        draw.RoundedBox(8, 0, 0, w, h, CARD)
        draw.RoundedBoxEx(8, 0, 0, m.stripe, h, accent, true, false, true, false)

        local cy = m.headerH / 2
        draw.SimpleText(dateStr, F.date, w - m.pad, cy, TEXT_MUTED, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

        if involved then
            local dateW = textWide(dateStr, F.date)
            XeninUI:DrawShadowText(fitText(name1, F.name, w - m.pad - dateW - Scale(16) - nameX), F.name, nameX, cy, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER, 1, 150)
        else
            XeninUI:DrawShadowText(name1, F.name, nameX, cy, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER, 1, 150)
            BRICKS_SERVER.UNBOXING.Func.DrawArrow(arrowX, cy, Scale(9), TEXT_MUTED)
            local n2x = arrowX + Scale(16) + m.avatar + Scale(8)
            local dateW = textWide(dateStr, F.date)
            XeninUI:DrawShadowText(fitText(name2, F.name, w - m.pad - dateW - Scale(16) - n2x), F.name, n2x, cy, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER, 1, 150)
        end

        paintWell(m.well1X, leftPlan, fitText(leftLabel, F.label, m.innerW), leftCol)
        paintWell(m.well2X, rightPlan, fitText(rightLabel, F.label, m.innerW), rightCol)
    end

    for i, plan in ipairs({ leftPlan, rightPlan }) do
        local wx = i == 1 and m.well1X or m.well2X
        for _, entry in ipairs(plan.slots) do
            createItemSlot(card, entry, m, wx, wellY)
        end
    end

    return cardH
end

function PANEL:Paint(w, h)
    draw.RoundedBox(8, 0, 0, w, h, theme(2))
    if not IsValid(self.scrollPanel) then return end
    if not self.loading and #self.logs > 0 then return end
    local sx, sy = self.scrollPanel:GetPos()
    local sw, sh = self.scrollPanel:GetSize()
    if self.loading then
        XeninUI:DrawLoadingCircle(sx + sw / 2, sy + sh / 2, Scale(40), color_white)
    else
        draw.SimpleText("No trades found", self.F and self.F.name or "JobCreator:16", sx + sw / 2, sy + sh / 2, TEXT_FAINT, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

vgui.Register("bricks_server_unboxingmenu_tradelogs_x", PANEL, "DPanel")

