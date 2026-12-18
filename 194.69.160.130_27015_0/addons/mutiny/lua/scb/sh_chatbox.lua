-- oink.industries
-- lua source: addons/mutiny/lua/scb/sh_chatbox.lua
if SCB_LOADED then return end

local scb = scb

local PLAYER = FindMetaTable("Player")
function PLAYER:IsTyping()
	return self:GetNWBool("SCB.IsTyping", false)
end

function PLAYER:SCB_GetTag()
	local tags = scb.tags
	local byid = tags[self:SteamID()] or tags[self:SteamID64()]
	if byid then return byid end
	local rank = self.sam_getrank and self:sam_getrank()
	if rank and rank ~= "" and tags[rank] then return tags[rank] end
	return tags[self:GetUserGroup()] or false
end

local permissions = scb.config.permissions
function scb.has_permission(ply, permission)
	if not IsValid(ply) then return true end

	permission = permissions[permission]
	return permission[1] or permission[ply:GetUserGroup()] or permission[ply:SteamID()] or permission[ply:SteamID64()]
end
