-- oink.industries
-- lua source: addons/mutiny/lua/entities/mutiny_cabinet/shared.lua
ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Game Cabinet"
ENT.Category = "MUTINY"
ENT.Spawnable = true
ENT.AdminOnly = true
ENT.RenderGroup = RENDERGROUP_OPAQUE

function ENT:SetupDataTables()
    self:NetworkVar("Entity", 0, "Occupant")
    self:NetworkVar("Entity", 1, "Seat")
    self:NetworkVar("String", 0, "GameId")
end

