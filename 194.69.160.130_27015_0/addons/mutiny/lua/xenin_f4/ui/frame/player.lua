-- oink.industries
-- lua source: addons/mutiny/lua/xenin_f4/ui/frame/player.lua
local PlyMeta = FindMetaTable("Player")
local PlyNick = PlyMeta.Nick
local PlyTeam = PlyMeta.Team

local S = MutinyUI.M

local PANEL = {}

F4Menu:CreateFont("F4Menu.Player.Name", 20)
F4Menu:CreateFont("F4Menu.Player.Job", 16)

local matCogHollow = Material("xenin/f4/cog_hollow.png", "smooth")

local RING_EDGE = Color(160, 205, 76)
local CARD_EDGE = Color(204, 61, 114)
local ringX, ringY, ringSize = 0, 0, 0

local function paintRing()
  local colors = F4Menu.Config.SidebarColors.PlayerAvatar
  draw.SimpleLinearGradient(ringX, ringY, ringSize, ringSize, colors[1], colors[2], true)
end
local matCog = Material("xenin/f4/cog.png", "smooth")

function PANEL:Init()
  self.Avatar = self:Add("XeninUI.Avatar")
  self.Avatar:SetPlayer(LocalPlayer(), S(64))
  self.Avatar:SetVertices(30)
  F4Menu:RoundAvatar(self.Avatar, RING_EDGE)

  self.Text = self:Add("DPanel")
  self.Text:SetMouseInputEnabled(false)
  self.Text.TextHeight = 0
  local ply = LocalPlayer()
  self.Text.Rows = {
    {
      font = "F4Menu.Player.Name",
      text = PlyNick(ply),
      color = color_white
    },
    {
      font = "F4Menu.Player.Job",
      text = team.GetName(PlyTeam(ply)),
      color = team.GetColor(PlyTeam(ply))
    }
  }
  self.Text.Paint = function(pnl, w, h)
    local ply = LocalPlayer()

    pnl.TextHeight = 0
    for i, v in pairs(pnl.Rows) do
      XeninUI:DrawShadowText(v.text, v.font, 0, pnl.TextHeight, v.color, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP, S(1), 255)

      pnl.TextHeight = pnl.TextHeight + F4Menu:FontHeight(v.font) - S(2)
    end
  end

  self:AddHook("OnPlayerChangedTeam", "F4Menu.Player", function(pnl, ply, old, new)
    if (ply != LocalPlayer()) then return end
    if (!IsValid(F4Menu.Frame)) then return end

    self.Text.Rows[2].text = team.GetName(new)
    self.Text.Rows[2].color = team.GetColor(new)

    F4Menu.Frame:InvalidateLayout()
  end)

  self:AddTimer("F4Menu.Player", 1, 0, function(pnl)
    if (!IsValid(F4Menu.Frame)) then return end

    self.Text.Rows[1].text = PlyNick(LocalPlayer())

    F4Menu.Frame:InvalidateLayout()
  end)

  self.Toggle = self:Add("DButton")
  self.Toggle:Dock(RIGHT)
  self.Toggle:SetWide(S(64))
  self.Toggle:SetText("")
  self.Toggle.Overlay = 0
  self.Toggle.Paint = function(pnl, w, h)
    surface.SetDrawColor(color_white)
    surface.SetMaterial(matCogHollow)
    local size = h / 4
    local x = w - size - S(12)
    local y = h / 2 - size / 2
    surface.DrawTexturedRect(x, y, size, size)

    MutinyUI.CircleMask(x + size / 2, y + size / 2, size * pnl.Overlay, function()
      surface.SetDrawColor(color_white)
      surface.SetMaterial(matCog)
      surface.DrawTexturedRect(x, y, size, size)
    end)
  end
  self.Toggle.DoClick = function(pnl)
    self.Commands = !self.Commands

    pnl:Lerp("Overlay", self.Commands and 1 or 0)

    if self.Commands then
      self:OpenCommands()
    else
      self:CloseCommands()
    end
  end

end

function PANEL:OpenCommands()
  if (!IsValid(self.CommandsOverlay)) then
    local frame = self:GetParent():GetParent()
    local overlayParent = (IsValid(frame) and IsValid(frame.Background)) and frame.Background or self:GetParent()
    self.CommandsOverlay = overlayParent:Add("DPanel")
    self.CommandsOverlay:Dock(FILL)
    self.CommandsOverlay.Alpha = 0
    self.CommandsOverlay:SetZPos(2)
    self.CommandsOverlay.Paint = function(pnl, w, h)
      XeninUI:DrawRoundedBoxEx(6, 0, 0, w, h, ColorAlpha(F4Menu.Config.Colors.Background, pnl.Alpha), false, false, false, true)
    end

    self.CommandsPanel = self.CommandsOverlay:Add("F4Menu.Options")
    self.CommandsPanel:Dock(FILL)
  end

  self.CommandsOverlay:SetVisible(true)
  self.CommandsOverlay:LerpAlpha(255)
end

function PANEL:CloseCommands()
  if (!IsValid(self.CommandsOverlay)) then return end

  self.CommandsOverlay:LerpAlpha(0, nil, function()
    self.CommandsOverlay:SetVisible(false)
  end)
end

function PANEL:Paint(w, h)
  local aX, aY = self:LocalToScreen()
  draw.SimpleLinearGradient(aX, aY, w, h, F4Menu.Config.SidebarColors.Player[1], F4Menu.Config.SidebarColors.Player[2])

  local pad = S(12)
  ringX, ringY, ringSize = aX + pad, aY + pad, h - pad * 2
  MutinyUI.CircleMask(h / 2, h / 2, ringSize / 2, paintRing, CARD_EDGE)
end

function PANEL:PerformLayout(w, h)
  self.Avatar:SetPos(S(14), S(14))
  self.Avatar:SetSize(h - S(14) * 2, h - S(14) * 2)

  self.Text:MoveRightOf(self.Avatar, S(10))
  local textH = S(1)
  for i, v in pairs(self.Text.Rows) do
    textH = textH + F4Menu:FontHeight(v.font)
  end
  self.Text:SetTall(textH)
  self.Text:CenterVertical()
  self.Text:SetWide(w - self.Text.x)
end

vgui.Register("F4Menu.Player", PANEL)

