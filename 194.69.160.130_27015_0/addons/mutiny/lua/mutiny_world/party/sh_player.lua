-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_world/party/sh_player.lua

local PLAYER = FindMetaTable( "Player" )

function PLAYER:SetParty( id )
	if istable( id ) then
		id = id:GetID()
	end

	self.party_id = id
end

function PLAYER:GetParty()
	return PARTY.List[self.party_id]
end

function PLAYER:GetPartyID()
	return self.party_id
end

function PLAYER:IsPartyBuddy( p )
	return self:GetPartyID() == p:GetPartyID()
end

PLAYER.Party = PLAYER.GetParty
PLAYER.PartyID = PLAYER.GetPartyID
