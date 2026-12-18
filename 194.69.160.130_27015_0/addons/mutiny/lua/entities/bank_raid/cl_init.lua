-- oink.industries
-- lua source: addons/mutiny/lua/entities/bank_raid/cl_init.lua

include( "shared.lua" );
local iconMaterial = Material("icons/gang.png")

function ENT:Draw(flags)

	self:DrawModel(flags);

    UnifiedNPCOverhead.DrawOverhead(self, "Bank Raid", MutinyNPCIcons.Get("npc_bankraid", iconMaterial), "test")

end;
