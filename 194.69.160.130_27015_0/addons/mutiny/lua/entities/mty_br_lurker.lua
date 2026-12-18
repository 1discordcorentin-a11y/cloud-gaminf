-- oink.industries
-- lua source: addons/mutiny/lua/entities/mty_br_lurker.lua
AddCSLuaFile()

ENT.Base = "base_nextbot"
ENT.Type = "nextbot"
ENT.PrintName = "the backrooms"
ENT.Spawnable = false
ENT.AdminOnly = true
ENT.PhysgunDisabled = true
ENT.AutomaticFrameAdvance = false

function ENT:SetupDataTables()
	self:NetworkVar("Float", 0, "FadeStart")
	self:NetworkVar("Bool", 0, "Hidden")
	self:NetworkVar("Bool", 1, "Eyes")
	self:NetworkVar("Vector", 0, "PlayerColor")
end

if CLIENT then
	language.Add("mty_br_lurker", "the backrooms")

	local eye = Material("sprites/light_glow02_add")
	local eyeCol = Color(220, 210, 180, 120)
	local eyeDark = Color(220, 210, 180, 220)

	function ENT:Initialize()
		self:SetRenderBounds(Vector(-40, -40, 0), Vector(40, 40, 90))
	end

	function ENT:Draw()
		if self:GetHidden() then return end
		local fade = self:GetFadeStart()
		local alpha = 255
		if fade > 0 then
			alpha = math.Clamp(255 * (1 - (CurTime() - fade) / 0.25), 0, 255)
			if alpha <= 0 then return end
		end
		render.SetBlend(alpha / 255)
		self:DrawModel()
		render.SetBlend(1)
		if self:GetEyes() then
			local lp = LocalPlayer()
			if IsValid(lp) and lp:GetPos():DistToSqr(self:GetPos()) < 1300 * 1300 and self:GetForward():Dot((lp:EyePos() - self:GetPos()):GetNormalized()) > 0.25 then
				local S = MutinyBackrooms and MutinyBackrooms.Client
				local col = (S and S.lightsOff) and eyeDark or eyeCol
				local bone = self:LookupBone("ValveBiped.Bip01_Head1")
				local head = bone and self:GetBonePosition(bone) or (self:GetPos() + Vector(0, 0, 66))
				local right = self:GetAngles():Right()
				local fwd = self:GetAngles():Forward()
				render.SetMaterial(eye)
				render.DrawSprite(head + fwd * 4 + right * 1.6, 3, 3, col)
				render.DrawSprite(head + fwd * 4 - right * 1.6, 3, 3, col)
			end
		end
	end

	return
end

local STEP_SPEED = 200
local RETREAT_SPEED = 340
local RETREAT_AT = 660
local PERSONAL_SPACE = 360
local MODELS = { "models/player/charple.mdl", "models/player/charple.mdl", "models/player/corpse1.mdl", "models/player/skeleton.mdl", "models/player/zombie_classic.mdl" }

function ENT:Anim(act, seqName)
	if self.AnimName == seqName then return end
	self.AnimName = seqName
	local seq = self:SelectWeightedSequence(act)
	if seq < 0 then seq = self:LookupSequence(seqName) end
	if seq >= 0 then
		self:ResetSequence(seq)
		self:SetCycle(0)
	end
end

function ENT:Initialize()
	self:SetModel(MODELS[math.random(#MODELS)])
	self:SetMaterial("models/debug/debugwhite")
	self:SetColor(Color(6, 6, 8, 255))
	self:SetPlayerColor(Vector(0.3, 0.3, 0.3))
	self:DrawShadow(false)
	self:SetRenderMode(RENDERMODE_TRANSALPHA)
	self:SetBloodColor(DONT_BLEED)
	self:SetHealth(1e6)
	self:SetCollisionBounds(Vector(-13, -13, 0), Vector(13, 13, 72))
	self:SetCollisionGroup(COLLISION_GROUP_WEAPON)
	self:AddEFlags(EFL_DONTBLOCKLOS)
	self:SetHidden(true)
	self:SetEyes(true)
	self:SetNoDraw(true)
	self:SetSolid(SOLID_NONE)
	self:SetFadeStart(0)

	self.loco:SetDeathDropHeight(200)
	self.loco:SetDesiredSpeed(0)
	self.loco:SetAcceleration(600)
	self.loco:SetDeceleration(900)
	self.loco:SetStepHeight(18)
	self.loco:SetJumpHeight(0)

	self.State = "parked"
	self.StateStart = CurTime()
	self.Cmd = nil
	self.Target = nil
	self.Stare = 0
	self.LastStare = 0
	self.SeenFor = 0
	self.Steps = 0
	self.StepUntil = 0
	self.NextPerceive = 0
	self.Watched = false
	self.LosLostAt = nil
	self.RetreatDir = nil
	self.NextBreath = 0
	self.Shots = 0
	self.LifeTime = CurTime() + 120
	self:Anim(ACT_MP_STAND_IDLE, "idle_all_01")
end

function ENT:BodyUpdate()
	local vel = self.loco:GetVelocity():Length2D()
	if vel > 5 then
		if vel > 190 then
			self:Anim(ACT_MP_RUN, "run_all")
		else
			self:Anim(ACT_MP_WALK, "walk_all")
		end
		self:BodyMoveXY()
	else
		self:Anim(ACT_MP_STAND_IDLE, "idle_all_01")
		self:FrameAdvance()
	end
end

function ENT:OnInjured(dmg)
	dmg:SetDamage(0)
	self.Shots = self.Shots + 1
	hook.Run("MutinyBackrooms.LurkerShot", self, dmg:GetAttacker())
	return true
end

function ENT:BehaveStart()
end

function ENT:Show()
	self:SetHidden(false)
	self:SetNoDraw(false)
	self:SetSolid(SOLID_BBOX)
	self:SetFadeStart(0)
end

function ENT:Face(pos)
	local dir = pos - self:GetPos()
	dir.z = 0
	if dir:LengthSqr() < 1 then return end
	self:SetAngles(Angle(0, dir:Angle().y, 0))
end

function ENT:FaceAway(pos)
	local dir = self:GetPos() - pos
	dir.z = 0
	if dir:LengthSqr() < 1 then return end
	self:SetAngles(Angle(0, dir:Angle().y, 0))
end

function ENT:Order(order)
	local NPC = MutinyBackrooms.NPC
	if NPC and NPC.CanSpawn and not NPC.CanSpawn(order.pos) then self:Remove() return end
	self.Cmd = order
	self.Target = order.target
	self.Run = MutinyBackrooms.Zone.Run(order.target)
	self.StateStart = CurTime()
	self.Stare = 0
	self.LastStare = CurTime()
	self.StareLimit = math.Rand(1.3, 2.6)
	self.CornerLookLimit = math.Rand(0.65, 1.2)
	self.Steps = 0
	self.LosLostAt = nil
	self:SetPos(order.pos)
	if order.model then
		self:SetModel(order.model)
		self:SetMaterial("")
		self:SetColor(Color(255, 255, 255, 255))
		if order.skin then self:SetSkin(order.skin) end
		if order.color then self:SetPlayerColor(order.color) end
		self:SetEyes(false)
	end
	if order.face == "away" then
		self:FaceAway(order.target and order.target:GetPos() or self:GetPos())
	elseif isvector(order.face) then
		self:Face(self:GetPos() + order.face * 100)
	elseif IsValid(order.target) then
		self:Face(order.target:GetPos())
	end
	self.State = order.kind
	self:Show()
	if order.kind == "corner" and math.random() < 0.35 then
		self:EmitSound("npc/stalker/breathing3.wav", 70, 70, 0.3, CHAN_VOICE)
	elseif not order.silent then
		self:EmitSound("player/footsteps/tile" .. math.random(1, 4) .. ".wav", 68, 90, 0.7, CHAN_STATIC)
	end
	self.LifeTime = CurTime() + (order.ttl or 14) + 8
	hook.Run("MutinyBackrooms.LurkerRevealed", self, order)
end

local function ViewDot(ply, pos)
	local dir = pos - ply:EyePos()
	dir:Normalize()
	return ply:EyeAngles():Forward():Dot(dir)
end

function ENT:CanBeSeenBy(ply)
	local tr = util.TraceLine({ start = ply:EyePos(), endpos = self:GetPos() + Vector(0, 0, 64), mask = MASK_SOLID_BRUSHONLY })
	if not tr.Hit then return true end
	tr = util.TraceLine({ start = ply:EyePos(), endpos = self:GetPos() + Vector(0, 0, 24), mask = MASK_SOLID_BRUSHONLY })
	return not tr.Hit
end

function ENT:Perceive()
	local target = self.Target
	local watchers = 0
	local viewers = MutinyBackrooms.Zone.InsidePlayers()
	self.TargetSees = false
	self.TargetStaring = false
	self.Nearest = nil
	self.NearestDistance = math.huge
	self.PredictedDistance = math.huge
	self.ApproachSpeed = 0
	local pos = self:GetPos()
	for i = 1, #viewers do
		local ply = viewers[i]
		if IsValid(ply) and ply:Alive() then
			local offset = pos - ply:GetPos()
			local dist = offset:Length()
			if dist < self.NearestDistance then
				self.Nearest = ply
				self.NearestDistance = dist
			end
			local speed = dist > 1 and math.max(0, ply:GetVelocity():Dot(offset / dist)) or 0
			self.PredictedDistance = math.min(self.PredictedDistance, dist - speed * 0.45)
			if dist < 1400 then self.ApproachSpeed = math.max(self.ApproachSpeed, speed) end
			local d = ViewDot(ply, pos + Vector(0, 0, 56))
			local thresh = dist > 600 and 0.978 or 0.906
			if d > 0.15 and dist < 2600 then
				if self:CanBeSeenBy(ply) then
					if ply == target then
						self.TargetSees = true
						if d > thresh then self.TargetStaring = true end
					end
					watchers = watchers + 1
				end
			end
		end
	end
	self.Watched = watchers > 0
	self.Viewers = viewers
end

function ENT:Shriek()
	self:EmitSound("npc/headcrab_poison/ph_scream1.wav", 95, 60, 1, CHAN_VOICE)
end

function ENT:Snap()
	if IsValid(self.Target) and MutinyBackrooms.Director then
		MutinyBackrooms.Director.Cue(self.Target, "snap")
	end
end

function ENT:Vanish(snap)
	if self.State == "vanish" then return end
	self.State = "vanish"
	self.StateStart = CurTime()
	self:SetSolid(SOLID_NONE)
	self.loco:SetDesiredSpeed(0)
	self:SetFadeStart(CurTime())
	if snap then self:Snap() end
	hook.Run("MutinyBackrooms.LurkerVanished", self)
end

function ENT:Retreat()
	if self.State == "retreat" or self.State == "vanish" then return end
	self.State = "retreat"
	self.StateStart = CurTime()
	self.LosLostAt = nil
	local target = IsValid(self.Nearest) and self.Nearest or self.Target
	local away = self:GetPos() - (IsValid(target) and target:GetPos() or self:GetPos())
	away.z = 0
	if self.Cmd and isvector(self.Cmd.axis) then
		local axis = self.Cmd.axis
		away = (axis:Dot(away) >= 0) and axis or -axis
	end
	away:Normalize()
	self.RetreatDir = away
	self.RetreatSpeed = RETREAT_SPEED
	self.WasRetreating = true
	self.loco:SetAcceleration(1000)
	self:PlanRetreat()
	self.LastMovePos = self:GetPos()
	self.LastMoveAt = CurTime()
	self:EmitSound("ambient/materials/shuffle1.wav", 60, 100, 0.6, CHAN_STATIC)
	self.NextStep = CurTime() + 0.4
	self.StepLeft = true
end

function ENT:PlanRetreat()
	local NPC = MutinyBackrooms.NPC
	local target = IsValid(self.Nearest) and self.Nearest or self.Target
	self.NextRetreatPlan = CurTime() + 1.1
	self.Waypoints = NPC and NPC.EscapePath(self:GetPos(), target, self.Viewers)
	self.WaypointIndex = 1
	if not self.Waypoints then self.NextRetreatPlan = CurTime() + 0.45 end
end

function ENT:Mutate()
	local target = self.Target
	local run = self.Run
	self:Vanish(false)
	if not IsValid(target) or not self.EverSeen then return end
	timer.Simple(math.Rand(3, 7), function()
		local Zone = MutinyBackrooms.Zone
		if not IsValid(target) or not Zone.IsInside(target) or Zone.Run(target) ~= run then return end
		local NPC = MutinyBackrooms.NPC
		local st = MutinyBackrooms.NPCState[target:SteamID64()]
		local D = MutinyBackrooms.Director
		local ds = D and D.State(target)
		if NPC and st and ds and not IsValid(st.hunter) then NPC.Hunt(target, st, ds, { skipStalk = false }) end
	end)
end

function ENT:BehaveUpdate(interval)
	local now = CurTime()
	local state = self.State
	local target = self.Target

	if now > self.LifeTime then
		if self.Watched and (self.Extended or 0) < 2 then
			self.Extended = (self.Extended or 0) + 1
			self.LifeTime = now + 8
			if self.State ~= "retreat" and self.State ~= "vanish" then self:Retreat() end
		else
			if state == "vanish" or state == "parked" then self:Remove() else self:Vanish(false) self.LifeTime = now + 1 end
		end
		return
	end

	if state == "parked" then
		return
	end

	if state == "vanish" then
		if now - self.StateStart > 0.35 then
			self:Remove()
		end
		return
	end

	if not IsValid(target) or not target:Alive() or not MutinyBackrooms.Zone.IsInside(target) or MutinyBackrooms.Zone.Run(target) ~= self.Run then
		self:Vanish(false)
		return
	end

	if now >= self.NextPerceive then
		self.NextPerceive = now + ((self.NearestDistance or math.huge) < 1000 and 0.1 or 0.2)
		self:Perceive()
	end

	local dist = self:GetPos():Distance(target:GetPos())
	local nearest = math.min(dist, self.NearestDistance or dist)
	local predicted = math.min(nearest, self.PredictedDistance or nearest)
	local dt = math.Clamp(interval or 0, 0, 0.1)
	local order = self.Cmd or {}
	local ttl = order.ttl or 14
	if self.Watched then self.SeenFor = (self.SeenFor or 0) + dt end
	if predicted < PERSONAL_SPACE then
		self:Vanish(false)
		return
	end
	if state ~= "retreat" and (nearest < RETREAT_AT or predicted < RETREAT_AT - 40) then
		self:Retreat()
		return
	end

	if state == "stand" then
		if self.TargetStaring then
			self.Stare = self.Stare + (now - (self.LastStare or now))
		else
			self.Stare = 0
		end
		self.LastStare = now
		if self.Stare >= (self.StareLimit or 1.8) then
			self:Retreat()
			return
		end
		if dist < RETREAT_AT then
			self:Retreat()
			return
		end
		if now - self.StateStart > ttl then
			if self.Watched then
				self:Retreat()
			else
				self:Vanish(false)
			end
			return
		end
		if not self.Watched then
			self:Face(target:GetPos())
			if nearest > RETREAT_AT + 150 and self.Steps < 2 and now - self.StateStart > 1 and self.StepUntil < now - 2.5 then
				self.Steps = self.Steps + 1
				self.StepUntil = now + 0.2
			end
		end
		if self.StepUntil > now and not self.Watched and nearest > RETREAT_AT + 100 then
			self.loco:SetDesiredSpeed(STEP_SPEED)
			self.loco:Approach(target:GetPos(), 1)
		else
			self.loco:SetDesiredSpeed(0)
		end
		return
	end

	if state == "corner" then
		if self.TargetSees then
			self.Stare = self.Stare + (now - (self.LastStare or now))
		else
			self.Stare = 0
		end
		self.LastStare = now
		if self.Stare >= (self.CornerLookLimit or 0.9) or dist < RETREAT_AT or now - self.StateStart > (order.ttl or 10) then
			self:Retreat()
			return
		end
		self.loco:SetDesiredSpeed(0)
		if not self.Watched then self:Face(target:GetPos()) end
		return
	end

	if state == "double" then
		local lit = target:FlashlightIsOn() and self.TargetSees
		if lit then
			self.Stare = self.Stare + (now - (self.LastStare or now))
		else
			self.Stare = 0
		end
		self.LastStare = now
		if dist < RETREAT_AT or self.Stare >= 1 or now - self.StateStart > (order.ttl or 20) then
			self:Retreat()
			return
		end
		self.loco:SetDesiredSpeed(0)
		return
	end

	if state == "beckon" then
		if now - self.StateStart > (order.ttl or 25) then
			if self.Watched then self:Retreat() else self:Vanish(false) end
			return
		end
		self.loco:SetDesiredSpeed(0)
		return
	end

	if state == "companion" then
		local walkTtl = order.ttl or 14
		if not self.Watched then
			self.Unseen = (self.Unseen or 0) + dt
		else
			self.Unseen = 0
			self.EverSeen = true
		end
		self.LastStare = now
		if not self.Watched and (now - self.StateStart > walkTtl or (self.EverSeen and (self.Unseen or 0) > 1.2)) then
			self:Mutate()
			return
		end
		if now - self.StateStart > walkTtl then
			self:Retreat()
			return
		end
		self.loco:SetDesiredSpeed(0)
		if not self.Watched then self:Face(target:GetPos()) end
		return
	end

	if state == "retreat" then
		if now >= (self.NextRetreatPlan or 0) then
			self:PlanRetreat()
		end
		local pursuer = IsValid(self.Nearest) and self.Nearest or target
		local pace = math.max(pursuer:GetRunSpeed(), pursuer:GetVelocity():Length2D())
		self.RetreatSpeed = math.max(RETREAT_SPEED, pace * 1.18 + 70)
		local wps = self.Waypoints
		local goal = nil
		if wps then
			local myPos = self:GetPos()
			while self.WaypointIndex < #wps do
				local wp = wps[self.WaypointIndex]
				if myPos:DistToSqr(wp) > 26 * 26 then break end
				self.WaypointIndex = self.WaypointIndex + 1
			end
			goal = wps[self.WaypointIndex]
		end
		if not goal then
			local away = self:GetPos() - pursuer:GetPos()
			away.z = 0
			if away:LengthSqr() > 1 then
				away:Normalize()
				local d = self.RetreatDir or away
				if d:Dot(away) < 0.2 then d = away end
				self.RetreatDir = d
			end
			goal = self:GetPos() + (self.RetreatDir or Vector(1, 0, 0)) * 200
			local tr = util.TraceHull({ start = self:GetPos() + Vector(0, 0, 4), endpos = goal + Vector(0, 0, 4), mins = Vector(-14, -14, 0), maxs = Vector(14, 14, 70), mask = MASK_PLAYERSOLID, filter = self })
			local NPC = MutinyBackrooms.NPC
			if tr.Hit or tr.StartSolid or (NPC and not NPC.ClearOfPlayers(goal, self.Viewers or {}, PERSONAL_SPACE, 0.4)) then
				self:Vanish(false)
				return
			end
		end
		if now - (self.LastMoveAt or now) > 0.6 then
			if self:GetPos():DistToSqr(self.LastMovePos) < 20 * 20 then
				self:Vanish(false)
				return
			end
			self.LastMovePos = self:GetPos()
			self.LastMoveAt = now
		end
		self.loco:SetDesiredSpeed(self.RetreatSpeed or RETREAT_SPEED)
		self.loco:Approach(goal, 1)
		if order.kind ~= "double" then
			self:Face(target:GetPos())
		end
		if now >= (self.NextStep or 0) and self.loco:GetVelocity():Length2D() > 40 then
			self.NextStep = now + math.Rand(0.3, 0.5)
			self.StepLeft = not self.StepLeft
			self:EmitSound(self.StepLeft and "npc/stalker/stalker_footstep_left1.wav" or "npc/stalker/stalker_footstep_right1.wav", 62, 70, 0.5, CHAN_STATIC)
		end
		if self.Watched then
			self.LosLostAt = nil
		else
			self.LosLostAt = self.LosLostAt or now
		end
		if self.LosLostAt and now - self.LosLostAt > 0.35 then
			self:Vanish(false)
			return
		end
		if now - self.StateStart > 8 and not self.Watched then
			self:Vanish(false)
		elseif now - self.StateStart > 30 then
			self:Vanish(false)
		end
		return
	end
end

function ENT:OnStuck()
	self.loco:ClearStuck()
	if self.State == "retreat" then
		self:PlanRetreat()
		if not self.Waypoints then self:Vanish(false) end
	end
end

function ENT:OnRemove()
	hook.Run("MutinyBackrooms.LurkerRemoved", self)
end

