-- oink.industries
-- lua source: addons/mutiny/lua/abt/src/bullet_types/sh_impact.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local TYPE = ABT.RegisterBulletType("impact")

function TYPE:ShotConnected(attacker, tr)
	if CLIENT and ABT.Feedback then return end
	if(CLIENT) then
		local emitter = ParticleEmitter(Vector())
		local duration = 0.3

		for i = 1, 50 do
			local prt = emitter:Add(("particle/smokesprites_%04d"):format(math.random(1, 16)), tr.HitPos)
			prt:SetVelocity(tr.HitNormal + (VectorRand() * 100))
			prt:SetColor(34, 166, 179)
			prt:SetDieTime(duration)
			prt:SetStartAlpha(50)
			prt:SetEndAlpha(0)
			prt:SetStartSize(4)
			prt:SetEndSize(0)
		end

		timer.Simple(duration, function()
			if(IsValid(emitter)) then emitter:Finish() end
		end)

		return
	end

	local target = tr.Entity
	if(!IsValid(target) || target == attacker) then return end
	if(!target:IsPlayer() && !target:IsNPC()) then return end
	if(!ABT.CanAffect(attacker, target)) then return end
	local cfg = self:Config()
	if((target.ABT_NextKnock || 0) > CurTime()) then return end
	target.ABT_NextKnock = CurTime() + (cfg.cooldown || 0.4)

	local dir = (tr.HitPos - tr.StartPos):GetNormalized()
	local vel = dir * (cfg.knockbackStrength * 0.32)
	if(vel.z < 60) then vel.z = 60 end
	target:SetVelocity(vel)
end

