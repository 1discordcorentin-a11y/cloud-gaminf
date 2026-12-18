-- oink.industries
-- lua source: addons/mutiny/lua/entities/zpn_boss/shared.lua

ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.AutomaticFrameAdvance = true
ENT.Model = "models/zerochain/props_pumpkinnight/zpn_pumpkinboss.mdl"
ENT.Spawnable = true
ENT.AdminSpawnable = false
ENT.PrintName = "Boss"
ENT.Category = "Zeros PumpkinNight"
ENT.RenderGroup = RENDERGROUP_BOTH

function ENT:SetupDataTables()
    self:NetworkVar( "Int", 0, "MonsterHealth" )
    self:NetworkVar( "Int", 1, "ActionState" )
    self:NetworkVar( "Int", 2, "Shield" )
    self:NetworkVar( "Int", 3, "MonsterMaxHealth" )
    self:NetworkVar( "Int", 4, "Phase" )
    self:NetworkVar( "Vector", 0, "TargetPos" )

    if SERVER then
        self:SetActionState(-1)
        self:SetTargetPos(Vector(0,0,0))
        self:SetShield(0)
        self:SetMonsterMaxHealth(0)
        self:SetPhase(1)
    end
end


