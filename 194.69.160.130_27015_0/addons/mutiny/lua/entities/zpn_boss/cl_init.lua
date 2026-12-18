-- oink.industries
-- lua source: addons/mutiny/lua/entities/zpn_boss/cl_init.lua

include("shared.lua")

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer

function ENT:Initialize()
	zclib.EntityTracker.Add(self)
	self:SetRenderAngles(self:GetAngles())
	self.DefaultAngle = self:GetRenderAngles()

	self.VolumeIsChanging = false

	self.HasLeafEffect = false

	local paths = zpn.config.Boss.MusicPaths
	local count = istable(paths) and table.Count(paths) or 0

	if count > 0 then
		self.MusicID = "zpn_boss_music" .. math.random(1,count)
	end

	self.ClientBorn = RealTime()

	self:NetworkVarNotify("Phase", self.OnPhaseChanged)
end

function ENT:OnPhaseChanged(name, old, new)
	if self.ClientEffectsStopped or self:GetActionState() == 4 then return end
	if new == nil or old == nil then return end
	if new <= old then return end
	if RealTime() < (self.ClientBorn or 0) + 2 then return end

	zpn.Boss.FX.PhaseFlash(self, new)
end

function ENT:DrawTranslucent()
	self:Draw()
end

function ENT:Draw()
	self:DrawModel()

	if zclib.util.InDistance(EntGetPos(LocalPlayer()), EntGetPos(self), 1500) and self:GetActionState() == 2 then
		local targetPos = self:GetTargetPos()

		if targetPos then
			local dir = EntGetPos(self) - targetPos
			local newAngle = dir:Angle()
			newAngle = LerpAngle(FrameTime() * 8, self:GetRenderAngles(), newAngle)
			self:SetRenderAngles(Angle(0, newAngle.y, 0))
		end
	end
end

function ENT:Think()
	if self.ClientEffectsStopped or self:GetActionState() == 4 then
		if not self.ClientEffectsStopped then self:StopClientEffects() end
		self:SetNextClientThink(CurTime() + 1)
		return true
	end

	if self.MusicID then
		self:Music()
	end

	if zpn.config.Boss.Tornado then
		self:Tornado()
	end

	self:PhaseLight()

	self:SetNextClientThink(CurTime())
	return true
end

function ENT:PhaseLight()
	local phase = self:GetPhase() or 1
	if phase < 2 then return end
	if self:GetActionState() == 4 then return end

	local pos = EntGetPos(self)
	if not zclib.util.InDistance(EntGetPos(LocalPlayer()), pos, 3000) then return end

	local dl = DynamicLight(self:EntIndex())
	if not dl then return end

	local enraged = phase >= 3
	local pulse = 0.5 + 0.5 * math.sin(RealTime() * (enraged and 7 or 4))

	dl.Pos = pos + Vector(0, 0, 200)
	dl.r = 255
	dl.g = enraged and 45 or 115
	dl.b = 10
	dl.Brightness = 1.6 + pulse * (enraged and 2.6 or 1.2)
	dl.Decay = 900
	dl.Size = enraged and 900 or 640
	dl.DieTime = CurTime() + 0.15
end

function ENT:Music()
	if self:Music_ShouldPlay() then
		self:Music_Setup()

		if self.Sounds[self.MusicID]:IsPlaying() == false then
			self:Music_FadeIn()
		end
	else
		if self.Sounds and self.Sounds[self.MusicID] and self.Sounds[self.MusicID]:IsPlaying() == true then
			self:Music_FadeOut()
		end
	end
end

function ENT:Tornado()
	zclib.util.LoopedSound(self, "zpn_tornado_sfx", true,1500)

	if zclib.util.InDistance(EntGetPos(LocalPlayer()), EntGetPos(self), 3000) then

		if self.HasLeafEffect == false then
			self.HasLeafEffect = true
			zclib.Effect.ParticleEffectAttach(zpn.Theme.Boss.tornado_effect, PATTACH_POINT_FOLLOW, self, 0)
		end

	else
		if self.HasLeafEffect == true then
			self:StopParticlesNamed(zpn.Theme.Boss.tornado_effect)
			self.HasLeafEffect = false
		end
	end
end

function ENT:Music_ShouldPlay()
	return not self.ClientEffectsStopped and self:GetActionState() ~= 4 and zclib.util.InDistance(EntGetPos(LocalPlayer()), EntGetPos(self), 2000)
end

function ENT:Music_Setup()
	if self.Sounds == nil then
		self.Sounds = {}
	end

	if self.Sounds[self.MusicID] == nil then
		self.Sounds[self.MusicID] = CreateSound(self, self.MusicID)
	end
end

function ENT:Music_FadeIn()
	if self.ClientEffectsStopped then return end
	if self.VolumeIsChanging then return end
	self.VolumeIsChanging = true
	if self.Sounds[self.MusicID] == nil then
		self:Music_Setup()
	end

	self.Sounds[self.MusicID]:Play()
	self.Sounds[self.MusicID]:ChangeVolume(0, 0)
	self.Sounds[self.MusicID]:ChangeVolume(1, 3)

	timer.Simple(3, function()
		if IsValid(self) and not self.ClientEffectsStopped then
			self.VolumeIsChanging = false
		end
	end)
end

function ENT:Music_FadeOut()
	if self.ClientEffectsStopped then return end
	if self.VolumeIsChanging then return end
	self.VolumeIsChanging = true

	if self.Sounds[self.MusicID] == nil then
		self:Music_Setup()
	end

	self.Sounds[self.MusicID]:ChangeVolume(0, 3)

	timer.Simple(3, function()
		if IsValid(self) and not self.ClientEffectsStopped then
			if self:Music_ShouldPlay() == false then
				if self.Sounds[self.MusicID] then
					self.Sounds[self.MusicID]:Stop()
					self.Sounds[self.MusicID] = nil
				end

				self.VolumeIsChanging = false
			else
				self.VolumeIsChanging = false
				self:Music_FadeIn()
			end
		end
	end)
end

function ENT:StopClientEffects()
	self.ClientEffectsStopped = true
	self.HasLeafEffect = false
	self.VolumeIsChanging = false
	if self.StopAndDestroyParticles then
		self:StopAndDestroyParticles()
	else
		self:StopParticles()
	end
	if zpn.Boss.FX.ClearBursts then zpn.Boss.FX.ClearBursts(self) end
	for name, patch in pairs(self.Sounds or {}) do
		patch:Stop()
		self.Sounds[name] = nil
	end
	if self.MusicID then
		self:StopSound(self.MusicID)
	end
	self:StopSound("zpn_tornado_sfx")
	zclib.Timer.Remove("zpn_Boss_WaveDust_" .. self:EntIndex())
	zclib.Timer.Remove("zclib_anim_transition_" .. self:EntIndex())
end

function ENT:OnRemove()
	self:StopClientEffects()
end

