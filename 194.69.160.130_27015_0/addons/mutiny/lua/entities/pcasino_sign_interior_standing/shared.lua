-- oink.industries
-- lua source: addons/mutiny/lua/entities/pcasino_sign_interior_standing/shared.lua
ENT.Type = "anim"
ENT.Base = "base_gmodentity"
ENT.PrintName = "Sign Interior Standing"
ENT.Author = "Owain Owjo & The One Free-Man"
ENT.Category = "pCasino"
ENT.Spawnable = false
ENT.AdminSpawnable = false

PerfectCasino.Core.RegisterEntity("pcasino_sign_interior_standing", {

	general = {
		text = {d = "Welcome to the Cool Casino. We hope you enjoy your stay!", t = "string"}
	}
},
"models/freeman/owain_interiorsign_standing.mdl")
