-- oink.industries
-- lua source: addons/mutiny/lua/entities/zgo2_palette.lua
AddCSLuaFile()
DEFINE_BASECLASS("zgo2_item_base")
ENT.Type                    = "anim"
ENT.Base                    = "zgo2_item_base"
ENT.AutomaticFrameAdvance   = false
ENT.PrintName               = "Palette"
ENT.Author                  = "ZeroChain"
ENT.Category                = "Zeros GrowOP 2"
ENT.Spawnable               = true
ENT.AdminSpawnable          = false
ENT.Model                   = "models/zerochain/props_growop2/zgo2_palette.mdl"
ENT.RenderGroup             = RENDERGROUP_BOTH

function ENT:CanProperty(ply)
    return ply:IsSuperAdmin()
end

function ENT:CanTool(ply, tab, str)
    return ply:IsSuperAdmin()
end

function ENT:CanDrive(ply)
    return false
end

if SERVER then
	function ENT:Initialize()
		zgo2.Palette.Initialize(self)
	end

	function ENT:OnRemove()
		zgo2.Palette.OnRemove(self)
	end

	function ENT:AcceptInput(inputName, activator, caller, data)
		if inputName == "Use" and IsValid(activator) and activator:IsPlayer() and activator:Alive() then
			if (not zgo2.Palette) then return end
			zgo2.Palette.OnUse(self, activator)
		end
	end

	function ENT:StartTouch(other)
		if (not zgo2.Palette) then return end
		zgo2.Palette.OnStartTouch(self, other)
	end
else
	function ENT:Initialize()
		if (not zgo2.Palette) then return end
		zgo2.Palette.Initialize(self)
	end

	function ENT:Draw()
		self:DrawModel()
	end

	function ENT:OnRemove()
		if (not zgo2.Palette) then return end
		zgo2.Palette.OnRemove(self)
	end

	function ENT:Think()
		if (not zgo2.Palette) then return end
		zgo2.Palette.Think(self)
	end
end

