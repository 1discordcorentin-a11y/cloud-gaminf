-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/partypopper/sh_partypopper.lua
MTY_PARTYPOPPER = MTY_PARTYPOPPER or {}

MTY_PARTYPOPPER.Variants = {
	["zpn_partypopper"] = {
		Skin = 0,
		Ammo = 1,
		Projectile = false
	},
	["zpn_partypopper01"] = {
		Skin = 1,
		Ammo = 3,
		Projectile = true
	}
}

MTY_PARTYPOPPER.Effects = {
	burst_normal = "zpn_pumbkin_shot",
	burst_special = "zpn_ppp_burst",
	projectile_head = "zpn_ppp_head",
	projectile_explosion = "zpn_ppp"
}

MTY_PARTYPOPPER.Sounds = {
	fire_normal = "zpn_partypopper",
	fire_special = "zpn_partypopper_heavy",
	explosion = Sound("zpn/sfx/zpn_partypopper_projectile_explosion.wav")
}

function MTY_PARTYPOPPER.GetVariant(class)
	return MTY_PARTYPOPPER.Variants[class]
end

game.AddParticles("particles/zpn_partypopper_vfx.pcf")
PrecacheParticleSystem("zpn_pumbkin_shot")

game.AddParticles("particles/zpn_partypopper_projectile.pcf")
PrecacheParticleSystem("zpn_ppp")
PrecacheParticleSystem("zpn_ppp_burst")
PrecacheParticleSystem("zpn_ppp_head")

sound.Add({
	name = "zpn_partypopper",
	channel = CHAN_STATIC,
	volume = 1,
	level = 90,
	pitch = {95, 105},
	sound = {"zpn/sfx/zpn_partypopper.wav"}
})

sound.Add({
	name = "zpn_partypopper_heavy",
	channel = CHAN_STATIC,
	volume = 1,
	level = 90,
	pitch = {95, 105},
	sound = {"zpn/sfx/zpn_partypopper_heavy.wav"}
})

