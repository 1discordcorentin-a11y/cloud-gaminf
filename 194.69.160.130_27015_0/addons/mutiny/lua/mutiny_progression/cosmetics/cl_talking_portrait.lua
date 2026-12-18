-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/cosmetics/cl_talking_portrait.lua
TalkingPortrait = TalkingPortrait or {}

local cache = {}
local function flexIds(ent)
	local key = ent:GetModel() or "?"
	if cache[key] then return cache[key] end
	local map = {}
	for i = 0, (ent:GetFlexNum() or 0) - 1 do
		map[string.lower(ent:GetFlexName(i) or "")] = i
	end
	local ids = {
		jaw = map["jaw_drop"],
		rpart = map["right_part"],
		lpart = map["left_part"],
		llip = map["lower_lip"],
	}
	cache[key] = ids
	return ids
end

local function setIdle(ent)
	local seq = ent:LookupSequence("idle_subtle")
	if seq <= 0 then seq = ent:LookupSequence("idle_all_01") end
	if seq <= 0 then seq = ent:SelectWeightedSequence(ACT_IDLE) end
	if seq and seq > 0 then
		ent:ResetSequence(seq)
		ent:SetCycle(math.Rand(0, 1))
		ent:SetPlaybackRate(1)
	end
end

function TalkingPortrait.Apply(mdl, getSpeaking, angle)
	if not IsValid(mdl) then return end
	mdl:SetAnimated(true)
	local baseY = (angle and angle.y) or 0
	if IsValid(mdl.Entity) then
		mdl.Entity:SetFlexScale(1)
		setIdle(mdl.Entity)
	end
	mdl.mouthW = 0
	mdl.bobW = 0
	function mdl:LayoutEntity(e)
		if not IsValid(e) then return end
		self:RunAnimation()
		local speaking = getSpeaking and getSpeaking() or false
		local mTarget = speaking and (0.12 + 0.88 * math.abs(math.sin(RealTime() * 15))) or 0
		self.mouthW = Lerp(FrameTime() * 14, self.mouthW or 0, mTarget)
		local ids = flexIds(e)
		if ids.jaw then e:SetFlexWeight(ids.jaw, self.mouthW) end
		if ids.rpart then e:SetFlexWeight(ids.rpart, self.mouthW * 0.45) end
		if ids.lpart then e:SetFlexWeight(ids.lpart, self.mouthW * 0.45) end
		if ids.llip then e:SetFlexWeight(ids.llip, self.mouthW * 0.3) end
		local bTarget = speaking and (math.sin(RealTime() * 6.2) * 2.0) or 0
		self.bobW = Lerp(FrameTime() * 7, self.bobW or 0, bTarget)
		e:SetAngles(Angle(0, baseY + self.bobW, 0))
	end
end

