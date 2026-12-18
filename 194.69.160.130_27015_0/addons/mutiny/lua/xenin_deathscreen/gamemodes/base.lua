-- oink.industries
-- lua source: addons/mutiny/lua/xenin_deathscreen/gamemodes/base.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")
local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

XeninDS.Gamemodes:set("base", {
getTeamDetails = function(ply)
  return {
    text = team.GetName(ply:Team()) or "Unknown team",
    color = team.GetColor(ply:Team()) or Color(203, 203, 203)
  }
end
})

