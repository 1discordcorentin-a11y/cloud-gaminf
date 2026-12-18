-- oink.industries
-- lua source: addons/mutiny/lua/entities/rprotect_base/cl_init.lua

include( "shared.lua" )
include( "sh_config.lua" )

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local PlyMeta = FindMetaTable("Player")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local EntEyePos = EntMeta.EyePos
local PlyGetEyeTrace = PlyMeta.GetEyeTrace
local IsValid = IsValid
local LocalPlayer = LocalPlayer
local CurTime = CurTime
local FrameNumber = FrameNumber

local eyeCache, eyeCacheFrame

local hudTextCol = Color( 255, 255, 255, 255 )
local hudOutlineCol = Color( 0, 0, 0, 255 )

hook.Add( "HUDPaint", "rprotect_show_repair_cost", function()
	local trace = PlyGetEyeTrace(LocalPlayer())
	local ent = trace.Entity

	if !IsValid( ent ) or ent.Base != "rprotect_base" or ent:GetHP() > 0 then return end
	if !ent.Damageable or !ent.Breakable or ent.FixMode != "manual" then return end
	if EntGetPos(ent):Distance( EntEyePos(LocalPlayer()) ) > ent.ManualFixDistance then return end

	local ss = ScrH() / 1080
	draw.SimpleTextOutlined(
		"Repair for $" .. (ent.ManualFixCost or 0),
		"Trebuchet24",
		ScrW() / 2, ScrH() / 2,
		hudTextCol,
		TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER,
		1 * ss, hudOutlineCol
	)
end )

function ENT:GetTip()
	local str = self:GetDeviceName()
	local owner = self:Getowning_ent()

	if IsValid( owner ) and owner:IsPlayer() then
		str = str .. "\nOwned by: " .. owner:Nick()
	end

	return str
end

function ENT:Think()
	self:SetNextClientThink( CurTime() + 10 )
	return true
end

local offlineCol = Color( 255, 255, 255, 255 )

function ENT:Draw()
	self:DrawModel()

	if !self.Damageable then return end

	local fn = FrameNumber()
	local eye = eyeCache
	if eyeCacheFrame != fn then
		eye = EntEyePos(LocalPlayer())
		eyeCache = eye
		eyeCacheFrame = fn
	end

	local offset = self.healthBarOffset
	if !offset then
		offset = Vector( 0, 0, self:OBBMaxs().z + 5 )
		self.healthBarOffset = offset
	end

	local distSqr = self.healthDrawDistSqr
	if !distSqr then
		distSqr = self.HealthDrawDistance * self.HealthDrawDistance
		self.healthDrawDistSqr = distSqr
		local pad = self.HealthDrawDistance + offset.z
		self.healthCoarseDistSqr = pad * pad
	end

	if VecDistToSqr( eye, EntGetPos(self) ) > self.healthCoarseDistSqr then return end

	local pos = self:LocalToWorld( offset )

	if VecDistToSqr( eye, pos ) > distSqr then return end

	local hp = self:GetHP()

	if !self.drawHealth then
		if hp <= 0 or (hp < self.StartingHealth and PlyGetEyeTrace(LocalPlayer()).Entity == self) then
			self.drawHealth = true
			self.healthAppearTime = CurTime()
			self.lastHealthDraw = CurTime()
		end
	elseif (CurTime() - self.lastHealthDraw) > 2.5 or hp >= self.StartingHealth then
		self.drawHealth = false
	else
		local now = CurTime()
		local ang = (eye - pos):Angle()
			ang:RotateAroundAxis( ang:Up(), 90 )
			ang:RotateAroundAxis( ang:Forward(), 90 )

		local alpha = ((now - self.healthAppearTime) / 0.5) * 255
		local hfrac = math.Clamp( hp / self.StartingHealth, 0, 1 )

		local w, h = 150, 20
		local scale = 0.15

		cam.Start3D2D( pos, ang, scale )

			surface.SetDrawColor( (1 - hfrac) * 255, hfrac * 255, 0, alpha )
			surface.DrawRect(
				-w / 2, -h / 2,
				hfrac * w, h
			)

			surface.SetDrawColor( 255, 255, 255, alpha )
			surface.DrawOutlinedRect(
				-w / 2, -h / 2,
				w, h
			)

			if hfrac <= 0 then
				draw.SimpleText(
					"Offline",
					"Default",
					0, 0,
					offlineCol,
					TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER
				)
			end

		cam.End3D2D()

		self.lastHealthDraw = now
	end
end

