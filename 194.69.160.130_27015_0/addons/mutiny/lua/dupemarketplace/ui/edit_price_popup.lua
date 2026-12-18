-- oink.industries
-- lua source: addons/mutiny/lua/dupemarketplace/ui/edit_price_popup.lua
local PANEL = {}

local UI = DupeMarket.UI

function PANEL:Init()
	self:SetAlpha(0)
	self:AlphaTo(255, 0.15)

	self:SetSize(ScrW(), ScrH())
	self:MakePopup()
	self:SetTitle("Edit Listing")

	self:SetBackgroundWidth(math.Round(math.Clamp(ScrW() * 0.28, UI.Scale(440), UI.Scale(520))))
	self:SetBackgroundHeight(math.Round(math.Clamp(ScrH() * 0.42, UI.Scale(430), UI.Scale(500))))

	self.Listing = nil

	local bg = self.background
	local pad = UI.Scale(20)

	self.HeaderLabel = bg:Add("DLabel")
	self.HeaderLabel:Dock(TOP)
	self.HeaderLabel:DockMargin(pad, UI.Scale(12), pad, UI.Scale(10))
	self.HeaderLabel:SetFont("DupeMarket.14")
	self.HeaderLabel:SetTextColor(UI.Colors.Muted)
	self.HeaderLabel:SetText("")
	self.HeaderLabel:SizeToContents()

	local nameLabel = self:MakeLabel(bg, "Name", pad)
	nameLabel.Think = function(s)
		local len = IsValid(self.NameEntry) and #self.NameEntry:GetText() or 0
		if s.CountLen == len then return end
		s.CountLen = len
		local maxLen = DupeMarket.Config.MaxNameLength
		s.RightText = {{text = len .. "/" .. maxLen, color = len > maxLen and UI.Colors.Red or UI.Colors.Muted}}
	end

	self.NameEntry = bg:Add("XeninUI.TextEntry")
	self.NameEntry:Dock(TOP)
	self.NameEntry:DockMargin(pad, UI.Scale(4), pad, UI.Scale(12))
	self.NameEntry:SetTall(UI.Scale(36))
	self.NameEntry:SetPlaceholder("Name your dupe")

	local descLabel = self:MakeLabel(bg, "Description", pad)
	descLabel.Think = function(s)
		local len = IsValid(self.DescEntry) and #self.DescEntry:GetText() or 0
		if s.CountLen == len then return end
		s.CountLen = len
		local maxLen = DupeMarket.Config.MaxDescriptionLength
		s.RightText = {{text = len .. "/" .. maxLen, color = len > maxLen and UI.Colors.Red or UI.Colors.Muted}}
	end

	self.DescEntry = bg:Add("XeninUI.TextEntry")
	self.DescEntry:Dock(TOP)
	self.DescEntry:DockMargin(pad, UI.Scale(4), pad, UI.Scale(12))
	self.DescEntry:SetTall(UI.Scale(84))
	self.DescEntry:SetMultiLine(true)
	self.DescEntry:SetPlaceholder("What it is and what comes with it")

	self:MakeLabel(bg, "Buy Price", pad)

	self.PriceEntry = bg:Add("XeninUI.TextEntry")
	self.PriceEntry:Dock(TOP)
	self.PriceEntry:DockMargin(pad, UI.Scale(4), pad, UI.Scale(4))
	self.PriceEntry:SetTall(UI.Scale(36))
	self.PriceEntry:SetPlaceholder("10000")
	self.PriceEntry.textentry:SetNumeric(true)

	UI.FixEntry(self.NameEntry)
	UI.FixEntry(self.DescEntry)
	UI.FixEntry(self.PriceEntry)

	local feeLine = bg:Add("Panel")
	feeLine:Dock(TOP)
	feeLine:DockMargin(pad, 0, pad, UI.Scale(14))
	feeLine:SetTall(UI.Scale(18))
	feeLine.Paint = function(s, w, h)
		local price = IsValid(self.PriceEntry) and (tonumber(self.PriceEntry:GetText()) or 0) or 0
		if s.FeePrice ~= price or s.FeeWide ~= w then
			s.FeePrice = price
			s.FeeWide = w
			local cut = DupeMarket.Config.SellerCut
			s.FeeText = UI.FitText(math.Round((1 - cut) * 100) .. "% marketplace fee, you get " .. UI.Money(math.floor(price * cut)), "DupeMarket.14", w)
		end
		draw.SimpleText(s.FeeText, "DupeMarket.14", 0, h / 2, UI.Colors.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end

	local btnRow = bg:Add("DPanel")
	btnRow:Dock(TOP)
	btnRow:DockMargin(pad, 0, pad, UI.Scale(12))
	btnRow:SetTall(UI.Scale(40))
	btnRow.Paint = function() end

	local cancelBtn = UI.SolidBtn(btnRow, "Cancel", XeninUI.Theme.Primary, function()
		self:AlphaTo(0, 0.15, nil, function() self:Remove() end)
	end)
	cancelBtn:Dock(LEFT)
	cancelBtn:SetWide(UI.Scale(130))

	self.SaveBtn = UI.SolidBtn(btnRow, "Save changes", XeninUI.Theme.Green, function()
		self:Submit()
	end)
	self.SaveBtn:Dock(FILL)
	self.SaveBtn:DockMargin(UI.Scale(8), 0, 0, 0)
	self.SaveBtn:SetRoundness(6)
	self.SaveBtn:SetHoverColor(Color(50, 200, 80))

	hook.Add("DupeMarket.EditListingResult", self, function(s, success)
		if not IsValid(s) then return end
		if success then
			s:AlphaTo(0, 0.15, nil, function()
				if IsValid(s) then s:Remove() end
			end)
		end
	end)
end

function PANEL:MakeLabel(parent, text, pad)
	local lbl = UI.SectionLabel(parent, text)
	lbl:DockMargin(pad, 0, pad, UI.Scale(4))
	return lbl
end

function PANEL:SetListing(listing)
	self.Listing = listing

	local status = tostring(listing.status or "approved")
	local header = "Listing #" .. tostring(listing.id)
	if tonumber(listing.delisted) == 1 then
		header = header .. ", hidden from the market"
	elseif status ~= "approved" then
		header = header .. ", " .. status
	end
	self.HeaderLabel:SetText(header)
	self.HeaderLabel:SizeToContents()

	self.NameEntry:SetText(tostring(listing.name or ""))
	self.DescEntry:SetText(tostring(listing.description or ""))
	self.PriceEntry:SetText(tostring(tonumber(listing.price) or 0))
end

function PANEL:Submit()
	if not self.Listing then return end

	local cfg = DupeMarket.Config

	local name = string.Trim(self.NameEntry:GetText() or "")
	if name == "" then
		XeninUI:Notify("Enter a name", NOTIFY_ERROR, 4, XeninUI.Theme.Red)
		return
	end
	if #name > cfg.MaxNameLength then
		XeninUI:Notify("Name is too long (max " .. cfg.MaxNameLength .. " characters)", NOTIFY_ERROR, 4, XeninUI.Theme.Red)
		return
	end

	local desc = self.DescEntry:GetText() or ""
	if #desc > cfg.MaxDescriptionLength then
		XeninUI:Notify("Description is too long (max " .. cfg.MaxDescriptionLength .. " characters)", NOTIFY_ERROR, 4, XeninUI.Theme.Red)
		return
	end

	local price = tonumber(self.PriceEntry:GetText()) or 0
	if price < cfg.MinPrice then
		XeninUI:Notify("Minimum price is " .. UI.Money(cfg.MinPrice), NOTIFY_ERROR, 4, XeninUI.Theme.Red)
		return
	end
	if price > cfg.MaxPrice then
		XeninUI:Notify("Maximum price is " .. UI.Money(cfg.MaxPrice), NOTIFY_ERROR, 4, XeninUI.Theme.Red)
		return
	end

	net.Start("DupeMarket.EditListing")
	net.WriteUInt(tonumber(self.Listing.id) or 0, 32)
	net.WriteString(name)
	net.WriteString(desc)
	net.WriteUInt(price, 32)
	net.SendToServer()
end

vgui.Register("DupeMarket.EditPricePopup", PANEL, "XeninUI.Popup")

