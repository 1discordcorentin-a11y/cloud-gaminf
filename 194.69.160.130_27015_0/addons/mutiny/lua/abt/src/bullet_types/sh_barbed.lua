-- oink.industries
-- lua source: addons/mutiny/lua/abt/src/bullet_types/sh_barbed.lua

local IsValid = IsValid
local CurTime = CurTime

local TYPE = ABT.RegisterBulletType("barbed")

function TYPE:PlayerHit(attacker, target, tr)
	if CLIENT then return end
	local cfg = self:Config()
	local localPos = target:WorldToLocal(tr.HitPos)
	local ticks = math.max(1, math.floor(cfg.bleedTime / cfg.tickInterval))
	local timerName = "ABTBleed" .. target:EntIndex()
	local active = target.ABTBleedState

	ABT.Feedback.SetStatus(target, "barbed", CurTime() + cfg.bleedTime, cfg.bleedTime, tr.HitPos)
	if active and timer.Exists(timerName) then
		active.attacker = attacker
		active.remaining = ticks
		active.localPos = localPos
		return
	end

	active = {attacker = attacker, remaining = ticks, localPos = localPos, tick = 0}
	target.ABTBleedState = active
	timer.Create(timerName, cfg.tickInterval, 0, function()
		if not IsValid(target) or not IsValid(active.attacker) or not target:Alive() then
			timer.Remove(timerName)
			if IsValid(target) then
				target.ABTBleedState = nil
				ABT.Feedback.ClearStatus(target, "barbed")
			end
			return
		end
		active.remaining = active.remaining - 1
		active.tick = active.tick + 1
		if active.remaining <= 0 then
			timer.Remove(timerName)
			target.ABTBleedState = nil
		end

		local damage = math.Rand(cfg.bleedDamage[1], cfg.bleedDamage[2])
		if target:GetVelocity():Length2D() > cfg.movingSpeed then
			damage = damage * cfg.movingMultiplier
		end
		local pos = target:LocalToWorld(active.localPos)
		target:TakeDamage(damage, active.attacker, active.attacker)
		ABT.Feedback.Tick("barbed", active.attacker, target, pos)

		if active.tick % 2 == 0 then
			local data = EffectData()
			data:SetOrigin(pos)
			util.Effect("BloodImpact", data, true, true)
			util.Decal("Blood", target:EyePos(), target:EyePos() - Vector(0, 0, 1000), target)
		end
	end)
end

local function ClearBleed(ply)
	timer.Remove("ABTBleed" .. ply:EntIndex())
	ply.ABTBleedState = nil
end

hook.Add("PlayerDeath", "ABT.Bleed.Death", ClearBleed)
hook.Add("PlayerSpawn", "ABT.Bleed.Spawn", ClearBleed)
hook.Add("PlayerDisconnected", "ABT.Bleed.Disconnect", ClearBleed)

