-- oink.industries
-- lua source: addons/mutiny/lua/coinflip/ui/games_flip.lua
local Sc = MutinyUI.M
local PANEL = {}

local function CreateFonts()
    XeninUI:CreateFont("Coinflip.Games.Flip.Name", Sc(24))
    XeninUI:CreateFont("Coinflip.Games.Flip.Wins", Sc(18))
    XeninUI:CreateFont("Coinflip.Games.Flip.Money", Sc(45))
end
CreateFonts()
hook.Add("OnScreenSizeChanged", "Coinflip.Flip.Fonts", CreateFonts)

local matBlue = Material("xenin/coinflip/coin_blue.png", "smooth")
local matRed = Material("xenin/coinflip/coin_red.png", "smooth")

local cvCasinoMute = CreateClientConVar("mutiny_casino_muted", "0", true, false, "Mute all casino game sounds", 0, 1)

local function SoundWin()
	if (cvCasinoMute:GetBool()) then return end
	UnifiedGambling.Audio.PlaySound("garrysmod/content_downloaded.wav")
end

local function IsPlayerEnt(ply)
	return IsValid(ply) and ply:IsPlayer()
end

local function NickOf(ply)
	return IsPlayerEnt(ply) and ply:Nick() or "Unknown"
end

function PANEL:Init()
	self:SetSize(ScrW(), ScrH())
	self:SetTitle(Coinflip.i18n:get("ui.flips.game.countdown", { number = 4 }, "Coinflip - flipping in :number:"))
	self:SetBackgroundWidth(Sc(650))
	self:SetBackgroundHeight(Sc(332))
	self:MakePopup()

	self.HookSuffix = tostring(self) .. "." .. SysTime() .. "." .. math.random(1000000)
end

function PANEL:SetInfo(tbl)
	self.tbl = tbl
	self.SpinSpeed = Coinflip.Config.StartSpeed
	self.CurrentTime = 0
	self.TimeToEnd = tonumber(tbl.time) or 5

	timer.Create("Coinflip.Flipping.Close." .. self.HookSuffix, 4 + self.TimeToEnd + 10, 1, function()
		if (IsValid(self)) then
			self:Remove()
		end
	end)

	local leftPlayer = tbl.author
	local rightPlayer = tbl.challenger
	local money = tbl.money
	local ply = LocalPlayer()

	self.LeftNick = NickOf(leftPlayer)
	self.RightNick = NickOf(rightPlayer)

	if (rightPlayer == ply) then
		self.WinnerIsRight = tbl.winner == ply
	elseif (leftPlayer == ply) then
		self.WinnerIsRight = tbl.winner != ply
	else
		self.WinnerIsRight = IsValid(tbl.winner) and tbl.winner == rightPlayer
	end

	self.LeftAvatar = self.background:Add("XeninUI.Avatar")
	self.LeftAvatar:SetVertices(90)
	if (IsPlayerEnt(leftPlayer)) then
		self.LeftAvatar:SetPlayer(leftPlayer, 128)
	end

	self.LeftName = self.background:Add("DLabel")
	self.LeftName:SetFont("Coinflip.Games.Flip.Name")
	self.LeftName:SetTextColor(color_white)
	self.LeftName:SetContentAlignment(4)
	self.LeftName:SetText(self.LeftNick)

	self.LeftWins = self.background:Add("DLabel")
	self.LeftWins:SetFont("Coinflip.Games.Flip.Wins")
	self.LeftWins:SetTextColor(Color(180, 180, 180))
	self.LeftWins:SetContentAlignment(4)
	self.LeftWins:SetText(Coinflip.i18n:get("ui.flips.game.blue", nil, "Blue"))

	self.RightAvatar = self.background:Add("XeninUI.Avatar")
	self.RightAvatar:SetVertices(90)
	if (IsPlayerEnt(rightPlayer)) then
		self.RightAvatar:SetPlayer(rightPlayer, 128)
	end

	self.RightName = self.background:Add("DLabel")
	self.RightName:SetFont("Coinflip.Games.Flip.Name")
	self.RightName:SetTextColor(color_white)
	self.RightName:SetContentAlignment(6)
	self.RightName:SetText(self.RightNick)

	self.RightWins = self.background:Add("DLabel")
	self.RightWins:SetFont("Coinflip.Games.Flip.Wins")
	self.RightWins:SetTextColor(Color(180, 180, 180))
	self.RightWins:SetContentAlignment(6)
	self.RightWins:SetText(Coinflip.i18n:get("ui.flips.game.red", nil, "Red"))

	self.Money = self.background:Add("DPanel")
	if (tbl.currency == "Credits") then
		self.Money.Text = Coinflip:GetCurrency(tbl.currency):Format(math.floor(money * (1 - UnifiedGambling.Credits.Config.PvPRake)))
	else
		self.Money.Text = Coinflip:GetCurrency(tbl.currency):Format(money - money * Coinflip.Config.ServerTax)
	end
	self.Money.Paint = function(pnl, w, h)
		XeninUI:DrawShadowText(pnl.Text, "Coinflip.Games.Flip.Money", w / 2, h / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, Sc(2), 125)
	end

	local oldPaint = self.background.Paint
	self.background.Sin = 1
	self.background.Angle = 300
	self.background.Paint = function(pnl, w, actualH)
		oldPaint(pnl, w, actualH)

		local x = Sc(16)
		local y = 40 + Sc(16) + self.LeftAvatar:GetTall() + Sc(16)

		local leftPoly = {
			{  x = 0, y = 40, u = 0, v = 0 },
			{  x = w * 0.55, y = 40, u = 0, v = 0 },
			{  x = w * 0.45, y = y, u = 0, v = 0 },
			{  x = 0, y = y, u = 0, v = 0 }
		}
		local rightPoly = {
			{  x = w, y = 40, u = 0, v = 0 },
			{  x = w, y = y, u = 0, v = 0 },
			{  x = w * 0.45, y = y, u = 0, v = 0 },
			{  x = w * 0.55, y = 40, u = 0, v = 0 }
		}

		draw.NoTexture()
		surface.SetDrawColor(XeninUI.Theme.Accent)
		surface.DrawPoly(leftPoly)
		surface.SetDrawColor(XeninUI.Theme.Red)
		surface.DrawPoly(rightPoly)

		local size = Sc(150)
		local sin = (math.sin(pnl.Angle) + 1) / 2
		local sizeY = math.abs(Lerp(sin, -size, size))
		x = w / 2 - size / 2
		y = y + self.LeftAvatar:GetTall() + Sc(16) + Sc(4) + Sc(16) - sizeY / 2

		local mat = sin < 0.5 and matBlue or matRed
		surface.SetDrawColor(color_white)
		surface.SetMaterial(mat)
		surface.DrawTexturedRect(x, y, size, sizeY)
	end

	local countdown = 4
	timer.Create("Coinflip.Flipping." .. self.HookSuffix, 1, countdown, function()
		if (!IsValid(self)) then return end

		countdown = countdown - 1

		if (countdown > 0) then
			self:SetTitle(Coinflip.i18n:get("ui.flips.game.countdown", { number = countdown }, "Coinflip - flipping in :number:"))
		else
			self:SetTitle(Coinflip.i18n:get("ui.flips.game.flipping", nil, "Coinflip - flipping"))

			self:Flip()
		end
	end)
end

function PANEL:PerformLayout(w, h)
	self.BaseClass.PerformLayout(self, w, h)
	w = self.background:GetWide()
	h = self.background:GetTall()

	local x = Sc(16)
	local y = 40 + Sc(16)
	if (IsValid(self.LeftAvatar) and IsValid(self.LeftWins)) then
		self.LeftAvatar:SetPos(x, y)
		self.LeftAvatar:SetSize(Sc(64), Sc(64))
		self.LeftName:SetPos(x + self.LeftAvatar:GetWide() + Sc(8), y - draw.GetFontHeight(self.LeftWins:GetFont()) / 2)
		self.LeftName:SizeToContentsX()
		self.LeftName:SetTall(self.LeftAvatar:GetTall())
		self.LeftWins:SetPos(x + self.LeftAvatar:GetWide() + Sc(8), y + draw.GetFontHeight(self.LeftWins:GetFont()) / 2)
		self.LeftWins:SizeToContentsX()
		self.LeftWins:SetTall(self.LeftAvatar:GetTall())
	end

	if (IsValid(self.RightAvatar) and IsValid(self.RightWins)) then
		x = w - Sc(64) - x

		surface.SetFont(self.RightName:GetFont())
		local nW = surface.GetTextSize(self.RightName:GetText())
		surface.SetFont(self.RightWins:GetFont())
		local wW = surface.GetTextSize(self.RightWins:GetText())

		self.RightAvatar:SetPos(x, y)
		self.RightAvatar:SetSize(Sc(64), Sc(64))
		self.RightName:SizeToContentsX()
		self.RightName:SetPos(x - nW - Sc(8), y - draw.GetFontHeight(self.LeftWins:GetFont()) / 2)
		self.RightName:SetTall(self.LeftAvatar:GetTall())
		self.RightWins:SetPos(x - wW - Sc(8), y + draw.GetFontHeight(self.LeftWins:GetFont()) / 2)
		self.RightWins:SizeToContentsX()
		self.RightWins:SetTall(self.LeftAvatar:GetTall())
	end

	if (IsValid(self.Money)) then
		surface.SetFont("Coinflip.Games.Flip.Money")
		local tw = surface.GetTextSize(self.Money.Text)
		self.Money:SetWide(tw + Sc(2))
		self.Money:SetTall(self.LeftAvatar:GetTall())
		self.Money:SetPos(w / 2 - self.Money:GetWide() / 2, y)
	end
end

function PANEL:Flip()
	local thinkName = "Coinflip.Flip." .. self.HookSuffix

	hook.Add("Think", thinkName, function()
		if (!IsValid(self)) then
			hook.Remove("Think", thinkName)

			return
		end

		self.background.Angle = self.background.Angle - (FrameTime() * self.SpinSpeed)
	end)

	timer.Create("Coinflip.Flipping.Rotate." .. self.HookSuffix, 0.1, self.TimeToEnd * 10, function()
		if (!IsValid(self)) then return end

		self.CurrentTime = self.CurrentTime + 0.1
		self.SpinSpeed = Coinflip.Config.StartSpeed - ((self.CurrentTime / self.TimeToEnd) * 10)
	end)

	timer.Create("Coinflip.Flipping.Land." .. self.HookSuffix, self.TimeToEnd, 1, function()
		hook.Remove("Think", thinkName)

		if (!IsValid(self)) then return end
		local winnerRight = self.WinnerIsRight
		local deadline = RealTime() + 3

		hook.Add("Think", thinkName, function()
			if (!IsValid(self)) then
				hook.Remove("Think", thinkName)

				return
			end

			self.background.Angle = self.background.Angle - (FrameTime() * self.SpinSpeed)

			local sin = (math.sin(self.background.Angle) + 1) / 2
			local landed = (winnerRight and 0.99 < sin) or (!winnerRight and sin < 0.01)
			if (!landed and RealTime() > deadline) then
				self.background.Angle = winnerRight and math.pi * 0.5 or -math.pi * 0.5
				landed = true
			end
			if (!landed) then return end

			hook.Remove("Think", thinkName)

			self:Finish()
		end)
	end)
end

function PANEL:Finish()
	local name = self.WinnerIsRight and self.RightNick or self.LeftNick
	self:SetTitle(Coinflip.i18n:get("ui.flips.game.winner", { name = name }, "Coinflip - :name: wins"))

	local ply = LocalPlayer()
	if (IsValid(ply) and self.tbl.winner == ply) then
		SoundWin()
	end

	timer.Create("Coinflip.Flipping.Close." .. self.HookSuffix, 4, 1, function()
		if (!IsValid(self)) then return end

		self:AlphaTo(0, 0.15, nil, function()
			if (IsValid(self)) then
				self:Remove()
			end
		end)
	end)
end
vgui.Register("Coinflip.Games.Flip", PANEL, "XeninUI.Popup")


