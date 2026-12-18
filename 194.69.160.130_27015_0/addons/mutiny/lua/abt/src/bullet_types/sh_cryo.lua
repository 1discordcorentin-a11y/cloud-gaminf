-- oink.industries
-- lua source: addons/mutiny/lua/abt/src/bullet_types/sh_cryo.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs
local LocalPlayer = LocalPlayer

local TYPE = ABT.RegisterBulletType("cryo")

local function timerName(ply)
	return "ABTCryo"..ply:SteamID64()
end

function TYPE:PlayerHit(attacker, target)
	if(CLIENT) then return end

	local cfg = self:Config()
	local expiry = target:GetNWFloat("ABTCryo", 0)

	target.ABT = target.ABT || {}

	if(CurTime() > expiry) then
		target.ABT.Cryo = {
			walk = target:GetWalkSpeed(),
			run = target:GetRunSpeed()
		}

		local mult = cfg.speedMultiplier
		target:SetWalkSpeed(target.ABT.Cryo.walk * mult)
		target:SetRunSpeed(target.ABT.Cryo.run * mult)
	end

	target:SetNWFloat("ABTCryo", CurTime() + cfg.duration)
	ABT.Feedback.SetStatus(target, "cryo", CurTime() + cfg.duration, cfg.duration)

	timer.Create(timerName(target), cfg.duration, 1, function()
		if(IsValid(target) && target.ABT && target.ABT.Cryo) then
			target:SetWalkSpeed(target.ABT.Cryo.walk)
			target:SetRunSpeed(target.ABT.Cryo.run)
			target.ABT.Cryo = nil
		end
	end)
end

if(SERVER) then
	local function ClearCryo(self, ply)
		timer.Destroy(timerName(ply))
		ply:SetNWFloat("ABTCryo", 0)
		if ply.ABT then ply.ABT.Cryo = nil end
	end
	TYPE:Hook("PlayerDeath", ClearCryo)
	TYPE:Hook("PlayerSpawn", ClearCryo)
end

function TYPE:ShotConnected(attacker, tr)
	if ABT.Feedback then return end
	ABT.MakeDripTrail(tr, 1, Color(30, 80, 255))
end

local function calcTab(prog)
	return {
		["$pp_colour_addr"] = 0.05 * prog,
		["$pp_colour_addg"] = 0.05 * prog,
		["$pp_colour_addb"] = 0.25 * prog,
		["$pp_colour_brightness"] = 0,
		["$pp_colour_contrast"] = 1,
		["$pp_colour_colour"] = 1,
		["$pp_colour_mulr"] = 0,
		["$pp_colour_mulg"] = 0,
		["$pp_colour_mulb"] = 0
	}
end

TYPE:Hook("RenderScreenspaceEffects", function(self)
	if ABT.Feedback then return end
	local time = LocalPlayer():GetNWFloat("ABTCryo")
	if(CurTime() < time) then
		local prog = (time - CurTime()) / self:Config().duration
		DrawColorModify(calcTab(prog))
		DrawMaterialOverlay("models/props_c17/frostedglass_01a", 0.003 * prog)
	end
end, true)

