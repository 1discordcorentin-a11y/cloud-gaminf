-- oink.industries
-- lua source: addons/mutiny/lua/z_easyskins/shared/sh_utils.lua
function SH_EASYSKINS.CalcNewID(tbl)
	local highestID = 0
	for i = 1, #tbl do
		if tbl[i].id > highestID then
			highestID = tbl[i].id
		end
	end
	return highestID + 1
end

function SH_EASYSKINS.BoolToInt(bool)
	if bool then return 1 end
	return 0
end

function SH_EASYSKINS.IsSteamID64(str)
	local steamID64Pattern = "^" .. string.rep("[0-9]", 17) .. "$"
	return string.match(str, steamID64Pattern) ~= nil
end

function SH_EASYSKINS.GetSteamID64(ply)
	if game.SinglePlayer() then
		return "1"
	else
		return ply:SteamID64()
	end
end

function SH_EASYSKINS.IsPlayerOnline(steamID64)
	if game.SinglePlayer() then
		return player.GetAll()[1]
	else
		return player.GetBySteamID64(steamID64)
	end
end

function SH_EASYSKINS.IsPlayerInSettingsTbl(tbl, ply)
	local steamID = ply:SteamID()
	local usergroup = ply:GetUserGroup()
	local secondaryUsergroup = ply.GetSecondaryUserGroup ~= nil and ply:GetSecondaryUserGroup() or nil
	local t = ply:Team()

	if game.SinglePlayer() then
		steamID = "STEAM_0:0:0"
	end

	for key, value in pairs(tbl) do
		if value[1] == steamID or value[1] == t or value[2] == usergroup or value[2] == secondaryUsergroup then
			return true
		end
	end

	return false
end

