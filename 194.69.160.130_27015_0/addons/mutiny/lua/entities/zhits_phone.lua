-- oink.industries
-- lua source: addons/mutiny/lua/entities/zhits_phone.lua
AddCSLuaFile()

ENT.Type                = 'anim'
ENT.Base                = 'base_gmodentity'

if CLIENT then
      ENT.PrintName           = 'ZHits - Hit Phone'
      ENT.Category            = 'Bizzy\'s Items'
end

ENT.Spawnable           = true

local function cfg(var)
	return (not var and zhits.cfg or zhits.cfg[var].value)
end

local function translate(var)
	return (not var and zhits.language or zhits.language[var])
end

if SERVER then
      function ENT:Initialize()
            self:SetModel 'models/props_trainstation/payphone001a.mdl'
            self:PhysicsInit(SOLID_VPHYSICS)
            self:SetMoveType(MOVETYPE_VPHYSICS)
            self:SetSolid(SOLID_VPHYSICS)
            self:SetUseType(SIMPLE_USE)

            local phys = self:GetPhysicsObject()

            if IsValid(phys) then
                  phys:Wake()
            end
      end

      function ENT:Use(cal)
            if IsValid(cal) then

                  net.Start 'zhits.openHitMenu'
                  net.Send(cal)

                  cal.currentHitPhone = self
            end
      end
end

if CLIENT then
      local LocalPlayer = LocalPlayer
      local Vector = Vector
      local Angle = Angle
      local math = math
      local cam = cam

      local overheadColor = zhits.overheadColor
      local iconMaterial = Material("icons/gang.png")
      function ENT:Draw()
            self:DrawModel()
            UnifiedNPCOverhead.DrawOverhead(self, "Hit Phone", MutinyNPCIcons.Get("npc_hits", iconMaterial))
      end

      function ENT:Think()
            self:SetNextClientThink(CurTime() + 10)
            return true
      end
end
