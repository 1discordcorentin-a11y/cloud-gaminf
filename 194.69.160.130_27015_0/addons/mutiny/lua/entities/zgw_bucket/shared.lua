-- oink.industries
-- lua source: addons/mutiny/lua/entities/zgw_bucket/shared.lua
ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.AutomaticFrameAdvance = true
ENT.Model = "models/zerochain/props_goldwash/zgw_bucket.mdl"
ENT.Spawnable = true
ENT.AdminSpawnable = false
ENT.PrintName = "Bucket"
ENT.Category = "Zeros GoldWasher"
ENT.RenderGroup = RENDERGROUP_OPAQUE

function ENT:SetupDataTables()
    self:NetworkVar("Int", 1, "Dirt")
    self:NetworkVar("Int", 2, "GoldRatio")

    if (SERVER) then
        self:SetDirt(0)
        self:SetGoldRatio(0)
    end
end

