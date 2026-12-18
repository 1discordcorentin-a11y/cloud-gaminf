-- oink.industries
-- lua source: addons/mutiny/lua/entities/nuke_defusal_computer.lua
AddCSLuaFile()

ENT.Type = "anim"
ENT.Base = "base_gmodentity"
ENT.PrintName = "Nuclear Device"
ENT.Category = "Nuclear Defusal"
ENT.Spawnable = false
ENT.AdminSpawnable = false

ENT.DeskModel = "models/props_interiors/furniture_desk01a.mdl"
ENT.BoxMins = Vector(-19, -35, -19.8)
ENT.BoxMaxs = Vector(19, 35, 46)

function ENT:Initialize()
    if SERVER then
        self:SetModel(self.DeskModel)
        self:SetPos(self:GetPos() - Vector(0, 0, self:OBBMins().z))
    end

    self:PhysicsInitBox(self.BoxMins, self.BoxMaxs)
    self:SetCollisionBounds(self.BoxMins, self.BoxMaxs)

    local phys = self:GetPhysicsObject()
    if IsValid(phys) then
        phys:EnableMotion(false)
    end

    if CLIENT then return end

    self:SetMoveType(MOVETYPE_VPHYSICS)
    self:SetSolid(SOLID_VPHYSICS)
    self:SetUseType(SIMPLE_USE)

    if IsValid(phys) then
        phys:Wake()
        phys:EnableMotion(false)
    end
end

if SERVER then
    function ENT:Think()
        if NUKEDEFUSAL and NUKEDEFUSAL.DeviceThink then
            return NUKEDEFUSAL.DeviceThink(self)
        end

        if not self.NextBeep or CurTime() > self.NextBeep then
            self:EmitSound("buttons/button17.wav", 60, 150)
            self.NextBeep = CurTime() + 1
        end

        self:NextThink(CurTime() + 0.1)
        return true
    end
else
    function ENT:Draw()
        if NUKEDEFUSAL and NUKEDEFUSAL.DrawDevice then
            NUKEDEFUSAL.DrawDevice(self)
            return
        end

        self:DrawModel()
    end
end

