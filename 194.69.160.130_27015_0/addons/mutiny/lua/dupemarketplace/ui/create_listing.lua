-- oink.industries
-- lua source: addons/mutiny/lua/dupemarketplace/ui/create_listing.lua
local PANEL = {}

local UI = DupeMarket.UI

local RIGHT_PAD = 14

function PANEL:Init()
	self:SetAlpha(0)
	self:AlphaTo(255, 0.15)

	self:SetSize(ScrW(), ScrH())
	self:MakePopup()
	self:SetTitle("Create Listing")

	self:SetBackgroundWidth(math.Round(math.Clamp(ScrW() * 0.28, UI.Scale(480), UI.Scale(520))))
	self:SetBackgroundHeight(math.Round(math.Clamp(ScrH() * 0.6, UI.Scale(560), UI.Scale(620))))

	self.SelectedFile = nil
	self.SelectedFileName = nil
	self.SelectedFileData = nil
	self.RentEnabled = false
	self.SavedName = ""
	self.SavedDesc = ""
	self.SavedPrice = ""
	self.SavedRentRate = ""
	self.SavedRentMax = ""

	self.Scroll = self.background:Add("XeninUI.Scrollpanel.Wyvern")
	self.Scroll:Dock(FILL)
	self.Scroll:DockMargin(UI.Scale(20), UI.Scale(8), UI.Scale(4), UI.Scale(16))

	self:RebuildForm()

	hook.Add("DupeMarket.UploadResult", self, function(s, success)
		if not IsValid(s) then return end
		if success then
			s:AlphaTo(0, 0.15, nil, function() s:Remove() end)
		else
			if IsValid(s.SubmitBtn) then
				s.SubmitBtn.UploadPending = nil
			end
		end
	end)
end

function PANEL:SaveFormState()
	if IsValid(self.NameEntry) then self.SavedName = self.NameEntry:GetText() end
	if IsValid(self.DescEntry) then self.SavedDesc = self.DescEntry:GetText() end
	if IsValid(self.PriceEntry) then self.SavedPrice = self.PriceEntry:GetText() end
	if IsValid(self.RentRateEntry) then self.SavedRentRate = self.RentRateEntry:GetText() end
	if IsValid(self.RentMaxEntry) then self.SavedRentMax = self.RentMaxEntry:GetText() end
end

function PANEL:RebuildForm()
	self:SaveFormState()

	local canvas = self.Scroll:GetChildren()[1]
	if canvas then
		for _, v in pairs(canvas:GetChildren()) do v:Remove() end
	end

	local scroll = self.Scroll
	local rightPad = UI.Scale(RIGHT_PAD)

	self:MakeLabel(scroll, "Dupe File")

	self.FileBtn = scroll:Add("DButton")
	self.FileBtn:Dock(TOP)
	self.FileBtn:DockMargin(0, UI.Scale(4), rightPad, UI.Scale(12))
	self.FileBtn:SetTall(UI.Scale(38))
	self.FileBtn:SetText("")
	self.FileBtn.DoClick = function() self:OpenFilePicker() end
	self.FileBtn.Paint = function(s, w, h)
		local hover = UI.UpdateHover(s)
		XeninUI:DrawRoundedBox(UI.R.Small, 0, 0, w, h, XeninUI.Theme.Navbar)
		if hover > 0.01 then
			XeninUI:DrawRoundedBox(UI.R.Small, 0, 0, w, h, ColorAlpha(color_white, UI.HoverAlpha * hover))
		end
		local picked = self.SelectedFileName
		local text = picked and (picked .. ".txt") or "Pick one of your AdvDupe2 saves"
		draw.SimpleText(UI.FitText(text, "DupeMarket.16", w - UI.Scale(56)), "DupeMarket.16", UI.Scale(12), h / 2, picked and color_white or UI.Colors.SubMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		local ch = UI.Scale(7)
		UI.DrawChevron(w - UI.Scale(26), (h - ch) / 2, UI.Scale(12), ch, "down", UI.Colors.Muted)
	end

	local nameLabel = self:MakeLabel(scroll, "Name")
	nameLabel.Think = function(s)
		local len = IsValid(self.NameEntry) and #self.NameEntry:GetText() or 0
		if s.CountLen == len then return end
		s.CountLen = len
		local maxLen = DupeMarket.Config.MaxNameLength
		s.RightText = {{text = len .. "/" .. maxLen, color = len > maxLen and UI.Colors.Red or UI.Colors.Muted}}
	end
	self.NameEntry = scroll:Add("XeninUI.TextEntry")
	self.NameEntry:Dock(TOP)
	self.NameEntry:DockMargin(0, UI.Scale(4), rightPad, UI.Scale(12))
	self.NameEntry:SetTall(UI.Scale(36))
	self.NameEntry:SetPlaceholder("Name your dupe")
	if self.SavedName ~= "" then self.NameEntry:SetText(self.SavedName) end

	local descLabel = self:MakeLabel(scroll, "Description")
	descLabel.Think = function(s)
		local len = IsValid(self.DescEntry) and #self.DescEntry:GetText() or 0
		if s.CountLen == len then return end
		s.CountLen = len
		local maxLen = DupeMarket.Config.MaxDescriptionLength
		s.RightText = {{text = len .. "/" .. maxLen, color = len > maxLen and UI.Colors.Red or UI.Colors.Muted}}
	end
	self.DescEntry = scroll:Add("XeninUI.TextEntry")
	self.DescEntry:Dock(TOP)
	self.DescEntry:DockMargin(0, UI.Scale(4), rightPad, UI.Scale(12))
	self.DescEntry:SetTall(UI.Scale(56))
	self.DescEntry:SetMultiLine(true)
	self.DescEntry:SetPlaceholder("What it is and what comes with it")
	if self.SavedDesc ~= "" then self.DescEntry:SetText(self.SavedDesc) end

	self:MakeLabel(scroll, "Buy Price")
	self.PriceEntry = scroll:Add("XeninUI.TextEntry")
	self.PriceEntry:Dock(TOP)
	self.PriceEntry:DockMargin(0, UI.Scale(4), rightPad, UI.Scale(4))
	self.PriceEntry:SetTall(UI.Scale(36))
	self.PriceEntry:SetPlaceholder("10000")
	self.PriceEntry.textentry:SetNumeric(true)
	if self.SavedPrice ~= "" then self.PriceEntry:SetText(self.SavedPrice) end

	local feeLine = scroll:Add("Panel")
	feeLine:Dock(TOP)
	feeLine:DockMargin(0, 0, rightPad, UI.Scale(12))
	feeLine:SetTall(UI.Scale(18))
	feeLine.Paint = function(s, w, h)
		local price = 0
		if IsValid(self.PriceEntry) then
			price = tonumber(self.PriceEntry:GetText()) or 0
		end
		if s.FeePrice ~= price or s.FeeWide ~= w then
			s.FeePrice = price
			s.FeeWide = w
			local cut = DupeMarket.Config.SellerCut
			s.FeeText = UI.FitText(math.Round((1 - cut) * 100) .. "% marketplace fee, you get " .. UI.Money(math.floor(price * cut)), "DupeMarket.14", w)
		end
		draw.SimpleText(s.FeeText, "DupeMarket.14", 0, h / 2, UI.Colors.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end

	local rentRow = UI.SectionLabel(scroll, "Enable Rental")
	rentRow:SetTall(UI.Scale(36))
	rentRow:DockMargin(0, 0, rightPad, UI.Scale(12))

	local rentCheckbox = rentRow:Add("XeninUI.Checkbox")
	rentCheckbox:Dock(RIGHT)
	rentCheckbox:DockMargin(0, UI.Scale(5), UI.Scale(5), UI.Scale(5))
	rentCheckbox:SetWide(UI.Scale(110))
	rentCheckbox:SetStateText("NO", "YES")
	rentCheckbox:SetState(self.RentEnabled, true)
	rentCheckbox.OnStateChanged = function(pnl, state)
		self.RentEnabled = state
		self:RebuildForm()
	end

	if self.RentEnabled then
		self:MakeLabel(scroll, "Hourly Rate")
		self.RentRateEntry = scroll:Add("XeninUI.TextEntry")
		self.RentRateEntry:Dock(TOP)
		self.RentRateEntry:DockMargin(0, UI.Scale(4), rightPad, UI.Scale(12))
		self.RentRateEntry:SetTall(UI.Scale(36))
		self.RentRateEntry:SetPlaceholder("5000")
		self.RentRateEntry.textentry:SetNumeric(true)
		if self.SavedRentRate ~= "" then self.RentRateEntry:SetText(self.SavedRentRate) end

		self:MakeLabel(scroll, "Max Rental Hours")
		self.RentMaxEntry = scroll:Add("XeninUI.TextEntry")
		self.RentMaxEntry:Dock(TOP)
		self.RentMaxEntry:DockMargin(0, UI.Scale(4), rightPad, UI.Scale(12))
		self.RentMaxEntry:SetTall(UI.Scale(36))
		self.RentMaxEntry:SetPlaceholder("168")
		self.RentMaxEntry.textentry:SetNumeric(true)
		if self.SavedRentMax ~= "" then self.RentMaxEntry:SetText(self.SavedRentMax) end
	end

	self.SubmitBtn = UI.Button(scroll, "Send for approval", "confirm", function() self:SubmitListing() end)
	self.SubmitBtn:Dock(TOP)
	self.SubmitBtn:DockMargin(0, UI.Scale(4), rightPad, 0)
	self.SubmitBtn:SetTall(UI.Scale(44))
	self.SubmitBtn.Font = "DupeMarket.16"
	self.SubmitBtn.Think = function(s)
		s.Pending = s.UploadPending and true or false
		local remaining = (DupeMarket.NextUploadTime or 0) - CurTime()
		local label, kind = "Send for approval", "confirm"
		if not s.UploadPending and remaining > 0 then
			label, kind = "Wait " .. math.ceil(remaining) .. "s", "disabled"
		end
		if s.Label ~= label then s.Label = label end
		if s.Kind ~= kind then s:SetKind(kind) end
	end

	for _, entry in ipairs({ self.NameEntry, self.DescEntry, self.PriceEntry, self.RentRateEntry, self.RentMaxEntry }) do
		UI.FixEntry(entry)
	end
end

function PANEL:MakeLabel(parent, text)
	local lbl = UI.SectionLabel(parent, text)
	lbl:DockMargin(0, 0, UI.Scale(RIGHT_PAD), UI.Scale(8))
	return lbl
end

function PANEL:OpenFilePicker()
	local sid = LocalPlayer():SteamID64()
	local basePath = "advdupe2/" .. sid

	local files = file.Find(basePath .. "/*.txt", "DATA")
	if not files or #files == 0 then
		local rootFiles = file.Find("advdupe2/*.txt", "DATA")
		if rootFiles and #rootFiles > 0 then
			files = rootFiles
			basePath = "advdupe2"
		end
	end

	local items = {}
	for _, f in ipairs(files or {}) do
		local displayName = string.StripExtension(f)
		items[#items + 1] = {
			text = displayName,
			onSelect = function() self:SelectDupeFile(basePath, f, displayName) end,
		}
	end

	UI.Dropdown(self.FileBtn, {
		items = items,
		search = true,
		searchText = "Search your saves",
		emptyText = "No AdvDupe2 saves found",
	})
end

function PANEL:SelectDupeFile(basePath, fileName, displayName)
	local data = file.Read(basePath .. "/" .. fileName, "DATA")
	if not data then
		XeninUI:Notify("Failed to read file", NOTIFY_ERROR, 5, XeninUI.Theme.Red)
		return
	end

	local ok = pcall(function()
		local success = AdvDupe2.Decode(data)
		if not success then error("decode failed") end
	end)

	if not ok then
		XeninUI:Notify("Invalid dupe file", NOTIFY_ERROR, 5, XeninUI.Theme.Red)
		return
	end

	self.SelectedFile = displayName
	self.SelectedFileName = displayName
	self.SelectedFileData = data

	if IsValid(self.NameEntry) and self.NameEntry:GetText() == "" then
		self.NameEntry:SetText(displayName)
	end
end

function PANEL:SubmitListing()
	if not self.SelectedFileData then
		XeninUI:Notify("Select a dupe file first", NOTIFY_ERROR, 5, XeninUI.Theme.Red)
		return
	end

	local cfg = DupeMarket.Config

	local name = self.NameEntry:GetText()
	if name == "" then
		XeninUI:Notify("Enter a name", NOTIFY_ERROR, 5, XeninUI.Theme.Red)
		return
	end
	if #name > cfg.MaxNameLength then
		XeninUI:Notify("Name is too long (max " .. cfg.MaxNameLength .. " characters)", NOTIFY_ERROR, 5, XeninUI.Theme.Red)
		return
	end

	local desc = self.DescEntry:GetText() or ""
	if #desc > cfg.MaxDescriptionLength then
		XeninUI:Notify("Description is too long (max " .. cfg.MaxDescriptionLength .. " characters)", NOTIFY_ERROR, 5, XeninUI.Theme.Red)
		return
	end

	local price = tonumber(self.PriceEntry:GetText()) or 0
	if price < cfg.MinPrice then
		XeninUI:Notify("Minimum price is " .. DarkRP.formatMoney(cfg.MinPrice), NOTIFY_ERROR, 5, XeninUI.Theme.Red)
		return
	end
	if price > cfg.MaxPrice then
		XeninUI:Notify("Maximum price is " .. DarkRP.formatMoney(cfg.MaxPrice), NOTIFY_ERROR, 5, XeninUI.Theme.Red)
		return
	end

	if self.RentEnabled then
		local rate = tonumber(self.RentRateEntry:GetText())
		if not rate or rate < 1 then
			XeninUI:Notify("Enter an hourly rate or disable rental", NOTIFY_ERROR, 5, XeninUI.Theme.Red)
			return
		end
		if rate > cfg.MaxRentHourlyRate then
			XeninUI:Notify("Maximum hourly rate is " .. DarkRP.formatMoney(cfg.MaxRentHourlyRate), NOTIFY_ERROR, 5, XeninUI.Theme.Red)
			return
		end

		local maxHoursText = self.RentMaxEntry:GetText()
		if maxHoursText ~= "" then
			local hours = tonumber(maxHoursText)
			if not hours or hours < 1 or hours > cfg.MaxRentHours then
				XeninUI:Notify("Max rental hours must be between 1 and " .. cfg.MaxRentHours, NOTIFY_ERROR, 5, XeninUI.Theme.Red)
				return
			end
		end
	end

	local confirm = vgui.Create("DupeMarket.UploadConfirm")
	confirm:SetCallback(function() self:DoUpload() end)
end

function PANEL:DoUpload()
	if IsValid(self.SubmitBtn) then
		self.SubmitBtn.UploadPending = true
	end

	local name = self.NameEntry:GetText()
	local price = tonumber(self.PriceEntry:GetText()) or 0
	local desc = self.DescEntry:GetText() or ""
	local rentRate = 0
	local rentMax = 0

	if self.RentEnabled then
		rentRate = tonumber(self.RentRateEntry:GetText()) or 0
		rentMax = tonumber(self.RentMaxEntry:GetText()) or 168
	end

	DupeMarket.NextUploadTime = CurTime() + (DupeMarket.Config.UploadCooldown or 0) + 1

	net.Start("DupeMarket.Upload")
	net.WriteString(name)
	net.WriteString(desc)
	net.WriteUInt(price, 32)
	net.WriteUInt(rentRate, 32)
	net.WriteUInt(math.Clamp(rentMax, 0, 65535), 16)
	net.WriteStream(self.SelectedFileData)
	net.SendToServer()
end

vgui.Register("DupeMarket.CreateListing", PANEL, "XeninUI.Popup")

