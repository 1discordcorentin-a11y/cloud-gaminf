-- oink.industries
-- lua source: addons/mutiny/lua/loansys/ui/make_offer.lua
local PANEL = {}
local UI = LoanSys.UI

local function fieldRow(parent, defs)
	local s = UI.S
	local row = parent:Add("Panel")
	row:Dock(TOP)
	row:DockMargin(0, 0, s(8), s(12))
	row:SetTall(s(54))
	row.Paint = function() end
	row.Fields = {}

	for _, d in ipairs(defs) do
		local holder = row:Add("Panel")
		holder.Label = d.label
		holder.Paint = function(p, w, h)
			draw.SimpleText(string.upper(p.Label), "LoanSys.14", 0, 0, UI.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		end

		local e = holder:Add("XeninUI.TextEntry")
		e:Dock(BOTTOM)
		e:SetTall(s(32))
		e:SetPlaceholder(d.placeholder)
		if IsValid(e.textentry) and e.textentry.SetNumeric then
			e.textentry:SetNumeric(true)
		end
		holder.Entry = e

		table.insert(row.Fields, holder)
	end

	row.PerformLayout = function(p, w, h)
		local n = #p.Fields
		if n == 0 then return end
		local gap = s(10)
		local cw = (w - gap * (n - 1)) / n
		for i, f in ipairs(p.Fields) do
			f:SetPos((cw + gap) * (i - 1), 0)
			f:SetSize(cw, h)
		end
	end

	return row
end

function PANEL:Init()
	self.SelectedRow = nil
	self.Players = {}
	self.PlayerSummaries = {}
	self.IsBanned = false
	self.SelectedReport = nil
	self.Sending = false

	local s = UI.S

	self.Head = UI.PageHeader(self, "Make a Loan Offer", "Pick a borrower, set your terms, send the offer")
	self.Head:Dock(TOP)
	self.Head:DockMargin(s(18), s(16), s(18), s(12))
	self.Head:SetTall(s(52))

	self.BanBar = self:Add("Panel")
	self.BanBar:Dock(TOP)
	self.BanBar:DockMargin(s(18), 0, s(18), 0)
	self.BanBar:SetTall(0)
	self.BanBar.Paint = function(_, w, h)
		if h <= 0 then return end
		UI.LeftStripe(w, h, UI.Red())
		draw.SimpleText("You are blacklisted from lending", "LoanSys.14", s(16), h / 2, UI.Red(), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end

	self.Body = self:Add("Panel")
	self.Body:Dock(FILL)
	self.Body:DockMargin(s(18), 0, s(18), s(16))
	self.Body.Paint = function() end

	self:BuildLeft()
	self:BuildRight()

	hook.Add("LoanSys.PlayersReceived", self, function(p, list)
		if not IsValid(p) then return end
		p:PopulatePlayers(list)
	end)

	hook.Add("LoanSys.CreateOfferResult", self, function(p, ok)
		if not IsValid(p) then return end
		p.Sending = false
		if IsValid(p.SubmitBtn) then
			p.SubmitBtn:SetText("SEND OFFER")
			p.SubmitBtn:SetEnabled(true)
		end
		if ok then p:Reset() end
	end)

	hook.Add("LoanSys.BanStatusReceived", self, function(p, banned)
		if not IsValid(p) then return end
		p.IsBanned = banned
		if IsValid(p.BanBar) then
			p.BanBar:SetTall(banned and s(34) or 0)
			p.BanBar:DockMargin(s(18), 0, s(18), banned and s(12) or 0)
		end
	end)

	hook.Add("LoanSys.CreditSummaryReceived", self, function(p, summary)
		if not IsValid(p) then return end
		p.PlayerSummaries[summary.sid] = summary
		for _, child in ipairs(IsValid(p.PlayerCanvas) and p.PlayerCanvas:GetChildren() or {}) do
			if child.GetSid and child:GetSid() == summary.sid and child.SetSummary then
				child:SetSummary(summary)
			end
		end
	end)

	hook.Add("LoanSys.CreditReportReceived", self, function(p, report)
		if not IsValid(p) then return end
		if IsValid(p.SelectedRow) and p.SelectedRow:GetSid() == report.sid then
			p.SelectedReport = report
		end
	end)
end

function PANEL:BuildLeft()
	local s = UI.S

	self.Left = self.Body:Add("Panel")
	self.Left:Dock(LEFT)
	self.Left:SetWide(s(300))
	self.Left.Paint = function(_, w, h)
		XeninUI:DrawRoundedBox(s(6), 0, 0, w, h, UI.Navbar())
		draw.SimpleText("CHOOSE A BORROWER", "LoanSys.14", s(12), s(12), UI.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
	end

	self.Search = self.Left:Add("XeninUI.TextEntry")
	self.Search:Dock(TOP)
	self.Search:DockMargin(s(12), s(34), s(12), s(8))
	self.Search:SetTall(s(32))
	self.Search:SetPlaceholder("Search players...")
	if XeninUI.Materials and XeninUI.Materials.Search then
		self.Search:SetIcon(XeninUI.Materials.Search)
	end
	if IsValid(self.Search.textentry) then
		self.Search.textentry:SetUpdateOnType(true)
		self.Search.textentry.OnValueChange = function(_, val)
			self:PopulatePlayers(self.Players, val)
		end
	end

	self.PlayerList = self.Left:Add("XeninUI.Scrollpanel.Wyvern")
	self.PlayerList:Dock(FILL)
	self.PlayerList:DockMargin(s(12), 0, s(12), s(12))

	self.PlayerCanvas = self.PlayerList:Add("Panel")
	self.PlayerCanvas:Dock(TOP)
	self.PlayerCanvas:SetTall(0)
	self.PlayerCanvas.Paint = function() end
end

function PANEL:BuildRight()
	local s = UI.S

	self.Right = self.Body:Add("Panel")
	self.Right:Dock(FILL)
	self.Right:DockMargin(s(12), 0, 0, 0)
	self.Right.Paint = function() end

	self.Profile = self.Right:Add("Panel")
	self.Profile:Dock(TOP)
	self.Profile:DockMargin(0, 0, 0, s(12))
	self.Profile:SetTall(s(112))
	self.Profile.Paint = function(_, w, h) self:PaintProfile(w, h) end

	self.SubmitBtn = UI.Btn(self.Right, "Send Offer", UI.Green(), function() self:Submit() end)
	self.SubmitBtn:Dock(BOTTOM)
	self.SubmitBtn:DockMargin(0, s(12), 0, 0)
	self.SubmitBtn:SetTall(s(42))

	self.Summary = self.Right:Add("Panel")
	self.Summary:Dock(BOTTOM)
	self.Summary:DockMargin(0, s(12), 0, 0)
	self.Summary:SetTall(s(72))
	self.Summary.Paint = function(_, w, h) self:PaintSummary(w, h) end

	self.Form = self.Right:Add("XeninUI.Scrollpanel.Wyvern")
	self.Form:Dock(FILL)
	self.Form.Paint = function() end

	UI.SectionLabel(self.Form, "Loan terms"):DockMargin(0, 0, s(8), s(10))

	local money = fieldRow(self.Form, {
		{ label = "Principal", placeholder = "10000" },
		{ label = "Interest %", placeholder = "10" },
	})
	self.Principal = money.Fields[1].Entry
	self.Interest = money.Fields[2].Entry

	local sched = fieldRow(self.Form, {
		{ label = "Payments", placeholder = "5" },
		{ label = "Every (hours)", placeholder = "24" },
	})
	self.Payments = sched.Fields[1].Entry
	self.Freq = sched.Fields[2].Entry

	local fees = fieldRow(self.Form, {
		{ label = "Late fee (optional)", placeholder = "0" },
	})
	self.LateFee = fees.Fields[1].Entry

	UI.SectionLabel(self.Form, "Collateral"):DockMargin(0, s(4), s(8), s(10))

	self.CollateralBar = self.Form:Add("Panel")
	self.CollateralBar:Dock(TOP)
	self.CollateralBar:DockMargin(0, 0, s(8), s(8))
	self.CollateralBar:SetTall(s(26))
	self.CollateralBar.Paint = function() end

	self.CollateralToggle = self.CollateralBar:Add("XeninUI.CheckboxV2")
	self.CollateralToggle:Dock(LEFT)
	self.CollateralToggle:SetWide(s(26))
	self.CollateralToggle.TextColor = UI.Text
	self.CollateralToggle.Text = ""
	self.CollateralToggle:SetState(false, true)
	self.CollateralToggle.OnStateChanged = function()
		self:UpdateCollateralVisibility()
	end

	self.CollateralLabel = self.CollateralBar:Add("DLabel")
	self.CollateralLabel:Dock(FILL)
	self.CollateralLabel:DockMargin(s(8), 0, 0, 0)
	self.CollateralLabel:SetFont("LoanSys.14")
	self.CollateralLabel:SetTextColor(UI.Text)
	self.CollateralLabel:SetText("Require the borrower to put up items")
	self.CollateralLabel:SetMouseInputEnabled(true)
	self.CollateralLabel.OnMousePressed = function()
		self.CollateralToggle:SetState(not self.CollateralToggle.State)
	end

	self.CollateralPanel = self.Form:Add("Panel")
	self.CollateralPanel:Dock(TOP)
	self.CollateralPanel:DockMargin(0, 0, s(8), 0)
	self.CollateralPanel:SetTall(0)
	self.CollateralPanel.Paint = function() end

	local coll = fieldRow(self.CollateralPanel, {
		{ label = "Items", placeholder = "3" },
		{ label = "After missed payments", placeholder = "2" },
	})
	self.CollateralCount = coll.Fields[1].Entry
	self.CollateralStrikes = coll.Fields[2].Entry

	self.PickBar = self.CollateralPanel:Add("Panel")
	self.PickBar:Dock(TOP)
	self.PickBar:DockMargin(0, 0, 0, s(6))
	self.PickBar:SetTall(s(30))
	self.PickBar.Paint = function() end

	self.PickBtn = UI.SmallBtn(self.PickBar, "Choose their items", UI.Accent(), function()
		self:OpenItemPicker()
	end)

	self.PickClear = UI.SmallBtn(self.PickBar, "Any items", UI.Neutral, function()
		self.WantItems = nil
		self:UpdateCollateralVisibility()
	end)

	self.PickLabel = self.PickBar:Add("DLabel")
	self.PickLabel:SetFont("LoanSys.14")
	self.PickLabel:SetTextColor(UI.Muted)
	self.PickLabel:SetText("")

	self.PickBar.PerformLayout = function(_, w, h)
		self.PickBtn:SetSize(s(160), s(28))
		self.PickBtn:SetPos(0, (h - s(28)) / 2)
		self.PickClear:SetSize(s(90), s(28))
		self.PickClear:SetPos(s(168), (h - s(28)) / 2)
		self.PickLabel:SetPos(s(266), 0)
		self.PickLabel:SetSize(math.max(s(20), w - s(266)), h)
	end

	self.CollateralHint = self.CollateralPanel:Add("DLabel")
	self.CollateralHint:Dock(TOP)
	self.CollateralHint:SetFont("LoanSys.14")
	self.CollateralHint:SetTextColor(UI.Muted)
	self.CollateralHint:SetText("Items are held by the bank until the loan is repaid. If the borrower defaults, you receive them.")
	self.CollateralHint:SetWrap(true)
	self.CollateralHint:SetAutoStretchVertical(true)
	self.CollateralHint:SetTall(s(46))

	self:UpdateCollateralVisibility()
end

function PANEL:Terms()
	local function num(entry)
		if not IsValid(entry) then return 0 end
		return tonumber(entry:GetText()) or 0
	end
	return num(self.Principal), num(self.Interest), num(self.Payments), num(self.Freq)
end

function PANEL:PaintSummary(w, h)
	local s = UI.S
	local principal, interest, payments = self:Terms()

	UI.LeftStripe(w, h, UI.Green())

	if principal <= 0 or payments <= 0 then
		draw.SimpleText("Fill in the terms to preview the deal", "LoanSys.14", w / 2, h / 2, UI.Dim, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		return
	end

	local per = math.ceil((principal * (1 + interest / 100)) / math.max(1, payments))
	local total = per * payments
	local profit = total - principal

	local padX = s(16)
	local colW = (w - padX * 2) / 3

	local statW = colW - s(10)
	UI.Stat(padX, s(14), "Per payment", UI.Money(per), nil, false, statW)
	UI.Stat(padX + colW, s(14), "They repay", UI.Money(total), nil, false, statW)
	UI.Stat(padX + colW * 2, s(14), "Your profit", UI.Money(profit), profit > 0 and UI.Green() or UI.Muted, false, statW)

	local line = string.format("%d payments, %s each", payments, UI.Money(per))
	draw.SimpleText(UI.FitText(line, "LoanSys.14", w - padX * 2), "LoanSys.14", w - padX, h - s(18), UI.Dim, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
end

function PANEL:PaintProfile(w, h)
	local s = UI.S
	local sid = IsValid(self.SelectedRow) and self.SelectedRow:GetSid() or nil

	if not sid then
		UI.LeftStripe(w, h, UI.Neutral)
		draw.SimpleText("No borrower selected", "LoanSys.16", w / 2, h / 2 - s(10), UI.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		draw.SimpleText("Pick a player on the left to see their credit", "LoanSys.14", w / 2, h / 2 + s(11), UI.Dim, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		return
	end

	local report = self.SelectedReport
	if not report or report.sid ~= sid then
		UI.LeftStripe(w, h, UI.Neutral)
		draw.SimpleText("Loading credit report", "LoanSys.14", w / 2, h / 2, UI.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		return
	end

	local tierCol = UI.TierColor(report.tier_color)
	UI.LeftStripe(w, h, tierCol)

	local padX = s(16)
	draw.SimpleText("BORROWER", "LoanSys.14", padX, s(10), UI.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
	draw.SimpleText(UI.FitText(self.SelectedRow.PlayerData.name or "", "LoanSys.20", w * 0.45), "LoanSys.20", padX, s(26), UI.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

	local score = tostring(report.score or "-")
	draw.SimpleText(score, "LoanSys.28", w - padX, s(12), tierCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
	surface.SetFont("LoanSys.28")
	local sw = surface.GetTextSize(score)
	local tierTxt = string.upper(report.tier or report.tier_name or "")
	if tierTxt ~= "" then
		UI.Pill(w - padX - sw - s(10) - UI.PillWide(tierTxt), s(18), tierTxt, tierCol)
	end

	local onTime = "-"
	if report.ontime_pct ~= nil then
		onTime = math.floor(tonumber(report.ontime_pct) or 0) .. "%"
	end

	local y = s(60)
	local colW = (w - padX * 2) / 4
	local statW = colW - s(10)
	UI.Stat(padX, y, "Repaid", tostring(report.completed_count or 0), UI.Green(), false, statW)
	UI.Stat(padX + colW, y, "Defaulted", tostring(report.defaulted_count or 0), (tonumber(report.defaulted_count) or 0) > 0 and UI.Red() or UI.Muted, false, statW)
	UI.Stat(padX + colW * 2, y, "Active", tostring(report.active_count or 0), UI.Accent(), false, statW)
	UI.Stat(padX + colW * 3, y, "On-time", onTime, nil, false, statW)
end

function PANEL:PopulatePlayers(list, search)
	local s = UI.S
	self.Players = list
	self.PlayerCanvas:Clear()

	local lower = search and string.lower(search) or nil
	local previousSid = IsValid(self.SelectedRow) and self.SelectedRow:GetSid() or nil
	self.SelectedRow = nil

	local toFetch = {}
	local total = 0
	for _, p in ipairs(list) do
		if lower and not string.find(string.lower(p.name or ""), lower, 1, true) then continue end

		local row = self.PlayerCanvas:Add("LoanSys.MakeOfferRow")
		row:Dock(TOP)
		row:DockMargin(0, 0, s(6), s(6))
		row:SetTall(s(46))
		row:SetPlayerData(p)
		if self.PlayerSummaries[p.sid] then row:SetSummary(self.PlayerSummaries[p.sid]) end

		if not self.PlayerSummaries[p.sid] then
			table.insert(toFetch, p.sid)
		end

		row.DoClick = function(r)
			if IsValid(self.SelectedRow) and self.SelectedRow:GetSid() ~= p.sid then
				self.WantItems = nil
				self:UpdateCollateralVisibility()
			end
			if IsValid(self.SelectedRow) then self.SelectedRow:SetSelected(false) end
			self.SelectedRow = r
			r:SetSelected(true)
			self.SelectedReport = nil
			net.Start("LoanSys.RequestCreditReport")
			net.WriteString(p.sid)
			net.SendToServer()
		end

		if previousSid and p.sid == previousSid then
			self.SelectedRow = row
			row:SetSelected(true)
		end

		total = total + s(46) + s(6)
	end
	self.PlayerCanvas:SetTall(total)

	if #toFetch > 0 then
		local chunks = {}
		for i = 1, #toFetch, 25 do
			local chunk = {}
			for j = i, math.min(i + 24, #toFetch) do
				table.insert(chunk, toFetch[j])
			end
			table.insert(chunks, chunk)
		end

		local function sendChunk(chunk)
			net.Start("LoanSys.RequestCreditSummary")
			net.WriteUInt(#chunk, 8)
			for _, sid in ipairs(chunk) do
				net.WriteString(sid)
			end
			net.SendToServer()
		end

		for i, chunk in ipairs(chunks) do
			if i == 1 then
				sendChunk(chunk)
			else
				timer.Simple((i - 1) * 1.2, function()
					if IsValid(self) then sendChunk(chunk) end
				end)
			end
		end
	end
end

function PANEL:UpdateCollateralVisibility()
	if not IsValid(self.CollateralPanel) then return end
	self.CollateralPanel:SetTall(self.CollateralToggle.State and UI.S(158) or 0)

	if not IsValid(self.PickLabel) then return end

	local named = self.WantItems and #self.WantItems > 0

	if named then
		local total = 0
		for _, p in ipairs(self.WantItems) do total = total + (tonumber(p.amount) or 0) end
		self.PickLabel:SetText("Asking for " .. total .. " named item" .. (total == 1 and "" or "s"))
		self.PickLabel:SetTextColor(UI.Accent())
		if IsValid(self.CollateralCount) then
			self.CollateralCount:SetText(tostring(total))
			self.CollateralCount:SetEnabled(false)
		end
	else
		self.PickLabel:SetText("They pick which items to put up")
		self.PickLabel:SetTextColor(UI.Muted)
		if IsValid(self.CollateralCount) then
			self.CollateralCount:SetEnabled(true)
		end
	end
end

function PANEL:OpenItemPicker()
	if not IsValid(self.SelectedRow) then
		XeninUI:Notify("Pick a borrower first", NOTIFY_ERROR, 4, UI.Red())
		return
	end

	LoanSys.OpenCollateralRequest(self.SelectedRow:GetSid(), self.SelectedRow:GetName(),
		LoanSys.Config.MaxCollateralItems, function(picks)
			if not IsValid(self) then return end
			self.WantItems = picks
			self:UpdateCollateralVisibility()
		end)
end

function PANEL:Reset()
	self.Principal:SetText("")
	self.Interest:SetText("")
	self.Payments:SetText("")
	self.Freq:SetText("")
	if IsValid(self.LateFee) then self.LateFee:SetText("") end
	if IsValid(self.CollateralCount) then self.CollateralCount:SetText("") end
	if IsValid(self.CollateralStrikes) then self.CollateralStrikes:SetText("") end
	self.WantItems = nil
	if IsValid(self.CollateralToggle) then
		self.CollateralToggle:SetState(false, true)
		self:UpdateCollateralVisibility()
	end
	if IsValid(self.SelectedRow) then
		self.SelectedRow:SetSelected(false)
		self.SelectedRow = nil
	end
	self.SelectedReport = nil
end

function PANEL:Submit()
	if self.Sending then return end
	if self.IsBanned then
		XeninUI:Notify("You are blacklisted from lending", NOTIFY_ERROR, 4, UI.Red())
		return
	end
	if not IsValid(self.SelectedRow) then
		XeninUI:Notify("Pick a borrower first", NOTIFY_ERROR, 4, UI.Red())
		return
	end

	local principal, interest, payments, freq = self:Terms()
	local cfg = LoanSys.Config

	if principal < cfg.MinPrincipal or principal > cfg.MaxPrincipal then
		XeninUI:Notify(string.format("Principal must be %s to %s", UI.Money(cfg.MinPrincipal), UI.Money(cfg.MaxPrincipal)), NOTIFY_ERROR, 4, UI.Red())
		return
	end
	if interest < cfg.MinInterestPct or interest > cfg.MaxInterestPct then
		XeninUI:Notify(string.format("Interest must be %d%% to %d%%", cfg.MinInterestPct, cfg.MaxInterestPct), NOTIFY_ERROR, 4, UI.Red())
		return
	end
	if payments < cfg.MinPayments or payments > cfg.MaxPayments then
		XeninUI:Notify(string.format("Payments must be %d to %d", cfg.MinPayments, cfg.MaxPayments), NOTIFY_ERROR, 4, UI.Red())
		return
	end
	if freq < cfg.MinFreqHours or freq > cfg.MaxFreqHours then
		XeninUI:Notify(string.format("Frequency must be %dh to %dh", cfg.MinFreqHours, cfg.MaxFreqHours), NOTIFY_ERROR, 4, UI.Red())
		return
	end

	local wants = self.CollateralToggle.State and self.WantItems or nil
	if wants and #wants == 0 then wants = nil end

	local cCount, cStrikes = 0, 0
	if self.CollateralToggle.State then
		cCount = tonumber(self.CollateralCount:GetText()) or 0
		cStrikes = tonumber(self.CollateralStrikes:GetText()) or 0
		if cCount < cfg.MinCollateralItems or cCount > cfg.MaxCollateralItems then
			XeninUI:Notify(string.format("Collateral items must be %d to %d", cfg.MinCollateralItems, cfg.MaxCollateralItems), NOTIFY_ERROR, 4, UI.Red())
			return
		end
		if cStrikes < cfg.MinCollateralStrikes or cStrikes > cfg.MaxCollateralStrikes then
			XeninUI:Notify(string.format("Missed payments must be %d to %d", cfg.MinCollateralStrikes, cfg.MaxCollateralStrikes), NOTIFY_ERROR, 4, UI.Red())
			return
		end
	end

	local lateFee = tonumber(self.LateFee:GetText()) or 0
	if lateFee > 0 and (lateFee < cfg.MinLateFee or lateFee > cfg.MaxLateFee) then
		XeninUI:Notify("Late fee outside allowed range", NOTIFY_ERROR, 4, UI.Red())
		return
	end

	self.Sending = true
	self.SubmitBtn:SetText("SENDING")
	self.SubmitBtn:SetEnabled(false)

	timer.Simple(4, function()
		if not IsValid(self) or not self.Sending then return end
		self.Sending = false
		if IsValid(self.SubmitBtn) then
			self.SubmitBtn:SetText("SEND OFFER")
			self.SubmitBtn:SetEnabled(true)
		end
	end)

	net.Start("LoanSys.CreateOffer")
	net.WriteString(self.SelectedRow:GetSid())
	net.WriteDouble(math.max(0, math.floor(principal)))
	net.WriteUInt(math.Clamp(math.floor(interest), 0, 127), 7)
	net.WriteUInt(math.Clamp(math.floor(payments), 0, 255), 8)
	net.WriteUInt(math.Clamp(math.floor(freq), 0, 65535), 16)
	net.WriteUInt(math.Clamp(math.floor(cCount), 0, 255), 8)
	net.WriteUInt(math.Clamp(math.floor(cStrikes), 0, 255), 8)
	net.WriteDouble(math.max(0, math.floor(lateFee)))

	local sent = wants and math.min(#wants, 64) or 0
	net.WriteUInt(sent, 8)
	for i = 1, sent do
		net.WriteString(wants[i].key)
		net.WriteUInt(math.Clamp(wants[i].amount, 0, 65535), 16)
	end

	net.SendToServer()
end

function PANEL:OnSwitchedTo()
	net.Start("LoanSys.RequestPlayers")
	net.SendToServer()

	net.Start("LoanSys.RequestBanStatus")
	net.SendToServer()
end

function PANEL:PerformLayout(w, h)
	if not IsValid(self.Left) then return end
	local inner = math.max(1, w - UI.S(36))
	self.Left:SetWide(math.Clamp(math.Round(inner * 0.32), UI.S(190), UI.S(300)))
end

function PANEL:Paint() end

vgui.Register("LoanSys.MakeOffer", PANEL, "XeninUI.Panel")

