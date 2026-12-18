-- oink.industries
-- lua source: addons/mutiny/lua/loansys/ui/offers_out_row.lua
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

	self.CancelBtn = UI.SmallBtn(self, "Cancel", UI.Red(), function() self:Cancel() end)
end

function PANEL:Cancel()
	if self.Sent then return end
	UI.Confirm("Cancel Offer", "Cancel this offer? Your escrowed " .. UI.Money(self.Offer.principal) .. " is refunded.", "Cancel Offer", function()
		if not IsValid(self) or self.Sent then return end
		self.Sent = true
		self.CancelBtn:SetEnabled(false)
		net.Start("LoanSys.CancelOffer")
		net.WriteUInt(tonumber(self.Offer.id) or 0, 32)
		net.SendToServer()
	end)
end

function PANEL:SetOffer(offer)
	self.Offer = offer
	self.Sent = false
	self.CancelBtn:SetEnabled(true)

	self.Notes = {}
	local cCount = tonumber(offer.collateral_count) or 0
	local cStrikes = tonumber(offer.collateral_strikes) or 0
	local lateFee = tonumber(offer.late_fee) or 0
	if cCount > 0 then
		local named = util.JSONToTable(tostring(offer.collateral_items or "")) or nil
		local lead = (named and next(named))
			and string.format("%d item%s you picked", cCount, plural(cCount))
			or string.format("%d item%s of their choice", cCount, plural(cCount))

		table.insert(self.Notes, {
			text = string.format("%s as collateral, yours after %d missed payment%s", lead, cStrikes, plural(cStrikes)),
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

	UI.LeftStripe(w, h, UI.Neutral, UI.Hover(self, self.Hovered))

	local padX = s(16)
	local guard = (self.ButtonsLeft or w) - s(10)

	local name = UI.FitText("Sent to " .. (o.borrower_name or "Unknown"), "LoanSys.16", math.max(s(60), guard - padX))
	draw.SimpleText(name, "LoanSys.16", padX, s(12), UI.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

	local money = UI.Money(tonumber(o.principal) or 0)
	draw.SimpleText(money, "LoanSys.20", padX, s(32), UI.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

	surface.SetFont("LoanSys.20")
	local moneyW = surface.GetTextSize(money)

	local pillX = padX + moneyW + s(10)
	if pillX + UI.PillWide("AWAITING REPLY") <= guard then
		UI.Pill(pillX, s(33), "AWAITING REPLY", UI.Neutral)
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
	UI.Stat(padX + colW * 2, y, "Interest", interest .. "%", nil, false, statW)
	UI.Stat(padX + colW * 3, y, "You collect", UI.Money(per * payments), UI.Green(), false, statW)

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
	self.CancelBtn:SetSize(bw, bh)
	self.CancelBtn:SetPos(w - s(16) - bw, s(12))
	self.ButtonsLeft = w - s(16) - bw
end

vgui.Register("LoanSys.OffersOutRow", PANEL)

