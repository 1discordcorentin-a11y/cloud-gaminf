-- oink.industries
-- lua source: lua/xeninui/elements/notifications.lua
XeninUI.Notifications = XeninUI.Notifications or {}

XeninUI:CreateFont("XeninUI.Notification", 18)

local standardIcons = {
  [NOTIFY_GENERIC] = Material("vgui/notices/generic"),
  [NOTIFY_ERROR] = Material("vgui/notices/error"),
  [NOTIFY_UNDO] = Material("vgui/notices/undo"),
  [NOTIFY_HINT] = Material("vgui/notices/hint"),
  [NOTIFY_CLEANUP] = Material("vgui/notices/cleanup")
}

local blur = Material("pp/blurscreen")
local gradient = Material("gui/gradient")

local notifyColors = {
  bg = Color(13, 13, 13, 220),
  text = Color(255, 255, 255),
  accent = Color(88, 209, 187),
  error = Color(230, 52, 52),
  hint = Color(241, 196, 15),
  undo = Color(0, 138, 255),
}

local iconAccentColors = {
  [NOTIFY_GENERIC] = notifyColors.accent,
  [NOTIFY_ERROR] = notifyColors.error,
  [NOTIFY_UNDO] = notifyColors.undo,
  [NOTIFY_HINT] = notifyColors.hint,
  [NOTIFY_CLEANUP] = notifyColors.accent,
}

local function DrawBlur(panel, x, y, w, h, amount)
  amount = amount or 3
  local scrX, scrY = panel:LocalToScreen(x, y)
  surface.SetDrawColor(255, 255, 255)
  surface.SetMaterial(blur)
  for i = 1, amount do
    blur:SetFloat("$blur", (i / amount) * 3)
    blur:Recompute()
    render.UpdateScreenEffectTexture()
    render.SetScissorRect(scrX, scrY, scrX + w, scrY + h, true)
    surface.DrawTexturedRect(-scrX, -scrY, ScrW(), ScrH())
    render.SetScissorRect(0, 0, 0, 0, false)
  end
end

local PANEL = {}

AccessorFunc(PANEL, "m_progressColor", "Color")
AccessorFunc(PANEL, "m_animTime", "AnimTime")
AccessorFunc(PANEL, "m_iconColor", "IconColor")
AccessorFunc(PANEL, "m_notifyType", "NotifyType")

function PANEL:Init()
  self.textColor = Color(255, 255, 255)
  self:SetAnimTime(0.2)
  self:SetColor(notifyColors.accent)
  self:SetIconColor(color_white)
  self:SetNotifyType(NOTIFY_GENERIC)

  self.icon = vgui.Create("Panel", self)
  self.icon.Paint = function(pnl, w, h)
    if (!self.img or type(self.img) != "IMaterial") then return end
    surface.SetDrawColor(self:GetIconColor())
    surface.SetMaterial(self.img)
    surface.DrawTexturedRect(0, 0, w, h)
  end

  self.label = vgui.Create("DLabel", self)
  self.label:SetText("")
  self.label:SetFont("XeninUI.Notification")
  self.label:SetTextColor(self.textColor)
end

function PANEL:SetIcon(icon)
  self.img = icon
end

function PANEL:SetAvatar(ply)
  self.icon = vgui.Create("XeninUI.Avatar", self)
  self.icon:DockMargin(8, 8, 8, 8)
  self.icon:SetVertices(90)
  self.icon:SetPlayer(ply, 32)

  self.icon:SetWide(self.icon:GetTall())

  self:InvalidateLayout()
end

function PANEL:SetTextColor(col)
  self.label:SetTextColor(col)
end

function PANEL:SetText(text)
  if istable(text) then
    self.markup = text
    self.label:SetVisible(false)
  else
    self.label:SetText(text)
    self.label:SizeToContents()
  end
end

function PANEL:Paint(w, h)
  local accentColor = iconAccentColors[self:GetNotifyType()] or notifyColors.accent

  DrawBlur(self, 0, 0, w, h, 3)

  surface.SetDrawColor(accentColor.r, accentColor.g, accentColor.b, 75)
  surface.SetMaterial(gradient)
  surface.DrawTexturedRectRotated(w * 0.5, h * 0.5, h, w, 90)

  draw.RoundedBox(8, 0, 0, w, h, notifyColors.bg)

  local elapsed = SysTime() - self.startTime
  local remaining = math.Clamp(1 - (elapsed / self.duration), 0, 1)
  local barWidth = w * remaining

  draw.RoundedBox(0, 0, h - 2, barWidth, 2, accentColor)

  if self.markup then
    self.markup:Draw(8 + (h - 4 - 8) + 4, h / 2, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
  end
end

function PANEL:Close()
  local id = self.id
  table.remove(XeninUI.Notifications, id)
  hook.Run("XeninUI.NotificationRemoved")

  self:LerpMove(ScrW() + self:GetWide(), self.y, self:GetAnimTime(), function()
    if (!IsValid(self)) then return end

    self:Remove()
  end)
end

function PANEL:SetDuration(time)
  self.duration = time
  self.startTime = SysTime()

  timer.Simple(time, function()
    if (!IsValid(self)) then return end

    self:Close()
  end)
end

function PANEL:PerformLayout(w, h)
  self.icon:SetPos(8, 6)
  self.icon:SetWide(h - 4 - 8)
  self.icon:SetTall(self.icon:GetWide())

  self.label:SetWide(w - self.icon:GetWide() - 8)
  self.label:SetPos(self.icon.x + self.icon:GetWide() + 6, 8)
end

function PANEL:StartNotification()
  local text = self.label:GetText()
  surface.SetFont("XeninUI.Notification")
  local tw, th = surface.GetTextSize(text)
  local width = 8 + 24 + 8 + tw + 8
  if self.markup then
    width = width + self.markup:GetWidth()
  end
  local x = ScrW() + width
  local y = ScrH() - 200
  local offset = (self.id - 1) * 45
  y = y - offset

  self:SetSize(width, 36)
  self:SetPos(x, y)
  self:LerpMove(ScrW() - width - 20, y, self:GetAnimTime())
end

vgui.Register("XeninUI.Notification", PANEL, "Panel")

function XeninUI:Notify(text, icon, duration, progressColor, textColor)
  if XeninUI.DisableNotification then
    icon = isnumber(icon) and icon or NOTIFY_HINT
    notification.AddLegacy(text or "No Notification Text", icon, duration or 4)
    return
  end

  text = text or "No Notification Text"
  duration = duration or 4
  textColor = textColor or notifyColors.text

  local notifyType = isnumber(icon) and icon or NOTIFY_GENERIC
  local accentColor = iconAccentColors[notifyType] or notifyColors.accent

  local panel = vgui.Create("XeninUI.Notification")
  panel.Start = SysTime()
  panel:SetText(text)
  panel:SetNotifyType(notifyType)
  panel:SetColor(accentColor)

  if isnumber(icon) then
    panel:SetIcon(standardIcons[icon])
    panel:SetIconColor(color_white)
  elseif isstring(icon) then
    panel:SetIcon(Material(icon, "smooth"))
    panel:SetIconColor(color_white)
  elseif (IsValid(icon) and icon:IsPlayer()) then
    panel:SetAvatar(icon)
  else
    panel:SetIcon(icon or standardIcons[NOTIFY_GENERIC])
    panel:SetIconColor(color_white)
  end

  panel:SetTextColor(textColor)
  panel:SetDuration(duration)

  local id = table.insert(self.Notifications, panel)
  panel.id = id
  self.Notifications[id].id = id
  panel:StartNotification()
  surface.PlaySound("buttons/lightswitch2.wav")
end

hook.Add("Initialize", "NotificationOverride", function()
  local oldNotification = notification.AddLegacy
  function notification.AddLegacy(text, type, length)
    if XeninUI.DisableNotification then
      oldNotification(text, type, length)
    else
      XeninUI:Notify(text, type, length)
    end
  end
end)

hook.Add("XeninUI.NotificationRemoved", "Core", function()
  for i, v in ipairs(XeninUI.Notifications) do
    if (v == NULL) then
      XeninUI.Notifications[i] = nil
    end
    if (!IsValid(v)) then continue end
    if v.removing then continue end

    v.id = i

    local y = ScrH() - 200
    local offset = (v.id - 1) * 45
    y = y - offset

    v:LerpMoveY(y, v:GetAnimTime())
  end
end)

net.Receive("XeninUI.Notification", function(len)
  local ply = LocalPlayer()
  local tbl = net.ReadTable()
  if tbl.markup then
    tbl.str = markup.Parse(tbl.str)
  end

  XeninUI:Notify(tbl.str, tbl.icon, tbl.dur, tbl.progressCol, tbl.textCol)
end)

