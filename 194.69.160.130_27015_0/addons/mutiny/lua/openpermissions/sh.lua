-- oink.industries
-- lua source: addons/mutiny/lua/openpermissions/sh.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local category_name_index
local category_identifier_by_index = {}
local function GetCategoryIndexFromName(category_name)
	if (not category_name_index) then
		category_name_index = {}
		for i, category in ipairs(DarkRP.getCategories().jobs) do
			if (category_name_index[category.name] == nil) then
				category_name_index[category.name] = i
			end
		end
	end
	return category_name_index[category_name]
end
hook.Add("loadCustomDarkRPItems", "OpenPermissions.CategoryCacheInvalidate", function()
	category_name_index = nil
	category_identifier_by_index = {}
end)

function OpenPermissions:CreatePermissionsRegistry()
	local registry = {}
	for _, enum in pairs(OpenPermissions.ACCESS_GROUP) do registry[enum] = {} end
	return registry
end

OpenPermissions.REGISTRY = {}
OpenPermissions.REGISTRY.NETWORKED = 0
OpenPermissions.REGISTRY.FLAT_FILE = 1
OpenPermissions.REGISTRY_MAGIC = "OPENPERMISSIONS"
OpenPermissions.REGISTRY_MAX_BYTES = 4194304

local floor, char, byte = math.floor, string.char, string.byte

local function u16(n)
	return char(n % 256, floor(n / 256) % 256)
end

local function u32(n)
	return char(n % 256, floor(n / 256) % 256, floor(n / 65536) % 256, floor(n / 16777216) % 256)
end

function OpenPermissions:EncodeRegistry(registry)
	local INHERIT, TICKED = OpenPermissions.CHECKBOX.INHERIT, OpenPermissions.CHECKBOX.TICKED
	local ids, idCount = {}, 0
	local groups, groupCount = {}, 0
	for access_group, accessors in pairs(registry) do
		local parts, accessorCount = {}, 0
		for accessor, permissions in pairs(accessors) do
			if (isnumber(accessor)) then
				parts[#parts + 1] = "\0" .. u32(accessor)
			elseif (isstring(accessor)) then
				parts[#parts + 1] = "\1" .. u16(#accessor) .. accessor
			else
				error("Invalid accessor key type! (" .. type(accessor) .. ")")
			end
			accessorCount = accessorCount + 1
			local perms, permCount = {}, 0
			for permission_id, access in pairs(permissions) do
				if (not ids[permission_id]) then
					idCount = idCount + 1
					ids[permission_id] = idCount
				end
				permCount = permCount + 1
				perms[permCount] = u16(ids[permission_id]) .. (access == INHERIT and "\1" or "\0") .. (access == TICKED and "\1" or "\0")
			end
			parts[#parts + 1] = u32(permCount) .. table.concat(perms)
		end
		groupCount = groupCount + 1
		groups[groupCount] = u16(access_group) .. u32(accessorCount) .. table.concat(parts)
	end
	local body = u32(groupCount) .. table.concat(groups)
	local idParts, n = {}, 0
	for str, id in pairs(ids) do
		n = n + 1
		idParts[n] = u16(#str) .. str .. u16(id)
	end
	local magic = OpenPermissions.REGISTRY_MAGIC
	return util.Compress(magic .. u32(#magic + 4 + #body) .. body .. u32(n) .. table.concat(idParts))
end

local function DecodeRegistry(raw)
	local len = #raw
	local pos = 1
	local function take(n)
		local last = pos + n - 1
		if (last > len) then error("truncated", 0) end
		local from = pos
		pos = last + 1
		return from
	end
	local function r16()
		local i = take(2)
		local a, b = byte(raw, i, i + 1)
		return a + b * 256
	end
	local function r32()
		local i = take(4)
		local a, b, c, d = byte(raw, i, i + 3)
		return a + b * 256 + c * 65536 + d * 16777216
	end
	local function rbool()
		return byte(raw, take(1)) ~= 0
	end
	local function rstr(n)
		local i = take(n)
		return raw:sub(i, i + n - 1)
	end

	local magic = OpenPermissions.REGISTRY_MAGIC
	if (rstr(#magic) ~= magic) then error("magic", 0) end

	local pointer = r32()
	local groupsAt = pos
	pos = pointer + 1
	local ids = {}
	for i = 1, r32() do
		local str = rstr(r16())
		ids[r16()] = str
	end
	pos = groupsAt

	local valid = {}
	for _, enum in pairs(OpenPermissions.ACCESS_GROUP) do valid[enum] = true end

	local INHERIT, TICKED, CROSSED = OpenPermissions.CHECKBOX.INHERIT, OpenPermissions.CHECKBOX.TICKED, OpenPermissions.CHECKBOX.CROSSED
	local registry = OpenPermissions:CreatePermissionsRegistry()
	for i = 1, r32() do
		local access_group = r16()
		if (not valid[access_group]) then error("group", 0) end
		local accessors = {}
		registry[access_group] = accessors
		for j = 1, r32() do
			local accessor
			if (rbool()) then
				accessor = rstr(r16())
			else
				accessor = r32()
			end
			local permissions = {}
			accessors[accessor] = permissions
			for k = 1, r32() do
				local permission_id = ids[r16()]
				if (not permission_id) then error("id", 0) end
				local inherit, ticked = rbool(), rbool()
				permissions[permission_id] = inherit and INHERIT or (ticked and TICKED or CROSSED)
			end
		end
	end
	return registry
end

function OpenPermissions:DecodeRegistry(raw)
	if (not isstring(raw)) then return nil end
	local ok, registry = pcall(DecodeRegistry, raw)
	if (not ok) then return nil, registry end
	return registry
end

function OpenPermissions:WriteRegistry(registry)
	local data = OpenPermissions:EncodeRegistry(registry)
	net.WriteUInt(#data, 32)
	net.WriteData(data, #data)
end

function OpenPermissions:SerializeRegistry(dataType)
	if (dataType == OpenPermissions.REGISTRY.NETWORKED) then
		OpenPermissions:WriteRegistry(OpenPermissions.PermissionsRegistry)
	elseif (dataType == OpenPermissions.REGISTRY.FLAT_FILE) then
		file.Write("openpermissions_v2.dat", OpenPermissions:EncodeRegistry(OpenPermissions.PermissionsRegistry))
	end
end

function OpenPermissions:DeserializeRegistry(dataType)
	local compressed
	if (dataType == OpenPermissions.REGISTRY.NETWORKED) then
		local data_len = net.ReadUInt(32)
		if (data_len == 0) then return end
		compressed = net.ReadData(data_len)
	elseif (dataType == OpenPermissions.REGISTRY.FLAT_FILE) then
		compressed = file.Read("openpermissions_v2.dat", "DATA")
	end

	local registry, err = OpenPermissions:DecodeRegistry(compressed and util.Decompress(compressed, OpenPermissions.REGISTRY_MAX_BYTES))
	assert(registry, "Error! OpenPermissions data corrupted! " .. tostring(err))

	OpenPermissions.PermissionsRegistry = registry
	return registry
end

function OpenPermissions:SerializeTable(tbl)
	return OpenPermissions.pon.encode(tbl)
end

function OpenPermissions:DeserializeTable(tbl)
	return OpenPermissions.pon.decode(tbl)
end

local NetworkedTblCache = {}
function OpenPermissions:ClearNetworkCache(tbl)
	NetworkedTblCache[tostring(tbl)] = nil
end
function OpenPermissions:StartNetworkTable(tbl, cache, clear_cache)
	if (tbl == OpenPermissions.PermissionsRegistry) then
		return OpenPermissions:SerializeRegistry(OpenPermissions.REGISTRY.NETWORKED)
	end

	local tbl_enc
	if (cache and not clear_cache and NetworkedTblCache[tostring(tbl)] ~= nil) then
		tbl_enc = NetworkedTblCache[tostring(tbl)]
	else
		tbl_enc = util.Compress(OpenPermissions:SerializeTable(tbl))
		if (cache) then
			NetworkedTblCache[tostring(tbl)] = tbl_enc
		end
	end
	net.WriteUInt(#tbl_enc, 32)
	net.WriteData(tbl_enc, #tbl_enc)
end
function OpenPermissions:ReceiveNetworkTable()
	local tbl_enc_len = net.ReadUInt(32)
	local tbl_dec = OpenPermissions:DeserializeTable(util.Decompress(net.ReadData(tbl_enc_len)))
	return tbl_dec
end

function OpenPermissions:SteamID64ToAccountID(steamid64)
	return OpenPermissions:SteamIDToAccountID(util.SteamIDFrom64(steamid64))
end

function OpenPermissions:SteamIDToAccountID(steamid)
	local acc32 = tonumber(steamid:sub(11))
	return (acc32 * 2) + tonumber(steamid:sub(9,9))
end

function OpenPermissions:AccountIDToSteamID(account_id)
	local sid32 = tonumber(account_id) / 2
	if (sid32 % 1 > 0) then
		return "STEAM_0:1:" .. math.floor(sid32)
	else
		return "STEAM_0:0:" .. sid32
	end
end

function OpenPermissions:AccountIDToSteamID64(account_id)
	return util.SteamIDTo64(OpenPermissions:AccountIDToSteamID(account_id))
end

function OpenPermissions:IsUserGroup(ply, ...)
	local vararg = {...}
	if (#vararg == 1) then
		return ply:sam_getrank() == vararg[1] or (not ply:IsBot() and hook.Run("OpenPermissions:IsUserGroup", ply, vararg[1]) == true) or false
	else
		for _,ug in ipairs(vararg) do
			if (ply:sam_getrank() == ug or (not ply:IsBot() and hook.Run("OpenPermissions:IsUserGroup", ply, ug) == true)) then
				return true
			end
		end
		return false
	end
end

function OpenPermissions:IsUsergroups(ply, usergroups)
	local ply_usergroups = OpenPermissions:GetUserGroups(ply)
	for _,usergroup in ipairs(usergroups) do
		if (ply_usergroups[usergroup]) then
			return true
		end
	end
	return false
end

function OpenPermissions:GetUserGroups(ply)
	local usergroups_tbl = {[ply:sam_getrank()] = true}
	if (not ply:IsBot()) then
		hook.Run("OpenPermissions:GetUserGroups", ply, usergroups_tbl)
	end
	return usergroups_tbl
end

OpenPermissions.IndexedOperators = {}
for _,_s in ipairs(OpenPermissions.Operators.SteamIDs) do
	local s = string.Trim(_s)
	if (s:find("^STEAM_%d:%d:%d+$")) then
		OpenPermissions.IndexedOperators[OpenPermissions:SteamIDToAccountID(s)] = true
	elseif (s:find("^7656119%d+$")) then
		OpenPermissions.IndexedOperators[OpenPermissions:SteamID64ToAccountID(s)] = true
	else
		OpenPermissions:Print("Invalid SteamID in config file; not a SteamID/SteamID64: \"" .. _s .. "\"", "[ERROR]", OpenPermissions.COLOR_RED)
	end
end

function OpenPermissions:IsOperator(ply)
	if (ply:IsBot()) then return false end
	if (OpenPermissions.IndexedOperators[ply:AccountID()]) then
		return true
	end
	for _,u in ipairs(OpenPermissions.Operators.Usergroups) do
		if (OpenPermissions:IsUserGroup(ply, u)) then
			return true
		end
	end
	if (hook.Run("OpenPermissions:IsOperator", ply) == true) then
		return true
	end
	return false
end

function OpenPermissions:GetPermission(ply, permission_id, is_operator)
	if (type(ply) ~= "Player" or ply:AccountID() == nil) then
		OpenPermissions:Print("Tried to do a permission check on a non-player or a player without an assigned account ID?", "[ERROR]", OpenPermissions.COLOR_RED)
		debug.Trace()
		return false
	end
	if (ply:IsBot()) then return false end
	if (is_operator == true or (is_operator ~= false and OpenPermissions:IsOperator(ply))) then return true end

	local has_permission = OpenPermissions.CHECKBOX.INHERIT

	if (type(permission_id) == "table") then
		for _,v in ipairs(permission_id) do
			local r = OpenPermissions:GetPermission(ply, v)
			if (r ~= OpenPermissions.CHECKBOX.INHERIT) then
				return r
			end
		end
		return OpenPermissions.CHECKBOX.INHERIT
	end

	for usergroup in pairs(OpenPermissions:GetUserGroups(ply)) do
		local ply_usergroup_registry = OpenPermissions.PermissionsRegistry[OpenPermissions.ACCESS_GROUP.USERGROUP][usergroup]
		if (ply_usergroup_registry) then
			if (ply_usergroup_registry[permission_id] == OpenPermissions.CHECKBOX.TICKED or ply_usergroup_registry[permission_id] == true) then
				has_permission = OpenPermissions.CHECKBOX.TICKED
			elseif (ply_usergroup_registry[permission_id] == OpenPermissions.CHECKBOX.CROSSED) then
				return OpenPermissions.CHECKBOX.CROSSED
			end
		end
	end

	local ply_steamid_registry = OpenPermissions.PermissionsRegistry[OpenPermissions.ACCESS_GROUP.STEAMID][ply:AccountID()]
	if (ply_steamid_registry) then
		if (ply_steamid_registry[permission_id] == OpenPermissions.CHECKBOX.TICKED or ply_steamid_registry[permission_id] == true) then
			has_permission = OpenPermissions.CHECKBOX.TICKED
		elseif (ply_steamid_registry[permission_id] == OpenPermissions.CHECKBOX.CROSSED) then
			return OpenPermissions.CHECKBOX.CROSSED
		end
	end

	if (ply:Team()) then
		local ply_team_registry = OpenPermissions.PermissionsRegistry[OpenPermissions.ACCESS_GROUP.TEAM][OpenPermissions:GetTeamIdentifier(ply:Team())]
		if (ply_team_registry) then
			if (ply_team_registry[permission_id] == OpenPermissions.CHECKBOX.TICKED or ply_team_registry[permission_id] == true) then
				has_permission = OpenPermissions.CHECKBOX.TICKED
			elseif (ply_team_registry[permission_id] == OpenPermissions.CHECKBOX.CROSSED) then
				return OpenPermissions.CHECKBOX.CROSSED
			end
		end

		if (OpenPermissions.IsDarkRP and RPExtraTeams[ply:Team()]) then
			local ply_category_name = RPExtraTeams[ply:Team()].category
			local ply_category = GetCategoryIndexFromName(ply_category_name)
			if (ply_category) then
				local ply_category_registry = OpenPermissions.PermissionsRegistry[OpenPermissions.ACCESS_GROUP.DARKRP_CATEGORY][OpenPermissions:DarkRP_GetCategoryIdentifier(ply_category)]
				if (ply_category_registry) then
					if (ply_category_registry[permission_id] == OpenPermissions.CHECKBOX.TICKED or ply_category_registry[permission_id] == true) then
						has_permission = OpenPermissions.CHECKBOX.TICKED
					elseif (ply_category_registry[permission_id] == OpenPermissions.CHECKBOX.CROSSED) then
						return OpenPermissions.CHECKBOX.CROSSED
					end
				end
			end
		end
	end

	for name, func in pairs(OpenPermissions.LuaFunctions) do
		local lua_function_registry = OpenPermissions.PermissionsRegistry[OpenPermissions.ACCESS_GROUP.LUA_FUNCTION][name]
		if (lua_function_registry) then
			if (func(ply, permission_id) == true) then
				if (lua_function_registry[permission_id] == OpenPermissions.CHECKBOX.TICKED or lua_function_registry[permission_id] == true) then
					has_permission = OpenPermissions.CHECKBOX.TICKED
				elseif (lua_function_registry[permission_id] == OpenPermissions.CHECKBOX.CROSSED) then
					return OpenPermissions.CHECKBOX.CROSSED
				end
			end
		end
	end

	if (has_permission == OpenPermissions.CHECKBOX.INHERIT and OpenPermissions.DefaultPermissions[permission_id] == OpenPermissions.CHECKBOX.TICKED) then
		has_permission = OpenPermissions.CHECKBOX.TICKED
	end

	return has_permission
end

function OpenPermissions:HasPermission(ply, permission_id, is_operator)
	if (type(ply) ~= "Player" or ply:AccountID() == nil) then
		OpenPermissions:Print("Tried to do a permission check on a non-player or a player without an assigned account ID?", "[ERROR]", OpenPermissions.COLOR_RED)
		debug.Trace()
		return false
	end
	if (ply:IsBot()) then return false end
	if (is_operator == true or (is_operator ~= false and OpenPermissions:IsOperator(ply))) then return true end

	local has_permission = false

	if (type(permission_id) == "table") then
		for _,v in ipairs(permission_id) do
			if (OpenPermissions:HasPermission(ply, v)) then
				return true
			end
		end
		return false
	end

	for usergroup in pairs(OpenPermissions:GetUserGroups(ply)) do
		local ply_usergroup_registry = OpenPermissions.PermissionsRegistry[OpenPermissions.ACCESS_GROUP.USERGROUP][usergroup]
		if (ply_usergroup_registry) then
			if (ply_usergroup_registry[permission_id] == OpenPermissions.CHECKBOX.TICKED or ply_usergroup_registry[permission_id] == true) then
				has_permission = true
			elseif (ply_usergroup_registry[permission_id] == OpenPermissions.CHECKBOX.CROSSED) then
				return false
			end
		end
	end

	local ply_steamid_registry = OpenPermissions.PermissionsRegistry[OpenPermissions.ACCESS_GROUP.STEAMID][ply:AccountID()]
	if (ply_steamid_registry) then
		if (ply_steamid_registry[permission_id] == OpenPermissions.CHECKBOX.TICKED or ply_steamid_registry[permission_id] == true) then
			has_permission = true
		elseif (ply_steamid_registry[permission_id] == OpenPermissions.CHECKBOX.CROSSED) then
			return false
		end
	end

	if (ply:Team()) then
		local ply_team_registry = OpenPermissions.PermissionsRegistry[OpenPermissions.ACCESS_GROUP.TEAM][OpenPermissions:GetTeamIdentifier(ply:Team())]
		if (ply_team_registry) then
			if (ply_team_registry[permission_id] == OpenPermissions.CHECKBOX.TICKED or ply_team_registry[permission_id] == true) then
				has_permission = true
			elseif (ply_team_registry[permission_id] == OpenPermissions.CHECKBOX.CROSSED) then
				return false
			end
		end

		if (OpenPermissions.IsDarkRP and RPExtraTeams[ply:Team()]) then
			local ply_category_name = RPExtraTeams[ply:Team()].category
			local ply_category = GetCategoryIndexFromName(ply_category_name)
			if (ply_category) then
				local ply_category_registry = OpenPermissions.PermissionsRegistry[OpenPermissions.ACCESS_GROUP.DARKRP_CATEGORY][OpenPermissions:DarkRP_GetCategoryIdentifier(ply_category)]
				if (ply_category_registry) then
					if (ply_category_registry[permission_id] == OpenPermissions.CHECKBOX.TICKED or ply_category_registry[permission_id] == true) then
						has_permission = true
					elseif (ply_category_registry[permission_id] == OpenPermissions.CHECKBOX.CROSSED) then
						return false
					end
				end
			end
		end
	end

	for name, func in pairs(OpenPermissions.LuaFunctions) do
		local lua_function_registry = OpenPermissions.PermissionsRegistry[OpenPermissions.ACCESS_GROUP.LUA_FUNCTION][name]
		if (lua_function_registry) then
			if (func(ply, permission_id) == true) then
				if (lua_function_registry[permission_id] == OpenPermissions.CHECKBOX.TICKED or lua_function_registry[permission_id] == true) then
					has_permission = true
				elseif (lua_function_registry[permission_id] == OpenPermissions.CHECKBOX.CROSSED) then
					return false
				end
			end
		end
	end

	if (has_permission == false and OpenPermissions.DefaultPermissions[permission_id] == OpenPermissions.CHECKBOX.TICKED) then
		has_permission = true
	end

	return has_permission
end

local team_identifier_index = {}
function OpenPermissions:GetTeamIdentifier(team_index)
	local team_identifier = hook.Run("OpenPermissions:GetTeamIdentifier", team_index)
	if (team_identifier) then
		team_identifier_index[team_identifier] = team_index
		return team_identifier
	end
	if (OpenPermissions.IsDarkRP and RPExtraTeams and team_index ~= 0) then
		if (RPExtraTeams[team_index]) then
			local team_identifier = RPExtraTeams[team_index].OPENPERMISSIONS_IDENTIFIER or RPExtraTeams[team_index].GAS_IDENTIFIER or RPExtraTeams[team_index].command
			team_identifier_index[team_identifier] = team_index
			return team_identifier
		end
	else
		local team_identifier = team.GetName(team_index)
		team_identifier_index[team_identifier] = team_index
		return team_identifier
	end
end

function OpenPermissions:GetTeamFromIdentifier(team_identifier)
	if (team_identifier == "Joining/Connecting") then return TEAM_CONNECTING end
	if (team_identifier == "Unassigned") then return TEAM_UNASSIGNED end
	if (team_identifier == "Spectator") then return TEAM_SPECTATOR end
	if (team_identifier_index[team_identifier]) then return team_identifier_index[team_identifier] end

	local team_index = hook.Run("OpenPermissions:GetTeamFromIdentifier", team_identifier)
	if (team_index) then
		team_identifier_index[team_identifier] = team_index
		return team_index
	end
	if (OpenPermissions.IsDarkRP and RPExtraTeams) then
		for _,job in ipairs(RPExtraTeams) do
			if (job.OPENPERMISSIONS_IDENTIFIER == team_identifier or job.command == team_identifier) then
				team_identifier_index[team_identifier] = job.team
				return job.team
			end
		end
	else
		for i,t in ipairs(team.GetAllTeams()) do
			if (t.Name == team_identifier) then
				team_identifier_index[team_identifier] = i
				return i
			end
		end
	end
end

local category_identifier_index = {}
function OpenPermissions:DarkRP_GetCategoryIdentifier(category_index)
	if (category_identifier_by_index[category_index] ~= nil) then
		return category_identifier_by_index[category_index]
	end

	local category_identifier = hook.Run("OpenPermissions:DarkRP_GetCategoryIdentifier", category_index)
	if (category_identifier) then
		category_identifier_index[category_identifier] = category_index
		category_identifier_by_index[category_index] = category_identifier
		return category_identifier
	end

	local category = DarkRP.getCategories().jobs[category_index]
	local category_identifier = category.OPENPERMISSIONS_IDENTIFIER or category.GAS_IDENTIFIER or category.name

	category_identifier_index[category_identifier] = category_index
	category_identifier_by_index[category_index] = category_identifier
	return category_identifier
end

function OpenPermissions:DarkRP_GetCategoryFromIdentifier(category_identifier)
	if (category_identifier_index[category_identifier]) then return category_identifier_index[category_identifier] end

	local category_index = hook.Run("OpenPermissions:DarkRP_GetCategoryFromIdentifier", category_identifier)
	if (category_index) then
		category_identifier_index[category_index] = category_identifier
		return category_index
	end

	for i,category in pairs(DarkRP.getCategories().jobs) do
		local category_id = category.OPENPERMISSIONS_IDENTIFIER or category.GAS_IDENTIFIER or category.name
		if (category_id == category_identifier) then
			category_identifier_index[category_id] = i
			return i
		end
	end
end

function OpenPermissions:table_IsEmpty(tbl)
	return next(tbl) == nil
end

function OpenPermissions:table_IsIdentical(tbl1, tbl2)
	local function r(tbl1, tbl2)
		for key, val in pairs(tbl1) do
			if (tbl2[key] == nil) then
				return false
			elseif (type(val) == "table") then
				if (r(val, tbl2[key]) == false) then
					return false
				end
			elseif (tbl2[key] ~= val) then
				return false
			end
		end
		for key, val in pairs(tbl2) do
			if (tbl1[key] == nil) then
				return false
			elseif (type(val) == "table") then
				if (r(val, tbl1[key]) == false) then
					return false
				end
			elseif (tbl1[key] ~= val) then
				return false
			end
		end
	end
	return r(tbl1, tbl2) ~= false
end

OpenPermissions.ADDON = 0
OpenPermissions.PERMISSION = 1
OpenPermissions.CATEGORY = 2
OpenPermissions.SUBPERMISSION = 3

OpenPermissions.PermissionsRegistry = OpenPermissions:CreatePermissionsRegistry()
OpenPermissions.DefaultPermissions = {}

if (CLIENT) then
	net.Receive("OpenPermissions.OpenMenu", function()
		OpenPermissions.Addons = OpenPermissions:ReceiveNetworkTable()
		OpenPermissions.PermissionsRegistryEditing = table.Copy(OpenPermissions.PermissionsRegistry)

		local specific_addon = net.ReadBool() and net.ReadString() or nil
		MutinyDelivery.Require("openpermissions.menu", function()
			OpenPermissions:OpenMenu(specific_addon)
		end)
	end)

	concommand.Add("openpermissions", function(_, __, args)
		net.Start("OpenPermissions.OpenMenu")
			net.WriteString(table.concat(args, " "))
		net.SendToServer()
	end, function(cmd, args)
		local stuff = {}
		if (OpenPermissions.Addons ~= nil) then
			if (#string.Trim(args) > 0) then
				for name in pairs(OpenPermissions.Addons) do
					if (name:lower():find(string.Trim(args):lower())) then
						stuff[#stuff + 1] = "openpermissions " .. name
					end
				end
			else
				for name in pairs(OpenPermissions.Addons) do
					stuff[#stuff + 1] = "openpermissions " .. name
				end
			end
		end
		table.sort(stuff)
		return stuff
	end)

	net.Receive("OpenPermissions.NoPermissions", function()
		OpenPermissions:ChatPrint(OpenPermissions.L("operator_only_menu"), "[ERROR]", OpenPermissions.COLOR_RED)
	end)

	net.Receive("OpenPermissions.NotAnAddon", function()
		OpenPermissions:ChatPrint(OpenPermissions.L("not_an_addon"), "[ERROR]", OpenPermissions.COLOR_RED)
	end)

	net.Receive("OpenPermissions.PermissionsRegistry", function()
		OpenPermissions:DeserializeRegistry(OpenPermissions.REGISTRY.NETWORKED)
		OpenPermissions.DefaultPermissions = OpenPermissions:ReceiveNetworkTable()
	end)
	if (OpenPermissions_PermissionsRegistry_InitPostEntity) then
		net.Start("OpenPermissions.PermissionsRegistry")
		net.SendToServer()
	else
		hook.Add("InitPostEntity", "OpenPermissions.PermissionsRegistry", function()
			OpenPermissions_PermissionsRegistry_InitPostEntity = true
			net.Start("OpenPermissions.PermissionsRegistry")
			net.SendToServer()
		end)
	end
end
