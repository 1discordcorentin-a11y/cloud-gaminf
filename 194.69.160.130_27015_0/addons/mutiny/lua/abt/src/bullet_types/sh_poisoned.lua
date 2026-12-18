-- oink.industries
-- lua source: addons/mutiny/lua/abt/src/bullet_types/sh_poisoned.lua

local IsValid = IsValid
local CurTime = CurTime

local TYPE = ABT.RegisterBulletType("poisoned")

function TYPE:PlayerHit(attacker, target, tr)
	if CLIENT then return end
	local cfg = self:Config()
	local ticks = math.max(1, math.floor(cfg.poisonTime / cfg.tickInterval))
	local timerName = "ABTPoison" .. target:EntIndex()
	local active = target.ABTPoisonState

	if active and timer.Exists(timerName) then
		active.attacker = attacker
		active.stacks = math.min(active.stacks + 1, cfg.maxStacks)
		active.remaining = ticks
		ABT.Feedback.SetStatus(target, "poisoned", CurTime() + cfg.poisonTime, cfg.poisonTime, nil, active.stacks)
		return
	end

	active = {attacker = attacker, remaining = ticks, stacks = 1}
	target.ABTPoisonState = active
	ABT.Feedback.SetStatus(target, "poisoned", CurTime() + cfg.poisonTime, cfg.poisonTime, nil, 1)
	timer.Create(timerName, cfg.tickInterval, 0, function()
		if not IsValid(target) or not IsValid(active.attacker) or not target:Alive() then
			timer.Remove(timerName)
			if IsValid(target) then
				target.ABTPoisonState = nil
				ABT.Feedback.ClearStatus(target, "poisoned")
			end
			return
		end
		active.remaining = active.remaining - 1
		if active.remaining <= 0 then
			timer.Remove(timerName)
			target.ABTPoisonState = nil
		end
		target:TakeDamage(cfg.damagePerStack * active.stacks, active.attacker, active.attacker)
		ABT.Feedback.Tick("poisoned", active.attacker, target)
	end)
end

local function ClearPoison(ply)
	timer.Remove("ABTPoison" .. ply:EntIndex())
	ply.ABTPoisonState = nil
end

hook.Add("PlayerDeath", "ABT.Poison.Death", ClearPoison)
hook.Add("PlayerSpawn", "ABT.Poison.Spawn", ClearPoison)
hook.Add("PlayerDisconnected", "ABT.Poison.Disconnect", ClearPoison)

