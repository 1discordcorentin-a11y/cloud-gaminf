-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/partypopper/cl_partypopper.lua
net.Receive("mty_partypopper_fx", function()
	local wep = net.ReadEntity()
	local pos = net.ReadVector()
	local ang = net.ReadAngle()
	local special = net.ReadBool()

	if not IsValid(wep) then return end

	local effects = MTY_PARTYPOPPER.Effects
	local sounds = MTY_PARTYPOPPER.Sounds

	ParticleEffect(special and effects.burst_special or effects.burst_normal, pos, ang, wep)
	wep:EmitSound(special and sounds.fire_special or sounds.fire_normal)
end)

