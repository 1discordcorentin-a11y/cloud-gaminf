-- oink.industries
-- lua source: addons/mutiny/lua/loansys/ui/incoming_row.lua
local PANEL = {}
local UI = LoanSys.UI

local function isStaff()
	local lp = LocalPlayer()
	if not IsValid(lp) then return false end
	if lp.sam_getrank and LoanSys.Config.AdminRanks[lp:sam_getrank()] then return true end
	return lp:IsSuperAdmin()
end

local function plural(n)
	return n == 1 and "" or "s"
end

function PANEL:Init()
	self.Loan = {}
	self.Notes = {}
	self.Active = false
	self.Sent = false
	self:SetMouseInputEnabled(true)

	self.PayNextBtn = UI.SmallBtn(self, "Pay Next", UI.Accent(), function() self:PayNext() end)
	self.PayNextBtn:SetVisible(false)

	self.PayOffBtn = UI.SmallBtn(self, "Pay Off", UI.Green(), function() self:PayOff() end)
	self.PayOffBtn:SetVisible(false)

	self.ForgiveBtn = UI.SmallBtn(self, "Forgive", UI.Neutral, function() self:Forgive() end)
	self.ForgiveBtn:SetVisible(false)

	self.ViewBtn = self:Add("DButton")
	self.ViewBtn:SetText("")
	self.ViewBtn:SetVisible(false)
	self.ViewBtn.Paint = function(b, bw, bh)
		local note = self.ViewNote
		if not note then return end
		draw.SimpleText(note.text, "LoanSys.14", 0, UI.S(2), b:IsHovered() and color_white or note.color, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		if b:IsHovered() then
			surface.SetDrawColor(255, 255, 255, 80)
			surface.DrawRect(0, bh - 1, bw, 1)
		end
	end
	self.ViewBtn.DoClick = function()
		LoanSys.OpenCollateralView(self.Loan, "borrower")
	end
end

function PANEL:LatchButtons()
	self.Sent = true
	self.PayNextBtn:SetEnabled(false)
	self.PayOffBtn:SetEnabled(false)
	self.ForgiveBtn:SetEnabled(false)
end

function PANEL:PayNext()
	if self.Sent then return end
	local n = UI.LoanNumbers(self.Loan)
	local amt = n.per + n.fees
	UI.Confirm("Pay Next Payment", "Pay " .. UI.Money(amt) .. " towards this loan now?", "Pay", function()
		if not IsValid(self) or self.Sent then return end
		self:LatchButtons()
		net.Start("LoanSys.PayNow")
		net.WriteUInt(tonumber(self.Loan.id) or 0, 32)
		net.WriteUInt(1, 8)
		net.SendToServer()
	end)
end

function PANEL:PayOff()
	if self.Sent then return end
	local n = UI.LoanNumbers(self.Loan)
	UI.Confirm("Pay Off Loan", "Pay off the remaining " .. UI.Money(n.payoff) .. " and close this loan?", "Pay Off", function()
		if not IsValid(self) or self.Sent then return end
		self:LatchButtons()
		net.Start("LoanSys.PrepayLoan")
		net.WriteUInt(tonumber(self.Loan.id) or 0, 32)
		net.SendToServer()
	end)
end

function PANEL:Forgive()
	if self.Sent then return end
	UI.Confirm("Forgive Payment", "Mark one payment on this loan as paid, with no money moved?", "Forgive", function()
		if not IsValid(self) or self.Sent then return end
		self:LatchButtons()
		net.Start("LoanSys.AdminSkipPayment")
		net.WriteUInt(tonumber(self.Loan.id) or 0, 32)
		net.SendToServer()
	end)
end

function PANEL:BuildNotes(loan, active)
	local notes = {}
	local status = loan.status or "active"
	local escrow = loan.escrow_state or "none"
	local cCount = tonumber(loan.collateral_count) or 0
	local lateFee = tonumber(loan.late_fee) or 0

	if active and (tonumber(loan.disbursed) or 1) == 0 then
		table.insert(notes, { text = "The principal has not been paid out yet", color = UI.Muted })
	end
	if escrow == "held" then
		table.insert(notes, { text = cCount .. " item" .. plural(cCount) .. " held as collateral - view", color = UI.Accent(), view = true })
	end
	if active and lateFee > 0 then
		table.insert(notes, { text = "Late fee " .. UI.Money(lateFee) .. " added for each missed payment", color = UI.Muted })
	end
	if status == "defaulted" and escrow == "seized" then
		table.insert(notes, { text = "Your collateral went to " .. (loan.lender_name or "the lender") .. " - view", color = UI.Red(), view = true })
	end
	if status == "completed" and escrow == "returned" then
		table.insert(notes, { text = "Collateral items returned to you", color = UI.Green() })
	end
	if active and (tonumber(loan.seizure_pending) or 0) == 1 then
		table.insert(notes, { text = "The lender can seize up to " .. cCount .. " of your items", color = UI.Red() })
	end

	return notes
end

function PANEL:SetLoan(loan)
	self.Loan = loan
	self.Sent = false
	local status = loan.status or "active"
	self.Active = status == "active"
	self.Numbers = UI.LoanNumbers(loan)
	self.Notes = self:BuildNotes(loan, self.Active)

	self.ViewNote = nil
	self.ViewNoteIndex = nil
	for i, note in ipairs(self.Notes) do
		if note.view then
			self.ViewNote = note
			self.ViewNoteIndex = i
			break
		end
	end

	local canPay = self.Active and (tonumber(loan.disbursed) or 1) == 1
	self.PayNextBtn:SetVisible(canPay)
	self.PayNextBtn:SetEnabled(canPay)
	self.PayOffBtn:SetVisible(canPay)
	self.PayOffBtn:SetEnabled(canPay)
	local staff = self.Active and isStaff()
	self.ForgiveBtn:SetVisible(staff)
	self.ForgiveBtn:SetEnabled(staff)
	self.ViewBtn:SetVisible(self.ViewNote ~= nil)

	self:SetTall(UI.LoanRowBase(self.Active, self.Active and self.Numbers.strikes or 0) + UI.NotesExtra(#self.Notes))
	self:InvalidateLayout()
end

function PANEL:NoteY(idx)
	local s = UI.S
	local y = (self.Active and s(76) or s(62)) + s(44)
	if self.Active and (self.Numbers and self.Numbers.strikes or 0) > 0 then
		y = y + s(20)
	end
	return y + s(8) + (idx - 1) * s(18)
end

function PANEL:OnCursorEntered() self.Hovered = true end
function PANEL:OnCursorExited() self.Hovered = false end

function PANEL:Paint(w, h)
	local s = UI.S
	local l = self.Loan
	local n = self.Numbers or UI.LoanNumbers(l)
	local status = l.status or "active"
	local active = self.Active
	local strikes = active and n.strikes or 0
	local accent = UI.StatusAccent(status, strikes)

	UI.LeftStripe(w, h, accent, UI.Hover(self, self.Hovered))

	local padX = s(16)
	local guard = (self.ButtonsLeft or w) - s(10)

	local name = UI.FitText("From " .. (l.lender_name or "Unknown"), "LoanSys.16", math.max(s(60), guard - padX))
	draw.SimpleText(name, "LoanSys.16", padX, s(12), UI.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

	local money = UI.Money(tonumber(l.principal) or 0)
	draw.SimpleText(money, "LoanSys.20", padX, s(32), UI.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

	surface.SetFont("LoanSys.20")
	local moneyW = surface.GetTextSize(money)

	local pillTxt, pillCol = UI.PillForStatus(status, strikes)
	local pillX = padX + moneyW + s(10)
	if pillX + UI.PillWide(pillTxt) <= guard then
		UI.Pill(pillX, s(33), pillTxt, pillCol)
	end

	local y
	if active then
		draw.SimpleText(n.made .. " of " .. n.count .. " paid", "LoanSys.14", w - padX, s(44), UI.Dim, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
		UI.Progress(padX, s(62), w - padX * 2, s(6), n.count > 0 and n.made / n.count or 0, accent)
		y = s(76)

		local colW = (w - padX * 2) / 4
		local nextAt = tonumber(l.next_charge_at) or 0
		local overdue = n.owed > 0 or nextAt <= os.time()
		local dueTxt
		if n.owed > 0 then
			dueTxt = "Overdue"
		else
			local secs = math.max(0, nextAt - os.time())
			dueTxt = secs <= 0 and "Now" or UI.RelativeTime(secs)
		end

		local statW = colW - s(10)
		UI.Stat(padX, y, "Next payment", UI.Money(n.nextAmt), n.owed > 0 and UI.Red() or UI.Text, false, statW)
		UI.Stat(padX + colW, y, "Due in", dueTxt, overdue and UI.Red() or UI.Text, false, statW)
		UI.Stat(padX + colW * 2, y, "Missed", strikes .. " of " .. n.threshold, strikes > 0 and UI.Red() or UI.Text, false, statW)
		UI.Stat(padX + colW * 3, y, "Pay off today", UI.Money(n.payoff), nil, false, statW)

		y = y + s(44)

		if strikes > 0 then
			local left = math.max(1, n.threshold - strikes)
			local cCount = tonumber(l.collateral_count) or 0
			local msg
			if cCount > 0 then
				msg = string.format("Miss %d more and your %d collateral item%s go to %s", left, cCount, plural(cCount), l.lender_name or "the lender")
			else
				msg = string.format("Miss %d more and you default and are blacklisted from loans", left)
			end
			draw.SimpleText(UI.FitText(msg, "LoanSys.14", w - padX * 2), "LoanSys.14", padX, y, UI.Red(), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
			y = y + s(20)
		end
	else
		y = s(62)
		local colW = (w - padX * 2) / 3
		local statW = colW - s(10)
		UI.Stat(padX, y, "Total repaid", UI.Money(n.made * n.per), status == "completed" and UI.Green() or UI.Text, false, statW)
		UI.Stat(padX + colW, y, "Interest", (tonumber(l.interest_pct) or 0) .. "%", nil, false, statW)
		UI.Stat(padX + colW * 2, y, "Payments", n.made .. " of " .. n.count, nil, false, statW)
		y = y + s(44)
	end

	if #self.Notes > 0 then
		UI.DrawDivider(padX, y, w - padX * 2)
		local ny = y + s(8)
		for _, note in ipairs(self.Notes) do
			if not note.view then
				draw.SimpleText(UI.FitText(note.text, "LoanSys.14", w - padX * 2), "LoanSys.14", padX, ny, note.color, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
			end
			ny = ny + s(18)
		end
	end
end

function PANEL:PerformLayout(w, h)
	local s = UI.S
	local bh = s(26)
	local x = w - s(16)

	if self.PayOffBtn:IsVisible() then
		local bw = s(84)
		self.PayOffBtn:SetSize(bw, bh)
		self.PayOffBtn:SetPos(x - bw, s(12))
		x = x - bw - s(8)
	end
	if self.PayNextBtn:IsVisible() then
		local bw = s(92)
		self.PayNextBtn:SetSize(bw, bh)
		self.PayNextBtn:SetPos(x - bw, s(12))
		x = x - bw - s(8)
	end
	if self.ForgiveBtn:IsVisible() then
		local bw = s(84)
		self.ForgiveBtn:SetSize(bw, bh)
		self.ForgiveBtn:SetPos(x - bw, s(12))
		x = x - bw - s(8)
	end
	self.ButtonsLeft = x

	if self.ViewBtn:IsVisible() and self.ViewNote and self.ViewNoteIndex then
		surface.SetFont("LoanSys.14")
		local tw = surface.GetTextSize(self.ViewNote.text)
		self.ViewBtn:SetPos(s(16), self:NoteY(self.ViewNoteIndex) - s(2))
		self.ViewBtn:SetSize(math.min(tw + s(6), w - s(32)), s(18))
	end
end

vgui.Register("LoanSys.IncomingRow", PANEL)

