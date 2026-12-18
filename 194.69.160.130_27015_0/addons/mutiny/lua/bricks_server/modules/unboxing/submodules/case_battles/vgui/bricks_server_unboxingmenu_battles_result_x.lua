-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/submodules/case_battles/vgui/bricks_server_unboxingmenu_battles_result_x.lua
BRICKS_SERVER.UNBOXING.CASE_BATTLES = BRICKS_SERVER.UNBOXING.CASE_BATTLES or {}
CaseBattles = BRICKS_SERVER.UNBOXING.CASE_BATTLES
local CaseBattles = CaseBattles
local IsValid = IsValid
local pairs = pairs
local ipairs = ipairs

local PANEL = {}

local function Scale(n, mn, mx) return BRICKS_SERVER.Func.XScale(n, mn, mx) end

local overlay = Color(0, 0, 0, 200)

function PANEL:Init()
    self.Dismissed = false
end

function PANEL:Paint(w, h)
    surface.SetDrawColor(overlay)
    surface.DrawRect(0, 0, w, h)
end

function PANEL:FillPanel(battle, winnerSid, winnings, points, onClose, crystals)
    self.Battle = battle
    self.Winner = winnerSid
    self.Winnings = winnings or {}
    self.Points = points or {}
    self.Crystals = crystals or {}
    self.OnClose = onClose

    local card = vgui.Create("DPanel", self)
    card.Paint = function(_, w, h)
        XeninUI:DrawRoundedBox(8, 0, 0, w, h, XeninUI.Theme.Background)
    end
    self.Card = card

    local header = vgui.Create("DPanel", card)
    header:Dock(TOP)
    header:SetTall(Scale(132))
    header:DockMargin(Scale(16), Scale(16), Scale(16), 0)
    header:DockPadding(Scale(16), Scale(16), Scale(16), Scale(16))
    header.Paint = function(_, w, h)
        XeninUI:DrawRoundedBox(6, 0, 0, w, h, XeninUI.Theme.Green)
        XeninUI:DrawRoundedBox(6, 2, 2, w - 4, h - 4, XeninUI.Theme.Navbar)
    end

    local av = TDLib("DPanel", header)
    av:CircleAvatar()
    av:SetSteamID(winnerSid, 184)
    av:Dock(LEFT)
    av:SetWide(Scale(100))
    av:DockMargin(0, 0, Scale(16), 0)

    local winnerPly = player.GetBySteamID64(winnerSid)
    local nick = IsValid(winnerPly) and winnerPly:Nick() or "Unknown"
    local winnerPoints = self.Points[winnerSid] or 0

    local winnerLabel = battle.Mode == "crazy" and "WINNER - FEWEST POINTS WINS" or "WINNER"

    local rows = vgui.Create("XeninUI.TextRows.an", header)
    rows:Dock(FILL)
    rows:SetRows({
        { font = "BRS_X_Unboxing_14", text = winnerLabel, color = battle.Mode == "crazy" and XeninUI.Theme.Purple or XeninUI.Theme.Green },
        { font = "BRS_X_Unboxing_24B", text = nick, color = color_white },
        { font = "BRS_X_Unboxing_18", text = winnerPoints .. " points", color = Color(220, 220, 220) },
    })

    local closeBtn = vgui.Create("DButton", card)
    closeBtn:Dock(BOTTOM)
    closeBtn:SetTall(Scale(48))
    closeBtn:DockMargin(Scale(16), 0, Scale(16), Scale(16))
    closeBtn:SetText("")
    closeBtn.A = 0
    closeBtn.Paint = function(s, w, h)
        if not s:IsDown() and s:IsHovered() then s.A = math.min(s.A + 20, 220) else s.A = math.max(s.A - 20, 0) end
        draw.RoundedBox(6, 0, 0, w, h, XeninUI.Theme.Navbar)
        draw.RoundedBox(6, 0, 0, w, h, ColorAlpha(XeninUI.Theme.Accent, math.max(80, s.A)))
        draw.SimpleText("Return to battles", "BRS_X_Unboxing_18", w/2, h/2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    closeBtn.DoClick = function()
        if self.Dismissed then return end
        self.Dismissed = true
        if self.OnClose then self.OnClose() end
    end

    local body = vgui.Create("DScrollPanel", card)
    body:Dock(FILL)
    body:DockMargin(Scale(16), Scale(12), Scale(16), Scale(12))
    self.Body = body

    local participants = battle.Participants or {}
    local sortedPlayers = {}
    for _, sid64 in ipairs(participants) do sortedPlayers[#sortedPlayers + 1] = sid64 end
    local crazy = battle.Mode == "crazy"
    table.sort(sortedPlayers, function(a, b)
        local pa, pb = self.Points[a] or 0, self.Points[b] or 0
        if crazy then return pa < pb end
        return pa > pb
    end)

    for _, sid64 in ipairs(sortedPlayers) do
        self:BuildPlayerRow(body, sid64)
    end

    self.PerformLayout = function(s, w, h)
        local cw = math.min(w * 0.85, 1100)
        local ch = math.min(h * 0.92, 820)
        card:SetSize(cw, ch)
        card:SetPos((w - cw) / 2, (h - ch) / 2)
    end
end

function PANEL:BuildPlayerRow(parent, sid64)
    local items = self.Winnings[sid64] or {}
    local pts = self.Points[sid64] or 0
    local isWinner = sid64 == self.Winner

    local p = player.GetBySteamID64(sid64)
    local nick = IsValid(p) and p:Nick() or "Unknown"

    local row = vgui.Create("DPanel", parent)
    row:Dock(TOP)
    row:DockMargin(0, 0, 0, Scale(8))
    row:DockPadding(Scale(10), Scale(10), Scale(10), Scale(10))
    row.Paint = function(_, w, h)
        draw.RoundedBox(6, 0, 0, w, h, isWinner and ColorAlpha(XeninUI.Theme.Green, 50) or XeninUI.Theme.Navbar)
        draw.RoundedBoxEx(6, 0, 0, 4, h, isWinner and XeninUI.Theme.Green or Color(80, 80, 80), true, false, true, false)
    end

    local left = vgui.Create("DPanel", row)
    left:Dock(LEFT)
    left:SetWide(Scale(180))
    left.Paint = function() end

    local avSmall = TDLib("DPanel", left)
    avSmall:CircleAvatar()
    avSmall:SetSteamID(sid64, 96)
    avSmall:Dock(LEFT)
    avSmall:SetWide(Scale(72))
    avSmall:DockMargin(0, 0, Scale(10), 0)

    local infoRows = vgui.Create("XeninUI.TextRows.an", left)
    infoRows:Dock(FILL)
    infoRows:SetRows({
        { font = "BRS_X_Unboxing_18", text = nick, color = color_white },
        { font = "BRS_X_Unboxing_16B", text = pts .. " pts", color = isWinner and XeninUI.Theme.Green or Color(220, 220, 220) },
        { font = "BRS_X_Unboxing_14", text = #items .. " item" .. (#items == 1 and "" or "s"), color = Color(170, 170, 170) },
    })

    local right = vgui.Create("DPanel", row)
    right:Dock(FILL)
    right:DockMargin(Scale(10), 0, 0, 0)
    right.Paint = function() end

    local grid = vgui.Create("DIconLayout", right)
    grid:Dock(TOP)
    grid:SetSpaceX(Scale(6))
    grid:SetSpaceY(Scale(6))

    local slotSize = Scale(72)
    local cols = 8
    local crystals = (self.Crystals or {})[sid64] or {}
    for idx, itemKey in ipairs(items) do
        local cfg = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(itemKey)
        if not cfg then continue end

        local slot = grid:Add("bricks_server_unboxingmenu_itemslot_x")
        slot:SetSize(slotSize, slotSize * 1.15)
        local crystal = crystals[idx]
        if crystal and crystal ~= false and crystal ~= "" then
            slot:SetInstanceDataOverride({ Crystal = crystal })
        end
        slot:FillPanel(itemKey, 1)

        local pts = CaseBattles:GetPointsFromItem(itemKey)
        if IsValid(slot.Button) then
            slot.Button:SetCooltip(pts .. " point" .. (pts == 1 and "" or "s"), 0)
        end
    end

    row.PerformLayout = function(s, w, h)
        cols = math.max(1, math.floor((w - Scale(180) - Scale(20)) / (slotSize + Scale(6))))
        local rows = math.max(1, math.ceil(#items / cols))
        local desired = math.max(slotSize * 1.15 + Scale(20), rows * (slotSize * 1.15 + Scale(6)) + Scale(20))
        s:SetTall(math.max(Scale(110), math.ceil(desired)))
        grid:SetTall(rows * (slotSize * 1.15 + Scale(6)))
    end
end

vgui.Register("bricks_server_unboxingmenu_battles_result_x", PANEL, "DPanel")

