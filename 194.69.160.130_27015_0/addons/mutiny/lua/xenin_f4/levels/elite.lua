-- oink.industries
-- lua source: addons/mutiny/lua/xenin_f4/levels/elite.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

F4Menu.Levels:register("Elite", {
  isInstalled = function(self)
    return istable(EliteXP)
  end,
  getLevel = function(self, ply)
    if ply == nil then ply = LocalPlayer()
    end
    return EliteXP.GetLevel(ply) or 0
  end
})

