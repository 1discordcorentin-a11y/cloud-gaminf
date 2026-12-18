-- oink.industries
-- lua source: addons/mutiny/lua/entities/carms_medic_npc/cl_init.lua

include( "medic_npc/sh_config.lua" );
include( "shared.lua" );

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer

local iconMaterial = Material("icons/medic.png")

function ENT:Draw(flags)

	self:DrawModel(flags);

    UnifiedNPCOverhead.DrawOverhead(self, MedicNPC.Config.Lang["3D2D_Title"], MutinyNPCIcons.Get("npc_medic", iconMaterial))

end;
