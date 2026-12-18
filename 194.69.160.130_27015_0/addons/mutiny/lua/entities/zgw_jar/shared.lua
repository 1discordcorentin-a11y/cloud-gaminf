-- oink.industries
-- lua source: addons/mutiny/lua/entities/zgw_jar/shared.lua
ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.AutomaticFrameAdvance = true
ENT.Model = "models/zerochain/props_goldwash/zgw_jar.mdl"
ENT.Spawnable = false
ENT.AdminSpawnable = false
ENT.PrintName = "Jar"
ENT.Category = "Zeros GoldWasher"
ENT.RenderGroup = RENDERGROUP_TRANSLUCENT

function ENT:SetupDataTables()
    self:NetworkVar("Int", 1, "Gold")

    if (SERVER) then
        self:SetGold(0)
    end
end

