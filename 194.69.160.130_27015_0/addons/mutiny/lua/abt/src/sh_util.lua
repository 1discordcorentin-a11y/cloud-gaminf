-- oink.industries
-- lua source: addons/mutiny/lua/abt/src/sh_util.lua

local IsValid = IsValid
local ipairs = ipairs

ABT.PrintPrefix = "[ABT]"
ABT.PrintPrefixColor = Color(123, 0, 212)
function ABT.Print(...)
	MsgC(ABT.PrintPrefixColor, ABT.PrintPrefix, " ", color_white, (" "):Implode({...}), "\n")
end

sound.Add({
	name = "ABTExplosion",
	level = 70,
	channel = CHAN_AUTO,
	volume = 0.5,
	sound = {
		"weapons/explode3.wav",
		"weapons/explode4.wav",
		"weapons/explode5.wav"
	}
})

if(SERVER) then
	local LOS_MASK = bit.bor(CONTENTS_SOLID, CONTENTS_MOVEABLE, CONTENTS_WINDOW, CONTENTS_GRATE)

	function ABT.RadiusDamage(attacker, inflictor, pos, radius, damage)
		if(!IsValid(attacker) || radius <= 0) then return end
		if(!IsValid(inflictor)) then inflictor = attacker end

		for _, ent in ipairs(ents.FindInSphere(pos, radius)) do
			if(!IsValid(ent) || ent == attacker) then continue end
			if(!ent:IsPlayer() && !ent:IsNPC() && ent:Health() <= 0) then continue end

			local center = ent:LocalToWorld(ent:OBBCenter())
			local los = util.TraceLine({
				start = pos,
				endpos = center,
				filter = ent,
				mask = LOS_MASK
			})
			if(los.Fraction < 1) then continue end

			local dealt = damage * (1 - ent:NearestPoint(pos):Distance(pos) / radius)
			if(dealt <= 0) then continue end

			local dmg = DamageInfo()
			dmg:SetDamage(dealt)
			dmg:SetDamageType(DMG_BLAST)
			dmg:SetAttacker(attacker)
			dmg:SetInflictor(inflictor)
			dmg:SetDamagePosition(pos)
			dmg:SetDamageForce((center - pos):GetNormalized() * dealt * 50)
			ent:TakeDamageInfo(dmg)
		end
	end
end

function ABT.CreateExplosion(pos, damage, damageRadius, effectRadius, duration, attacker)
	if(SERVER) then
		if(!IsValid(attacker) || !attacker:IsPlayer()) then return end

		local wep = attacker:GetActiveWeapon()
		ABT.RadiusDamage(attacker, IsValid(wep) && wep || attacker, pos, damageRadius, damage)
		sound.Play("ABTExplosion", pos)
	else
		local emitter = ParticleEmitter(Vector())
		local offset = Vector(0, 0, 3)

		for i = 1, 20 do
			local prt = emitter:Add(("particle/smokesprites_%04d"):format(math.random(1, 16)), pos + offset)
			prt:SetVelocity(VectorRand() * effectRadius * 5)
			prt:SetDieTime(duration)
			prt:SetStartAlpha(20)
			prt:SetEndAlpha(0)
			prt:SetStartSize(effectRadius * 2)
			prt:SetEndSize(effectRadius * 5)
			prt:SetLighting(true)
			prt:SetColor(Color(0, 0, 0))
		end

		for i = 1, 40 do
			local prt = emitter:Add("particles/flamelet"..math.random(1,5), pos + offset)
			prt:SetVelocity(VectorRand() * effectRadius * 5)
			prt:SetDieTime(duration)
			prt:SetStartAlpha(50)
			prt:SetEndAlpha(0)
			prt:SetStartSize(0)
			prt:SetEndSize(effectRadius * 2)
		end

		timer.Simple(duration, function()
			if(IsValid(emitter)) then emitter:Finish() end
		end)
	end
end

function ABT.ResolveActor(actor)
	if(!IsValid(actor)) then return false end

	if(actor:IsPlayer()) then
		return actor
	elseif(actor:IsWeapon()) then
		local owner = actor:GetOwner()
		if(IsValid(owner) && owner:IsPlayer()) then
			return owner
		else return false end
	else return false end
end

local muzzleNames = {"1", "muzzle", "muzzle_flash"}
function ABT.GetMuzzlePos(ply)
	local vm
	if(ply == LocalPlayer()) then
		vm = ply:GetViewModel()
		if(!IsValid(vm)) then return end
	else
		vm = ply:GetActiveWeapon()
		if(!IsValid(vm) || !vm:IsWeapon()) then return end
	end

	for _, name in ipairs(muzzleNames) do
		local angPos = vm:GetAttachment(vm:LookupAttachment(name))
		if(angPos) then
			return angPos.Pos, angPos.Ang
		end
	end
end

function ABT.MakeDripTrail(tr, duration, color)
	if(SERVER) then return end

	local emitter = ParticleEmitter(Vector())

	for i = 1, 40 do
		local prt = emitter:Add("particles/flamelet"..math.random(1,5), tr.HitPos)
		prt:SetVelocity(Vector(0, 0, -i) + tr.HitNormal * 2 + VectorRand())
		prt:SetDieTime(duration)
		prt:SetColor(color.r, color.g, color.b)
		prt:SetStartAlpha(200 - i * 5)
		prt:SetEndAlpha(0)
		prt:SetStartSize(3)
		prt:SetEndSize(2)
	end

	timer.Simple(duration, function()
		if(IsValid(emitter)) then emitter:Finish() end
	end)
end

