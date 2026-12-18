-- oink.industries
-- lua source: addons/mutiny/lua/dupemarketplace/ui/deny_popup.lua
local PANEL = {}
local UI = DupeMarket.UI

local REASON_MAX = 300

function PANEL:Init()
	self:SetAlpha(0)
	self:AlphaTo(255, 0.15)

	self:SetSize(ScrW(), ScrH())
	self:MakePopup()
	self:SetTitle("Deny Listing")

	self:SetBackgroundWidth(math.min(ScrW() * 0.4, UI.Scale(440)))
	self:SetBackgroundHeight(math.min(ScrH() * 0.5, UI.Scale(250)))

	self.ListingId = nil

	local bg = self.background
	local padX = UI.Scale(20)

	local labelRow = bg:Add("DPanel")
	labelRow:Dock(TOP)
	labelRow:DockMargin(padX, UI.Scale(12), padX, 0)
	labelRow:SetTall(UI.Scale(20))
	labelRow:SetPaintBackground(false)
	labelRow.Paint = function(pnl, w, h)
		draw.SimpleText("Reason for denial", "DupeMarket.16", 0, h / 2, UI.Colors.TextSecondary, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		local len = IsValid(self.ReasonEntry) and #self.ReasonEntry:GetText() or 0
		draw.SimpleText(len .. "/" .. REASON_MAX, "DupeMarket.14", w, h / 2, len >= REASON_MAX and UI.Colors.Red or UI.Colors.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
	end

	self.ReasonEntry = bg:Add("XeninUI.TextEntry")
	self.ReasonEntry:Dock(TOP)
	self.ReasonEntry:DockMargin(padX, UI.Scale(8), padX, 0)
	self.ReasonEntry:SetTall(UI.Scale(56))
	self.ReasonEntry:SetMultiLine(true)
	UI.FixEntry(self.ReasonEntry)
	self.ReasonEntry:SetPlaceholder("Tell the seller what to fix")

	local inner = self.ReasonEntry.textentry
	if IsValid(inner) then
		inner.AllowInput = function(pnl, str)
			if #pnl:GetText() + #str > REASON_MAX then return true end
		end
		inner.OnKeyCodeTyped = function(pnl, code)
			if code == KEY_ENTER or code == KEY_PAD_ENTER then
				self:Submit()
				return true
			end
		end
	end

	local threshold = DupeMarket.Config.DenialBanThreshold or 3
	local banDays = math.max(1, math.floor((DupeMarket.Config.DenialBanDuration or 604800) / 86400))
	local warnText = "Denial number " .. threshold .. " triggers an automatic " .. banDays .. "-day posting ban"

	local warn = bg:Add("DPanel")
	warn:Dock(TOP)
	warn:DockMargin(padX, UI.Scale(8), padX, 0)
	warn:SetTall(UI.Scale(16))
	warn:SetPaintBackground(false)
	warn.Paint = function(pnl, w, h)
		draw.SimpleText(UI.FitText(warnText, "DupeMarket.14", w), "DupeMarket.14", 0, h / 2, UI.Colors.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end

	local btnRow = bg:Add("DPanel")
	btnRow:Dock(TOP)
	btnRow:DockMargin(padX, UI.Scale(12), padX, UI.Scale(12))
	btnRow:SetTall(UI.Scale(38))
	btnRow:SetPaintBackground(false)

	local cancelBtn = UI.SolidBtn(btnRow, "Cancel", XeninUI.Theme.Primary, function()
		self:AlphaTo(0, 0.15, nil, function() self:Remove() end)
	end)
	cancelBtn:Dock(LEFT)
	cancelBtn:SetWide(UI.Scale(130))

	self.DenyBtn = UI.SolidBtn(btnRow, "Deny", XeninUI.Theme.Red, function()
		self:Submit()
	end)
	self.DenyBtn:Dock(FILL)
	self.DenyBtn:DockMargin(UI.Scale(8), 0, 0, 0)
end

function PANEL:Submit()
	if not self.ListingId then return end

	local reason = string.sub(self.ReasonEntry:GetText() or "", 1, REASON_MAX)
	if string.Trim(reason) == "" then
		XeninUI:Notify("Enter a reason", NOTIFY_ERROR, 3, XeninUI.Theme.Red)
		return
	end

	net.Start("DupeMarket.AdminDeny")
	net.WriteUInt(self.ListingId, 32)
	net.WriteString(reason)
	net.SendToServer()

	self:AlphaTo(0, 0.15, nil, function() self:Remove() end)
end

function PANEL:SetListingId(id)
	self.ListingId = id
end

vgui.Register("DupeMarket.DenyPopup", PANEL, "XeninUI.Popup")

