-- oink.industries
-- lua source: addons/mutiny/lua/entities/mty_br_hunter.lua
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
end

if CLIENT then
	language.Add("mty_br_hunter", "the backrooms")

	function ENT:Initialize()
		self:SetRenderBounds(Vector(-40, -40, 0), Vector(40, 40, 80))
	end

	function ENT:Draw()
		if self:GetHidden() then return end
		local fade = self:GetFadeStart()
		local alpha = 255
		if fade > 0 then
			alpha = math.Clamp(255 * (1 - (CurTime() - fade) / 0.4), 0, 255)
			if alpha <= 0 then return end
		end
		render.SetBlend(alpha / 255)
		self:DrawModel()
		render.SetBlend(1)
	end

	return
end

local function NPCConfig()
	return (MutinyBackrooms.Config and MutinyBackrooms.Config.NPC) or {}
end

local function ApproachCap()
	return NPCConfig().ApproachCap or 35
end

local function Aggression(target)
	local Zone = MutinyBackrooms.Zone
	local run = IsValid(target) and Zone and Zone.Run(target)
	return run and run.aggression or 0
end

local function Burst()
	return NPCConfig().Burst or 1.35
end

local function BurstSeconds()
	return NPCConfig().BurstSeconds or 3
end

local function SwipeReach()
	return NPCConfig().SwipeReach or 130
end

local function SwipeTrigger()
	return NPCConfig().SwipeTrigger or 115
end

local function SwipeCooldown(target)
	local cfg = NPCConfig()
	if IsValid(target) then
		local scaled = MutinyBackrooms.Aggro(Aggression(target), "SwipeCooldown")
		if scaled then return scaled end
	end

	return cfg.SwipeCooldown or 0.45
end
local RETREAT_CAP = 5
local COMMIT_RANGE = 700
local BAND_PATIENCE = 15
local FAR_RANGE = 1400
local BREATHE = "npc/fast_zombie/breathe_loop1.wav"

function ENT:Initialize()
	self:SetModel("models/zombie/fast.mdl")
	self:SetColor(Color(110, 110, 125, 255))
	self:SetRenderMode(RENDERMODE_TRANSALPHA)
	self:SetBloodColor(DONT_BLEED)
	self:SetHealth(1e6)
	self:SetCollisionBounds(Vector(-13, -13, 0), Vector(13, 13, 72))
	self:SetCollisionGroup(COLLISION_GROUP_WEAPON)
	self:AddEFlags(EFL_DONTBLOCKLOS)
	self:SetHidden(true)
	self:SetNoDraw(true)
	self:SetFadeStart(0)

	self.loco:SetDeathDropHeight(200)
	self.loco:SetDesiredSpeed(0)
	self.loco:SetAcceleration(1200)
	self.loco:SetDeceleration(1200)
	self.loco:SetStepHeight(18)
	self.loco:SetJumpHeight(0)

	self.State = "idle"
	self.StateStart = CurTime()
	self.Target = nil
	self.Speed = 240
	self.Clock = 45
	self.ClockUsed = 0
	self.ClockTick = nil
	self.Waypoints = nil
	self.WaypointIndex = 1
	self.NextRepath = 0
	self.LastLos = 0
	self.Sees = false
	self.LosLostAt = nil
	self.NextSwipe = 0
	self.Hits = 0
	self.Bullets = 0
	self.LastStagger = 0
	self.NextFoot = 0
	self.NextLunge = 0
	self.LungeUntil = 0
	self.StuckTries = 0
	self.LastStuck = 0
	self.LifeTime = CurTime() + 150
	self.LastBurn = 0
	self.Burned = 0
	self.Committed = false
	self.Breathing = false
	self:SetAct(ACT_IDLE)
end

function ENT:SetAct(act)
	if self.CurAct == act then return end
	self.CurAct = act
	self:StartActivity(act)
end

function ENT:BodyUpdate()
	local speed = self.loco:GetVelocity():Length2D()
	if self.State == "swipe" then
		self:SetAct(ACT_MELEE_ATTACK1)
		self:SetPlaybackRate(1.4)
	elseif speed > 20 then
		self:SetAct(ACT_RUN)
		self:SetPlaybackRate(math.Clamp(speed / 200, 0.8, 1.8))
	else
		self:SetAct(ACT_IDLE)
		self:SetPlaybackRate(1)
	end
	self:FrameAdvance()
end

function ENT:BehaveStart()
end

function ENT:Show()
	self:SetHidden(false)
	self:SetNoDraw(false)
	self:SetFadeStart(0)
end

local VOICE = {
	announce = {
		{ "npc/stalker/stalker_scream1.wav", 85, 100 }, { "npc/stalker/stalker_scream2.wav", 85, 100 }, { "npc/stalker/stalker_scream3.wav", 85, 100 },
		{ "npc/zombie/zombie_alert1.wav", 70, 90 }, { "npc/zombie/zombie_alert2.wav", 70, 90 }, { "npc/zombie/zombie_alert3.wav", 70, 90 },
	},
	chase = {
		{ "npc/fast_zombie/fz_scream1.wav", 85, 105 }, { "npc/zombie/zo_attack1.wav", 90, 110 }, { "npc/zombie/zo_attack2.wav", 60, 80 },
		{ "npc/stalker/stalker_scream4.wav", 75, 95 },
	},
	lunge = {
		{ "npc/fast_zombie/fz_frenzy1.wav", 90, 110 }, { "npc/fast_zombie/fz_scream1.wav", 95, 110 },
	},
	close = {
		{ "npc/fast_zombie/fz_alert_close1.wav", 90, 110 }, { "npc/zombie_poison/pz_alert1.wav", 90, 110 },
	},
	shot = {
		{ "npc/zombie/zombie_pain1.wav", 60, 85 }, { "npc/zombie/zombie_pain2.wav", 60, 85 }, { "npc/zombie/zombie_pain3.wav", 60, 85 },
		{ "npc/zombie/zombie_pain4.wav", 60, 85 }, { "npc/zombie/zombie_pain5.wav", 60, 85 }, { "npc/zombie/zombie_pain6.wav", 60, 85 },
		{ "npc/zombie_poison/pz_warn1.wav", 60, 80 }, { "npc/zombie_poison/pz_warn2.wav", 60, 80 },
	},
	swipe = {
		{ "npc/fast_zombie/fz_frenzy1.wav", 70, 95 }, { "npc/zombie/zo_attack1.wav", 70, 95 }, { "npc/zombie/zo_attack2.wav", 70, 95 },
	},
	retreat = {
		{ "npc/fast_zombie/fz_alert_close1.wav", 70, 90 }, { "npc/zombie/zombie_alert1.wav", 50, 70 }, { "npc/stalker/stalker_alert1b.wav", 80, 100 },
	},
	stalk = {
		{ "npc/zombie/zombie_voice_idle1.wav", 60, 80 }, { "npc/zombie/zombie_voice_idle3.wav", 60, 80 }, { "npc/zombie/zombie_voice_idle6.wav", 60, 80 },
		{ "npc/zombie/moan_loop1.wav", 60, 80 },
	},
}

function ENT:Voice(slot, level)
	local now = CurTime()
	if now < (self.NextVoice or 0) and slot ~= "announce" and slot ~= "retreat" then return end
	local pool = VOICE[slot]
	if not pool then return end
	local pick = pool[math.random(#pool)]
	local last = self.LastVoice or {}
	if #pool > 1 and last[slot] == pick then
		pick = pool[(table.KeyFromValue(pool, pick) % #pool) + 1]
	end
	last[slot] = pick
	self.LastVoice = last
	self.NextVoice = now + math.Rand(1.5, 2.5)
	self:EmitSound(pick[1], level or 95, math.random(pick[2], pick[3]), 1, CHAN_VOICE)
end

function ENT:UpdateTargetProfile()
	local target = self.Target
	if not IsValid(target) then return end
	local level = Aggression(target)
	local cfg = NPCConfig()
	local mult = MutinyBackrooms.Aggro(level, "HunterSpeedMult") or cfg.HunterSpeedMult or 1.08
	self.Speed = math.max(150, target:GetRunSpeed()) * mult
	self.HitDamage = MutinyBackrooms.Aggro(level, "SwipeDamage") or cfg.SwipeDamage or 40
	if self.ProfileTarget ~= target then
		self.ProfileTarget = target
		local D = MutinyBackrooms.Director
		local ds = D and D.State(target)
		self.Clock = MutinyBackrooms.Aggro(level, "HuntClock") or ((ds and ds.mood == "trickster") and cfg.HuntClockTrickster or cfg.HuntClock or 45)
		self.TargetRun = MutinyBackrooms.Zone.Run(target)
	end
end

function ENT:Hunt(target, opts)
	opts = opts or {}
	self.Target = target
	self:UpdateTargetProfile()
	self.Clock = opts.clock or self.Clock
	self.LastKnownPos = target:GetPos()
	self.LastKnownAt = CurTime()
	self.State = "announce"
	self.StateStart = CurTime()
	self.AnnounceFor = math.Rand(0.8, 1.5)
	self.LifeTime = CurTime() + 180
	self.Committed = false
	self.SkipStalk = opts.skipStalk == true
	self:Show()
	self:Voice("announce", self.SkipStalk and 95 or 82)
	hook.Run("MutinyBackrooms.HunterAnnounce", self, target)
end

function ENT:RoomCross(fromPos, toPos)
	self.State = "roomcross"
	self.StateStart = CurTime()
	self.Speed = 300
	self.LifeTime = CurTime() + 20
	self:SetPos(fromPos)
	self:Show()
	self:EmitSound("npc/fast_zombie/wake1.wav", 85, 80, 1, CHAN_VOICE)
	local Nav = MutinyBackrooms.Nav
	self.Waypoints = Nav and Nav.FindPath(fromPos, toPos, 2500, false)
	self.WaypointIndex = 1
end

function ENT:OnInjured(dmg)
	dmg:SetDamage(0)
	local now = CurTime()
	local attacker = dmg:GetAttacker()
	local T = MutinyBackrooms.Config.NPC
	if self.State == "chase" or self.State == "swipe" or self.State == "approach" then
		if IsValid(attacker) and attacker:IsPlayer() and attacker ~= self.Target then
			local Zone = MutinyBackrooms.Zone
			local st = MutinyBackrooms.NPCState and MutinyBackrooms.NPCState[attacker:SteamID64()]
			if Zone and Zone.IsInside(attacker) and attacker:Alive() and (not st or not IsValid(st.hunter) or st.hunter == self) and attacker:GetPos():DistToSqr(self:GetPos()) < 800 * 800 then
				local old = self.Target
				self.Target = attacker
				self.Claimant = attacker
				self:UpdateTargetProfile()
				self.LastKnownPos = attacker:GetPos()
				self.LastKnownAt = now
				self.Waypoints = nil
				self.NextRepath = 0
				self.LastLos = 0
				if self.State == "swipe" then self.State = "chase" self.NextSwipe = now + 0.35 end
				self.Hits = 0
				hook.Run("MutinyBackrooms.HunterRetarget", self, old, attacker)
			end
		end
		if now - self.LastStagger > 1.2 then
			self.LastStagger = now
			self.StaggerUntil = now + 0.35
			if self.Burned < T.BulletBurnCap then
				self.Burned = self.Burned + T.BulletBurn
				self.ClockUsed = self.ClockUsed + T.BulletBurn
			end
			self.Bullets = self.Bullets + 1
			self:Voice("shot", 85)
			self:EmitSound("physics/flesh/flesh_impact_hard" .. math.random(1, 6) .. ".wav", 75, 100, 1, CHAN_STATIC)
		end
	end
	hook.Run("MutinyBackrooms.HunterShot", self, attacker)
	return true
end

function ENT:CanSee(ply, lit)
	local myPos = self:GetPos() + Vector(0, 0, 40)
	local dist = myPos:Distance(ply:EyePos())
	local maxRange = lit and 2500 or 2200
	if dist > maxRange then return false end
	if not self.Committed and dist > 500 then
		local dir = ply:EyePos() - myPos
		dir:Normalize()
		if self:GetForward():Dot(dir) < 0.26 then return false end
	end
	local tr = util.TraceLine({ start = myPos, endpos = ply:EyePos(), mask = MASK_SOLID_BRUSHONLY })
	return not tr.Hit
end

function ENT:UpdateLos(target)
	local now = CurTime()
	if now - self.LastLos < 0.25 then return end
	self.LastLos = now
	self.Sees = self:CanSee(target, target:FlashlightIsOn())
	if self.Sees then
		self.LosLostAt = nil
		self.LastKnownPos = target:GetPos()
		self.LastKnownAt = now
	elseif not self.LosLostAt then
		self.LosLostAt = now
	end
	local ds = MutinyBackrooms.Director and MutinyBackrooms.Director.State(target)
	local heard = target:GetVelocity():Length2D() > (NPCConfig().StillSpeed or 60) or (ds and ds.noise >= 3)
	if not self.Sees and heard and self:GetPos():DistToSqr(target:GetPos()) < 1500 * 1500 then
		self.LastKnownPos = target:GetPos()
		self.LastKnownAt = now
	end
end

function ENT:PursuitGoal(target)
	if not self.Sees then return self.LastKnownPos end
	local pos = target:GetPos()
	local lead = math.Clamp(self:GetPos():Distance(pos) / math.max(1, self.Speed) * 0.25, 0.15, 0.65)
	local velocity = target:GetVelocity()
	velocity.z = 0
	if velocity:Length2D() < 60 then return pos end
	local goal = pos + velocity * lead
	local tr = util.TraceHull({ start = pos + Vector(0, 0, 4), endpos = goal + Vector(0, 0, 4), mins = Vector(-14, -14, 0), maxs = Vector(14, 14, 70), mask = MASK_PLAYERSOLID_BRUSHONLY })
	if tr.Hit or tr.StartSolid then return pos end
	local Nav = MutinyBackrooms.Nav
	local snapped = Nav and Nav.SnapPos(goal, 1)
	return snapped or pos
end

function ENT:Repath(goal)
	local Nav = MutinyBackrooms.Nav
	local path = Nav and Nav.FindPath(self:GetPos(), goal, 2500, false)
	if path and #path > 0 then
		self.Waypoints = path
		self.WaypointIndex = 1
		if #path > 1 and self:GetPos():DistToSqr(path[1]) < 26 * 26 then
			self.WaypointIndex = 2
		end
	else
		self.Waypoints = nil
	end
end

function ENT:FollowPath(speed, fallback)
	local goal = nil
	local wps = self.Waypoints
	if wps then
		local myPos = self:GetPos()
		while self.WaypointIndex < #wps do
			local wp = wps[self.WaypointIndex]
			local dx, dy = wp.x - myPos.x, wp.y - myPos.y
			if dx * dx + dy * dy > 26 * 26 then break end
			self.WaypointIndex = self.WaypointIndex + 1
		end
		goal = wps[self.WaypointIndex]
		if goal and self.WaypointIndex >= #wps and fallback and goal:DistToSqr(fallback) < 200 * 200 then
			goal = fallback
		end
	end
	goal = goal or fallback
	if not goal then return false end
	self.loco:SetDesiredSpeed(speed)
	if self:GetPos():DistToSqr(goal) < 24 * 24 then self.loco:SetDesiredSpeed(0) return false end
	self.loco:Approach(goal, 1)
	self.loco:FaceTowards(goal)
	return true
end

function ENT:Footsteps(now)
	if self.loco:GetVelocity():Length2D() < 40 then return end
	if now < self.NextFoot then return end
	self.NextFoot = now + 0.28
	self:EmitSound("physics/plaster/drywall_footstep" .. math.random(1, 4) .. ".wav", 80, math.random(88, 100), 1, CHAN_STATIC)
end

function ENT:StartBreathing(pitch)
	if self.Breathing then return end
	self.Breathing = true
	self:EmitSound(BREATHE, 85, pitch or 70, 1, CHAN_STATIC)
end

function ENT:StopBreathing()
	if not self.Breathing then return end
	self.Breathing = false
	self:StopSound(BREATHE)
end

function ENT:Lunge(now)
	self.LungeUntil = now + BurstSeconds()
	self.NextLunge = now + 6
	self:Voice("lunge", 100)
end

function ENT:Swipe(target, now)
	self.State = "swipe"
	self.StateStart = now
	self.SwipeTarget = target
	self:Voice("swipe", 95)
end

function ENT:ResolveSwipe(now)
	local target = self.SwipeTarget
	self.NextSwipe = now + SwipeCooldown(target)
	self.State = "chase"
	self.StateStart = now
	local Zone = MutinyBackrooms.Zone
	if not IsValid(target) or not target:Alive() or target ~= self.Target or not Zone or not Zone.IsInside(target) or Zone.Run(target) ~= self.TargetRun then return end
	local dist = self:GetPos():Distance(target:GetPos())
	local tr = util.TraceLine({ start = self:GetPos() + Vector(0, 0, 40), endpos = target:GetPos() + Vector(0, 0, 40), mask = MASK_SOLID, filter = self })
	if dist <= SwipeReach() and (not tr.Hit or tr.Entity == target) then
		local dmg = DamageInfo()
		dmg:SetAttacker(self)
		dmg:SetInflictor(self)
		dmg:SetDamage(self.HitDamage or NPCConfig().SwipeDamage or 40)
		dmg:SetDamageType(DMG_SLASH)
		dmg:SetDamagePosition(self:GetPos())
		target:TakeDamageInfo(dmg)
		target:ViewPunch(Angle(-7, math.Rand(-5, 5), math.Rand(-4, 4)))
		self:EmitSound("npc/zombie/claw_strike" .. math.random(1, 3) .. ".wav", 90, 100, 1, CHAN_WEAPON)
		self.Hits = self.Hits + 1
		local D = MutinyBackrooms.Director
		if D then D.Cue(target, "snap") end
		hook.Run("MutinyBackrooms.HunterHit", self, target)
	else
		self:EmitSound("npc/zombie/claw_miss" .. math.random(1, 2) .. ".wav", 80, 100, 1, CHAN_WEAPON)
	end
end

function ENT:Retreat()
	if self.State == "retreat" or self.State == "fade" then return end
	self:StopBreathing()
	self.State = "retreat"
	self.StateStart = CurTime()
	self:Voice("retreat", 85)
	local Zone = MutinyBackrooms.Zone
	local viewers = Zone and Zone.InsidePlayers() or {}
	local NPC = MutinyBackrooms.NPC
	self.Waypoints = NPC and NPC.EscapePath(self:GetPos(), self.Target, viewers)
	self.WaypointIndex = 1
	hook.Run("MutinyBackrooms.HunterRetreat", self, self.Target, self.Bullets)
	if not self.Waypoints then
		self.loco:SetDesiredSpeed(0)
		self:SetSolid(SOLID_NONE)
		self:SetFadeStart(CurTime())
		self.State = "fade"
		self.StateStart = CurTime()
	end
end

function ENT:EnterChase(now)
	self.State = "chase"
	self.StateStart = now
	self.ClockTick = now
	self.ClockUsed = 0
	self.Committed = true
	self.SeenSince = self.Sees and now or nil
	self.Regained = false
	self.NextChaseVoice = now + math.Rand(5, 8)
	self.CloseBarked = false
	self:StopBreathing()
	self:StartBreathing(80)
	self:Voice("chase", 100)
	self:Lunge(now)
	hook.Run("MutinyBackrooms.HunterCommit", self, self.Target)
end

function ENT:BehaveUpdate(interval)
	local now = CurTime()
	local state = self.State

	if now > self.LifeTime then
		self:Remove()
		return
	end

	if state == "idle" then return end

	if state == "roomcross" then
		self:Footsteps(now)
		local wps = self.Waypoints
		local done = not wps or self.WaypointIndex >= #wps and self:GetPos():DistToSqr(wps[#wps]) < 40 * 40
		if done or now - self.StateStart > 6 then
			self:SetFadeStart(now)
			self.State = "fade"
			self.StateStart = now
			return
		end
		self:FollowPath(self.Speed, nil)
		return
	end

	if state == "fade" then
		self.loco:SetDesiredSpeed(0)
		if now - self.StateStart > 0.45 then self:Remove() end
		return
	end

	if state == "retreat" then
		self:Footsteps(now)
		self:FollowPath(self.Speed, nil)
		local seen = false
		local Zone = MutinyBackrooms.Zone
		if now - (self.LastLos or 0) > 0.3 then
			self.LastLos = now
			for _, ply in ipairs(Zone and Zone.InsidePlayers() or {}) do
				local tr = util.TraceLine({ start = ply:EyePos(), endpos = self:GetPos() + Vector(0, 0, 40), mask = MASK_SOLID_BRUSHONLY })
				if not tr.Hit then seen = true break end
			end
			self.RetreatSeen = seen
		end
		if (now - self.StateStart > 1 and not self.RetreatSeen) or now - self.StateStart > RETREAT_CAP then
			self:SetFadeStart(now)
			self.State = "fade"
			self.StateStart = now
		end
		return
	end

	local target = self.Target
	local Zone = MutinyBackrooms.Zone
	local valid = IsValid(target) and target:Alive() and Zone and Zone.IsInside(target) and Zone.Run(target) == self.TargetRun
	if not valid then
		self:Retreat()
		return
	end

	if self.StaggerUntil and now < self.StaggerUntil then
		self.loco:SetDesiredSpeed(0)
		return
	end

	self:UpdateLos(target)
	self:UpdateTargetProfile()
	local dist = self:GetPos():Distance(target:GetPos())

	if state == "announce" then
		self.loco:SetDesiredSpeed(0)
		self:FaceTarget(target)
		if now - self.StateStart > self.AnnounceFor then
			if self.SkipStalk then
				self:EnterChase(now)
				return
			end
			self.State = "approach"
			self.StateStart = now
			self.InBandSince = nil
			self.NextMoan = now + math.Rand(7, 12)
		end
		return
	end

	if state == "approach" then
		local goal = self:PursuitGoal(target)
		if now >= self.NextRepath then
			self.NextRepath = now + 0.65
			if goal then self:Repath(goal) end
		end
		local far = dist > FAR_RANGE
		self:FollowPath(far and self.Speed * 0.75 or self.Speed, goal)
		self:Footsteps(now)
		if now >= (self.NextMoan or 0) then
			self.NextMoan = now + math.Rand(10, 17)
			self:Voice("stalk", far and 82 or 72)
		end
		if dist < COMMIT_RANGE then
			if self.Sees then
				self:EnterChase(now)
				return
			end
			self.InBandSince = self.InBandSince or now
			if now - self.InBandSince > BAND_PATIENCE then
				self:EnterChase(now)
				return
			end
		else
			self.InBandSince = nil
		end
		if now - self.StateStart > ApproachCap() then
			self:Retreat()
		end
		return
	end

	if state == "chase" then
		local dt = now - (self.ClockTick or now)
		self.ClockTick = now
		self.ClockUsed = self.ClockUsed + dt
		if self.ClockUsed >= self.Clock then
			self:Retreat()
			return
		end
		if not self.Sees and now - (self.LastKnownAt or now) > (Aggression(target) > 0 and 18 or 10) then
			self:Retreat()
			return
		end
		local goal = self:PursuitGoal(target)
		if now >= self.NextRepath then
			self.NextRepath = now + 0.4
			if goal then self:Repath(goal) end
		end
		if self.Sees then
			self.SeenSince = self.SeenSince or now
			if self.Regained then
				self.Regained = false
				self:Lunge(now)
			elseif now - self.SeenSince >= 1 and now >= (self.NextLunge or 0) then
				self:Lunge(now)
			end
		else
			self.SeenSince = nil
			self.Regained = true
		end
		if now >= (self.NextChaseVoice or 0) then
			self.NextChaseVoice = now + math.Rand(5, 8)
			self:Voice("chase", 100)
		end
		if not self.CloseBarked and dist < 250 then
			self.CloseBarked = true
			self:Voice("close", 100)
		end
		local speed = self.Speed
		if now < (self.LungeUntil or 0) then speed = speed * Burst() end
		self:FollowPath(speed, goal)
		self:Footsteps(now)
		if dist <= SwipeTrigger() and now >= self.NextSwipe then
			self:Swipe(target, now)
		end
		return
	end

	if state == "swipe" then
		local t = self.SwipeTarget
		if not IsValid(t) then
			self:ResolveSwipe(now)
			return
		end
		if now >= self.NextRepath then
			self.NextRepath = now + 0.2
			self:Repath(t:GetPos())
		end
		self:FollowPath(self.Speed * (Aggression(t) > 0 and 1 or 0.8), t:GetPos())
		self:FaceTarget(t)
		if now - self.StateStart >= 0.35 then
			self:ResolveSwipe(now)
		end
		return
	end
end

function ENT:FaceTarget(target)
	local dir = target:GetPos() - self:GetPos()
	dir.z = 0
	if dir:LengthSqr() > 1 then
		self:SetAngles(Angle(0, dir:Angle().y, 0))
	end
end

function ENT:OnStuck()
	local now = CurTime()
	if now - self.LastStuck > 10 then self.StuckTries = 0 end
	self.LastStuck = now
	self.StuckTries = self.StuckTries + 1
	self.loco:ClearStuck()
	self.Waypoints = nil
	self.NextRepath = 0
	if self.StuckTries >= 3 then
		if self.State == "retreat" or self.State == "roomcross" then
			self:SetFadeStart(now)
			self.State = "fade"
			self.StateStart = now
		else
			self:Retreat()
		end
	end
end

function ENT:OnRemove()
	self:StopSound(BREATHE)
	hook.Run("MutinyBackrooms.HunterRemoved", self)
end

