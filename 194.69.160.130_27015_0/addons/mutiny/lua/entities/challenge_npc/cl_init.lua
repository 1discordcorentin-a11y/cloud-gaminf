-- oink.industries
-- lua source: addons/mutiny/lua/entities/challenge_npc/cl_init.lua

include( "shared.lua" );
local iconMaterial = Material("icons/target.png")

function ENT:Draw(flags)

	self:DrawModel(flags);

    UnifiedNPCOverhead.DrawOverhead(self, "Challenges", MutinyNPCIcons.Get("npc_challenge", iconMaterial), "test")

end;

