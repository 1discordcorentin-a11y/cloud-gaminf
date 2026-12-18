-- oink.industries
-- lua source: addons/mutiny/lua/entities/zgw_lantern/shared.lua
ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.AutomaticFrameAdvance = true
ENT.Model = "models/zerochain/props_goldwash/zgw_lantern.mdl"
ENT.Spawnable = true
ENT.AdminSpawnable = false
ENT.PrintName = "Lantern"
ENT.Category = "Zeros GoldWasher"
ENT.RenderGroup = RENDERGROUP_OPAQUE

function ENT:SetupDataTables()
    self:NetworkVar("Int", 1, "Gold")

    if (SERVER) then
        self:SetGold(0)
    end
end

