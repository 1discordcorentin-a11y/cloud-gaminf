-- oink.industries
-- lua source: addons/mutiny/lua/xenin_f4/levels/vrondakis.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

F4Menu.Levels:register("Vrondakis", {
  isInstalled = function(self)
    return istable(LevelSystemConfiguration)
  end,
  getLevel = function(self, ply)
    if ply == nil then ply = LocalPlayer()
    end
    return ply:getDarkRPVar("level") or 0
  end
})

