-- oink.industries
-- lua source: addons/mutiny/lua/dupemarketplace/ui/upload_confirm.lua
local PANEL = {}

local UI = DupeMarket.UI

function PANEL:Init()
	self:SetAlpha(0)
	self:AlphaTo(255, 0.15)

	self:SetSize(ScrW(), ScrH())
	self:MakePopup()
	self:SetTitle("Confirm Listing Rules")

	self:SetBackgroundWidth(UI.Scale(540))
	self:SetBackgroundHeight(40 + UI.Scale(262))

	self.Checks = {false, false, false}
	self.OnConfirm = nil

	local bg = self.background
	local pad = UI.Scale(20)

	local desc = bg:Add("DLabel")
	desc:Dock(TOP)
	desc:DockMargin(pad, UI.Scale(12), pad, UI.Scale(12))
	desc:SetFont("DupeMarket.20")
	desc:SetTextColor(UI.Colors.TextPrimary)
	desc:SetText("Before staff review it, confirm that:")
	desc:SetWrap(true)
	desc:SetAutoStretchVertical(true)

	local rules = {
		"I confirm this dupe was created by me and I have full ownership of it.",
		"This dupe follows all server building rules and guidelines.",
		"This dupe does not already exist on the marketplace.",
	}

	for i, ruleText in ipairs(rules) do
		local row = bg:Add("DPanel")
		row:Dock(TOP)
		row:DockMargin(pad, 0, pad, UI.Scale(8))
		row:SetTall(math.max(UI.Scale(40), 40))
		row:SetPaintBackground(false)

		local cb = row:Add("XeninUI.CheckboxV2")
		cb:Dock(LEFT)
		cb:SetWide(UI.Scale(28))
		cb:DockMargin(0, UI.Scale(6), 0, UI.Scale(6))
		cb:SetState(false, true)
		cb.OnStateChanged = function(pnl, state)
			self.Checks[i] = state
			self:UpdateConfirmState()
		end

		local lbl = row:Add("DLabel")
		lbl:Dock(FILL)
		lbl:DockMargin(UI.Scale(8), 0, 0, 0)
		lbl:SetFont("DupeMarket.14")
		lbl:SetTextColor(UI.Colors.TextSecondary)
		lbl:SetText(ruleText)
		lbl:SetWrap(true)
		lbl:SetContentAlignment(4)
	end

	local btnRow = bg:Add("DPanel")
	btnRow:Dock(TOP)
	btnRow:DockMargin(pad, UI.Scale(8), pad, UI.Scale(16))
	btnRow:SetTall(math.max(UI.Scale(42), 36))
	btnRow:SetPaintBackground(false)

	local cancelBtn = UI.Button(btnRow, "Cancel", "secondary", function()
		UI.ClosePopup(self)
	end)
	cancelBtn:Dock(LEFT)
	cancelBtn:SetWide(UI.Scale(130))

	self.ConfirmBtn = UI.Button(btnRow, "Tick all three first", "disabled", function()
		if not self:AllChecked() then return end
		if self.OnConfirm then self.OnConfirm() end
		UI.ClosePopup(self)
	end)
	self.ConfirmBtn:Dock(FILL)
	self.ConfirmBtn:DockMargin(UI.Scale(8), 0, 0, 0)
end

function PANEL:AllChecked()
	for _, v in ipairs(self.Checks) do
		if not v then return false end
	end
	return true
end

function PANEL:UpdateConfirmState()
	local allChecked = self:AllChecked()
	self.ConfirmBtn:SetKind(allChecked and "confirm" or "disabled")
	self.ConfirmBtn.Label = allChecked and "Send for approval" or "Tick all three first"
end

function PANEL:SetCallback(fn)
	self.OnConfirm = fn
end

vgui.Register("DupeMarket.UploadConfirm", PANEL, "XeninUI.Popup")

