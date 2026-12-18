-- oink.industries
-- lua source: addons/mutiny/lua/sam/modules/fishban.lua
local sam = sam

sam.command.new("fishban")
	:SetPermission("fishBan", "admin")
	:SetCategory("DarkRP")
	:Help("Ban a player from fishing.")
	:GetRestArgs(true)

	:AddArg("player", {single_target = true})
	:AddArg("length", {optional = true, default = 10080})
	:AddArg("text", {hint = "reason", optional = true, default = "Fishing automation"})

	:OnExecute(function(ply, targets, length, reason)
		local target = targets[1]
		if not FISHING or not FISHING.Integrity or not FISHING.Integrity.Ban then return end

		local minutes = math.max(1, tonumber(length) or 10080)
		FISHING.Integrity.Ban(target:SteamID64(), minutes * 60, reason, ply:SteamID())

		DarkRP.notify(target, 1, 8, "You have been banned from fishing for " .. sam.format_length(minutes) .. ". Reason: " .. reason)

		sam.player.send_message(nil, "{A} fishing-banned {T} for {V} ({V_2}).", {
			A = ply, T = target:Name(), V = sam.format_length(minutes), V_2 = reason
		})
	end)
:End()

sam.command.new("fishunban")
	:SetPermission("unban", "admin")

	:AddArg("player", {single_target = true})

	:Help("Remove a player's fishing ban.")

	:OnExecute(function(ply, targets)
		local target = targets[1]
		if not FISHING or not FISHING.Integrity or not FISHING.Integrity.Unban then return end

		FISHING.Integrity.Unban(target:SteamID64(), ply:SteamID())

		DarkRP.notify(target, 0, 6, "Your fishing ban has been removed.")

		sam.player.send_message(nil, "{A} fishing-unbanned {T}.", {
			A = ply, T = target:Name()
		})
	end)
:End()

sam.command.new("fishunbanid")
	:SetPermission("unban", "admin")

	:AddArg("steamid", {allow_higher_target = true})

	:Help("Remove a fishing ban by SteamID.")

	:OnExecute(function(ply, steamid)
		if not FISHING or not FISHING.Integrity or not FISHING.Integrity.Unban then return end

		local sid64 = string.find(steamid, "^%d+$") and steamid or util.SteamIDTo64(steamid)
		if not sid64 or sid64 == "0" then return end

		FISHING.Integrity.Unban(sid64, ply:SteamID())

		sam.player.send_message(nil, "{A} fishing-unbanned {T}.", {
			A = ply, T = steamid
		})
	end)
:End()

