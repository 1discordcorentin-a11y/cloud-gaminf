-- oink.industries
-- lua source: addons/mutiny/lua/loansys/ui/offers_in_row.lua
local PANEL = {}
local UI = LoanSys.UI

local function plural(n)
	return n == 1 and "" or "s"
end

function PANEL:Init()
	self.Offer = {}
	self.Notes = {}
	self.Sent = false
	self:SetMouseInputEnabled(true)

	self.AcceptBtn = UI.SmallBtn(self, "Accept", UI.Green(), function() self:Accept() end)
	self.DeclineBtn = UI.SmallBtn(self, "Decline", UI.Red(), function() self:Decline() end)
end

function PANEL:Accept()
	if self.Sent then return end
	local o = self.Offer
	local cCount = tonumber(o.collateral_count) or 0
	if cCount > 0 then
		local named = util.JSONToTable(tostring(o.collateral_items or "")) or nil
		if named and next(named) then
			LoanSys.OpenCollateralConfirm(tonumber(o.id), o.lender_name, named)
		else
			LoanSys.OpenCollateralSelect(tonumber(o.id), o.lender_name, cCount)
		end
		return
	end

	UI.Confirm("Accept Loan", "Borrow " .. UI.Money(o.principal) .. " from " .. (o.lender_name or "this player") .. "?", "Accept", function()
		if not IsValid(self) or self.Sent then return end
		self.Sent = true
		self.AcceptBtn:SetEnabled(false)
		self.DeclineBtn:SetEnabled(false)
		net.Start("LoanSys.AcceptOffer")
		net.WriteUInt(tonumber(o.id) or 0, 32)
		net.WriteUInt(0, 8)
		net.SendToServer()
	end)
end

function PANEL:Decline()
	if self.Sent then return end
	UI.Confirm("Decline Offer", "Decline this loan offer?", "Decline", function()
		if not IsValid(self) or self.Sent then return end
		self.Sent = true
		self.AcceptBtn:SetEnabled(false)
		self.DeclineBtn:SetEnabled(false)
		net.Start("LoanSys.DeclineOffer")
		net.WriteUInt(tonumber(self.Offer.id) or 0, 32)
		net.SendToServer()
	end)
end

function PANEL:SetOffer(offer)
	self.Offer = offer
	self.Sent = false
	self.AcceptBtn:SetEnabled(true)
	self.DeclineBtn:SetEnabled(true)

	self.Notes = {}
	local cCount = tonumber(offer.collateral_count) or 0
	local cStrikes = tonumber(offer.collateral_strikes) or 0
	local lateFee = tonumber(offer.late_fee) or 0
	if cCount > 0 then
		local named = util.JSONToTable(tostring(offer.collateral_items or "")) or nil
		local lead = (named and next(named))
			and string.format("They picked %d of your item%s", cCount, plural(cCount))
			or string.format("You hand over %d item%s", cCount, plural(cCount))

		table.insert(self.Notes, {
			text = string.format("%s until the loan is repaid. Defaults after %d missed payment%s.", lead, cStrikes, plural(cStrikes)),
			color = UI.Muted,
		})
	end
	if lateFee > 0 then
		table.insert(self.Notes, { text = "Late fee " .. UI.Money(lateFee) .. " added for each missed payment", color = UI.Muted })
	end

	self:SetTall(UI.OfferRowBase() + UI.NotesExtra(#self.Notes))
	self:InvalidateLayout()
end

function PANEL:OnCursorEntered() self.Hovered = true end
function PANEL:OnCursorExited() self.Hovered = false end

function PANEL:Paint(w, h)
	local s = UI.S
	local o = self.Offer
	local per = tonumber(o.per_payment) or 0
	local payments = tonumber(o.payment_count) or 0
	local freq = tonumber(o.payment_freq_hours) or 0
	local interest = tonumber(o.interest_pct) or 0

	UI.LeftStripe(w, h, UI.Accent(), UI.Hover(self, self.Hovered))

	local padX = s(16)
	local guard = (self.ButtonsLeft or w) - s(10)

	local name = UI.FitText("Offer from " .. (o.lender_name or "Unknown"), "LoanSys.16", math.max(s(60), guard - padX))
	draw.SimpleText(name, "LoanSys.16", padX, s(12), UI.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

	local money = UI.Money(tonumber(o.principal) or 0)
	draw.SimpleText(money, "LoanSys.20", padX, s(32), UI.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

	surface.SetFont("LoanSys.20")
	local moneyW = surface.GetTextSize(money)

	local pillTxt = interest .. "% INTEREST"
	local pillX = padX + moneyW + s(10)
	if pillX + UI.PillWide(pillTxt) <= guard then
		UI.Pill(pillX, s(33), pillTxt, UI.Accent())
	end

	local expires = tonumber(o.expires_at) or 0
	local secs = math.max(0, expires - os.time())
	draw.SimpleText("Expires in " .. UI.RelativeTime(secs), "LoanSys.14", w - padX, s(44),
		secs < 3600 and UI.Red() or UI.Dim, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)

	local y = s(62)
	local colW = (w - padX * 2) / 4

	local statW = colW - s(10)
	UI.Stat(padX, y, "Per payment", UI.Money(per), nil, false, statW)
	UI.Stat(padX + colW, y, "Every", freq .. "h", nil, false, statW)
	UI.Stat(padX + colW * 2, y, "Payments", tostring(payments), nil, false, statW)
	UI.Stat(padX + colW * 3, y, "Total repay", UI.Money(per * payments), nil, false, statW)

	y = y + s(44)

	if #self.Notes > 0 then
		UI.DrawDivider(padX, y, w - padX * 2)
		local ny = y + s(8)
		for _, note in ipairs(self.Notes) do
			draw.SimpleText(UI.FitText(note.text, "LoanSys.14", w - padX * 2), "LoanSys.14", padX, ny, note.color, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
			ny = ny + s(18)
		end
	end
end

function PANEL:PerformLayout(w, h)
	local s = UI.S
	local bw, bh = s(84), s(26)
	self.AcceptBtn:SetSize(bw, bh)
	self.AcceptBtn:SetPos(w - s(16) - bw, s(12))
	self.DeclineBtn:SetSize(bw, bh)
	self.DeclineBtn:SetPos(w - s(16) - bw * 2 - s(8), s(12))
	self.ButtonsLeft = w - s(16) - bw * 2 - s(8)
end

vgui.Register("LoanSys.OffersInRow", PANEL)

