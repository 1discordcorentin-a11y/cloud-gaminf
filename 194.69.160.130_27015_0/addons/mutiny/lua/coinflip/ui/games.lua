-- oink.industries
-- lua source: addons/mutiny/lua/coinflip/ui/games.lua
local Sc = MutinyUI.M

local pairs = pairs
local ipairs = ipairs

local PANEL = {}

local function CreateFonts()
    XeninUI:CreateFont("Coinflip.Games.Title", Sc(28))
    XeninUI:CreateFont("Coinflip.Games.Button", Sc(20))
end
CreateFonts()
hook.Add("OnScreenSizeChanged", "Coinflip.Games.Fonts", CreateFonts)

local hoverOverlay = Color(255, 255, 255, 10)

local function ActiveCurrency()
	local Wallet = UnifiedGambling and UnifiedGambling.Wallet
	if (Wallet and Wallet.XeninCurrencyId) then
		return Wallet.XeninCurrencyId()
	end
	return "DarkRP"
end

function PANEL:Init()
	self.Title = self:Add("DLabel")
	self.Title:SetTextInset(0, Sc(2))
	self.Title:SetFont("Coinflip.Games.Title")
	self.Title:SetTextColor(Color(220, 220, 220))

	self.CreateFlip = self:Add("DButton")
	self.CreateFlip:SetText(Coinflip.i18n:get("ui.flips.createFlip", nil, "Create coinflip"))
	self.CreateFlip:SetFont("Coinflip.Games.Button")
	self.CreateFlip:SizeToContentsY(Sc(15))
	self.CreateFlip:SizeToContentsX(Sc(48))
	self.CreateFlip.BackgroundColor = XeninUI.Theme.Primary
	self.CreateFlip.TextColor = Color(220, 220, 220)
	self.CreateFlip.Paint = function(pnl, w, h)
		pnl:SetTextColor(pnl.TextColor)

		XeninUI:DrawRoundedBox(Sc(6), 0, 0, w, h, pnl.BackgroundColor)

		if (pnl:IsHovered()) then
			draw.RoundedBox(Sc(6), 0, 0, w, h, hoverOverlay)
		end
	end
	self.CreateFlip.IsAtFlipLimit = function(pnl)
		local betsUp = 0
		if (Coinflip.Config.MaxCoinflips != 0) then
			local currency = ActiveCurrency()
			for i, v in pairs(Coinflip.Games) do
				if (v.author != LocalPlayer() or v.currency != currency) then continue end

				betsUp = betsUp + 1
			end

			if (betsUp >= Coinflip.Config.MaxCoinflips) then
				return true
			end
		end
	end
	self.CreateFlip.DoClick = function(pnl)
		if (pnl:IsAtFlipLimit()) then
			return UnifiedGambling.Notify(Coinflip.i18n:get("ui.flips.maxFlipsReached", {
				number = Coinflip.Config.MaxCoinflips
				}, "You can maximum have :number: coinflips active!"),
				"error", 4, XeninUI.Theme.Red)
		end

		local panel = vgui.Create("Coinflip.Games.Create")
	end

	self.Scroll = self:Add("XeninUI.Scrollpanel.Wyvern")
	self.Scroll:Dock(FILL)
	self.Scroll:DockMargin(Sc(16), Sc(60), Sc(16), Sc(16))

	self.Rows = {}

	self:Populate()

	hook.Add("Coinflip.Created", self, function(self, id)
		self:Populate()
	end)
	hook.Add("Coinflip.Removed", self, function(self, id)
		self:Populate()
	end)
	hook.Add("Coinflip.Join.Error", self, function(self, err)
		for _, row in ipairs(self.Rows) do
			if (IsValid(row) and IsValid(row.Join) and row.Join.drawLoading) then
				row.Join.drawLoading = false
				row.Join:SetText(Coinflip.i18n:get("ui.flips.row.join", nil, "Join"))
				row.Join:SizeToContentsX(Sc(48))
			end
		end
	end)
	hook.Add("UnifiedGambling.CurrencyChanged", self, function(self)
		self:Populate()
	end)
end

function PANEL:OnRemove()
	hook.Remove("UnifiedGambling.CurrencyChanged", self)
end

function PANEL:Populate()
	self.Rows = {}

	for i, v in pairs(self.Scroll:GetChildren()[1]:GetChildren()) do
		v:Remove()
		self.Scroll:GetChildren()[1]:GetChildren()[i] = nil
	end

	local currency = ActiveCurrency()
	local amt = 0
	for i, v in pairs(Coinflip.Games) do
		if (v.currency == currency) then amt = amt + 1 end
	end
	self.Title:SetText(Coinflip.i18n:get("ui.flips.title", { flips = amt }, ":flips: active flips"))

	for i, v in pairs(Coinflip.Games) do
		if (!IsValid(v.author) or v.currency != currency) then continue end
		local panel = self.Scroll:Add("Coinflip.Games.Row")
		self.Rows[#self.Rows + 1] = panel
		panel:Dock(TOP)
		panel:DockMargin(0, 0, Sc(8), Sc(8))
		panel:SetTall(Sc(64))
		panel:SetID(i)
		panel:SetInfo(v)
	end

	self:InvalidateLayout()
end

function PANEL:PerformLayout(w, h)
	self.CreateFlip:SetPos(w - self.CreateFlip:GetWide() - Sc(16), Sc(12))

	self.Title:SetPos(Sc(16), Sc(12))
	self.Title:SizeToContents()
end

vgui.Register("Coinflip.Games", PANEL, "XeninUI.Panel")

