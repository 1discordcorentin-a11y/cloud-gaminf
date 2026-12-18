-- oink.industries
-- lua source: addons/mutiny/lua/xenin_deathscreen/currencies/darkrp.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")
local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

XeninDS.Currencies:set("darkrp", {
  format = function(self, money)
    return DarkRP.formatMoney(money)
  end,
  add = function(self, ply, money)
    if (CLIENT) then return end

    ply:addMoney(money, "Death Screen")
  end,
  get = function(self, ply)
    return ply:getDarkRPVar("wallet")
  end,
  canAfford = function(self, ply, amount)
    return ply:canAfford(amount)
  end
})

