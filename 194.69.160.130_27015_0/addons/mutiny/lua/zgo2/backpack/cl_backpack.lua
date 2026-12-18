-- oink.industries
-- lua source: addons/mutiny/lua/zgo2/backpack/cl_backpack.lua
local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local AngMeta = FindMetaTable("Angle")
local MatrixMeta = FindMetaTable("VMatrix")
local EntGetPos = EntMeta.GetPos
local EntGetAngles = EntMeta.GetAngles
local VecDistToSqr = VecMeta.DistToSqr
local AngForward = AngMeta.Forward
local AngRight = AngMeta.Right
local AngUp = AngMeta.Up
local MatGetAngles = MatrixMeta.GetAngles
local MatGetTranslation = MatrixMeta.GetTranslation
local IsValid = IsValid
local LocalPlayer = LocalPlayer
local CurTime = CurTime

zgo2 = zgo2 or {}
zgo2.Backpack = zgo2.Backpack or {}

if not zgo2.config.Backpack.DrawModel then return end

zclib.CacheModel("models/zerochain/props_growop2/zgo2_backpack.mdl")

local baseAng = Angle(0, 0, 0)

zclib.Hook.Remove("PostPlayerDraw", "zgo2_Backpack_draw")
local backpackCachedLpPos
local backpackNextPosUpdate = 0
local BackpackDraw
zclib.Hook.Add("PostPlayerDraw", "zgo2_Backpack_draw", function(ply,flags)
	if flags == 0 then return end
	if halo.RenderedEntity() == ply and ply:isCP() then return end
	local now = CurTime()
	if now > backpackNextPosUpdate then
		backpackNextPosUpdate = now + 0.1
		local lp = LocalPlayer()
		if IsValid(lp) then backpackCachedLpPos = EntGetPos(lp) end
	end
	BackpackDraw(ply, backpackCachedLpPos)
end)

local function GetBonePos(ent, id)
	local pos, ang = ent:GetBonePosition(id)
	if pos == EntGetPos(ent) then
		local mat = ent:GetBoneMatrix(id)
		if mat then
			pos = MatGetTranslation(mat)
			ang = MatGetAngles(mat)
		end
	end

	pos = pos + AngUp(ang) * 2

	return pos, ang
end

function zgo2.Backpack.Draw(ply, cachedLpPos)
	if not cachedLpPos then return end
	if VecDistToSqr(EntGetPos(ply), cachedLpPos) > 1000000 then
		if IsValid(ply.zgo2_backpack) then ply.zgo2_backpack:Remove() end
		return
	end

	local now = CurTime()
	local nextCheck = ply.zgo2_backpack_nextcheck
	if nextCheck == nil or now > nextCheck then
		ply.zgo2_backpack_nextcheck = now + 0.25
		ply.zgo2_backpack_haswep = ply:HasWeapon("zgo2_backpack")
	end

	if not ply.zgo2_backpack_haswep then
		if IsValid(ply.zgo2_backpack) then ply.zgo2_backpack:Remove() end
		return
	end

	if IsValid(ply.zgo2_backpack) then

		local pos,ang , scale

		local mdl = ply:GetModel()
		if ply.zgo2_backpack_bonemdl ~= mdl then
			ply.zgo2_backpack_bonemdl = mdl
			ply.zgo2_backpack_boneid = ply:LookupBone("ValveBiped.Bip01_Spine4") or false
		end
		local boneid = ply.zgo2_backpack_boneid
		if boneid then
			local p, a = GetBonePos(ply, boneid)
			if p and a then
				pos = p
				ang = a
				ang:RotateAroundAxis(AngRight(ang),-90)
				ang:RotateAroundAxis(AngUp(ang),-90)

				local dat = zgo2.Backpack.Offsets[mdl]
				if not dat then dat = zgo2.Backpack.Offsets["default"] end

				if isvector(dat) then
					pos = pos + AngUp(ang) * dat.y
					pos = pos + AngRight(ang) * dat.x
					pos = pos + AngForward(ang) * dat.z
				else
					scale = dat[3]

					pos = pos + AngUp(ang) * dat[1].y
					pos = pos + AngRight(ang) * dat[1].x
					pos = pos + AngForward(ang) * dat[1].z

					baseAng.p = ang.p
					baseAng.y = ang.y
					baseAng.r = ang.r

					ang:RotateAroundAxis(AngRight(baseAng),dat[2].p)
					ang:RotateAroundAxis(AngUp(baseAng),dat[2].y)
					ang:RotateAroundAxis(AngForward(baseAng),dat[2].r)
				end
			else
				pos = EntGetPos(ply)
				ang = EntGetAngles(ply)
			end
		else
			pos = EntGetPos(ply)
			ang = EntGetAngles(ply)
		end

		ply.zgo2_backpack:SetModelScale(0.8 * (scale or 1))
		ply.zgo2_backpack:SetPos(pos)
		ply.zgo2_backpack:SetAngles(ang)
		ply.zgo2_backpack:DrawModel()
	else
		local ent = ClientsideModel("models/zerochain/props_growop2/zgo2_backpack.mdl")
		if not IsValid(ent) then return end
		ent:Spawn()
		ent:SetNoDraw(true)
		ent:SetPredictable(false)
		ent:DrawShadow(false)
		ent:DestroyShadow()
		ent:SetMoveType(MOVETYPE_NONE)

		ply.zgo2_backpack = ent
	end
end

BackpackDraw = zgo2.Backpack.Draw

gameevent.Listen("player_disconnect")
zclib.Hook.Add("player_disconnect", "zgo2_Backpack_draw", function(data)

	local ply = player.GetBySteamID(data.networkid)
	if IsValid(ply) and IsValid(ply.zgo2_backpack) then
		ply.zgo2_backpack:Remove()
	end
end)

