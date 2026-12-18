-- oink.industries
-- lua source: addons/mutiny/lua/abt/src/bullet_types/sh_ricochet.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local abs = math.abs

local TYPE = ABT.RegisterBulletType("ricochet", true)

local WORLD_EDGE = 16384

local SECONDARY_TRACERS = {
	m9k_effect_mad_ricochet_trace = true,
	m9k_effect_mad_penetration_trace = true
}

local function InWorld(pos)
	if(!pos) then return false end
	return abs(pos.x) < WORLD_EDGE && abs(pos.y) < WORLD_EDGE && abs(pos.z) < WORLD_EDGE
end

function TYPE:ShotConnected(attacker, tr, tbl)
	if(tbl.Num > 1) then return end
	if(SECONDARY_TRACERS[tbl.TracerName]) then return end
	if(!tr.Hit || tr.HitSky) then return end
	if(IsValid(tr.Entity) && (tr.Entity:IsPlayer() || tr.Entity:IsNPC())) then return end
	if(!InWorld(tr.HitPos) || !InWorld(tbl.Src)) then return end
	if(tr.HitNormal:LengthSqr() < 0.5) then return end

	local wep = attacker:GetActiveWeapon()
	if(!IsValid(wep)) then return end

	local cfg = self:Config()

	local pass = (tbl.ABTRicochetPass || 0) + 1
	if(pass > cfg.ricochetCount) then return end

	local now = CurTime()
	if(pass == 1) then
		if((attacker.ABTRicochetNext || 0) > now) then return end
		attacker.ABTRicochetNext = now + engine.TickInterval() * 0.5
	end

	local dir = tr.Normal
	local normal = tr.HitNormal

	local bounce = {
		Num = 1,
		Src = tr.HitPos,
		Dir = dir - 2 * dir:Dot(normal) * normal,
		Spread = vector_origin,
		Damage = tbl.Damage * cfg.damageDropoff,
		Force = tbl.Force,
		Distance = tbl.Distance,
		Tracer = tbl.Tracer,
		TracerName = tbl.TracerName,
		AmmoType = tbl.AmmoType,
		ABTRicochetPass = pass
	}

	bounce.Callback = function(a, btr)
		self:ShotConnected(a, btr, bounce)
		if(SERVER && ABT.Feedback) then ABT.Feedback.Shot(self.Key, a, btr, bounce, true) end
	end

	if(SERVER and not ABT.Feedback) then
		local data = EffectData()
		data:SetOrigin(tr.HitPos)
		data:SetStart(InWorld(tr.StartPos) && tr.StartPos || tr.HitPos)
		data:SetAttachment(-1)
		data:SetColor(255, 255, 255, 100)
		data:SetEntity(wep)
		data:SetScale(4500)

		util.Effect("GaussTracer", data, true, true)
	end

	attacker.ABT = attacker.ABT || {}
	attacker.ABT.DontProcessShot = true
	attacker:FireBullets(bounce)
	attacker.ABT.DontProcessShot = false
end

