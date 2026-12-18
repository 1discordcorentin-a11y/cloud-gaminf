-- oink.industries
-- lua source: addons/mutiny/lua/zerosyeastbeast/sh/zyb_utility.lua
zyb = zyb or {}
zyb.f = zyb.f or {}

if SERVER then
	function zyb.f.Notify(ply, msg, ntfType)
		if gmod.GetGamemode().Name == "DarkRP" then
			DarkRP.notify(ply, ntfType, 5, msg)
		else
			ply:ChatPrint(MutinyChat.Format("Moonshine", msg))
		end
	end

	function zyb.f.SetOwnerByID(ent, id)
		ent:SetNWString("zyb_Owner", id)
	end

	function zyb.f.SetOwner(ent, ply)
		if (IsValid(ply)) then
			ent:SetNWString("zyb_Owner", ply:SteamID())
		else
			ent:SetNWString("zyb_Owner", "world")
		end
	end
end

if CLIENT then
	local cachedLpPos = nil
	local cachedLpPosFrame = 0
	function zyb.f.GetLocalPlayerPos()
		local frame = FrameNumber()
		if frame ~= cachedLpPosFrame then
			cachedLpPosFrame = frame
			local lp = LocalPlayer()
			if IsValid(lp) then
				cachedLpPos = lp:GetPos()
			end
		end
		return cachedLpPos
	end

	function zyb.f.LoopedSound(ent, soundfile, shouldplay)
		local lpPos = zyb.f.GetLocalPlayerPos()
		if shouldplay and lpPos and zyb.f.InDistance(lpPos, ent:GetPos(), 500) then

			if ent.Sounds == nil then
				ent.Sounds = {}
			end

			if ent.Sounds[soundfile] == nil then
				ent.Sounds[soundfile] = CreateSound(ent, soundfile)
			end

			if ent.Sounds[soundfile]:IsPlaying() == false then
				ent.Sounds[soundfile]:Play()
				ent.Sounds[soundfile]:ChangeVolume(1, 0)
			end
		else
			if ent.Sounds == nil then
				ent.Sounds = {}
			end

			if ent.Sounds[soundfile] ~= nil and ent.Sounds[soundfile]:IsPlaying() == true then
				ent.Sounds[soundfile]:ChangeVolume(0, 0)
				ent.Sounds[soundfile]:Stop()
				ent.Sounds[soundfile] = nil
			end
		end
	end
end

function zyb.f.CollisionCooldown(ent)
	if ent.zyb_CollisionCooldown == nil then
		ent.zyb_CollisionCooldown = true

		timer.Simple(0.1,function()
			if IsValid(ent) then
				ent.zyb_CollisionCooldown = false
			end
		end)

		return false
	else
		if ent.zyb_CollisionCooldown then
			return true
		else
			ent.zyb_CollisionCooldown = true

			timer.Simple(0.1,function()
				if IsValid(ent) then
					ent.zyb_CollisionCooldown = false
				end
			end)
			return false
		end
	end
end

function zyb.f.GetOwnerID(ent)
	return ent:GetNWString("zyb_Owner", "nil")
end

function zyb.f.GetOwner(ent)
	if (IsValid(ent)) then
		local id = ent:GetNWString("zyb_Owner", "nil")
		local ply = player.GetBySteamID(id)

		if (IsValid(ply)) then
			return ply
		else
			return false
		end
	else
		return false
	end
end

function zyb.f.IsOwner(ply, ent)
	if (IsValid(ent)) then
		local id = ent:GetNWString("zyb_Owner", "nil")
		local ply_id = ply:SteamID()

		if (IsValid(ply) and id == ply_id or id == "world") then
			return true
		else
			return false
		end
	else
		return false
	end
end

function zyb.f.IsAdmin(ply)
	if IsValid(ply) and ply:IsPlayer() then

		if xAdmin then

			return ply:IsAdmin()
		else
			if table.HasValue(zyb.config.AdminRanks,zyb.f.GetPlayerRank(ply)) then
				return true
			else
				return false
			end
		end
	else
		return false
	end
end

function zyb.f.GetPlayerRank(ply)
	if SG then
		return ply:GetSecondaryUserGroup() or ply:GetUserGroup()
	else
		return ply:GetUserGroup()
	end
end

function zyb.f.GetPlayerJob(ply)
	return team.GetName( ply:Team() )
end

function zyb.f.InDistance(pos01, pos02, dist)
	return pos01:DistToSqr(pos02) < (dist * dist)
end

function zyb.f.LerpColor(t, c1, c2)
	local c3 = Color(0, 0, 0)
	c3.r = Lerp(t, c1.r, c2.r)
	c3.g = Lerp(t, c1.g, c2.g)
	c3.b = Lerp(t, c1.b, c2.b)
	c3.a = Lerp(t, c1.a, c2.a)

	return c3
end

function zyb.f.debug(mgs)
	if (zyb.config.Debug) then
		print("[    DEBUG    ] " .. mgs)
	end
end

function zyb.f.HasModuleType(installedID,newID)
	local HasType = false
	local newType = zyb.config.Upgrades[newID].u_type
	for k, v in pairs(installedID) do
		if newType == zyb.config.Upgrades[v].u_type then
			HasType = true
			break
		end
	end

	return HasType
end

