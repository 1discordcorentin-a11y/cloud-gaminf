-- oink.industries
-- lua source: addons/mutiny/lua/entities/mutiny_xmas_giant_surface.lua
if SERVER then AddCSLuaFile() end

ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Frost Giant"
ENT.Spawnable = false
ENT.PhysgunDisabled = true
ENT.DisableDuplicator = true
ENT.DoNotDuplicate = true
ENT.m_tblToolsAllowed = {}

function ENT:Initialize()
    if SERVER then
        self:SetModel("models/hunter/blocks/cube025x025x025.mdl")
        self:SetMoveType(MOVETYPE_NONE)
        self:SetSolid(SOLID_OBB)
        self:SetCollisionGroup(COLLISION_GROUP_WEAPON)
        self:SetHealth(1000000000)
    end
    self:DrawShadow(false)
    self:EnableCustomCollisions(true)
    local parent = self:GetParent()
    local scale = IsValid(parent) and parent:GetModelScale() or 1.8
    local mins,maxs = Vector(-300,-300,-50)*scale,Vector(300,300,470)*scale
    self:SetCollisionBounds(mins,maxs)
    self:SetSurroundingBounds(mins,maxs)
end

local function damageable(giant)
    local G = MutinyXmas and MutinyXmas.Giant
    if not IsValid(giant) or not G then return end
    local phase = giant:GetPhase()
    if phase == G.Phase.Fight or phase == G.Phase.Leave then return G end
end

function ENT:TestCollision(start,delta,isbox,extents,mask)
    if bit.band(mask,CONTENTS_DEBRIS) == 0 or (bit.band(mask,CONTENTS_HITBOX) == 0 and mask ~= MASK_SHOT_HULL) then return end
    local giant = self:GetParent()
    local G = damageable(giant)
    if not G or not G.TraceGiantBody then return end
    return G.TraceGiantBody(giant,start,delta,isbox and extents or nil)
end

if CLIENT then
    function ENT:Draw() end
else
    function ENT:OnTakeDamage(info)
        local giant = self:GetParent()
        if damageable(giant) and not info:IsExplosionDamage() then giant:OnInjured(info) end
    end
end

