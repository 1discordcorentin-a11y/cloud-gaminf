-- oink.industries
-- lua source: addons/mutiny/lua/perfectvault/core/cl_core.lua

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local PlyMeta = FindMetaTable("Player")
local EntGetPos = EntMeta.GetPos
local EntGetAngles = EntMeta.GetAngles
local VecDistToSqr = VecMeta.DistToSqr
local PlySteamID64 = PlyMeta.SteamID64
local IsValid = IsValid
local LocalPlayer = LocalPlayer

net.Receive("pvault_msg", function()
	perfectVault.Core.Msg(net.ReadString())
end)

perfectVault.Core.Msg = function(msg)
	MutinyChat.AddText("Vault", perfectVault.Config.PrefixColor, perfectVault.Config.Prefix..": ", Color( 255, 255, 255 ), msg)
end

if not file.Exists("pvault_data", "DATA") then
	file.CreateDir("pvault_data")
	file.CreateDir("pvault_data/ui")
end

perfectVault.Icons = {}
perfectVault.Icons[1] = {name = "money-bag", url = "https://0wain.xyz/icons/money-bag.png", mat = Material("data/pvault_data/ui/money-bag.png")}
perfectVault.Icons[2] = {name = "padlock", url = "https://0wain.xyz/icons/padlock.png", mat = Material("data/pvault_data/ui/padlock.png")}
perfectVault.Icons[3] = {name = "police", url = "https://0wain.xyz/icons/police.png", mat = Material("data/pvault_data/ui/police.png")}
perfectVault.Icons[4] = {name = "alarm", url = "https://0wain.xyz/icons/alarm.png", mat = Material("data/pvault_data/ui/alarm.png")}

perfectVault.Core.LoadIcons = function()
	for k, v in pairs(perfectVault.Icons) do
		if file.Exists( "pvault_data/ui/"..v.name..".png", "DATA" ) then continue end

		http.Fetch( v.url, function( body, len, headers, code )
			file.Write("pvault_data/ui/"..v.name..".png", body)
			v.mat = Material("data/pvault_data/ui/"..v.name..".png")
		end)
	end
end

perfectVault.Core.LoadIcons()

perfectVault.Core.ActiveBags = perfectVault.Core.ActiveBags or {}
net.Receive("pvault_update_ply_bags", function()
	local ply = net.ReadEntity()
	if not IsValid(ply) then return end
	local count = net.ReadInt(32)

	if not ply:SteamID64() then return end
	perfectVault.Core.ActiveBags[ply:SteamID64()] = count
end)
net.Receive("pvault_update_id_bags", function()
	local ply = net.ReadEntity()
	if not IsValid(ply) then return end
	local count = net.ReadInt(32)
	if not count then return end

	perfectVault.Core.ActiveBags[ply] = count
end)

hook.Add("PostPlayerDraw", "pvault_back_bags", function(ply, flags)
	if flags == 0 then return end
	local lp = LocalPlayer()
	if ply == lp then return end
	if not perfectVault.Core.ActiveBags then perfectVault.Core.ActiveBags = {} end
	local sid = ply.pvault_sid64
	if sid == nil then sid = PlySteamID64(ply) ply.pvault_sid64 = sid end
	local bags = perfectVault.Core.ActiveBags[sid]
	if !bags then if ply.pvault_bag then ply.pvault_bag:Remove() ply.pvault_bag = nil end return end
	if bags <= 0 then if ply.pvault_bag then ply.pvault_bag:Remove() ply.pvault_bag = nil end return end
	if !IsValid(ply) then if ply.pvault_bag then ply.pvault_bag:Remove() ply.pvault_bag = nil end return end
	if !ply:Alive()  then if ply.pvault_bag then ply.pvault_bag:Remove() ply.pvault_bag = nil end return end
	if VecDistToSqr(EntGetPos(lp), EntGetPos(ply)) > 562500 then if ply.pvault_bag then ply.pvault_bag:Remove() ply.pvault_bag = nil end return end

	if !ply.pvault_bag then
		ply.pvault_bag = ClientsideModel("models/freeman/duffel_bag.mdl")
		local plyClr = ply:GetPlayerColor()
		local clr = Color(255*plyClr[1], 255*plyClr[2], 255*plyClr[3])
		ply.pvault_bag:SetColor(clr)
		ply.pvault_bag:SetModelScale(ply.pvault_bag:GetModelScale()*0.9, 0)
		ply.pvault_bag:SetParent(ply)
	end

 	local ang = EntGetAngles(ply)
 	local pos
 	local mdl = ply:GetModel()
 	if ply.pvault_bonemdl ~= mdl then
 		ply.pvault_bonemdl = mdl
 		ply.pvault_boneid = ply:LookupBone("ValveBiped.Bip01_Spine") or false
 	end
 	if ply.pvault_boneid then
 		local b_pos, b_ang = ply:GetBonePosition(ply.pvault_boneid)
 		pos = b_pos + (b_ang:Right()*8) + (b_ang:Forward()*6) + (b_ang:Up())
 		ang = b_ang
 		ang:RotateAroundAxis(ang:Up(), 90)
 		ang:RotateAroundAxis(ang:Forward(), 25)
 		ang:RotateAroundAxis(ang:Right(), 90)
 	else
 		pos = EntGetPos(ply) + Vector(0, 0, 40) + (ang:Forward()*-13)
 		ang:RotateAroundAxis(ang:Up(), 90)
 		ang:RotateAroundAxis(ang:Forward(), -90)
 		ang:RotateAroundAxis(ang:Up(), 25)
 	end
 	ply.pvault_bag:SetPos(pos)
 	ply.pvault_bag:SetAngles(ang)
end)

local hudBGColor = Color(0, 0, 0, 200)
local hudTextColor = Color(255,255,255)
local hudLpSid
local hudThrowText
local hudHoldingText = {}
hook.Add("PostDrawHUD", "pvault_bag_hud", function()
	if hudLpSid == nil then
		local lp = LocalPlayer()
		if not IsValid(lp) then return end
		hudLpSid = PlySteamID64(lp)
	end
	local bags = perfectVault.Core.ActiveBags[hudLpSid]
	if not bags then return end
	if bags <= 0 then return end
	local w, h = ScrW(), ScrH()
	draw.RoundedBox(0, w-200, h/2-50, 200, 85, hudBGColor)
	draw.RoundedBox(0, w-200, h/2-50, 200, 20, hudBGColor)
	local holding = hudHoldingText[bags]
	if holding == nil then
		holding = string.format(perfectVault.Translation.HUD.Holding, bags, perfectVault.Config.MaxBagCarry)
		hudHoldingText[bags] = holding
	end
	if hudThrowText == nil then
		hudThrowText = string.format(perfectVault.Translation.HUD.Throw, perfectVault.Config.ButtonToThrowBagString)
	end
	draw.SimpleText(holding, "_pvault30", w-100, h/2, hudTextColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)
	draw.SimpleText(hudThrowText, "_pvault30", w-100, h/2, hudTextColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
end)

net.Receive("pvault_ply_leave", function()
	local tar = net.ReadEntity()
	if tar.pvault_bag then tar.pvault_bag:Remove() tar.pvault_bag = nil end
end)

net.Receive("pvault_vault_updatebags", function()
	local vault = net.ReadEntity()
	local room = vault.room or vault
	if not IsValid(vault) then return end
	if not IsValid(room) then return end
	if not vault.data then return end
	for i=0, tonumber(vault.data.general.bagCount) do
		if i > vault:GetMoneybags() then
			room:SetBodygroup(i, 0)
		else
			room:SetBodygroup(i, 1)
		end
	end
end)

local stencilcolor = Color(255,255,255,1)
local positions = {
	["pvault_door"] = function(ent)
		local angle = EntGetAngles(ent)
		angle:RotateAroundAxis(angle:Right(), -90)

		cam.Start3D2D(ent:GetPos()-(ent:GetForward()*-1.5), angle, 0.5)
			draw.RoundedBox(0,-75, -60, 160, 120, stencilcolor)
		cam.End3D2D()
	end,
	["pvault_floordoor"] = function(ent)
		local angle = EntGetAngles(ent)

		cam.Start3D2D(ent:GetPos() + (ent:GetUp()*0.85), angle, 0.3)
			draw.RoundedBox(0, -60, -60, 120, 120, stencilcolor)
		cam.End3D2D()
	end,
	["pvault_wall_large"] = function(ent)
		local angle = EntGetAngles(ent)
		angle:RotateAroundAxis(angle:Right(), 90)

		cam.Start3D2D(ent:GetPos()-(ent:GetForward()*-16.3), angle, 0.5)
			draw.RoundedBox(0, -32, -32, 65, 65, stencilcolor)
		cam.End3D2D()
	end,
	["pvault_wall_small"] = function(ent)
		local angle = EntGetAngles(ent)
		angle:RotateAroundAxis(angle:Right(), 90)

		cam.Start3D2D(ent:GetPos()-(ent:GetForward()*-9.3), angle, 0.5)
			draw.RoundedBox(0, -16, -16, 32, 32, stencilcolor)
		cam.End3D2D()
	end,
	["pvault_wall_tall"] = function(ent)
		local angle = EntGetAngles(ent)
		angle:RotateAroundAxis(angle:Right(), 90)

		cam.Start3D2D(ent:GetPos()-(ent:GetForward()*-10.1), angle, 0.5)
			draw.RoundedBox(0, -68, -18, 136, 36, stencilcolor)
		cam.End3D2D()
	end
}

hook.Add("PreDrawTranslucentRenderables", "pvault_stencils", function(depth, skybox)
	if skybox or depth then return end
	local eye = EyePos()
	for k, v in pairs(perfectVault.Walls) do
		if not IsValid(v) then continue end

		if eye:DistToSqr(v:GetPos()) > 2250000 then continue end

		local screenpos = v:GetPos():ToScreen()
		if !screenpos.visible then
			continue
		end

		render.ClearStencil()
		render.SetStencilEnable(true)
			render.SetStencilReferenceValue(44)
			render.SetStencilWriteMask(255)
			render.SetStencilTestMask(255)
			render.SetStencilCompareFunction(STENCILCOMPARISONFUNCTION_ALWAYS)
			render.SetStencilPassOperation(STENCILOPERATION_REPLACE)
			render.SetStencilFailOperation(STENCIL_ZERO)
			render.SetStencilZFailOperation(STENCIL_ZERO)

			positions[v:GetClass()](v)

			render.SetStencilCompareFunction(STENCILCOMPARISONFUNCTION_EQUAL)
			render.DepthRange(0, 0.9)
			if not IsValid(v.room) then
				v:Initialize()
			end
			v.room:DrawModel()

		render.SetStencilEnable(false)
		render.DepthRange(0, 1)
		render.ClearStencil()
	end
end)

