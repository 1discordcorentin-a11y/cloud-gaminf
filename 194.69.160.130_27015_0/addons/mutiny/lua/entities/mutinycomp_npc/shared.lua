-- oink.industries
-- lua source: addons/mutiny/lua/entities/mutinycomp_npc/shared.lua
ENT.Type = "ai"
ENT.Base = "base_ai"
ENT.PrintName = "MutinyComp NPC"
ENT.Category = "Mutiny"
ENT.Spawnable = true
ENT.AdminOnly = true
ENT.AutomaticFrameAdvance = true

function ENT:SetAutomaticFrameAdvance(bUsingAnim)
    self.AutomaticFrameAdvance = bUsingAnim
end

