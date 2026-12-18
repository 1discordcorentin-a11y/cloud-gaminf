-- oink.industries
-- lua source: addons/mutiny/lua/loansys/ui/make_offer_row.lua
local PANEL = {}
local UI = LoanSys.UI

function PANEL:Init()
	self:SetText("")
	self.Selected = false
	self.PlayerData = {}
	self.Summary = nil
end

function PANEL:SetPlayerData(data)
	self.PlayerData = data
end

function PANEL:GetSid()
	return self.PlayerData.sid
end

function PANEL:GetName()
	return self.PlayerData.name or "them"
end

function PANEL:SetSelected(state)
	self.Selected = state
end

function PANEL:SetSummary(s)
	self.Summary = s
end

function PANEL:Paint(w, h)
	local s = UI.S
	local d = self.PlayerData
	local tierCol = self.Summary and UI.TierColor(self.Summary.tier_color) or UI.Neutral

	local accent = self.Selected and UI.Accent() or tierCol
	UI.LeftStripe(w, h, accent, self.Selected and 1 or UI.Hover(self, self:IsHovered()))

	local padX = s(14)
	local scoreW = (self.Summary and self.Summary.score) and (UI.PillWide(tostring(self.Summary.score)) + s(8)) or 0
	local nameMax = w - padX * 2 - scoreW

	draw.SimpleText(UI.FitText(d.name or "", "LoanSys.16", nameMax), "LoanSys.16", padX, s(7), UI.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
	draw.SimpleText(UI.FitText(d.job or "", "LoanSys.14", nameMax), "LoanSys.14", padX, s(26), UI.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

	if self.Summary and self.Summary.score then
		local txt = tostring(self.Summary.score)
		UI.Pill(w - padX - UI.PillWide(txt), h / 2 - s(10), txt, tierCol)
	end
end

vgui.Register("LoanSys.MakeOfferRow", PANEL, "DButton")

