-- oink.industries
-- lua source: addons/mutiny/lua/entities/fishing_bobber/shared.lua
ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Fishing Bobber"
ENT.Category = "Fishing"
ENT.Spawnable = false
ENT.AdminOnly = false
ENT.RenderGroup = RENDERGROUP_TRANSLUCENT

function ENT:SetupDataTables()
    self:NetworkVar("Entity", 0, "Rod")
    self:NetworkVar("Bool", 0, "Hooked")
    self:NetworkVar("Float", 0, "BobTime")
    self:NetworkVar("String", 0, "BaitID")
end
