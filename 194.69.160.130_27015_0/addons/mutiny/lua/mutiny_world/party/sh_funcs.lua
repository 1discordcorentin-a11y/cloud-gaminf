-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_world/party/sh_funcs.lua

PARTY.Funcs = {}

function PARTY.Funcs:CreateFont(name, size, weight)
	surface.CreateFont(name, {
		font = "Montserrat",
		size = size,
		weight = weight or 500
	})
end

function PARTY.Funcs:BotSteamID64( name )
	local num = string.Split( name, "t" )[2]
	if string.StartWith( num, "0" ) then
		num = string.gsub( num, "0", "", 1 )
	end

	num = tonumber( num )

	local base = "90071996842377"
	local mod = 215

	return (base .. (mod+num))
end

PARTY_LAST_ID = PARTY_LAST_ID or 0
function PARTY.Funcs:GenerateID()
	PARTY_LAST_ID = PARTY_LAST_ID + 1
	return PARTY_LAST_ID
end

function PARTY.Funcs:GetByID( id )
	return PARTY.List[id]
end

function PARTY.Funcs:VerifyPartyName( name )
	return true
end

function PARTY.Funcs:GetFreeSlots( party )
	local used = table.Count( party:GetMembers() )
	local left = party:GetMaxMembers() - used

	return left
end

