-- oink.industries
-- lua source: addons/mutiny/lua/entities/mutiny_candy_trader/shared.lua
ENT.Type = "ai"
ENT.Base = "base_ai"
ENT.PrintName = "Candy Trader"
ENT.Category = "MUTINY"
ENT.Spawnable = true
ENT.AdminOnly = true
ENT.AutomaticFrameAdvance = true

function ENT:SetAutomaticFrameAdvance(bUsingAnim)
    self.AutomaticFrameAdvance = bUsingAnim
end

