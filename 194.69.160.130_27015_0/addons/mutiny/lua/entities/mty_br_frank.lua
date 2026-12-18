-- oink.industries
-- lua source: addons/mutiny/lua/entities/mty_br_frank.lua
AddCSLuaFile()

ENT.Base = "mty_br_nextbot"
ENT.Type = "nextbot"
ENT.PrintName = "Frank"
ENT.Persona = "frank"
ENT.Spawnable = false
ENT.AdminOnly = true

if CLIENT then
	language.Add("mty_br_frank", "Frank")
	killicon.Add("mty_br_frank", "backrooms/frank", color_white)
end

