-- oink.industries
-- lua source: addons/mutiny/lua/abt/src/bullet_types/sh_stun.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local TYPE = ABT.RegisterBulletType("stun")

function TYPE:PlayerHit(attacker, target, tr)
	if(CLIENT) then return end

	local cfg = self:Config()
	local now = CurTime()

	if((target.ABTStunNext || 0) <= now) then
		target.ABTStunNext = now + cfg.punchCooldown
		local k = cfg.kickAmount
		target:ViewPunch(Angle(-k * math.Rand(0.5, 1), math.Rand(-k, k), 0))
	end
	target:SetNWFloat("ABTStun", now + cfg.duration)
	ABT.Feedback.SetStatus(target, "stun", CurTime() + cfg.duration, cfg.duration, tr.HitPos)
end

function TYPE:ShotConnected(attacker, tr)
	if ABT.Feedback then return end
	if(SERVER) then return end

	local emitter = ParticleEmitter(Vector())
	local duration = 0.15

	for i = 1, 8 do
		local prt = emitter:Add(("particle/smokesprites_%04d"):format(math.random(1, 16)), tr.HitPos)
		prt:SetVelocity(tr.HitNormal * i * 15)
		prt:SetColor(255, 220, 30)
		prt:SetDieTime(duration)
		prt:SetStartAlpha(80 - i * 10)
		prt:SetEndAlpha(0)
		prt:SetStartSize(4)
		prt:SetEndSize(0)
	end

	timer.Simple(duration, function()
		if(IsValid(emitter)) then emitter:Finish() end
	end)
end

TYPE:Hook("HUDPaint", function(self)
	if ABT.Feedback then return end
	local cfg = self:Config()

	local ply = LocalPlayer()
	local time = ply:GetNWFloat("ABTStun")

	local mask = ABT.Materials.StunMask
	if(CurTime() < time && mask && !mask:IsError()) then
		local delta = (time - CurTime()) / cfg.duration
		Threebow.DrawMaterial(mask, 0, 0, ScrW(), ScrH(), Color(255, 255, 255, delta * 150))
	end
end, true)

