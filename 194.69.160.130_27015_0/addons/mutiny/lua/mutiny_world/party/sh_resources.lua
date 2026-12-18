-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_world/party/sh_resources.lua

PARTY.Resources = {}

local debug_resource = false
function PARTY.Resources:Debug(s)
	if !debug_resource then return end
	PARTY:Debug( "<Resources> " .. s )
end
PARTY.Resources.dir = "mutiny_world/party/"

function PARTY.Resources:SV( f )
	if SERVER then
		self:Debug( "<SV> " .. f .. ".lua" )

		include( self.dir .. f .. ".lua" )
	end
end

function PARTY.Resources:CL( f )
	self:Debug( "<CL> " .. f .. ".lua" )

	if SERVER then
		AddCSLuaFile( self.dir .. f .. ".lua" )
	else
		include( self.dir .. f .. ".lua" )
	end
end

function PARTY.Resources:VGUI( f )
	self:Debug( "<CL-VGUI> " .. "vgui/" .. f .. ".lua" )

	if SERVER then
		AddCSLuaFile( self.dir .. "vgui/" .. f .. ".lua" )
	else
		include( self.dir .. "vgui/" .. f .. ".lua" )
	end
end

function PARTY.Resources:SH( f )
	self:Debug( "<SH> " .. f .. ".lua" )

	if SERVER then
		AddCSLuaFile( self.dir .. f .. ".lua" )
	end

	include( self.dir .. f .. ".lua" )
end
