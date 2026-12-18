-- oink.industries
-- lua source: addons/mutiny/lua/loansys/ui/credit.lua
local PANEL = {}
local UI = LoanSys.UI

local HISTORY_ROW = {}

function HISTORY_ROW:Init()
	self:SetMouseInputEnabled(true)
end

function HISTORY_ROW:SetEntry(entry)
	self.Entry = entry
end

function HISTORY_ROW:OnCursorEntered() self.Hovered = true end
function HISTORY_ROW:OnCursorExited() self.Hovered = false end

function HISTORY_ROW:Paint(w, h)
	local s = UI.S
	local e = self.Entry or {}
	local status = e.status or ""
	local pillTxt, pillCol = UI.PillForStatus(status, 0)
	local accent = UI.StatusAccent(status, 0)

	UI.LeftStripe(w, h, accent, UI.Hover(self, self.Hovered))

	local padX = s(14)
	local moneyTxt = UI.Money(e.principal or 0)
	surface.SetFont("LoanSys.16")
	local moneyW = surface.GetTextSize(moneyTxt)

	local name = UI.FitText("From " .. (e.lender_name or "Unknown"), "LoanSys.16", w - padX * 2 - moneyW - UI.PillWide(pillTxt) - s(24))
	draw.SimpleText(name, "LoanSys.16", padX, s(10), UI.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
	draw.SimpleText(moneyTxt, "LoanSys.16", w - padX, s(10), UI.Text, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)

	surface.SetFont("LoanSys.16")
	local nameW = surface.GetTextSize(name)
	UI.Pill(padX + nameW + s(10), s(9), pillTxt, pillCol)

	local sub = string.format("%d of %d payments, %d%% interest, %s",
		e.payments_made or 0, e.payment_count or 0, e.interest_pct or 0, UI.DateText(e.created_at))
	draw.SimpleText(UI.FitText(sub, "LoanSys.14", w - padX * 2), "LoanSys.14", padX, s(34), UI.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

	local frac = (tonumber(e.payment_count) or 0) > 0 and (tonumber(e.payments_made) or 0) / e.payment_count or 0
	UI.Progress(padX, s(56), w - padX * 2, s(5), frac, accent)
end

vgui.Register("LoanSys.HistoryRow", HISTORY_ROW, "Panel")

local FACTOR_ROW = {}

function FACTOR_ROW:SetFactor(factor)
	self.Factor = factor
end

function FACTOR_ROW:Paint(w, h)
	local s = UI.S
	local f = self.Factor or {}
	local impact = tonumber(f.impact) or 0
	local col = impact > 0 and UI.Green() or (impact < 0 and UI.Red() or UI.Neutral)

	UI.LeftStripe(w, h, col)

	local padX = s(14)
	draw.SimpleText(f.name or "", "LoanSys.16", padX, s(8), UI.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
	draw.SimpleText(UI.FitText(f.desc or "", "LoanSys.14", w - padX * 2 - s(60)), "LoanSys.14", padX, s(26), UI.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

	local sign = impact > 0 and "+" or ""
	draw.SimpleText(sign .. impact, "LoanSys.20", w - padX, h / 2, col, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
end

vgui.Register("LoanSys.FactorRow", FACTOR_ROW, "Panel")

function PANEL:Init()
	self.Report = nil

	local s = UI.S

	self.Head = UI.PageHeader(self, "Credit Report", "How lenders see you, and why")
	self.Head:Dock(TOP)
	self.Head:DockMargin(s(18), s(16), s(18), s(12))
	self.Head:SetTall(s(52))

	self.TopCard = self:Add("Panel")
	self.TopCard:Dock(TOP)
	self.TopCard:DockMargin(s(18), 0, s(18), s(12))
	self.TopCard:SetTall(s(150))
	self.TopCard.Paint = function(_, w, h) self:PaintTopCard(w, h) end

	self.Cols = self:Add("Panel")
	self.Cols:Dock(FILL)
	self.Cols:DockMargin(s(18), 0, s(18), s(16))
	self.Cols.Paint = function() end

	self.FactorsCard = self.Cols:Add("Panel")
	self.FactorsCard:Dock(LEFT)
	self.FactorsCard.Paint = function(_, w, h)
		XeninUI:DrawRoundedBox(s(6), 0, 0, w, h, UI.Navbar())
		draw.SimpleText("WHAT MOVES YOUR SCORE", "LoanSys.14", s(14), s(12), UI.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		UI.DrawDivider(s(14), s(34), w - s(28))
	end

	self.FactorsScroll = self.FactorsCard:Add("XeninUI.Scrollpanel.Wyvern")
	self.FactorsScroll:Dock(FILL)
	self.FactorsScroll:DockMargin(s(12), s(42), s(12), s(12))

	self.FactorsCanvas = self.FactorsScroll:Add("Panel")
	self.FactorsCanvas:Dock(TOP)
	self.FactorsCanvas:SetTall(0)
	self.FactorsCanvas.Paint = function() end

	self.HistoryCard = self.Cols:Add("Panel")
	self.HistoryCard:Dock(FILL)
	self.HistoryCard:DockMargin(s(12), 0, 0, 0)
	self.HistoryCard.Paint = function(_, w, h)
		XeninUI:DrawRoundedBox(s(6), 0, 0, w, h, UI.Navbar())
		draw.SimpleText("LOAN HISTORY", "LoanSys.14", s(14), s(12), UI.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		UI.DrawDivider(s(14), s(34), w - s(28))
		if self.Report and #(self.Report.history or {}) == 0 then
			draw.SimpleText("No loans yet", "LoanSys.16", w / 2, h / 2, UI.Dim, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
	end

	self.HistoryScroll = self.HistoryCard:Add("XeninUI.Scrollpanel.Wyvern")
	self.HistoryScroll:Dock(FILL)
	self.HistoryScroll:DockMargin(s(12), s(42), s(12), s(12))

	self.HistoryCanvas = self.HistoryScroll:Add("Panel")
	self.HistoryCanvas:Dock(TOP)
	self.HistoryCanvas:SetTall(0)
	self.HistoryCanvas.Paint = function() end

	hook.Add("LoanSys.CreditReportReceived", self, function(p, report)
		if not IsValid(p) then return end
		local lp = LocalPlayer()
		if not IsValid(lp) then return end
		if report.sid and report.sid ~= lp:SteamID64() then return end
		p:SetReport(report)
	end)

	self:Refresh()
end

function PANEL:Refresh()
	UI.BeginRequest(self, "LoanSys.Credit.Request", function()
		net.Start("LoanSys.RequestCreditReport")
		net.WriteString("self")
		net.SendToServer()
	end)
end

function PANEL:PaintTopCard(w, h)
	local s = UI.S
	local r = self.Report

	if not r then
		UI.LeftStripe(w, h, UI.Neutral)
		draw.SimpleText("Loading your credit report", "LoanSys.14", w / 2, h / 2, UI.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		return
	end

	local tier = UI.TierColor(r.tier_color)
	local smin = tonumber(r.score_min) or 300
	local smax = tonumber(r.score_max) or 850
	local score = tonumber(r.score) or smin

	UI.LeftStripe(w, h, tier)

	local padX = s(18)
	local leftW = s(300)

	draw.SimpleText("CREDIT SCORE", "LoanSys.14", padX, s(14), UI.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
	draw.SimpleText(tostring(score), "LoanSys.48", padX, s(30), tier, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

	surface.SetFont("LoanSys.48")
	local scoreW = surface.GetTextSize(tostring(score))
	draw.SimpleText("of " .. smax, "LoanSys.14", padX + scoreW + s(8), s(60), UI.Dim, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

	local tierTxt = string.upper(r.tier_name or r.tier or "")
	if tierTxt ~= "" then
		UI.Pill(padX, s(88), tierTxt, tier)
	end

	local frac = smax > smin and math.Clamp((score - smin) / (smax - smin), 0, 1) or 0
	UI.Progress(padX, h - s(26), leftW - padX - s(16), s(6), frac, tier)
	draw.SimpleText(tostring(smin), "LoanSys.14", padX, h - s(18), UI.Dim, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
	draw.SimpleText(tostring(smax), "LoanSys.14", leftW - s(16), h - s(18), UI.Dim, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)

	surface.SetDrawColor(UI.DividerCol)
	surface.DrawRect(leftW, s(14), 1, h - s(28))

	local stats = r.stats or {}
	local onTime = "-"
	if (tonumber(stats.payments_total) or 0) > 0 then
		onTime = string.format("%d%%", math.floor(((stats.payments_total - (stats.payments_late or 0)) / stats.payments_total) * 100))
	end

	local x0 = leftW + s(20)
	local colW = (w - x0 - s(16)) / 3
	local rowA = s(24)
	local rowB = s(84)

	local statW = colW - s(10)
	UI.Stat(x0, rowA, "Loans repaid", tostring(stats.completed or 0), UI.Green(), false, statW)
	UI.Stat(x0 + colW, rowA, "Defaulted", tostring(stats.defaulted or 0), (tonumber(stats.defaulted) or 0) > 0 and UI.Red() or UI.Muted, false, statW)
	UI.Stat(x0 + colW * 2, rowA, "Active now", tostring(stats.active or 0), UI.Accent(), false, statW)

	UI.Stat(x0, rowB, "On-time rate", onTime, nil, false, statW)
	UI.Stat(x0 + colW, rowB, "Total borrowed", UI.Money(stats.total_borrowed or 0), nil, false, statW)
	UI.Stat(x0 + colW * 2, rowB, "Total repaid", UI.Money(stats.total_repaid or 0), UI.Green(), false, statW)
end

function PANEL:SetReport(report)
	local s = UI.S
	self.Report = report
	UI.EndRequest(self)

	self.FactorsCanvas:Clear()
	local ftotal = 0
	for _, f in ipairs(report.factors or {}) do
		local row = self.FactorsCanvas:Add("LoanSys.FactorRow")
		row:Dock(TOP)
		row:DockMargin(0, 0, s(6), s(8))
		row:SetTall(s(48))
		row:SetFactor(f)
		ftotal = ftotal + s(48) + s(8)
	end
	self.FactorsCanvas:SetTall(ftotal)

	self.HistoryCanvas:Clear()
	local htotal = 0
	for _, e in ipairs(report.history or {}) do
		local row = self.HistoryCanvas:Add("LoanSys.HistoryRow")
		row:Dock(TOP)
		row:DockMargin(0, 0, s(6), s(8))
		row:SetTall(s(72))
		row:SetEntry(e)
		htotal = htotal + s(72) + s(8)
	end
	self.HistoryCanvas:SetTall(htotal)

	self:InvalidateLayout()
end

function PANEL:OnSwitchedTo()
	self:Refresh()
end

function PANEL:OnMousePressed()
	if self.LoadFailed then
		self:Refresh()
	end
end

function PANEL:PerformLayout(w, h)
	local s = UI.S
	self.FactorsCard:SetWide(math.floor((w - s(48)) * 0.46))
end

function PANEL:PaintOver(w, h)
	if not self.Report then
		UI.PaintPanelState(self, w, h)
	end
end

function PANEL:Paint() end

vgui.Register("LoanSys.Credit", PANEL, "XeninUI.Panel")

