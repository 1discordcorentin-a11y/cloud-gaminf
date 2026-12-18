-- oink.industries
-- lua source: addons/mutiny/lua/coinflip/ui/history_row.lua
local Sc = MutinyUI.M

local PlyMeta = FindMetaTable("Player")
local PlySteamID64 = PlyMeta.SteamID64
local LocalPlayer = LocalPlayer
local STATUS_NEUTRAL = Color(180, 180, 180)

local PANEL = {}

AccessorFunc(PANEL, "m_id", "ID")

function PANEL:Init()
	self.background = XeninUI.Theme.Navbar

	self.Avatar = self:Add("XeninUI.Avatar")
	self.Avatar:SetVertices(90)

	self.Name = self:Add("DLabel")
	self.Name:SetFont("Coinflip.Games.Row.Name")
	self.Name:SetTextColor(Color(220, 220, 220))

	self.Money = self:Add("DLabel")
	self.Money:SetFont("Coinflip.Games.Row.Name")
  self.Money:SetContentAlignment(6)

	self.Status = self:Add("DLabel")
	self.Status:SetFont("Coinflip.Games.Row.Bet")
  self.Status:SetTextColor(Color(180, 180, 180))
end

function PANEL:SetInfo(tbl)
	self.Avatar.avatar:SetSteamID(tbl.opponent, 128)
  if (player.GetBySteamID64(tbl.opponent)) then
    self.Name:SetText(player.GetBySteamID64(tbl.opponent):Nick())
    self.Name:SizeToContents()
  else
    steamworks.RequestPlayerInfo(tbl.opponent, function(name)
      if (!IsValid(self)) then return end

      self.Name:SetText(name)
      self.Name:SizeToContents()
    end)
  end
  if (tbl.currency == "NULL") then tbl.currency = Coinflip:GetCurrencyIfNil() end
  local curr = Coinflip:GetCurrency(tbl.currency)
  local money = curr:Format(tbl.money)
  local won = tbl.winner == PlySteamID64(LocalPlayer())
  if (won) then
    money = "+" .. money
  end
	self.Money:SetText(money)
	self.Money:SizeToContentsY()
  self.Money:SizeToContentsX(Sc(2))

  self.Status:SetText(won and Coinflip.i18n:get("ui.history.won", nil, "WON") or "Bet")
  local col = won and XeninUI.Theme.Green or STATUS_NEUTRAL
  self.Money:SetTextColor(col)
  self.Status:SetTextColor(col)
  self.Status:SizeToContentsX(Sc(2))
end

function PANEL:Paint(w, h)
	draw.RoundedBox(Sc(6), 0, 0, w, h, self.background)
end

function PANEL:PerformLayout(w, h)
	self.Avatar:SetPos(Sc(8), Sc(8))
	self.Avatar:SetSize(h - Sc(16), h - Sc(16))

	self.Name:SetPos(self.Avatar.x + self.Avatar:GetWide() + Sc(12),
		self.Avatar.y + Sc(2))
	self.Status:SetPos(self.Name.x,
		self.Name.y + self.Name:GetTall() - Sc(2))
  self.Money:SetTall(h)
  self.Money:AlignRight(Sc(20))
end

vgui.Register("Coinflip.History.Row", PANEL)
