-- oink.industries
-- lua source: addons/mutiny/lua/entities/zrush_machine_base/shared.lua

ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.RenderGroup = RENDERGROUP_OPAQUE
ENT.Spawnable = false
ENT.AdminSpawnable = false
ENT.PrintName = "MachineBase"
ENT.Author = "ClemensProduction aka Zerochain"
ENT.Information = "info"
ENT.Category = "Zeros OilRush"
ENT.Model = "model/path"
ENT.AutomaticFrameAdvance = true
function ENT:CanProperty(ply)
    return ply:IsSuperAdmin()
end

function ENT:CanTool(ply, tab, str)
    return ply:IsSuperAdmin()
end

function ENT:CanDrive(ply)
    return false
end

function ENT:GetBoostValue(boosttype)
	local boostValue = zrush.ModuleDefinitions[boosttype].getvalue(self) or 0
	boostValue = math.Round(boostValue, 2)
	return boostValue
end

function ENT:HasChaosEvent()
	return self:IsJammed() or self:IsOverHeating()
end

function ENT:IsRunning()
end

function ENT:ReadyForEvent()
end

function ENT:IsJammed()
	return self:GetState() == ZRUSH_STATE_JAMMED
end

function ENT:IsOverHeating()
	return self:GetState() == ZRUSH_STATE_OVERHEAT
end

function ENT:ModulesChanged()

end

if SERVER then

	function ENT:PostBuild(ply,BuildOnEntity)
	end

	function ENT:OnJamEvent()
	end

	function ENT:OnJamFixed()
	end

	function ENT:OnHeatEvent()
	end

	function ENT:OnHeatFixed()
	end

	function ENT:OnHeatFailed()
	end

	function ENT:Toggle(ply)
	end

	function ENT:Deconstruct(ply)
	end
else

	function ENT:GetStats()

	end
end

