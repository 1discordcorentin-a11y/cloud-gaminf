-- oink.industries
-- lua source: addons/mutiny/lua/abt/src/sh_init.lua

local IsValid = IsValid

ABT.NWKey = "BRS_Crystal"

function ABT.CanAffect(attacker, target)
	if(!IsValid(target) || !target:IsPlayer()) then return true end
	if(!target:Alive()) then return false end
	if(SERVER) then
		if(target:HasGodMode()) then return false end
		if(IsValid(attacker) && attacker:IsPlayer() && hook.Run("PlayerShouldTakeDamage", target, attacker) == false) then return false end
	end
	return true
end

function ABT.HandleBullet(class, attacker, tr, data, dmginfo)
	if(class.ShotConnected) then
		class:ShotConnected(attacker, tr, data, dmginfo)
	end

	if(IsValid(tr.Entity) && tr.Entity:IsPlayer() && class.PlayerHit && ABT.CanAffect(attacker, tr.Entity)) then
		class:PlayerHit(attacker, tr.Entity, tr, dmginfo)
	end
end

function ABT.GetWeaponType(wep)
	if(!IsValid(wep)) then return nil end

	local key = wep:GetNWString(ABT.NWKey, "")
	if(CLIENT && ABT.GetSyncedWeaponType) then
		local synced = ABT.GetSyncedWeaponType(wep)
		if(synced != nil) then key = synced end
	end
	if(key == "") then return nil end

	local cfg = ABT.Config.Types[key]
	if(!cfg || !cfg.enabled || !ABT.BulletTypes[key]) then return nil end

	return key
end

function ABT.GetActiveType(ply)
	if(!IsValid(ply) || !ply:IsPlayer()) then return nil end
	return ABT.GetWeaponType(ply:GetActiveWeapon())
end

function ABT.ApplyType(key, ply, data, forced)
	local class = ABT.BulletTypes[key]
	if(!class) then return false end

	ply.ABT = ply.ABT || {}

	class:ModifyBullet(data)

	local prev = data.Callback
	data.Callback = function(attacker, tr, dmginfo, ...)
		local ret
		if(prev) then ret = prev(attacker, tr, dmginfo, ...) end

		if(class.OncePerShot) then
			if(data.ABTShotHandled) then return ret end
			data.ABTShotHandled = true
		end

		local bounced = (data.ABTRicochetPass or 0) > 0
		ABT.HandleBullet(class, attacker, tr, data, dmginfo)
		if SERVER and ABT.Feedback then
			ABT.Feedback.Shot(key, attacker, tr, data, bounced)
		end

		if(SERVER && !class.ExcludeNetworking && !(ABT.Feedback and ABT.Feedback.IDs[key])) then
			local rf = RecipientFilter()
			rf:AddPVS(tr.HitPos)
			if(!forced && IsValid(attacker) && attacker:IsPlayer()) then
				rf:RemovePlayer(attacker)
			end

			ABT.Net.BulletsFired
				:Send(rf, key, attacker, tr)
		end
		return ret
	end

	return true
end

local function IsBlocked(ply)
	if(ply.MutinyCompActive || ply.isInArena) then return true end
	if(MutinyComp && MutinyComp.IsInTeam && MutinyComp.IsInTeam(ply)) then return true end
	return false
end

hook.Add("EntityFireBullets", "ABT", function(actor, data)
	if(!IsFirstTimePredicted()) then return end
	if(data.ABT_Handled) then return end

	local ply = ABT.ResolveActor(actor)
	if(!ply) then return end
	if(ply.ABT && ply.ABT.DontProcessShot) then return end

	local wep = actor:IsWeapon() && actor || ply:GetActiveWeapon()
	local key, forced = nil, false

	if(!IsBlocked(ply)) then
		key = ABT.GetWeaponType(wep)

		if(!key && SERVER) then
			key = hook.Run("ABT:ForcedBulletType", ply, wep, data)
			if(key && !ABT.BulletTypes[key]) then key = nil end
			forced = key != nil
		end
	end

	local tracerFn = nil
	if(CLIENT && MUTINY_GetTracerEmitter) then
		tracerFn = MUTINY_GetTracerEmitter(ply, data)
	end

	if(!key && !tracerFn) then return end

	data.ABT_Handled = true

	if(key) then
		ABT.ApplyType(key, ply, data, forced)
	end

	if(tracerFn) then
		local prev = data.Callback
		data.Callback = function(attacker, tr, ...)
			if(prev) then prev(attacker, tr, ...) end
			tracerFn(attacker, tr)
		end
	end

	return true
end)

if(CLIENT) then
	ABT.Net.BulletsFired
		:Callback(function(key, attacker, tr)
			local class = ABT.BulletTypes[key]
			if(!class) then return end
			ABT.HandleBullet(class, attacker, tr)
		end)
end

