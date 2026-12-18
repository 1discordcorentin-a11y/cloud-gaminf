-- oink.industries
-- lua source: addons/mutiny/lua/entities/pcasino_sign_interior_wall/shared.lua
ENT.Type = "anim"
ENT.Base = "base_gmodentity"
ENT.PrintName = "Sign Interior Wall"
ENT.Author = "Owain Owjo & The One Free-Man"
ENT.Category = "pCasino"
ENT.Spawnable = false
ENT.AdminSpawnable = false

PerfectCasino.Core.RegisterEntity("pcasino_sign_interior_wall", {

	general = {
		text = {d = "Roulette Tables", t = "string"}
	}
},
"models/freeman/owain_interiorsign_wall.mdl")
