-- oink.industries
-- lua source: addons/mutiny/lua/entities/mutiny_xmas_snowpile/shared.lua
ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Snow Pile"
ENT.Author = "MUTINY"
ENT.Category = "MUTINY"
ENT.Spawnable = false
ENT.AdminOnly = true
ENT.RenderGroup = RENDERGROUP_OPAQUE

function ENT:SetupDataTables()
    self:NetworkVar("Float", 0, "Born")
    self:NetworkVar("Float", 1, "Melt")
    self:NetworkVar("Int", 0, "Seed")
end

function ENT:Cfg()
    local S = MutinyXmas and MutinyXmas.Snowball

    return S and S.Config
end

function ENT:Thaw()
    local melt = self:GetMelt()
    if melt <= 0 then return 0 end

    return math.Clamp((CurTime() - self:GetBorn()) / melt, 0, 1)
end

