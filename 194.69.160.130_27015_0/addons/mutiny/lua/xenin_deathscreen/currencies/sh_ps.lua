-- oink.industries
-- lua source: addons/mutiny/lua/xenin_deathscreen/currencies/sh_ps.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")
local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

XeninDS.Currencies:set("sh_ps", {
  format = function(self, money)
    return string.Comma(money) .. " points"
  end,
  add = function(self, ply, money)
    if CLIENT then return end

    ply:SH_AddStandardPoints(money)
  end,
  get = function(self, ply)
    return ply:SH_GetStandardPoints()
  end,
  canAfford = function(self, ply, amount)
    return ply:SH_GetStandardPoints() >= amount
  end
})

