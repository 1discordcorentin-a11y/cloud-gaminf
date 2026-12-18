-- oink.industries
-- lua source: addons/mutiny/lua/zmcook/item/sh_item_alcoholic.lua

local PlyMeta = FindMetaTable("Player")
local PlySetDSP = PlyMeta.SetDSP
local IsValid = IsValid
local LocalPlayer = LocalPlayer
local CurTime = CurTime
local math_Clamp = math.Clamp

zmc = zmc or {}
zmc.Item.DrunkEffect = zmc.Item.DrunkEffect or {}

if SERVER then
	util.AddNetworkString("zmc.Item.DrunkEffect.Create")
	function zmc.Item.DrunkEffect.Create(duration,ply)
		net.Start("zmc.Item.DrunkEffect.Create")
		net.WriteFloat(duration)
		net.Send(ply)
	end

	util.AddNetworkString("zmc.Item.DrunkEffect.Remove")
	function zmc.Item.DrunkEffect.Remove(ply)
		net.Start("zmc.Item.DrunkEffect.Remove")
		net.Send(ply)
	end

	hook.Add("PlayerDeath","zmc.Item.DrunkEffect",function(ply)
		zmc.Item.DrunkEffect.Remove(ply)
	end)

	hook.Add("PlayerDeath","zmc.Item.DrunkEffect",function(ply)
		zmc.Item.DrunkEffect.Remove(ply)
	end)

	hook.Add("PostPlayerDeath","zmc.Item.DrunkEffect",function(ply)
		zmc.Item.DrunkEffect.Remove(ply)
	end)
else
	local ScreenEffectAmount = 0
	local PlayerIsDrunk = false

	net.Receive("zmc.Item.DrunkEffect.Create", function(len)
		local duration = net.ReadFloat()

		ScreenEffectAmount = math.Clamp(ScreenEffectAmount + ( 100 * duration),0,6000)
		PlayerIsDrunk = true

		timer.Create("zmc.Item.DrunkEffect", 0.1, 0, function()
			if (ScreenEffectAmount or 0) > 0 then
				ScreenEffectAmount = ScreenEffectAmount - 10
			else
				if PlayerIsDrunk then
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

		hook.Add("RenderScreenspaceEffects", "zmc.Item.DrunkEffect", function()

			if not ScreenEffectAmount or ScreenEffectAmount <= 0 then
				hook.Remove("RenderScreenspaceEffects","zmc.Item.DrunkEffect")
				return
			end

			local alpha = 1 / 500 * ScreenEffectAmount

			if ScreenEffectAmount > 1000 then
				PlySetDSP(LocalPlayer(), 3)
			end

			DrawBloom( 0.1, math.Clamp(0.1 * alpha,0,0.25), 0.2,0.2, 15, 0.1, 1, 0.3, 0)

			DrawMotionBlur(0.4,alpha,0.01)

			if ScreenEffectAmount > 2500 then
				DrawMaterialOverlay("effects/water_warp01", math.Clamp(0.01 * alpha,0,0.05))
			end

			if ScreenEffectAmount > 1000 then
				DrawToyTown(math.Clamp(alpha,0,10), math.Clamp(ScrH() * alpha, 0, ScrH() / 1.5))
			end

			DrawColorModify({
				[ "$pp_colour_addr" ] = math.Clamp(0.1 * alpha, 0, 0.3),
				[ "$pp_colour_addg" ] = math.Clamp(0.1 * alpha, 0, 0.3),
				[ "$pp_colour_addb" ] = math.Clamp(0.1 * alpha, 0, 0.3),
				[ "$pp_colour_brightness" ] = 0,
				[ "$pp_colour_contrast" ] = 1,
				[ "$pp_colour_colour" ] = 1,
				[ "$pp_colour_mulr" ] = math.Clamp(0.1 * alpha, 0, 0.3),
				[ "$pp_colour_mulg" ] = math.Clamp(0.1 * alpha, 0, 0.3),
				[ "$pp_colour_mulb" ] = math.Clamp(0.1 * alpha, 0, 0.3),
			})
		end)

		local function FunkValue(time,strength)
			return Lerp(math.sin(CurTime() * time),-0.02 * strength,0.02 * strength)
		end
		hook.Add("StartCommand", "zmc.Item.DrunkEffect", function(ply,ucmd)
			if ply ~= LocalPlayer() then return end
			if not ply:Alive() then return end

			if not PlayerIsDrunk then
				local ang = ucmd:GetViewAngles()
				ucmd:SetViewAngles(Angle(ang.p, ang.y, 0))
				hook.Remove("StartCommand", "zmc.Item.DrunkEffect")
				return
			end

			local strength = (2 / 1000) * ScreenEffectAmount

			local ang = ucmd:GetViewAngles()
			local after = Angle(ang.p + FunkValue(2,strength) ,ang.y + FunkValue(4,strength) ,ang.r)
			ucmd:SetViewAngles( after )
		end)
	end)

	net.Receive("zmc.Item.DrunkEffect.Remove", function(len)
		ScreenEffectAmount = 0
		PlayerIsDrunk = false
        if LocalPlayer().SetDSP then
			PlySetDSP(LocalPlayer(), 0)
        end
		hook.Remove("RenderScreenspaceEffects","zmc.Item.DrunkEffect")
		timer.Remove("zmc.Item.DrunkEffect")
		hook.Remove("StartCommand", "zmc.Item.DrunkEffect")
	end)
end


