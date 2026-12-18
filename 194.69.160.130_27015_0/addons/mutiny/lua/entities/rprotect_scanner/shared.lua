-- oink.industries
-- lua source: addons/mutiny/lua/entities/rprotect_scanner/shared.lua

ENT.Type = "anim"
ENT.Base = "rprotect_base"
ENT.PrintName = "Scanner"
ENT.Author = "Dan"
ENT.Spawnable = false
ENT.AdminSpawnable = false

ENT.WantedOnBreak = false

local vec = Vector( -4.25, 0, 8.25 )
function ENT:TraceBeam()
	local pos = self:LocalToWorld( vec )
	local dir = self:GetForward() * -self.BeamLength

	return util.QuickTrace( pos, dir, function(ent)
		return ent:GetClass() ~= "zpn_ghost"
	end )
end

