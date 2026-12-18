-- oink.industries
-- lua source: addons/mutiny/lua/entities/mty_br_treatment.lua
AddCSLuaFile()

ENT.Base = "mty_br_nextbot"
ENT.Type = "nextbot"
ENT.PrintName = "Treatment"
ENT.Persona = "treatment"
ENT.Spawnable = false
ENT.AdminOnly = true

if CLIENT then
	language.Add("mty_br_treatment", "Treatment")
	killicon.Add("mty_br_treatment", "backrooms/treatment", color_white)
end

