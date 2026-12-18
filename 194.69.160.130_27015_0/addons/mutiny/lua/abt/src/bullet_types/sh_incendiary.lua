-- oink.industries
-- lua source: addons/mutiny/lua/abt/src/bullet_types/sh_incendiary.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local TYPE = ABT.RegisterBulletType("incendiary")

function TYPE:ShotConnected(attacker, tr)
	if(SERVER) then return end

	local emitter = ParticleEmitter(Vector())
	local duration = 0.5

	for i = 1, 40 do
		local prt = emitter:Add("particles/flamelet"..math.random(1,5), tr.HitPos)
		prt:SetVelocity(tr.HitNormal * 2 * i + VectorRand() * 10)
		prt:SetDieTime(duration)
		prt:SetStartAlpha(80 - i*2)
		prt:SetEndAlpha(0)
		prt:SetStartSize(5)
		prt:SetEndSize(0)
	end

	timer.Simple(duration, function()
		if(IsValid(emitter)) then emitter:Finish() end
	end)
end

function TYPE:PlayerHit(attacker, target, tr)
	if(SERVER) then
		target:Ignite(self:Config().duration)
	end
end
