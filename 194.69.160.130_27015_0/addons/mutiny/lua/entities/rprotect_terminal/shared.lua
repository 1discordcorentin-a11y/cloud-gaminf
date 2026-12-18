-- oink.industries
-- lua source: addons/mutiny/lua/entities/rprotect_terminal/shared.lua

ENT.Type = "anim"
ENT.Base = "rprotect_base"
ENT.PrintName = "Terminal"
ENT.Author = "Dan"
ENT.Spawnable = false
ENT.AdminSpawnable = false

ENT.Damageable = false

function ENT:SetupDataTables()
	self.BaseClass.SetupDataTables( self )

	self:AddNetworkVar( "Entity", "Camera" )
end

