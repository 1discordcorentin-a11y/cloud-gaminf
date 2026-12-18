-- oink.industries
-- lua source: addons/mutiny/lua/zgo2/bong/cl_bong.lua
zgo2 = zgo2 or {}
zgo2.Bong = zgo2.Bong or {}
zgo2.Bong.List = zgo2.Bong.List or {}

local EntMeta = FindMetaTable("Entity")
local PlyMeta = FindMetaTable("Player")
local EntGetClass = EntMeta.GetClass
local EntGetOwner = EntMeta.GetOwner
local PlyTeam = PlyMeta.Team
local PlyGetActiveWeapon = PlyMeta.GetActiveWeapon
local IsValid = IsValid
local LocalPlayer = LocalPlayer
local CurTime = CurTime

function zgo2.Bong.Initialize(Bong)
	Bong:SetHoldType(Bong.HoldType)

	timer.Simple(0,function()
		if IsValid(Bong) then
			Bong.UpdateMaterials = nil
		end
	end)
end

function zgo2.Bong.DrawHUD(Bong)

	local w = ScrW()

	local effect_dur = LocalPlayer().zgo2_screeneffect_duration
	if effect_dur and effect_dur > 0 then
		local DurBar = math.Clamp((400 / zgo2.config.HighEffect.MaxDuration) * effect_dur,0,400)
		draw.RoundedBox(0, (w / 2) - 200 * zclib.wM,985 * zclib.hM, 400 * zclib.wM, 10 * zclib.hM,zclib.colors["ui00"])
		draw.RoundedBox(0, (w / 2) - 200 * zclib.wM,985 * zclib.hM, DurBar * zclib.wM, 10 * zclib.hM,zclib.colors["blue02"])
		zclib.util.DrawOutlinedBox((w / 2) - 200 * zclib.wM, 985 * zclib.hM, 400 * zclib.wM, 10 * zclib.hM, 2, color_white)
	end

	local WeedID = Bong:GetWeedID()
	local WeedAmount = Bong:GetWeedAmount()
	if WeedID ~= -1 then
		local WeedData = zgo2.Plant.GetData(WeedID)
		local BongData = zgo2.Bong.GetData(Bong:GetBongID())

		local width = math.Clamp((400 / BongData.capacity) * WeedAmount,0,400)

		if WeedData then
			local barHeight = 50 * zclib.hM
			draw.RoundedBox(0, (w / 2) - 200 * zclib.wM, 1000 * zclib.hM, 400 * zclib.wM, barHeight, zclib.colors[ "ui00" ])
			draw.RoundedBox(0, (w / 2) - 200 * zclib.wM, 1000 * zclib.hM, width * zclib.wM, barHeight, WeedData.style.bud.color01)
			zclib.util.DrawOutlinedBox((w / 2) - 200 * zclib.wM, 1000 * zclib.hM, 400 * zclib.wM, barHeight, 2, color_white)

			draw.SimpleText("[ " .. WeedAmount .. " " .. zgo2.config.UoM .. " ]", zclib.GetFont("zclib_font_small"), w / 2, 1033 * zclib.hM, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			draw.SimpleText(WeedData.name, zclib.GetFont("zclib_font_mediumsmall"), w / 2, 1015 * zclib.hM, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
	end
end

function zgo2.Bong.Think(Bong)
	zgo2.Bong.UpdateTexture(Bong)
end

function zgo2.Bong.Deploy(Bong)
	timer.Simple(0,function()
		if IsValid(Bong) then
			Bong.UpdateMaterials = nil
		end
	end)
end

function zgo2.Bong.Holster(Bong)
	zgo2.Bong.StopLoopedSound(Bong)

	local ply = EntGetOwner(Bong)

	timer.Simple(0,function()
		if IsValid(Bong) then
			Bong:SetMaterial("")
			Bong:SetSubMaterial()
		end
		if not IsValid(ply) then return end
		if ply.GetViewModel then
			local vm = ply:GetViewModel(0)
			if IsValid(vm) then
				vm:SetMaterial("")
				vm:SetSubMaterial()
			end
		end
	end)
end

function zgo2.Bong.OnRemove(Bong)
	zgo2.Bong.StopLoopedSound(Bong)
end

function zgo2.Bong.StopLoopedSound(Bong)
	Bong:StopSound("zgo2_bong_loop")
end

function zgo2.Bong.PreDrawViewModel(Bong,vm, weapon, ply)
	local BongTypeData = zgo2.Bong.GetTypeData(Bong:GetBongID())
	vm:SetModel(BongTypeData.vm)
end

function zgo2.Bong.UpdateTexture(Bong)
	zclib.util.LoopedSound(Bong, "zgo2_bong_loop", Bong:GetIsSmoking())

	local now = CurTime()
	local ply = EntGetOwner(Bong)
	if IsValid(ply) and LocalPlayer() == ply then
		if Bong.zgo2_NextVMReset == nil or now > Bong.zgo2_NextVMReset then
			Bong.zgo2_NextVMReset = now + 0.25
			local timerid = "zgo2_bong_"..Bong:EntIndex()
			zclib.Timer.Remove(timerid)
			zclib.Timer.Create(timerid, 1, 1, function()
				if not IsValid(ply) then return end
				if ply.GetViewModel then
					local vm = ply:GetViewModel(0)
					if IsValid(vm) then
						vm:SetMaterial("")
						vm:SetSubMaterial()
					end
				end
			end)
		end
	end

	if Bong.LastCheck == nil or now > (Bong.LastCheck + 1) then
		Bong.LastCheck = now
		Bong.UpdateMaterials = nil
	end

	local WeedID = Bong:GetWeedID()
	if WeedID ~= Bong.LastWeedID then
		Bong.LastWeedID = WeedID
		Bong.UpdateMaterials = nil
	end

	local BongID = Bong:GetBongID()
	if BongID ~= Bong.LastBongID then
		Bong.LastBongID = BongID
		Bong.UpdateMaterials = nil
	end

	if Bong.UpdateMaterials then return end
	Bong.UpdateMaterials = true

	local BongData = zgo2.Bong.GetData(BongID)
	local WeedData = zgo2.Plant.GetData(WeedID)

	zgo2.Bong.RebuildMaterial(BongData)

	zgo2.Bong.ApplyMaterial(Bong,BongData)

	if WeedData then zgo2.Plant.UpdateMaterial(Bong,WeedData,nil,true) end

	if IsValid(ply) and LocalPlayer() == ply and ply.GetViewModel then
		local vm = ply:GetViewModel(0)
		if IsValid(vm) then
			zgo2.Bong.ApplyMaterial(vm, BongData)
			if WeedData then
				zgo2.Plant.UpdateMaterial(vm, WeedData, nil, true)
			end
		end
	end
end

function zgo2.Bong.DrawWorldModel(pl)
	if not IsValid(pl) then return end
	local Bong = PlyGetActiveWeapon(pl)
	if not IsValid(Bong) then return end
	if EntGetClass(Bong) ~= "zgo2_bong" then return end

	zgo2.Bong.UpdateTexture(Bong)
end

local BongDrawWorldModel = zgo2.Bong.DrawWorldModel
zclib.Hook.Remove("PostPlayerDraw", "zgo2.Bong.DrawTexture")
zclib.Hook.Add("PostPlayerDraw", "zgo2.Bong.DrawTexture", function(ply, flags) if flags == 0 then return end BongDrawWorldModel(ply) end)

