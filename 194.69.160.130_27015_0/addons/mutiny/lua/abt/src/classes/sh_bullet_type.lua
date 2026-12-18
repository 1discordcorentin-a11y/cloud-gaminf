-- oink.industries
-- lua source: addons/mutiny/lua/abt/src/classes/sh_bullet_type.lua

local IsValid = IsValid

local meta = {}
meta.__index = meta

function meta:Config()
	return ABT.Config.Types[self.Key]
end

function meta:Hook(name, fn, runOnAllPlayers)
	hook.Add(name, "ABTCustomHook_".. self.Key, function(...)
		if(SERVER) then return fn(self, ...) end

		local ply = LocalPlayer()
		if(IsValid(ply) && (runOnAllPlayers || ABT.GetActiveType(ply) == self.Key)) then
			return fn(self, ...)
		end
	end)
end

function meta:ModifyBullet(tbl)
	local cfg = self:Config()

	if(cfg.spreadMultiplier && tbl.Spread) then
		tbl.Spread = tbl.Spread * cfg.spreadMultiplier
	end

	if(self.Bullet) then self:Bullet(tbl) end
end

function meta:Random(min, max)
	if(min == nil) then min, max = 0, 1 end
	return util.SharedRandom("ABT_"..self.Key, min, max)
end

ABT.BulletTypes = ABT.BulletTypes || {}
function ABT.RegisterBulletType(key, excludeNetworking, oncePerShot)
	ABT.BulletTypes[key] = setmetatable({
		Key = key,
		ExcludeNetworking = excludeNetworking,
		OncePerShot = oncePerShot
	}, meta)

	return ABT.BulletTypes[key]
end

