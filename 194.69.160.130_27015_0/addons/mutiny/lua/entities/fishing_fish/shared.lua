-- oink.industries
-- lua source: addons/mutiny/lua/entities/fishing_fish/shared.lua
ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Fish"
ENT.Category = "Fishing"
ENT.Spawnable = false
ENT.AdminOnly = false

function ENT:SetupDataTables()
    self:NetworkVar("String", 0, "FishName")
    self:NetworkVar("String", 1, "FishRarity")
    self:NetworkVar("Entity", 0, "Bobber")
    self:NetworkVar("Bool", 0, "BaitFish")
    self:NetworkVar("Bool", 1, "Hooked")
    self:NetworkVar("Entity", 1, "Rod")
    self:NetworkVar("Int", 0, "ColorR")
    self:NetworkVar("Int", 1, "ColorG")
    self:NetworkVar("Int", 2, "ColorB")
end
