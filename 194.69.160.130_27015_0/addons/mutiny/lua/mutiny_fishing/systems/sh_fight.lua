-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_fishing/systems/sh_fight.lua
local FT = {
	diffMult  = {common = 1.0,  uncommon = 1.25, rare = 1.55, epic = 1.85, legendary = 2.20, mythic = 2.55},
	zoneWidth = {common = 0.38, uncommon = 0.34, rare = 0.30, epic = 0.26, legendary = 0.23, mythic = 0.20},
	zoneDrift = {common = 0.18, uncommon = 0.26, rare = 0.34, epic = 0.42, legendary = 0.48, mythic = 0.55},
	zoneAmp   = {common = 0.15, uncommon = 0.20, rare = 0.24, epic = 0.27, legendary = 0.29, mythic = 0.30},
	rarityPatterns = {
		common    = {"steady"},
		uncommon  = {"steady", "steady", "burst"},
		rare      = {"steady", "burst", "zigzag"},
		epic      = {"steady", "burst", "zigzag", "dive"},
		legendary = {"burst", "zigzag", "dive", "jump"},
		mythic    = {"burst", "zigzag", "dive", "jump"}
	}
}

FISHING.FightTuning = FT
FISHING.FightPatternIds = {steady = 1, burst = 2, zigzag = 3, dive = 4, jump = 5}
FISHING.FightPatternNames = {"steady", "burst", "zigzag", "dive", "jump"}
FISHING.FightEvent = {Bounce = 1, Splash = 2, Break = 4}

local mathSin = math.sin
local mathMin = math.min
local mathMax = math.max
local mathAbs = math.abs
local mathClamp = math.Clamp
local mathRandom = math.random

function FISHING.FightParams(fishRarity, baitType, isCOTD, cotdDay)
	local bait = FISHING.Baits[baitType]
	local P = {
		speedBonus = bait and bait.speedBonus or 0,
		diffMult = FT.diffMult[fishRarity] or 1.0,
		zoneWidth = FT.zoneWidth[fishRarity] or 0.30,
		zoneDriftSpeed = FT.zoneDrift[fishRarity] or 0.40,
		zoneAmp = FT.zoneAmp[fishRarity] or 0.25,
		decayMult = 1.0
	}

	if isCOTD then
		local curve = FISHING.COTDConfig and FISHING.COTDConfig.difficultyCurve
		local tuning = curve and (curve[cotdDay] or curve[1])
		if tuning then
			P.zoneWidth = tuning.zoneWidth
			P.zoneDriftSpeed = tuning.zoneDriftSpeed
			P.zoneAmp = tuning.zoneAmp
			P.decayMult = tuning.decayMult or 1.0
			P.diffMult = tuning.diffMult or 2.0
		end
		local day = cotdDay or 1
		if day >= 10 then
			P.available = {"burst", "zigzag", "dive", "jump"}
		elseif day >= 5 then
			P.available = {"steady", "burst", "zigzag", "dive"}
		else
			P.available = {"steady", "burst", "zigzag"}
		end
	else
		P.available = FT.rarityPatterns[fishRarity] or {"steady"}
	end

	local dm = P.diffMult
	P.patterns = {
		steady  = {speed = 0.5 + (dm - 1) * 0.25, energy = 0.010, pull = 0.32 + (dm - 1) * 0.10},
		burst   = {speed = 0.9 + (dm - 1) * 0.40, energy = 0.020, pull = 0.48 + (dm - 1) * 0.13},
		zigzag  = {speed = 0.8 + (dm - 1) * 0.35, energy = 0.018, pull = 0.40 + (dm - 1) * 0.10},
		dive    = {speed = 0.7 + (dm - 1) * 0.30, energy = 0.015, pull = 0.44 + (dm - 1) * 0.13},
		jump    = {speed = 1.1 + (dm - 1) * 0.45, energy = 0.025, pull = 0.55 + (dm - 1) * 0.16}
	}
	P.baseTensionSpeed = 0.85 * (1 + P.speedBonus * 0.12)
	P.resistanceMult = 1 + 0.22 * (dm - 1)
	P.progressRate = mathMax(0.14, 0.32 - (dm - 1) * 0.035)
	P.decayRate = (0.018 + (dm - 1) * 0.008) * P.decayMult
	P.breakRate = 0.10 + (dm - 1) * 0.04

	return P
end

function FISHING.FightZoneCenter(phase, amp)
	return 0.5 + mathSin(phase) * amp + mathSin(phase * 0.37 + 1.3) * amp * 0.35
end

function FISHING.FightZoneBounds(center, width)
	local c = mathClamp(center, width / 2 + 0.02, 1 - width / 2 - 0.02)
	return c - width / 2, c + width / 2
end

function FISHING.FightNewState(zonePhase, P)
	local phase = zonePhase or 0
	return {
		simTime = 0,
		catchProgress = 0,
		lineTension = 0.5,
		fishPosition = 0.5,
		fishVelocity = 0,
		fishEnergy = 1,
		fishDirection = 1,
		fishDepth = 0.5,
		fishFightPattern = "steady",
		pullStrength = 0.5,
		pullDirection = 1,
		fishPulling = true,
		zonePhase = phase,
		zoneCenter = FISHING.FightZoneCenter(phase, P and P.zoneAmp or 0.25),
		speedMod = 1
	}
end

function FISHING.FightStep(gs, P, dt, left, right, allowDecay, allowBreak)
	local time = gs.simTime
	local diffMult = P.diffMult
	local patternName = gs.fishFightPattern
	local pattern = P.patterns[patternName] or P.patterns.steady
	local ev = 0

	gs.zonePhase = gs.zonePhase + dt * P.zoneDriftSpeed * gs.speedMod
	gs.zoneCenter = FISHING.FightZoneCenter(gs.zonePhase, P.zoneAmp)

	local targetVelocity = 0
	gs.fishPulling = true

	if patternName == "steady" then
		targetVelocity = mathSin(time * pattern.speed) * 0.5
		gs.pullDirection = gs.fishVelocity > 0 and 1 or -1
		gs.pullStrength = mathAbs(gs.fishVelocity) + 0.3
	elseif patternName == "burst" then
		targetVelocity = gs.fishDirection * pattern.speed
		gs.pullStrength = mathMin(1, gs.pullStrength + dt * 3)
		gs.pullDirection = gs.fishDirection
	elseif patternName == "zigzag" then
		targetVelocity = mathSin(time * pattern.speed * 2) * 0.7
		gs.pullDirection = targetVelocity > 0 and 1 or -1
		gs.pullStrength = mathAbs(targetVelocity) + 0.2
	elseif patternName == "dive" then
		gs.fishDepth = mathMin(1, gs.fishDepth + dt * 0.5)
		targetVelocity = gs.fishDirection * pattern.speed * 0.6
		gs.pullDirection = gs.fishDirection
		gs.pullStrength = 0.7
	elseif patternName == "jump" then
		gs.fishDepth = mathMax(0, gs.fishDepth - dt)
		gs.pullStrength = 1
		gs.pullDirection = gs.fishDirection
		targetVelocity = gs.fishDirection * pattern.speed * 0.8
		if gs.fishDepth <= 0.1 then
			ev = ev + 2
			gs.fishFightPattern = "dive"
		end
	end

	gs.fishVelocity = gs.fishVelocity + (targetVelocity - gs.fishVelocity) * dt * 5
	gs.fishPosition = gs.fishPosition + gs.fishVelocity * dt
	if gs.fishPosition <= 0 or gs.fishPosition >= 1 then
		gs.fishDirection = -gs.fishDirection
		gs.fishPosition = mathClamp(gs.fishPosition, 0, 1)
		ev = ev + 1
	end
	gs.fishDepth = gs.fishDepth + (0.5 - gs.fishDepth) * dt

	local pullEffect = pattern.pull * gs.pullStrength * gs.fishEnergy * (0.7 + diffMult * 0.14)
	pullEffect = mathMin(pullEffect, P.baseTensionSpeed * 0.78)

	local tension = gs.lineTension + pullEffect * gs.pullDirection * dt
	if left and not right then
		tension = tension - P.baseTensionSpeed * P.resistanceMult * dt
	elseif right and not left then
		tension = tension + P.baseTensionSpeed * P.resistanceMult * dt
	end
	tension = mathClamp(tension, 0, 1)
	gs.lineTension = tension
	gs.fishEnergy = mathMax(0.3, gs.fishEnergy - pattern.energy * dt)

	local zStart, zEnd = FISHING.FightZoneBounds(gs.zoneCenter, P.zoneWidth)
	local inZone = tension >= zStart and tension <= zEnd
	if inZone then
		gs.catchProgress = mathMin(1, gs.catchProgress + dt * P.progressRate)
	else
		if allowDecay then
			gs.catchProgress = mathMax(0, gs.catchProgress - dt * P.decayRate)
		end
		if allowBreak and (tension >= 0.985 or tension <= 0.015) and mathRandom() < dt * P.breakRate then
			ev = ev + 4
		end
	end

	gs.simTime = time + dt

	return ev, inZone
end

