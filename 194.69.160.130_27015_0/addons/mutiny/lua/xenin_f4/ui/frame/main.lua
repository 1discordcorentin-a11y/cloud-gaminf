-- oink.industries
-- lua source: addons/mutiny/lua/xenin_f4/ui/frame/main.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local S = MutinyUI.M

local PANEL = {}
F4Menu:CreateFont("F4Menu.Category.Title", 24)

local mouseX, mouseY = ScrW() / 2, ScrH() / 2

function PANEL:Init()
  self.MtyHwWebOptOut = true
  F4Menu.Frame = self
  F4Menu.Levels:detectInstalled()

  self.F4Down = true
  self.Active = 0

  F4Menu:ScaleFrame(self)

  self.Sidebar = self:Add("F4Menu.Sidebar")
  self.Sidebar:Dock(LEFT)

  self.Background = self:Add("Panel")
  self.Background:Dock(FILL)
  self.Background.Paint = function(pnl, w, h)
    XeninUI:DrawRoundedBox(6, 0, 0, w, h, F4Menu.Config.Colors.Background, false, false, false, true)
  end

  self.Player = self.Sidebar:Add("F4Menu.Player")
  self.Player:Dock(TOP)

  self.Sidebar:SetBody(self.Background)

  for i, v in ipairs(F4Menu.Config.Tabs) do
    if (v.type == "divider") then
      self.Sidebar:CreateDivider(v.startColor, v.endColor)

      continue
    end

    if (v.type == "tab") then
      self.Sidebar:CreatePanel(v.name, v.desc, v.panel, v.icon, v)
    elseif (v.type == "url") then
      self.Sidebar:CreatePanel(v.name, v.desc, "F4Menu.URL", v.icon, v)
    elseif (v.type == "website") then
      self.Sidebar:CreatePanel(v.name, v.desc, "F4Menu.Website", v.icon, v)
    end
  end

  self.Sidebar:SetActiveByName(F4Menu.Config.DefaultTab)

  self.top.Paint = function(pnl, w, h)
    XeninUI:DrawRoundedBoxEx(6, 0, 0, w, h, F4Menu.Config.Colors.Top, true, true, false, false)
  end
  self.Sidebar.Paint = function(pnl, w, h)
    XeninUI:DrawRoundedBoxEx(6, 0, 0, w, h, F4Menu.Config.Colors.Sidebar, false, false, true, false)
  end

  F4Menu:AddNavigator(self, true)
end

local F4Bind
function PANEL:Think()
  F4Bind = F4Bind or input.KeyNameToNumber(input.LookupBinding("gm_showspare2"))
  if (!F4Bind) then return end

  if (self.F4Down and !input.IsKeyDown(F4Bind)) then
    self.F4Down = false

    return
  elseif (!self.F4Down and input.IsKeyDown(F4Bind)) then
    self.F4Down = true
    self:Hide()
  end
end

function PANEL:Hide()
  mouseX, mouseY = gui.MousePos()
  self:SetVisible(false)
end

hook.Add("PlayerBindPress", "F4Menu.F4Bind", function(ply, bind, pressed)
  if string.find(bind, "gm_showspare2", 1, true) then
    F4Bind = input.KeyNameToNumber(input.LookupBinding(bind))
  end
end)

function PANEL:OnRemove()
  if F4Menu.Frame == self then
    F4Menu.Frame = nil
  end
end

function PANEL:PerformLayout(w, h)
  F4Menu:LayoutFrame(self)

  local sw = 0
  for i, v in ipairs(self.Player.Text.Rows) do
    surface.SetFont(v.font)
    local tw = surface.GetTextSize(v.text)

    sw = math.max(sw, S(68) + tw + S(34) + S(8))
  end
  for i, v in ipairs(self.Sidebar.Sidebar) do
    surface.SetFont("F4Menu.Sidebar.Name")
    local nameTw = surface.GetTextSize(v.Name or "")
    surface.SetFont(v.DescFont)
    local descTw = surface.GetTextSize(v.Desc or "")

    local tw = math.max(nameTw, descTw) + S(8)
    if v.Icon then
      tw = tw + S(68)
    end

    sw = math.max(sw, tw)
  end

  local sidebarLimit = math.max(1, w * 0.3)
  self.Sidebar:SetWide(math.Clamp(sw, math.min(S(220), sidebarLimit), sidebarLimit))
  self.Player:SetTall(S(68))

  local nav = self.Navigator
  if IsValid(nav) then
    local content = 0
    for i, v in ipairs(self.Sidebar.Scroll:GetCanvas():GetChildren()) do
      if v:IsVisible() then
        content = content + v:GetTall()
      end
    end

    local rows = math.max(1, math.ceil(#nav:GetChildren() / 3))
    local fill = h - self.top:GetTall() - self.Player:GetTall() - content
    nav:SetTall(math.Clamp(fill, rows * S(40), rows * S(64)))
  end
end

function PANEL:FitToScreen()
  local res = F4Menu.Config.Resolution
  local w, h
  if isfunction(res) then
    w, h = res()
    w = math.max(960, w * ScrW())
    h = math.max(600, h * ScrH())
    w, h = math.min(math.max(1, ScrW() - 32), w), math.min(math.max(1, ScrH() - 32), h)
  else
    w, h = MutinyUI.MenuFrame(res[1], res[2])
  end
  self:SetSize(w, h)
  self:Center()
  self:InvalidateLayout(true)
end

vgui.Register("F4Menu.Frame", PANEL, "XeninUI.Frame")

hook.Add("OnScreenSizeChanged", "F4Menu.Resize", function()
  F4Menu:RebuildFonts()

  local frame = F4Menu.Frame
  if (!IsValid(frame)) then return end

  local open = frame:IsVisible()
  frame:Remove()
  F4Menu.Frame = nil

  if open then
    F4Menu:OpenMenu()
  end
end)

function F4Menu:OpenMenu()
  if MutinyComp and MutinyComp.IsParticipant and MutinyComp.IsParticipant() then return end
  if IsValid(F4Menu.Frame) then
    F4Menu.Frame.F4Down = true
    F4Menu.Frame:FitToScreen()
    F4Menu.Frame:SetVisible(true)

    if F4Menu.Config.RebuildJobsOnOpen then
      hook.Run("F4Menu.Jobs.Rebuild")
    end

    gui.SetMousePos(mouseX, mouseY)

    if XeninUI.Debug then
      F4Menu.Frame:Remove()
    else
      return
    end
  end

  local frame = vgui.Create("F4Menu.Frame")
  frame:FitToScreen()
  frame:MakePopup()
  if (!XeninUI.Debug) then
    frame.closeBtn.DoClick = function(pnl)
      frame:SetVisible(false)
    end
  end
  local title = F4Menu.Config.Title
  if isfunction(title) then
    frame:SetTitle(title())
    frame:AddTimer("F4Menu.Title", 10, 0, function()
      frame:SetTitle(title())
    end)
  else
    frame:SetTitle(title)
  end
end

local navs = {
  {
    Name = "Unboxing",
    Check = function() return BRICKS_SERVER.UNBOXING ~= nil end,
    Color = {Color(255, 145, 0), Color(255, 145, 0)},
    Icon = "wsVQzoC",
    OnPress = function()
      local ply = LocalPlayer()
      local unboxing = BRICKS_SERVER.UNBOXING
      local open = unboxing and unboxing.Func and unboxing.Func.OpenXeninMenu
      local compTeam = IsValid(ply) and ply:GetNWString("MutinyComp_Team", "none") or "none"

      if (IsValid(ply) and isfunction(open) and isfunction(ply.isMedic) and ply:GetNWString("tarena_arena", "") == "" and (compTeam == "" or compTeam == "none") and not ply:isMedic()) then
        open()

        return
      end

      RunConsoleCommand("unboxing")
    end
  },
  {
    Name = "Gangs",
    Check = function() return BRICKS_SERVER.GANGS ~= nil end,
    Color = {Color(255, 0, 0), Color(255, 0, 0)},
    Icon = "mB67w6I",
    OnPress = function()
      local ply = LocalPlayer()
      local open = BRICKS_SERVER and BRICKS_SERVER.Func and BRICKS_SERVER.Func.OpenGangMenuClient
      local compTeam = IsValid(ply) and ply:GetNWString("MutinyComp_Team", "none") or "none"

      if (IsValid(ply) and isfunction(open) and ply:GetNWString("tarena_arena", "") == "" and (compTeam == "" or compTeam == "none")) then
        open()

        return
      end

      RunConsoleCommand("gang")
    end
  },
  {
    Name = "Challenges",
    Check = function() return Challenges ~= nil end,
    Color = {Color(0, 255, 0), Color(0, 255, 0)},
    Icon = "0DZWUuH",
    OnPress = function()
      if (Challenges and isfunction(Challenges.OpenMenu)) then
        Challenges.OpenMenu()

        return
      end

      RunConsoleCommand("challenges")
    end
  },
   {
     Name = "Leveling",
    Check = function() return Leveling ~= nil end,
    Color = {Color(50, 150, 255), Color(30, 120, 255)},
    Icon = "x2D67Xy",
     OnPress = function()
      if (Leveling and isfunction(Leveling.Open)) then
        if (IsValid(Leveling.Frame) and Leveling.Frame:IsVisible()) then
          Leveling.Frame:Remove()
        else
          Leveling.Open()
        end

        return
      end

      RunConsoleCommand("leveling")
     end
   },
    {
     Name = "Custom Jobs",
    Check = function() return JobCreator ~= nil end,
    Color = {Color(150, 50, 255), Color(120, 30, 255)},
    Icon = "qem9HgV",
     OnPress = function()
      JobCreator:OpenMenu()
     end
   },
}

local backNavigator = {
  Name = "To F4",
  Color = {F4Menu.Config.Colors.Background, F4Menu.Config.Colors.Background},
  Icon = "J7alB0X",
  OnPress = function()
    if (F4Menu and IsValid(F4Menu.Frame)) then
      F4Menu.Frame:Show()
    else
      F4Menu:OpenMenu()
    end
  end
}

local navRound = 6

local function NavLayout(pnl, w, h)
  local children = pnl:GetChildren()
  local count = #children
  if (count == 0) then return end

  local rows = math.ceil(count / 3)
  for i, child in ipairs(children) do
    local r = math.floor((i - 1) / 3)
    local first = r * 3
    local inRow = math.min(3, count - first)
    local j = i - 1 - first
    local x0, x1 = math.floor(w * j / inRow), math.floor(w * (j + 1) / inRow)
    local y0, y1 = math.floor(h * r / rows), math.floor(h * (r + 1) / rows)

    child:SetPos(x0, y0)
    child:SetSize(x1 - x0, y1 - y0)
    child.RoundBL = pnl.Main and r == rows - 1 and j == 0
  end
end

function F4Menu:AddNavigator(menu, main)
  local sidebar = menu.Sidebar
  local navigator = sidebar:Add("Panel")
  navigator:Dock(main and BOTTOM or TOP)
  navigator:DockMargin(0, 0, 0, 0)
  navigator.Main = main
  navigator.MinTall = main and math.ceil(#navs / 3) * S(50) or 30
  navigator:SetTall(navigator.MinTall)
  navigator.PerformLayout = NavLayout
  if main then
    menu.Navigator = navigator
  end

  local navigators = main and navs or {backNavigator}

  for k, v in pairs(navigators) do
    if (v.Check and !v.Check()) then continue end

    local btn = navigator:Add("XeninUI.Button")
    btn:SetText("")
    XeninUI:DownloadIcon(btn, v.Icon)
    btn.GradientAlpha = 65
    btn.TextAlpha = 0
    btn.IconAlpha = 255

    local startCol, endCol = unpack(v.Color)
    local bw, bh = 0, 0
    local maskShape = function()
      XeninUI:DrawRoundedBoxEx(navRound, 0, 0, bw, bh, color_white, false, false, btn.RoundBL, false)
    end
    local fill = function()
      local aX, aY = btn:LocalToScreen()
      draw.SimpleLinearGradient(aX, aY, bw, bh, ColorAlpha(startCol, btn.GradientAlpha), ColorAlpha(endCol, btn.GradientAlpha), true)
    end
    btn.Paint = function(pnl, w, h)
      bw, bh = w, h
      XeninUI:Mask(maskShape, fill)

      local size = main and math.floor(h * 0.68) or math.max(1, h - 16)
      XeninUI:DrawIcon(math.floor((w - size) / 2), math.floor((h - size) / 2), size, size, pnl, ColorAlpha(color_white, pnl.IconAlpha))

      draw.SimpleText(v.Name, (main or h > 34) and "F4Menu.Navigator" or "XeninUI.Sidebar.Player.Job", w / 2, h / 2, ColorAlpha(color_white, pnl.TextAlpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    btn.OnCursorEntered = function(pnl)
      pnl:Lerp("GradientAlpha", 127.5)
      pnl:Lerp("TextAlpha", 255)
      pnl:Lerp("IconAlpha", 0)
    end
    btn.OnCursorExited = function(pnl)
      pnl:Lerp("GradientAlpha", 65)
      pnl:Lerp("TextAlpha", 0)
      pnl:Lerp("IconAlpha", 255)
    end
    btn.DoClick = function(pnl)
      menu:Hide()
      v.OnPress()
    end
  end
end
