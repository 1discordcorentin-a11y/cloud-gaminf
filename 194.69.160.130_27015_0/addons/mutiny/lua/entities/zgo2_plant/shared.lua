-- oink.industries
-- lua source: addons/mutiny/lua/entities/zgo2_plant/shared.lua
ENT.Type                    = "anim"
ENT.Base                    = "base_anim"
ENT.AutomaticFrameAdvance   = false
ENT.PrintName               = "Plant"
ENT.Author                  = "ZeroChain"
ENT.Category                = "Zeros GrowOP 2"
ENT.Spawnable               = false
ENT.AdminSpawnable          = false
ENT.Model                   = "models/zerochain/props_growop2/zgo2_plant01.mdl"
ENT.RenderGroup             = RENDERGROUP_TRANSLUCENT

function ENT:SetupDataTables()

	self:NetworkVar("Int", 0, "PlantID")

	self:NetworkVar("Int", 3, "GrowCompletedTime")

	self:NetworkVar("Int", 1, "GrowProgress")

	self:NetworkVar("Int", 2, "LightLevel")

	if (SERVER) then
		self:SetPlantID(0)
		self:SetGrowProgress(0)
		self:SetLightLevel(0)
		self:SetGrowCompletedTime(0)
	end
end

function ENT:CanProperty(ply)
    return ply:IsSuperAdmin()
end

function ENT:CanTool(ply, tab, str)
    return ply:IsSuperAdmin()
end

function ENT:CanDrive(ply)
    return false
end

