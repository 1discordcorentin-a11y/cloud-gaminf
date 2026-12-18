-- oink.industries
-- lua source: addons/mutiny/lua/entities/mutiny_economy_trader_npc/shared.lua
ENT.Type = "ai"
ENT.Base = "base_ai"
ENT.PrintName = "Economy Trader"
ENT.Category = "MUTINY"
ENT.Spawnable = true
ENT.AdminOnly = true
ENT.AutomaticFrameAdvance = true

function ENT:SetAutomaticFrameAdvance(enabled)
    self.AutomaticFrameAdvance = enabled
end


