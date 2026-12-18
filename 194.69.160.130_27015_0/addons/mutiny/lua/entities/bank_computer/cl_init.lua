-- oink.industries
-- lua source: addons/mutiny/lua/entities/bank_computer/cl_init.lua

include( "shared.lua" );
local iconMaterial = Material("icons/bank.png")

function ENT:Draw(flags)

	self:DrawModel(flags);

    UnifiedNPCOverhead.DrawOverhead(self, "Banker Administration", MutinyNPCIcons.Get("npc_bankadmin", iconMaterial))

end;
