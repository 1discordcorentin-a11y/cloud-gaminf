-- oink.industries
-- lua source: addons/mutiny/lua/entities/wt_rocketboots_thinker/shared.lua
ENT.Type = "anim"
ENT.Base = "base_entity"

ENT.PrintName		= "The effect for the rocket boots"
ENT.Author			= "Whiterabbit"
ENT.Contact			= "whiterabbit"
ENT.Purpose			= "Rocket boots mother fucker"
ENT.Instructions	= "Spawned via lua."
ENT.Spawnable		= false

ENT.ThinkRate = 1/45
ENT.ThrusterModel = "models/dav0r/thruster.mdl"

local IsValid = IsValid
local CurTime = CurTime
local IN_JUMP = IN_JUMP
local VEC_FALLBACK_UP = Vector(0, 0, 2)
local VEC_DOWN = Vector(0, 0, -1)
local VEC_NOZZLE_OFF = Vector(0, 0, -3)
local PARTICLE_GRAV = Vector(0, 0, -50)
local THRUST_ANG = Angle(-90, 0, 0)
local FIRE_MATS = {"effects/fire_cloud1", "effects/fire_cloud2"}

function ENT:SetupDataTables()
	self:NetworkVar("Entity", 0, "Player")
end

function ENT:Initialize()
	self:SetModel("models/props_c17/suitcase_passenger_physics.mdl")

	if CLIENT then
		self:SetNoDraw(true)
	end
end

if CLIENT then

	function ENT:CreateThrusters()
		if self.Thrusters then return end
		local ply = self:GetPlayer()
		if not IsValid(ply) then return end

		self.Thrusters = {}
		for _, side in ipairs({"L", "R"}) do
			local m = ClientsideModel(self.ThrusterModel, RENDERGROUP_OPAQUE)
			if IsValid(m) then
				m:SetNoDraw(false)
				m:SetModelScale(0.35, 0)
				m.Side = side
				table.insert(self.Thrusters, m)
			end
		end
	end

	local drawn = {}

	hook.Add("PostPlayerDraw", "WT_RocketBoots.Thrusters", function(ply, flags)
		if flags == 0 then return end
		if halo.RenderedEntity() == ply and ply:isCP() then return end
		local ent = drawn[ply]
		if not ent then return end
		if not IsValid(ent) or ent:GetPlayer() ~= ply or not ent.Thrusters then
			drawn[ply] = nil
			return
		end
		ent:UpdateThrusters(ply, true)
		for _, m in ipairs(ent.Thrusters) do
			if IsValid(m) then m:DrawModel() end
		end
	end)

	hook.Add("EntityRemoved", "WT_RocketBoots.Thrusters", function(ent)
		drawn[ent] = nil
	end)

	function ENT:SetThrusterMode(ply, manual)
		for _, m in ipairs(self.Thrusters or {}) do
			if IsValid(m) and m:GetNoDraw() ~= manual then m:SetNoDraw(manual) end
		end
		if manual then
			if drawn[ply] ~= self then drawn[ply] = self end
		elseif drawn[ply] == self then
			drawn[ply] = nil
		end
	end

	function ENT:UpdateThrusters(ply, skipBones)
		ply = ply or self:GetPlayer()
		if not IsValid(ply) or not self.Thrusters then return end

		if not skipBones then ply:SetupBones() end

		local mdl = ply:GetModel()
		if self.FootBoneModel ~= mdl then
			self.FootBoneL = ply:LookupBone("ValveBiped.Bip01_L_Foot")
			self.FootBoneR = ply:LookupBone("ValveBiped.Bip01_R_Foot")
			if self.FootBoneL or self.FootBoneR then
				self.FootBoneModel = mdl
			end
		end

		local plyPos = ply:GetPos()
		THRUST_ANG.y = ply:GetAngles().y

		for _, m in ipairs(self.Thrusters) do
			if not IsValid(m) then continue end
			local bone
			if m.Side == "L" then
				bone = self.FootBoneL
			else
				bone = self.FootBoneR
			end
			local pos, ang
			if bone and bone >= 0 then
				pos, ang = ply:GetBonePosition(bone)
			end
			if not pos or pos == plyPos then
				local right = ply:GetRight()
				local off = (m.Side == "L") and -5 or 5
				pos = plyPos + VEC_FALLBACK_UP + right * off
			end
			pos.z = pos.z - 1
			m:SetPos(pos)
			m:SetAngles(THRUST_ANG)
		end
	end

	function ENT:RemoveThrusters()
		if not self.Thrusters then return end
		for _, m in ipairs(self.Thrusters) do
			if IsValid(m) then m:Remove() end
		end
		self.Thrusters = nil
	end

	function ENT:EmitBoostEffect()
		if not self.Thrusters then return end
		local ply = self:GetPlayer()
		if not IsValid(ply) then return end

		local emitter = ParticleEmitter(self:GetPos())
		if not emitter then return end

		local idx = 0
		local dlBase = self:EntIndex() * 8
		for _, m in ipairs(self.Thrusters) do
			if not IsValid(m) then continue end
			idx = idx + 1

			local pos = m:GetPos() + VEC_NOZZLE_OFF

			for i = 1, 3 do
				local p = emitter:Add(FIRE_MATS[math.random(1, 2)], pos)
				if p then
					p:SetVelocity(VEC_DOWN * math.Rand(140, 240) + VectorRand() * 22)
					p:SetDieTime(0.3)
					p:SetStartAlpha(255)
					p:SetEndAlpha(0)
					p:SetStartSize(math.Rand(8, 12))
					p:SetEndSize(math.Rand(1, 3))
					p:SetRoll(math.Rand(0, 360))
					p:SetRollDelta(math.Rand(-4, 4))
					p:SetColor(255, 180, 60)
					p:SetLighting(false)
					p:SetGravity(PARTICLE_GRAV)
				end
			end

			local s = emitter:Add("particle/particle_smokegrenade", pos)
			if s then
				s:SetVelocity(VEC_DOWN * math.Rand(40, 90) + VectorRand() * 18)
				s:SetDieTime(0.9)
				s:SetStartAlpha(150)
				s:SetEndAlpha(0)
				s:SetStartSize(math.Rand(10, 14))
				s:SetEndSize(math.Rand(26, 38))
				s:SetRoll(math.Rand(0, 360))
				s:SetRollDelta(math.Rand(-1, 1))
				s:SetColor(60, 60, 60)
				s:SetLighting(false)
			end

			local dl = DynamicLight(dlBase + idx)
			if dl then
				dl.pos = pos
				dl.r = 255
				dl.g = 160
				dl.b = 50
				dl.brightness = 2
				dl.Decay = 1000
				dl.Size = 180
				dl.DieTime = CurTime() + 0.1
			end
		end

		emitter:Finish()
	end

end

function ENT:StartThrustSound()
	if SERVER and not self.ThrustSound then
		local ply = self:GetPlayer()
		if not IsValid(ply) then return end
		self.ThrustSound = CreateSound(ply, "WT_RocketBoots.Thrust")
		if self.ThrustSound then
			self.ThrustSound:SetSoundLevel(55)
			self.ThrustSound:PlayEx(0.12, 100)
		end
	end
end

function ENT:StopThrustSound()
	if self.ThrustSound then
		self.ThrustSound:Stop()
		self.ThrustSound = nil
	end
end

function ENT:OnRemove()
	self:StopThrustSound()
	if CLIENT then
		self:RemoveThrusters()
	end
	local ply = self:GetPlayer()
	if IsValid(ply) then
		ply:SetAllowFullRotation(false)
		if SERVER and self.ZoneBlocked then
			ply:SetNW2Bool("wtrb_blocked", false)
		end
	end
end

function ENT:Think()

	local now = CurTime()
	self:NextThink(now + self.ThinkRate)

	local ply = self:GetPlayer()
	if not IsValid(ply) then return true end

	if SERVER then
		if self.Boosting == nil then
			self.Boosting = false
		end

		if not self.NextExpiryCheck or now >= self.NextExpiryCheck then
			self.NextExpiryCheck = now + 0.25
			if not ply:HasWeapon("rocketboots") and now >= (ply._wt_RocketBootsEndTime or 0) then
				ply:RemoveRocketBoots()
				return true
			end
		end

		if WTRB and WTRB.GetBlockReason and (not self.NextZoneCheck or now >= self.NextZoneCheck) then
			self.NextZoneCheck = now + 0.2
			local blocked = WTRB.GetBlockReason(ply, self.ZoneBlocked == "flag")
			if blocked then
				self.LastBlockedAt = now
				if not self.ZoneBlocked then
					ply:SetNW2Bool("wtrb_blocked", true)
					WTRB.NotifyBlocked(ply, blocked)
				end
				self.ZoneBlocked = blocked
			elseif self.ZoneBlocked and now - (self.LastBlockedAt or 0) >= 0.5 then
				self.ZoneBlocked = nil
				ply:SetNW2Bool("wtrb_blocked", false)
				WTRB.NotifyUnblocked(ply)
			end
		end

		local was = self.Boosting
		local onGround = ply:IsOnGround()
		local jumpDown = ply:KeyDown(IN_JUMP)
		local suppressed = self.ZoneBlocked ~= nil

		if not self.Boosting then
			if (not onGround) and jumpDown and not suppressed then
				self.Boosting = true
			end
		else
			if (not jumpDown) or onGround or suppressed then
				self.Boosting = false
			end
		end

		if was ~= self.Boosting then
			self:SetNW2Bool("wt_Boosting", self.Boosting)
			if self.Boosting then
				self:StartThrustSound()
			else
				self:StopThrustSound()
			end
		end

		if not self.LastThink then
			self.LastThink = now
		end
		local Dti = 0
		if now >= self.LastThink + self.ThinkRate then
			local Dt = now - self.LastThink
			Dti = Dt / self.ThinkRate
			self.LastThink = now
		end

		if self.Boosting then
			ply:SetAllowFullRotation(true)
			if Dti > 0 then
				ply:SetVelocity((78 * Dti) * (ply:EyeAngles():Up()))
			end
		else
			if onGround then
				ply:SetAllowFullRotation(false)
			end
		end
	end

	if CLIENT then
		if ply:IsDormant() then return true end
		if not self.Thrusters then
			self:CreateThrusters()
		end
		local isLocal = ply == LocalPlayer()
		self:SetThrusterMode(ply, not isLocal)
		if isLocal then
			self:UpdateThrusters(ply)
		end

		local boosting = self:GetNW2Bool("wt_Boosting", false)
		if not boosting and ply == LocalPlayer() and not ply:GetNW2Bool("wtrb_blocked", false) then
			local vel = ply:GetVelocity()
			boosting = (not ply:IsOnGround()) and ply:KeyDown(IN_JUMP) and vel.z > 30
		end
		if boosting then
			if not isLocal then self:UpdateThrusters(ply, true) end
			self:EmitBoostEffect()
		end
	end

	return true

end

