-- oink.industries
-- lua source: addons/mutiny/lua/entities/dummy/cl_init.lua
include("shared.lua")
local math_Round = math.Round
local iconMaterial = Material("icons/target.png")

function ENT:Draw(flags)
    self:DrawModel(flags)

    local damageReceived = self:GetDamageReceived() or 0
    local dps = self:GetDPS() or 0

    UnifiedNPCOverhead.DrawOverhead2(self, "Damage: "..math_Round(damageReceived).." | DPS: "..math_Round(dps, 1), MutinyNPCIcons.Get("npc_dummy", iconMaterial))
end
