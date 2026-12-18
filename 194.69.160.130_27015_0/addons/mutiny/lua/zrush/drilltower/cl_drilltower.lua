-- oink.industries
-- lua source: addons/mutiny/lua/zrush/drilltower/cl_drilltower.lua

if SERVER then return end

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer

zrush = zrush or {}
zrush.DrillTower = zrush.DrillTower or {}

function zrush.DrillTower.Initialize(DrillTower)
	DrillTower:UpdatePitch()
	DrillTower.UpdateSound = false
	DrillTower.LastPipeCount = -1
	DrillTower.ClientPipesRebuild = false
end

function zrush.DrillTower.Think(DrillTower)
	if zclib.util.InDistance(EntGetPos(LocalPlayer()), EntGetPos(DrillTower), 1000) then

		if (DrillTower.LastPipeCount ~= DrillTower:GetPipes()) or DrillTower.ClientPipesRebuild == false then
			zrush.DrillTower.RebuildPipes(DrillTower)
			DrillTower.LastPipeCount = DrillTower:GetPipes()
		end

		local cur_state = DrillTower:GetState()

		zrush.util.LoopedSound(DrillTower, "zrush_sfx_jammed", DrillTower:IsJammed() == true, 70)
		zrush.util.LoopedSound(DrillTower, "zrush_sfx_drill", DrillTower:IsJammed() == false and cur_state == ZRUSH_STATE_ISDRILLING, DrillTower.SoundPitch)
	else
		zrush.DrillTower.RemovePipes(DrillTower)
		DrillTower.ClientPipesRebuild = false
	end
end

function zrush.DrillTower.OnRemove(DrillTower)
	DrillTower:StopSound("zrush_sfx_drill")
	DrillTower:StopSound("zrush_sfx_jammed")
	DrillTower:StopParticles()
	zrush.DrillTower.RemovePipes(DrillTower)
end

function zrush.DrillTower.RemovePipes(DrillTower)
	if (DrillTower.Pipes) then
		for i = 1, table.Count(DrillTower.Pipes) do
			local pipe = DrillTower.Pipes[i]

			if IsValid(pipe) then
				zclib.ClientModel.Remove(pipe)
			end
		end
	end
end

local s_ang = Angle(-90, 0, 0)

function zrush.DrillTower.RebuildPipes(DrillTower)
	local PipesInMachine = DrillTower:GetBoostValue("pipes")

	zrush.DrillTower.RemovePipes(DrillTower)
	DrillTower.Pipes = {}

	for i = 0, PipesInMachine - 1 do

		local pipe = zclib.ClientModel.AddProp()
		local attach = DrillTower:LookupAttachment("pipe")

		if (IsValid(pipe) and attach) then
			pipe:SetPos(DrillTower:LocalToWorld(Vector(0, 0, 50 + 85 * i)))
			pipe:SetModel("models/zerochain/props_oilrush/zor_drillpipe.mdl")
			pipe:SetAngles(DrillTower:LocalToWorldAngles(s_ang))
			pipe:Spawn()
			pipe:Activate()
			pipe:SetParent(DrillTower, attach)
			pipe:SetRenderMode(RENDERMODE_NORMAL)
			pipe:SetNoDraw(true)
			table.insert(DrillTower.Pipes, pipe)
		end
	end

	for i = 1, table.Count(DrillTower.Pipes) do
		local pipe = DrillTower.Pipes[i]

		if IsValid(pipe) then
			if (i <= DrillTower:GetPipes()) then
				pipe:SetNoDraw(false)
			else
				pipe:SetNoDraw(true)
			end
		end
	end

	DrillTower.ClientPipesRebuild = true
end

