-- oink.industries
-- lua source: addons/mutiny/lua/entities/fishing_npc/shared.lua
ENT.Type = "ai"
ENT.Base = "base_ai"
ENT.PrintName = "Fishing Shop"
ENT.Category = "Fishing"
ENT.Spawnable = true
ENT.AdminOnly = true
ENT.AutomaticFrameAdvance = true

function ENT:SetAutomaticFrameAdvance(bUsingAnim)
    self.AutomaticFrameAdvance = bUsingAnim
end
