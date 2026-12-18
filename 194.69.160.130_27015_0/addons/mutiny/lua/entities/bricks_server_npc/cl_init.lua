-- oink.industries
-- lua source: addons/mutiny/lua/entities/bricks_server_npc/cl_init.lua
include('shared.lua')
local Padding = 10
local gangmat = Material("icons/gang.png")
local defmat = Material("icons/medic.png")
function ENT:Draw(flags)
	self:DrawModel(flags)
	if(BRICKS_SERVER == nil) then return end
	local ShopName = ((BRICKS_SERVER.CONFIG.NPCS or {})[(self:GetNPCKeyVar() or 0)] or {}).Name or self.PrintName
	local mat = MutinyNPCIcons.Get("npc_unboxing", defmat)
	if (ShopName == "Gang") then
		mat = MutinyNPCIcons.Get("npc_gang", gangmat)
	end
	UnifiedNPCOverhead.DrawOverhead(self, ShopName, mat)
end
