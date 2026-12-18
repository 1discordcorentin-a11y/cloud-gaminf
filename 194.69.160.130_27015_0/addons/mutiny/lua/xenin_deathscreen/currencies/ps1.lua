-- oink.industries
-- lua source: addons/mutiny/lua/xenin_deathscreen/currencies/ps1.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")
local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

XeninDS.Currencies:set("ps1", {
  format = function(self, money)
    return string.Comma(money) .. " points"
  end,
  add = function(self, ply, money)
    if (CLIENT) then return end

    ply:PS_GivePoints(money)
  end,
  get = function(self, ply)
    return ply:PS_GetPoints()
  end,
  canAfford = function(self, ply, amount)
    return ply:PS_HasPoints(amount)
  end
})

