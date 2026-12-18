-- oink.industries
-- lua source: addons/mutiny/lua/gmodadminsuite/gmodadminsuite_lua_functions.lua

GAS.LuaFunctions = {
	["example_function"] = function(ply)
		if (ply:SteamID() == "STEAM_0:1:40314158" or ply:SteamID64() == "76561198112561190") then
			return true
		elseif (ply:SteamID() == "STEAM_0:1:7099") then
			return false
		else
			return
		end
	end,
}

return true
