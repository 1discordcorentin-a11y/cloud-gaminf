-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_hud/f4/cl_leaderboards.lua
local S = MutinyUI.M

local fontsMade = false
local function Fonts()
    if fontsMade then return end
    fontsMade = true
    F4Menu:CreateFont("F4LB.Tab", 15)
    F4Menu:CreateFont("F4LB.Name", 18)
end

local LBX_TEXT = Color(225, 225, 225)
local LBX_MUTED = Color(150, 150, 150)
local LBX_SUB = Color(105, 105, 105)

local function LBX_Hover(pnl)
    local rate = FrameTime() * 8
    pnl.HoverAmt = pnl:IsHovered() and math.min(1, pnl.HoverAmt + rate) or math.max(0, pnl.HoverAmt - rate)
end

local LB_BOARDS = {
    { id = 1, label = "Richest",    money = true,  iconId = "mty_lb_crown", unit = "Balance",    hint = "Top 30 richest players active in the last 30 days" },
    { id = 2, label = "Wagered",    money = true,  iconId = "mty_lb_chip",  unit = "Wagered",    hint = "Most wagered this month" },
    { id = 3, label = "Cases",      money = false, iconId = "mty_lb_case",  unit = "Cases",      hint = "Most cases opened this month" },
    { id = 4, label = "Challenges", money = false, iconId = "mty_lb_medal", unit = "Challenges", hint = "Most challenges completed this month" },
}

local LB_MONEY = Color(100, 255, 100)

net.Receive("F4Leaderboard:Data", function()
    local board = net.ReadUInt(8)
    local len = net.ReadUInt(16)
    local compressed = net.ReadData(len)
    local json = compressed and util.Decompress(compressed)
    local data = json and util.JSONToTable(json) or {}
    hook.Run("F4Leaderboard:Received", board, data)
end)

local LB = {}

function LB:Init()
    Fonts()
    self.Board = 1
    self.Rows = nil
    self.Loading = true
    self.Placeholder = {k = MutinyUI.MenuScale(), outside = ""}
    self:DockPadding(S(16), S(16), S(16), S(16))

    self.Header = self:Add("Panel")
    self.Header:Dock(TOP)
    self.Header:SetTall(S(112))
    self.Header:DockMargin(0, 0, 0, S(8))

    self.TitleRow = self.Header:Add("Panel")
    self.TitleRow:Dock(TOP)
    self.TitleRow:SetTall(S(68))
    self.TitleRow.Paint = function(pnl, w, h)
        local board = LB_BOARDS[self.Board]
        UnifiedGambling.UI.Leaderboard.PaintHeader(w, h, board.label, board.hint, self.Rows or self.Placeholder, self.Tabs[self.Board])
    end

    self.TabRow = self.Header:Add("Panel")
    self.TabRow:Dock(TOP)
    self.TabRow:SetTall(S(34))
    self.TabRow:DockMargin(0, S(10), 0, 0)

    self.Tabs = {}
    for _, b in ipairs(LB_BOARDS) do
        self:CreateTab(b)
    end

    self.Scroll = self:Add("XeninUI.Scrollpanel.Wyvern")
    self.Scroll:Dock(FILL)
    self.Scroll:DockMargin(0, S(8), 0, 0)
    self.Scroll.VBar:SetWide(S(8))

    hook.Add("F4Leaderboard:Received", self, function(pnl, board, data)
        if not IsValid(pnl) then return end
        if board ~= pnl.Board then return end
        pnl.Loading = false
        pnl:Populate(data)
    end)

    self:Request()
end

function LB:CreateTab(b)
    local btn = self.TabRow:Add("DButton")
    btn:Dock(LEFT)
    btn:DockMargin(0, 0, S(6), 0)
    btn:SetText("")
    btn.HoverAmt = 0
    XeninUI:DownloadIcon(btn, b.iconId)

    surface.SetFont("F4LB.Tab")
    local tw = surface.GetTextSize(b.label)
    btn:SetWide(tw + S(62))

    btn.Paint = function(pnl, w, h)
        LBX_Hover(pnl)
        local active = self.Board == b.id

        XeninUI:DrawRoundedBox(6, 0, 0, w, h, active and XeninUI.Theme.Accent or XeninUI.Theme.Navbar)
        if not active and pnl.HoverAmt > 0.01 then
            XeninUI:DrawRoundedBox(6, 0, 0, w, h, ColorAlpha(color_white, 9 * pnl.HoverAmt))
        end

        local icon = S(18)
        local sx = w / 2 - (icon + S(8) + tw) / 2
        XeninUI:DrawIcon(sx, h / 2 - S(9), icon, icon, pnl, active and color_white or LBX_MUTED)
        draw.SimpleText(b.label, "F4LB.Tab", sx + S(26), h / 2, active and color_white or LBX_MUTED, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    btn.DoClick = function()
        surface.PlaySound("UI/buttonclick.wav")
        self.Board = b.id
        self:Request()
    end

    self.Tabs[b.id] = btn
end

function LB:Request()
    self.Loading = true
    self.Rows = nil
    if IsValid(self.Scroll) then self.Scroll:Clear() end
    net.Start("F4Leaderboard:Request")
        net.WriteUInt(self.Board, 8)
    net.SendToServer()
end

function LB:OnSwitchedTo()
    self:Request()
end

function LB:Populate(data)
    if not IsValid(self.Scroll) then return end
    self.Scroll:Clear()

    local board = LB_BOARDS[self.Board]
    local money = board.money
    local rows = {format = money and DarkRP.formatMoney or string.Comma, k = MutinyUI.MenuScale()}

    for i, entry in ipairs(data) do
        local value = tonumber(entry.value) or 0
        rows[i] = {
            sid = entry.steamid,
            name = entry.name or "Unknown",
            num = value,
            text = rows.format(value),
            col = money and LB_MONEY or LBX_TEXT
        }
    end
    self.Rows = rows

    if #rows == 0 then
        local nd = self.Scroll:Add("Panel")
        nd:Dock(TOP)
        nd:SetTall(S(120))
        nd.Paint = function(pnl, w, h)
            draw.SimpleText("No players ranked yet", "F4LB.Name", w / 2, h / 2, LBX_SUB, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        return
    end

    UnifiedGambling.UI.Leaderboard.Build(self.Scroll, rows, board.unit)
end

function LB:Paint(w, h)
    if self.Loading then
        XeninUI:DrawLoadingCircle(w / 2, h / 2, S(120))
    end
end

function LB:OnRemove()
    hook.Remove("F4Leaderboard:Received", self)
end

vgui.Register("F4Menu.Leaderboards", LB, "DPanel")

