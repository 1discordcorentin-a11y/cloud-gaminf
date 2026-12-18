-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_fishing/systems/cl_cotd.lua
FISHING.COTD = FISHING.COTD or {}

local COTD = FISHING.COTD

COTD.State = {
	streak = 0,
	shield = 0,
	shieldProgress = 0,
	bestStreak = 0,
	totalClaims = 0,
	totalPets = 0,
	claimedToday = false,
	species = nil,
	dayKey = 0,
}

function COTD.GetState()
	return COTD.State
end

function COTD.GetSpecies()
	return COTD.State.species
end

function COTD.RequestState()
	net.Start("Fishing:COTDStateRequest")
	net.SendToServer()
end

net.Receive("Fishing:COTDDailyUpdate", function()
	local name = net.ReadString()
	local model = net.ReadString()
	local minW = net.ReadFloat()
	local maxW = net.ReadFloat()
	local scale = net.ReadFloat()
	local baseValue = net.ReadUInt(32)
	local dayKey = net.ReadUInt(32)

	COTD.State.species = name ~= "" and {
		name = name,
		model = model,
		minWeight = minW,
		maxWeight = maxW,
		scale = scale,
		baseValue = baseValue,
	} or nil
	if COTD.State.dayKey ~= dayKey then COTD.State.claimedToday = false end
	COTD.State.dayKey = dayKey

	hook.Run("Fishing.COTD.Updated")
end)

net.Receive("Fishing:COTDStateUpdate", function()
	local s = COTD.State
	s.streak = net.ReadUInt(8)
	s.shield = net.ReadUInt(4)
	s.shieldProgress = net.ReadUInt(8)
	s.bestStreak = net.ReadUInt(8)
	s.totalClaims = net.ReadUInt(32)
	s.totalPets = net.ReadUInt(16)
	s.claimedToday = net.ReadBool()
	local shieldUsedNotice = net.ReadBool()
	local resetNotice = net.ReadBool()
	local name = net.ReadString()
	local model = net.ReadString()
	local minW = net.ReadFloat()
	local maxW = net.ReadFloat()
	local scale = net.ReadFloat()
	local baseValue = net.ReadUInt(32)
	local dayKey = net.ReadUInt(32)

	if name and name ~= "" then
		s.species = {
			name = name,
			model = model,
			minWeight = minW,
			maxWeight = maxW,
			scale = scale,
			baseValue = baseValue,
		}
	else
		s.species = nil
	end
	s.dayKey = dayKey

	if shieldUsedNotice then
		hook.Run("Fishing.COTD.ShieldUsedNotice")
	end
	if resetNotice then
		hook.Run("Fishing.COTD.StreakResetNotice")
	end
	hook.Run("Fishing.COTD.Updated")
end)

hook.Add("InitPostEntity", "Fishing.COTD.RequestState", function()
	timer.Simple(2, function()
		COTD.RequestState()
	end)
end)

