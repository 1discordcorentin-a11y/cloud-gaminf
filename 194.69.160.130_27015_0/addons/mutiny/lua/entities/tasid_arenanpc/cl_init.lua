-- oink.industries
-- lua source: addons/mutiny/lua/entities/tasid_arenanpc/cl_init.lua
include("shared.lua")

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer

local offset = Vector(0, 0, 80)
local iconMaterial = Material("icons/arena.png")
function ENT:Draw(flags)
	if EntGetPos(LocalPlayer()):Distance(EntGetPos(self)) >= 2000 then
		return
	end

	local origin = EntGetPos(self)

	self:DrawModel(flags)

UnifiedNPCOverhead.DrawOverhead(self, "Arena Manager", MutinyNPCIcons.Get("npc_arena", iconMaterial))
end


