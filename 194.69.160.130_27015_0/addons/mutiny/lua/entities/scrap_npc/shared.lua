-- oink.industries
-- lua source: addons/mutiny/lua/entities/scrap_npc/shared.lua
ENT.Type = "ai"
ENT.Base = "base_ai"
ENT.PrintName = "Weapon Scrapper"
ENT.Category = "Bricks Server"
ENT.Spawnable = true
ENT.AdminOnly = true
ENT.AutomaticFrameAdvance = true

function ENT:SetAutomaticFrameAdvance(bUsingAnim)
    self.AutomaticFrameAdvance = bUsingAnim
end
