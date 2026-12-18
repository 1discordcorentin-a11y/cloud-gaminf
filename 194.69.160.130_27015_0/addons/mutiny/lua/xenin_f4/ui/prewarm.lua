-- oink.industries
-- lua source: addons/mutiny/lua/xenin_f4/ui/prewarm.lua

local IsValid = IsValid
local ipairs = ipairs

local navIcons = {"wsVQzoC", "mB67w6I", "0DZWUuH", "x2D67Xy", "qem9HgV", "J7alB0X"}

local function CollectIcons()
  local icons = {}
  for i, v in ipairs(navIcons) do
    icons[#icons + 1] = v
  end

  for i, v in ipairs(F4Menu.Config and F4Menu.Config.Tabs or {}) do
    if (isstring(v.icon) and v.icon != "") then
      icons[#icons + 1] = v.icon
    end
  end

  return icons
end

local function PrecreateFrame()
  if XeninUI.Debug then return end
  if (!F4Menu.FinishedLoading) then return end
  if IsValid(F4Menu.Frame) then return end
  if (!IsValid(LocalPlayer())) then return end
  if (!istable(RPExtraTeams) or #RPExtraTeams == 0) then return end
  if (!F4Menu.Config or !F4Menu.Config.Resolution) then return end

  local ok = pcall(function()
    local frame = vgui.Create("F4Menu.Frame")
    frame:SetVisible(false)
    frame:FitToScreen()

    frame.closeBtn.DoClick = function(pnl)
      frame:SetVisible(false)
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

    frame.NeedsPopup = true
    local baseSetVisible = frame.SetVisible
    frame.SetVisible = function(pnl, state)
      baseSetVisible(pnl, state)

      if (state and pnl.NeedsPopup) then
        pnl.NeedsPopup = nil
        pnl:MakePopup()
      end
    end
  end)

  if (!ok and IsValid(F4Menu.Frame)) then
    F4Menu.Frame:Remove()
  end
end

hook.Add("InitPostEntity", "F4Menu.Prewarm", function()
  timer.Simple(2, function()
    if (!XeninUI or !XeninUI.WarmIcons) then return end
    if (!F4Menu or !F4Menu.Config) then return end

    XeninUI:WarmIcons(CollectIcons())
  end)

  timer.Simple(12, PrecreateFrame)
end)

