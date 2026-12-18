-- oink.industries
-- lua source: addons/mutiny/lua/abt/src/bullet_types/sh_explosive.lua

local TYPE = ABT.RegisterBulletType("explosive", nil, true)

function TYPE:ShotConnected(attacker, tr, data)
	if CLIENT and ABT.Feedback then
		if ABT.Feedback.PredictExplosion and attacker == LocalPlayer() and IsFirstTimePredicted() and tr.Hit and not tr.HitSky then
			ABT.Feedback.PredictExplosion(attacker, tr)
		end
		return
	end
	local cfg = self:Config()
	local base = data and (tonumber(data.Damage) or 0) * math.max(tonumber(data.Num) or 1, 1) or 0
	local damage = base > 0 and base * cfg.damageFraction or math.random(cfg.damage[1], cfg.damage[2])
	ABT.CreateExplosion(tr.HitPos, damage, cfg.radius, 5, 0.3, attacker)
end

