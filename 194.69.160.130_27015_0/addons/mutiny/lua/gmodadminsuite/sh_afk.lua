-- oink.industries
-- lua source: addons/mutiny/lua/gmodadminsuite/sh_afk.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

GAS.AFK = {}
GAS.AFK.AFKTime = GAS.Config.AFKTime

if (SERVER) then

	GAS_AFK_PlayerPositions = GAS_AFK_PlayerPositions or {}
	GAS_AFK_PlayerLastMoved = GAS_AFK_PlayerLastMoved or {}

	function GAS.AFK:SetAFK(ply, is_afk, pos_signature)
		if (is_afk) then
			if (not ply.GAS_PlayerAFK) then
				ply.GAS_PlayerAFK = true
				ply:SetNWBool("GAS_PlayerAFK", true)
				hook.Run("GAS:AFK", ply)
			end
		else
			GAS_AFK_PlayerLastMoved[ply] = os.time()
			GAS_AFK_PlayerPositions[ply] = pos_signature
			if (ply.GAS_PlayerAFK) then
				ply.GAS_PlayerAFK = false
				ply:SetNWBool("GAS_PlayerAFK", false)
				hook.Run("GAS:UnAFK", ply)
			end
		end
	end

	GAS:timer("afk:update_player_positions", 5, 0, function()
		for _, ply in ipairs(player.GetHumans()) do

			if ply:IsUserGroup("t-moderator") or
			   ply:IsUserGroup("moderator") or
			   ply:IsUserGroup("senior-moderator") or
			   ply:IsUserGroup("administrator") or
			   ply:IsUserGroup("senioradmin") or
			   ply:IsUserGroup("serverdirector") or
			   ply:IsUserGroup("headadmin") then

				local pos = ply:GetPos()
				local pos_signature = math.Round(pos.x) + math.Round(pos.y) + math.Round(pos.z)

				if (GAS_AFK_PlayerLastMoved[ply]) then
					if (pos_signature ~= GAS_AFK_PlayerPositions[ply]) then
						GAS.AFK:SetAFK(ply, false, pos_signature)
					elseif (os.time() - GAS_AFK_PlayerLastMoved[ply] >= GAS.AFK.AFKTime) then
						GAS.AFK:SetAFK(ply, true)
					end
				end
			end
		end
	end)

	GAS:hook("PlayerInitialSpawn", "afk:PlayerInitialSpawn", function(ply)
		if (ply:IsBot()) then return end
		ply.GAS_PlayerAFK = true

		ply:SetNWBool("GAS_PlayerAFK", true)
	end)

	GAS:hook("PlayerDisconnected", "afk:GC", function(ply)
		GAS_AFK_PlayerLastMoved[ply] = nil
		GAS_AFK_PlayerPositions[ply] = nil
	end)

	GAS:netInit("afk:InitPostEntity")
	GAS:netReceive("afk:InitPostEntity", function(ply)
		local pos = ply:GetPos()
		local pos_signature = math.Round(pos.x) + math.Round(pos.y) + math.Round(pos.z)
		GAS_AFK_PlayerLastMoved[ply] = os.time()
		GAS_AFK_PlayerPositions[ply] = pos_signature
	end, {}, { rate = 1, burst = 5 })

else

	GAS:InitPostEntity(function()
		GAS:netStart("afk:InitPostEntity")
		net.SendToServer()
	end)

end

function GAS.AFK:IsAFK(ply)
	return ply.GAS_PlayerAFK or ply:GetNWBool("GAS_PlayerAFK", true)
end

function GAS.AFK:SetAFK(ply, is_afk, pos_signature)
    if (is_afk) then
        if (not ply.GAS_PlayerAFK) then
            ply.GAS_PlayerAFK = true
            ply:SetNWBool("GAS_PlayerAFK", true)

            local oldName = ply:GetName()
            local newName = oldName .. " [AFK]"
            ply:ConCommand("say !forcename \"" .. oldName .. "\" \"" .. newName .. "\"")

            ply:ChatPrint(MutinyChat.Format("Admin", "Your name has been changed to: " .. newName))
            hook.Run("GAS:AFK", ply)
        end
    else
        GAS_AFK_PlayerLastMoved[ply] = os.time()
        GAS_AFK_PlayerPositions[ply] = pos_signature
        if (ply.GAS_PlayerAFK) then
            ply.GAS_PlayerAFK = false
            ply:SetNWBool("GAS_PlayerAFK", false)

            local originalName = ply:GetName():gsub(" %[AFK%]$", "")
            ply:ConCommand("say !forcename \"" .. originalName .. "\" \"" .. originalName .. "\"")
            ply:ChatPrint(MutinyChat.Format("Admin", "You are no longer AFK."))
            hook.Run("GAS:UnAFK", ply)
        end
    end
end

