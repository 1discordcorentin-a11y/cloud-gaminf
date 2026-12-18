-- oink.industries
-- lua source: addons/mutiny/lua/xenin_deathscreen/levels/vrondakis.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")
local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

XeninDS.LevelSystem:set("vrondakis", {
  isInstalled = function()
    return istable(LevelSystemConfiguration)
  end,
  getLevel = function(ply)
    return ply:getDarkRPVar("level")
  end
})

