-- oink.industries
-- lua source: addons/mutiny/lua/entities/pcasino_sign_stand/shared.lua
ENT.Type = "anim"
ENT.Base = "base_gmodentity"
ENT.PrintName = "Sign Stand"
ENT.Author = "Owain Owjo & The One Free-Man"
ENT.Category = "pCasino"
ENT.Spawnable = false
ENT.AdminSpawnable = false

PerfectCasino.Core.RegisterEntity("pcasino_sign_stand", {

	general = {
		text = {d = "Casino", t = "string"}
	}
},
"models/freeman/owain_casinosign_standing.mdl")
