-- oink.industries
-- lua source: addons/mutiny/lua/zerosyeastbeast/sh/zyb_vfx.lua
local IsValid = IsValid
local LocalPlayer = LocalPlayer
local math_Clamp = math.Clamp

zyb = zyb or {}
zyb.f = zyb.f or {}

if SERVER then

	util.AddNetworkString("zyb_FX")

	function zyb.f.CreateEffectTable(effect, sound, parent, angle, position, attach)
		net.Start("zyb_FX")
		net.WriteBool(effect ~= nil)
		if effect ~= nil then net.WriteString(effect) end
		net.WriteBool(sound ~= nil)
		if sound ~= nil then net.WriteString(sound) end
		net.WriteEntity(parent)
		net.WriteVector(position)
		net.WriteAngle(angle)
		net.WriteBool(attach ~= nil)
		if attach ~= nil then net.WriteUInt(attach, 8) end
		net.SendPVS(position)
	end

	util.AddNetworkString("zyb_remove_FX")

	function zyb.f.RemoveEffectNamed(prop, effect, sound)
		net.Start("zyb_remove_FX")
		net.WriteBool(effect ~= nil)
		if effect ~= nil then net.WriteString(effect) end
		net.WriteBool(sound ~= nil)
		if sound ~= nil then net.WriteString(sound) end
		net.WriteEntity(prop)
		net.SendPVS(prop:GetPos())
	end

	util.AddNetworkString("zyb_start_screeneffect")
	function zyb.f.CreateDrunkEffect(duration,ply)
		net.Start("zyb_start_screeneffect")
		net.WriteFloat(duration)
		net.Send(ply)
	end

	util.AddNetworkString("zyb_stop_screeneffect")
	function zyb.f.RemoveDrunkEffect(duration,ply)
		net.Start("zyb_stop_screeneffect")
		net.Send(ply)
	end
end

if CLIENT then
	local PlyMeta = FindMetaTable("Player")
	local PlySetDSP = PlyMeta.SetDSP

	net.Receive("zyb_FX", function(len)
		local effect = nil
		if net.ReadBool() then effect = net.ReadString() end
		local sound = nil
		if net.ReadBool() then sound = net.ReadString() end
		local parent = net.ReadEntity()
		local pos = net.ReadVector()
		local ang = net.ReadAngle()
		local attach = nil
		if net.ReadBool() then attach = net.ReadUInt(8) end

		if IsValid(parent) then
			if (sound) then
				parent:EmitSound(sound)
			end

			if (effect) then
				if (attach) then
					ParticleEffectAttach(effect, PATTACH_POINT_FOLLOW, parent, attach)
				else
					ParticleEffect(effect, pos, ang, parent)
				end
			end
		end
	end)

	net.Receive("zyb_remove_FX", function(len)
		local effect = nil
		if net.ReadBool() then effect = net.ReadString() end
		local sound = nil
		if net.ReadBool() then sound = net.ReadString() end
		local parent = net.ReadEntity()

		if IsValid(parent) then
			if (sound) then
				parent:StopSound(sound)
			end

			if (effect) then
				parent:StopParticlesNamed(effect)
			end
		end
	end)

	local screeneffect_duration = 0
	local ScreenEffectAmount = 0
	local PlayerIsDrunk = false

	net.Receive("zyb_start_screeneffect", function(len)
		local duration = net.ReadFloat()
		screeneffect_duration = duration
		ScreenEffectAmount = ScreenEffectAmount + ( 100 * screeneffect_duration)
		PlayerIsDrunk = true
	end)

	net.Receive("zyb_stop_screeneffect", function(len)
		screeneffect_duration = 0
		ScreenEffectAmount = 0
	end)

	if timer.Exists("zyb_screeneffect_counter") then
		timer.Remove("zyb_screeneffect_counter")
	end
	timer.Create("zyb_screeneffect_counter", 0.1, 0, function()
		if (ScreenEffectAmount or 0) > 0 then
			ScreenEffectAmount = ScreenEffectAmount - 10
		else
			if PlayerIsDrunk then
				if (screeneffect_duration > 0) then
					screeneffect_duration = 0
				end

				if (ScreenEffectAmount > 0) then
					ScreenEffectAmount = 0
				end

				if IsValid(LocalPlayer()) then
					PlySetDSP(LocalPlayer(), 0)
				end
				PlayerIsDrunk = false
			end
		end
	end)

	hook.Add("RenderScreenspaceEffects", "zyb_RenderScreenspaceEffects", function()
		if (ScreenEffectAmount or 0) > 0 then
			local alpha = 1 / 500 * ScreenEffectAmount
			PlySetDSP(LocalPlayer(), 3)

			DrawBloom( 0.1, 0.1 * alpha, 0.2,0.2, 15, 0.1, 1, 0.3, 0)

			DrawMotionBlur(math.Clamp(0.3 / alpha,0,0.1), math.Clamp(0.2 * alpha,0,0.8),0.01)

			DrawSharpen(math.Clamp(0.1 * alpha,0,1.9),math.Clamp(0.1 * alpha,0,1.9))

			DrawMaterialOverlay("effects/water_warp01", math.Clamp(0.01 * alpha,0,0.1))

			local tab = {
				[ "$pp_colour_addr" ] = math.Clamp(0.1 * alpha,0,0.3),
				[ "$pp_colour_addg" ] = math.Clamp(0.05 * alpha,0,0.1),
				[ "$pp_colour_addb" ] = 0,
				[ "$pp_colour_brightness" ] = 0,
				[ "$pp_colour_contrast" ] = 1,
				[ "$pp_colour_colour" ] = 1,
				[ "$pp_colour_mulr" ] = math.Clamp(0.1 * alpha,0,0.3),
				[ "$pp_colour_mulg" ] =  math.Clamp(0.05 * alpha,0,0.1),
				[ "$pp_colour_mulb" ] = 0
			}
			DrawColorModify(tab)
		end
	end)
end

