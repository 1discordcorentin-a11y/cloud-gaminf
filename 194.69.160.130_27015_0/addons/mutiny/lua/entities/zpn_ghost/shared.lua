-- oink.industries
-- lua source: addons/mutiny/lua/entities/zpn_ghost/shared.lua

ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.AutomaticFrameAdvance = true
ENT.Model = "models/zerochain/props_pumpkinnight/zpn_ghost.mdl"
ENT.Spawnable = true
ENT.AdminSpawnable = false
ENT.PrintName = "Ghost"
ENT.Category = "Zeros PumpkinNight"
ENT.RenderGroup = RENDERGROUP_TRANSLUCENT

function ENT:SetupDataTables()
    self:NetworkVar("Int", 0, "MonsterHealth")
    self:NetworkVar("Int", 1, "Candy")
    self:NetworkVar("Int", 2, "ActionState")
    self:NetworkVar("Int", 3, "GhostType")
    self:NetworkVar("Vector", 0, "TargetPos")
    self:NetworkVar("Entity", 0, "GhostVictim")

    if SERVER then
        self:SetCandy(0)
        self:SetActionState(0)
        self:SetGhostType(1)
        self:SetTargetPos(Vector(0, 0, 0))
        self:SetGhostVictim(NULL)
    end
end


