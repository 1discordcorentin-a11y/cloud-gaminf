-- oink.industries
-- lua source: addons/mutiny/lua/zpiz/sh/zpiz_vfx.lua
zpiz = zpiz || {}
zpiz.f = zpiz.f || {}

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

if SERVER then

	util.AddNetworkString( "zpiz_AnimEvent" )
	local function ServerAnim(prop, anim, speed)
		local sequence = prop:LookupSequence(anim)
		prop:SetCycle(0)
		prop:ResetSequence(sequence)
		prop:SetPlaybackRate(speed)
		prop:SetCycle(0)
	end

	function zpiz.f.CreateAnimTable(prop, anim, speed)
		if IsValid(prop) then
			ServerAnim(prop, anim, speed)
			net.Start("zpiz_AnimEvent")
			net.WriteEntity(prop)
			net.WriteString(anim)
			net.WriteFloat(speed)
			net.SendPVS(prop:GetPos())
		end
	end

	util.AddNetworkString( "zpiz_FX" )
	function zpiz.f.CreateEffectTable(effect,sound,parent,angle,position,attach)
		net.Start("zpiz_FX")
		net.WriteEntity(parent)
		net.WriteBool(effect ~= nil)
		if effect ~= nil then net.WriteString(effect) end
		net.WriteBool(sound ~= nil)
		if sound ~= nil then net.WriteString(sound) end
		net.WriteVector(position or vector_origin)
		net.WriteAngle(angle or angle_zero)
		net.WriteBool(attach ~= nil)
		if attach ~= nil then net.WriteUInt(attach, 8) end
		net.SendPVS(parent:GetPos())
	end
	util.AddNetworkString( "zpiz_remove_FX" )
	function zpiz.f.RemoveEffectNamed(prop,effect)
		net.Start("zpiz_remove_FX")
		net.WriteEntity(prop)
		net.WriteString(effect)
		net.SendPVS(prop:GetPos())
	end
end

if CLIENT then

	local function ClientAnim(prop,anim,speed)
		local sequence = prop:LookupSequence(anim)
		prop:SetCycle( 0 )
		prop:ResetSequence(sequence)
		prop:SetPlaybackRate(speed)
		prop:SetCycle( 0 )
	end
	net.Receive("zpiz_AnimEvent", function(len, ply)
		local parent = net.ReadEntity()
		local anim = net.ReadString()
		local speed = net.ReadFloat()

		if (IsValid(parent) and anim) then
			timer.Simple(0.1, function()
				if (IsValid(parent)) then
					ClientAnim(parent, anim, speed)
				end
			end)
		end
	end)

	net.Receive( "zpiz_FX", function( len, ply )
		local parent = net.ReadEntity()
		local effect
		if net.ReadBool() then effect = net.ReadString() end
		local sound
		if net.ReadBool() then sound = net.ReadString() end
		local pos = net.ReadVector()
		local ang = net.ReadAngle()
		local attach
		if net.ReadBool() then attach = net.ReadUInt(8) end

		if (IsValid(parent)) then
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
	net.Receive("zpiz_remove_FX", function(len, ply)
		local parent = net.ReadEntity()
		local effect = net.ReadString()

		if (IsValid(parent) and effect) then
			parent:StopParticlesNamed(effect)
		end
	end)
end

