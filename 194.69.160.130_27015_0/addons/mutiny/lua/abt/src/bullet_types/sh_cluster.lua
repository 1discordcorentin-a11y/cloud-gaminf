-- oink.industries
-- lua source: addons/mutiny/lua/abt/src/bullet_types/sh_cluster.lua

local CurTime = CurTime

local TYPE = ABT.RegisterBulletType("cluster", true)

function TYPE:PlayerHit(attacker, target, tr, dmginfo)
	if(CLIENT || !dmginfo || !IsValid(attacker)) then return end

	local cfg = self:Config()
	local now = CurTime()
	local focus = attacker.ABTFocus

	if(focus && focus.target == target && now - focus.last <= cfg.focusWindow) then
		if(focus.last != now) then
			focus.stacks = math.min(focus.stacks + 1, cfg.focusMaxStacks)
		end
	else
		focus = {target = target, stacks = 0}
		attacker.ABTFocus = focus
	end
	focus.last = now

	if(focus.stacks > 0) then
		dmginfo:ScaleDamage(1 + focus.stacks * cfg.focusPerStack)
	end
end

