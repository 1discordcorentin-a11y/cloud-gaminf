-- oink.industries
-- lua source: addons/mutiny/lua/zgo2/dryline/cl_dryline.lua
zgo2 = zgo2 or {}
zgo2.Dryline = zgo2.Dryline or {}
zgo2.Dryline.List = zgo2.Dryline.List or {}

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local AngMeta = FindMetaTable("Angle")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local AngForward = AngMeta.Forward
local AngRight = AngMeta.Right
local AngUp = AngMeta.Up
local IsValid = IsValid
local LocalPlayer = LocalPlayer

function zgo2.Dryline.Initialize(Dryline)
	Dryline:DrawShadow(false)
	Dryline:DestroyShadow()
	timer.Simple(1, function()
		if IsValid(Dryline) then
			Dryline.m_Initialized = true
		end
	end)
end

function zgo2.Dryline.OnRemove(Dryline)
	zgo2.Dryline.RemoveBranchModels(Dryline)

	if IsValid(Dryline.EndPointModel) then
		Dryline.EndPointModel:Remove()
	end
end

function zgo2.Dryline.OnThink(Dryline)
	if zgo2.Dryline.List[Dryline] == nil then
		zgo2.Dryline.List[Dryline] = true
	end
end

net.Receive("zgo2.Dryline.StartPointer", function(len)
	zclib.Debug_Net("zgo2.Dryline.StartPointer", len)
	local Dryline = net.ReadEntity()
	local IsStartPoint = net.ReadBool()
	if not IsValid(Dryline) then return end

	zgo2.Dryline.StartPointer(Dryline,IsStartPoint)
end)

function zgo2.Dryline.StartPointer(Dryline,IsStartPoint)
	zclib.Debug("zgo2.Dryline.StartPointer")

	zclib.PointerSystem.Stop()

	zclib.PointerSystem.Data.Ignore = Dryline

	local title = IsStartPoint and zgo2.language["StartPoint"] or zgo2.language["EndPoint"]

	local function HitCheck()
		if not zclib.PointerSystem.Data.Pos then return end
		if zgo2.config.Dryline.WorldOnly and (zclib.PointerSystem.Data.HitEntity and not zclib.PointerSystem.Data.HitEntity:IsWorld()) then return end
		if not zclib.util.InDistance(IsStartPoint and Dryline:GetEndPoint() or EntGetPos(Dryline), zclib.PointerSystem.Data.Pos, zgo2.config.Dryline.Distance) then return end
		return true
	end

	zclib.PointerSystem.Start(IsStartPoint and Dryline:GetEndPoint() or Dryline, function()

		zclib.PointerSystem.Data.MainColor = zclib.colors[ "green01" ]
		zclib.PointerSystem.Data.ActionName = title
		zclib.PointerSystem.Data.CancelName = zgo2.language["Cancel"]
	end, function()

		if not HitCheck() then
			zclib.vgui.PlaySound("common/warning.wav")
			return
		end

		net.Start("zgo2.Dryline.SetPoint")
		net.WriteEntity(Dryline)
		net.WriteBool(IsStartPoint)
		net.SendToServer()
		zclib.PointerSystem.Stop()

	end, function()

		if HitCheck() then
			zclib.PointerSystem.Data.MainColor = zclib.colors[ "green01" ]
			zclib.PointerSystem.Data.ActionName = title .. "[ ".. DarkRP.formatMoney(math.floor(zgo2.Dryline.GetCost(IsStartPoint and Dryline:GetEndPoint() or EntGetPos(Dryline),zclib.PointerSystem.Data.Pos))) .." ]"
		else
			zclib.PointerSystem.Data.MainColor = zclib.colors[ "red01" ]
		end

		if IsValid(zclib.PointerSystem.Data.PreviewModel) then
			local ang = zclib.PointerSystem.Data.Ang

			zclib.PointerSystem.Data.PreviewModel:SetAngles(ang)
			zclib.PointerSystem.Data.PreviewModel:SetColor(zclib.PointerSystem.Data.MainColor)
			zclib.PointerSystem.Data.PreviewModel:SetPos(zclib.PointerSystem.Data.Pos)
			zclib.PointerSystem.Data.PreviewModel:SetNoDraw(false)
			zclib.PointerSystem.Data.PreviewModel:SetModel("models/zerochain/props_growop2/zgo2_dryline.mdl")
		end
	end, nil, function()

	end)
end

local gravity = Vector(0, 0, -0.05)
local damping = 0.9
function zgo2.Dryline.PreDraw()
	local lp = LocalPlayer()
	if not IsValid(lp) then return end
	local lpPos = EntGetPos(lp)
	local maxDistSqr = (zgo2.config.Dryline.Distance * 2) ^ 2

	for Dryline,_ in pairs(zgo2.Dryline.List) do

        if not IsValid(Dryline) then
			zgo2.Dryline.List[Dryline] = nil
			continue
		end

		if not Dryline.m_Initialized then continue end

		if VecDistToSqr(lpPos, EntGetPos(Dryline)) > maxDistSqr then
			zgo2.Dryline.RemoveBranchModels(Dryline)

			if IsValid(Dryline.EndPointModel) then
				Dryline.EndPointModel:Remove()
			end
			continue
		end

		zgo2.Dryline.Draw(Dryline)
    end
end
zclib.Hook.Remove("PostDrawOpaqueRenderables", "zgo2_Dryline_draw")
zclib.Hook.Add("PostDrawOpaqueRenderables", "zgo2_Dryline_draw", function() zgo2.Dryline.PreDraw() end)

function zgo2.Dryline.RemoveBranchModels(Dryline)
	if Dryline.WeedBranches then
		for k,v in pairs(Dryline.WeedBranches) do
			if v and v.ent then
				v.ent:Remove()
			end
		end
	end
end

local function GetBonePos(ent, boneid)
	if not boneid then return EntGetPos(ent) end
	local pos = ent:GetBonePosition(boneid)

	if pos == EntGetPos(ent) then
		local mat = ent:GetBoneMatrix(boneid)

		if mat then
			pos = mat:GetTranslation()
		end
	end

	return pos
end

local rope_beam = Material("cable/new_cable_lit")
local rope_color = Color(135,105,83)
local VecUnpack = VecMeta.Unpack
local AngSetUnpacked = AngMeta.SetUnpacked
local VecSetUnpacked = VecMeta.SetUnpacked
local math_sin, math_cos, math_rad, math_atan2, math_sqrt, math_deg = math.sin, math.cos, math.rad, math.atan2, math.sqrt, math.deg
local hookAngle = Angle(0, 0, 0)
local branchAngle = Angle(0, 0, 0)
local branchPos = Vector(0, 0, 0)

local function Pitch(ax, ay, az, bx, by, bz)
	local dx, dy, dz = ax - bx, ay - by, az - bz
	local p = math_deg(math_atan2(-dz, math_sqrt(dx * dx + dy * dy)))
	if p < 0 then p = p + 360 end
	return p
end

local function SetHookPitch(ent, boneid, pitch)
	if ent.m_HookPitch == pitch and ent.m_HookBoneSet == boneid then return end
	ent.m_HookPitch = pitch
	ent.m_HookBoneSet = boneid
	AngSetUnpacked(hookAngle, 0, 0, -pitch)
	ent:ManipulateBoneAngles(boneid, hookAngle)
end

function zgo2.Dryline.Draw(Dryline)

	if not IsValid(Dryline) then
		Dryline.LinePoints = nil
		return
	end

	local model = Dryline:GetModel()
	if Dryline.m_BoneModel ~= model then
		Dryline.m_BoneModel = model
		local rb = Dryline:LookupBone("rope_point")
		Dryline.m_RopeBone = rb ~= nil and rb or false
		local hb = Dryline:LookupBone("hook")
		Dryline.m_HookBone = hb ~= nil and hb or false
	end

	local rope_boneid = Dryline.m_RopeBone
	local hook_boneid = Dryline.m_HookBone

	if not rope_boneid then return end
	if not hook_boneid then return end

	local from = GetBonePos(Dryline, rope_boneid)
	local endPoint = Dryline:GetEndPoint()
	local to = endPoint
	if not to then
		Dryline.LinePoints = nil
		return
	end

	local endModel = Dryline.EndPointModel
	if IsValid(endModel) then to = GetBonePos(endModel, rope_boneid) end

	if not to then return end

	Dryline:SetRenderAngles(Dryline:GetWallAngle())

	local fx, fy, fz = VecUnpack(from)
	local tx, ty, tz = VecUnpack(to)
	SetHookPitch(Dryline, hook_boneid, Pitch(fx, fy, fz, tx, ty, tz))

	local pos = EntGetPos(Dryline)
	if Dryline.LastEndPoint ~= endPoint or Dryline.LastPos ~= pos then
		Dryline.LastEndPoint = endPoint
		Dryline.LastPos = pos

		Dryline.BranchLimit = nil
		Dryline.LinePoints = nil
		zgo2.Dryline.RemoveBranchModels(Dryline)
	end

	local Length = zgo2.Dryline.GetBranchLimit(Dryline)

	if Dryline.LinePoints == nil then Dryline.LinePoints = zclib.Rope.Setup(Length, from) end

	local maxDist = zgo2.config.Dryline.Distance
	local dx, dy, dz = fx - tx, fy - ty, fz - tz
	local grav_redcuion = (1 / maxDist) * math.Clamp(maxDist - math_sqrt(dx * dx + dy * dy + dz * dz), 0, maxDist)
	VecSetUnpacked(gravity, 0, 0, -0.3 * grav_redcuion)

	if Dryline.LinePoints and next(Dryline.LinePoints) ~= nil then zclib.Rope.Update(Dryline.LinePoints, from, to, Length, gravity, damping) end

	zclib.Rope.Draw(Dryline.LinePoints, from, to, Length, rope_beam, nil, rope_color,2)

	if not IsValid(endModel) then
		local ent = ClientsideModel("models/zerochain/props_growop2/zgo2_dryline.mdl")

		if IsValid(ent) then
			ent:Spawn()
			Dryline.EndPointModel = ent
		end
	else
		endModel:SetPos(endPoint)
		endModel:SetAngles(Dryline:GetWallEndAngle())

		if fz < tz then
			SetHookPitch(endModel, hook_boneid, Pitch(tx, ty, tz, fx, fy, fz))
		else
			SetHookPitch(endModel, hook_boneid, 0)
		end
	end

	if not Dryline.WeedBranches then return end

	local now = CurTime()
	local points = Dryline.LinePoints
	local index = 1
	for spot, data in pairs(Dryline.WeedBranches) do
		local branch = data.ent
		if not IsValid(branch) then
			local ent = ClientsideModel("models/zerochain/props_growop2/zgo2_weedstick.mdl")
			if not IsValid(ent) then continue end
			ent:Spawn()

			data.ent = ent

			zgo2.Plant.UpdateMaterial(ent,zgo2.Plant.GetData(data.id),nil,data.ent.Dried)
		else
			local rnd = branch.RndRotation
			if rnd == nil then
				rnd = math.random(360)
				branch.RndRotation = rnd
			end

			local wobble = math_sin(now + rnd)
			local ap, ay, ar = wobble * 2, rnd + now, 180 + (2 * wobble)
			AngSetUnpacked(branchAngle, ap, ay, ar)

			local point = points[ spot ]
			if point and point.position then
				local sp, cp = math_sin(math_rad(ap)), math_cos(math_rad(ap))
				local sy, cy = math_sin(math_rad(ay)), math_cos(math_rad(ay))
				local sr, cr = math_sin(math_rad(ar)), math_cos(math_rad(ar))
				local ux, uy, uz = (cr * sp * cy + sr * sy) * 18, (cr * sp * sy - sr * cy) * 18, (cr * cp) * 18
				local px, py, pz = VecUnpack(point.position)
				if spot == 1 or spot == Length then
					local ox, oy, oz = VecUnpack(points[ spot == 1 and spot + 1 or spot - 1 ].position)
					px, py, pz = px + (ox - px) * 0.3, py + (oy - py) * 0.3, pz + (oz - pz) * 0.3
				end
				VecSetUnpacked(branchPos, px + ux, py + uy, pz + uz)
				branch:SetPos(branchPos)
			else
				branch:SetPos(pos)
			end

			branch:SetAngles(branchAngle)

			if zgo2.Dryline.IsDried(Dryline,spot) and not data.ent.Dried then

				data.ent:SetBodygroup(4,1)

				data.ent:SetBodygroup(6,1)
				data.ent:SetBodygroup(7,1)
				data.ent:SetBodygroup(8,1)

				data.ent:SetBodygroup(3,1)

				zclib.Sound.EmitFromPosition(EntGetPos(data.ent),"zgo2_plant_hang")

				data.ent.Dried = true

				zgo2.Plant.UpdateMaterial(ent,zgo2.Plant.GetData(data.id),nil,data.ent.Dried)
			end

			index = index + 1
		end
	end
end

net.Receive("zgo2.Dryline.Update", function(len)
	zclib.Debug_Net("zgo2.Dryline.Update", len)
	local Dryline = net.ReadEntity()
	if not IsValid(Dryline) then return end

	zgo2.Dryline.RemoveBranchModels(Dryline)

	Dryline.WeedBranches = {}
	for i = 1, net.ReadUInt(20) do
		Dryline.WeedBranches[ net.ReadUInt(20) ] = {
			id = net.ReadUInt(20),
			amount = net.ReadUInt(20),
			time = net.ReadUInt(32)
		}
	end
end)

local offset = Vector(0,0,24)
zclib.Hook.Remove("HUDPaint", "zgo2_Dryline_draw")
zclib.Hook.Add("HUDPaint", "zgo2_Dryline_draw", function()
	if next(zgo2.Dryline.List) == nil then return end
	if not zclib.Convar.GetBool("zclib_cl_drawui") then return end
	local lpPos = EntGetPos(LocalPlayer())

	for Dryline,_ in pairs(zgo2.Dryline.List) do

		if not Dryline.WeedBranches then continue end

		for spot, data in pairs(Dryline.WeedBranches) do
			if not IsValid(data.ent) then continue end
			local pos = EntGetPos(data.ent) + offset

			if zclib.util.InDistance(pos, lpPos, 200) then

				local data2D = pos:ToScreen()
				local dur = zgo2.Dryline.GetTime(Dryline, spot)
				local prog = math.Clamp((1 / dur) * (CurTime() - data.time),0,1)

				if prog < 1 then
					cam.Start2D()
						zgo2.util.DrawBar(100 * zclib.wM, 20 * zclib.hM, zclib.Materials.Get("time"), zclib.colors[ "green01" ], data2D.x, data2D.y, prog)
					cam.End2D()
				end
			end
		end
	end
end)

