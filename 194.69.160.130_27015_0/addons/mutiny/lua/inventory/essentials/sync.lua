-- oink.industries
-- lua source: addons/mutiny/lua/inventory/essentials/sync.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

function XeninInventory:RequestSync()
  net.Start("XeninInventory.RequestSync")
  net.SendToServer()
end

timer.Create("XeninInventory.RequestSync", 121, 0, function()
  if IsValid(XeninInventory.Frame) then
    if XeninInventory.Frame:IsVisible() then
      return
    end
  end

  XeninInventory:RequestSync()
end)

