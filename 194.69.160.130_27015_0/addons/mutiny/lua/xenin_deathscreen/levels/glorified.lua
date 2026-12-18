-- oink.industries
-- lua source: addons/mutiny/lua/xenin_deathscreen/levels/glorified.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")
local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

XeninDS.LevelSystem:set("glorified", {
  isInstalled = function()
    return istable(GlorifiedLeveling)
  end,
  getLevel = function(ply)
    return GlorifiedLeveling.GetPlayerLevel(ply)
  end
})

