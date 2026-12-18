-- oink.industries
-- lua source: addons/mutiny/lua/entities/guurgle_basenpc/shared.lua
ENT.Base            = "base_ai"
ENT.Type            = "ai"
ENT.PrintName       = "gCore BaseNPC"
ENT.Author          = "Guurgle (STEAM_0:1:66459838)"
ENT.Contact         = "N/A"
ENT.Purpose         = "N/A"
ENT.Category        = "Roleplay"

ENT.AutomaticFrameAdvance = true
ENT.Spawnable = false
ENT.AdminOnly = false

function ENT:SetAutomaticFrameAdvance(bUsingAnim)
    self.AutomaticFrameAdvance = bUsingAnim
end

