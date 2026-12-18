-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_fishing/ui/minigame.lua
local C = FISHING.Colors
local S = FISHING.Scale
local jf = FISHING.Font

local gradient = Material("gui/gradient")
local centerGradient = Material("gui/center_gradient")
local plateWash = Color(255, 255, 255, 255)
local plateBg = Color(13, 13, 13, 225)

local band = bit.band
local mathClamp = math.Clamp
local mathAbs = math.abs
local mathExp = math.exp

local RING = 1024
local MAX_REPLAY = 128
local TICK = engine.TickInterval()
local PATTERN_NAMES = FISHING.FightPatternNames

local activeFrame = nil
local activeState = nil
local activeHist = nil

for _, pnl in ipairs(vgui.GetWorldPanel():GetChildren()) do
	if IsValid(pnl) and (pnl.FishingFightFrame or (pnl:GetWide() == S(840) and pnl:GetTall() == S(620) and rawget(pnl:GetTable(), "OnKeyCodePressed") ~= nil)) then
		pnl:OnKeyCodePressed(KEY_ESCAPE)
		if IsValid(pnl) then pnl:Remove() end
	end
end
hook.Remove("CreateMove", "zz_Fishing.Fight.Input")
timer.Remove("FishingBubbles")

FISHING.FightOpen = false

local function GlassPlate(x, y, w, h, accent, radius, barH)
	x, y, w, h = math.floor(x), math.floor(y), math.floor(w), math.floor(h)
	radius = radius or S(10)
	barH = barH or math.max(2, S(3))

	local a = (accent.a or 255) / 255

	plateWash.r, plateWash.g, plateWash.b = accent.r, accent.g, accent.b
	plateWash.a = 76 * a
	surface.SetDrawColor(plateWash)
	surface.SetMaterial(gradient)
	surface.DrawTexturedRectRotated(x + w * 0.5, y + h * 0.5, h, w, 90)

	plateBg.a = 225 * a
	draw.RoundedBoxEx(radius, x, y, w, h, plateBg, true, true, false, false)

	surface.SetDrawColor(accent.r, accent.g, accent.b, 255 * a)
	surface.DrawRect(x, y + h - barH, w, barH)
end

local SHADE = Color(0, 0, 0, 120)
local LABEL = Color(235, 240, 245, 210)
local HINT = Color(196, 204, 214)
local glowWhite = Color(255, 255, 255, 0)
local HOOK_SHAPE = {{0, -1}, {0, 0.5}, {-0.6, 1.2}, {-1, 0.6}, {-0.6, 0.1}}
local segShadow = {{u = 0, v = 0}, {u = 0, v = 0}, {u = 0, v = 0}, {u = 0, v = 0}}
local segLine = {{u = 0, v = 0}, {u = 0, v = 0}, {u = 0, v = 0}, {u = 0, v = 0}}

local function SetQuad(q, x1, y1, x2, y2, nx, ny, o)
	q[1].x, q[1].y = x1 - nx + o, y1 - ny + o
	q[2].x, q[2].y = x2 - nx + o, y2 - ny + o
	q[3].x, q[3].y = x2 + nx + o, y2 + ny + o
	q[4].x, q[4].y = x1 + nx + o, y1 + ny + o
end

local function DrawThickSeg(x1, y1, x2, y2, thick, alpha)
	local dx, dy = x2 - x1, y2 - y1
	local len = math.sqrt(dx * dx + dy * dy)
	if len < 0.01 then return end
	local nx, ny = -dy / len * thick * 0.5, dx / len * thick * 0.5
	draw.NoTexture()
	surface.SetDrawColor(0, 0, 0, alpha * 0.5)
	SetQuad(segShadow, x1, y1, x2, y2, nx, ny, 1)
	surface.DrawPoly(segShadow)
	surface.SetDrawColor(248, 250, 255, alpha)
	SetQuad(segLine, x1, y1, x2, y2, nx, ny, 0)
	surface.DrawPoly(segLine)
end

local function DrawHook(hx, hy, s, ox, oy, thick, alpha)
	for i = 1, 4 do
		local a, b = HOOK_SHAPE[i], HOOK_SHAPE[i + 1]
		DrawThickSeg(hx + s * a[1] + ox, hy + s * a[2] + oy, hx + s * b[1] + ox, hy + s * b[2] + oy, thick, alpha)
	end
end

local function DecayOffset(v, dt)
	if v == 0 then return 0 end
	local tau = mathClamp(mathAbs(v) * 1.5, 0.08, 0.35)
	local nv = v * mathExp(-dt / tau)
	if mathAbs(nv) < 0.0005 then return 0 end
	return nv
end

local function Adopt(gs, pkt)
	gs.simTime = pkt.simTime
	gs.lineTension = pkt.lineTension
	gs.catchProgress = pkt.catchProgress
	gs.fishPosition = pkt.fishPosition
	gs.fishVelocity = pkt.fishVelocity
	gs.fishDepth = pkt.fishDepth
	gs.fishEnergy = pkt.fishEnergy
	gs.pullStrength = pkt.pullStrength
	gs.zonePhase = pkt.zonePhase
	gs.speedMod = pkt.speedMod
	gs.fishFightPattern = pkt.pattern
	gs.fishDirection = pkt.fishDirection
	gs.pullDirection = pkt.pullDirection
end

local function Reconcile(gs, hist, stamp, pkt, stale)
	local h = hist[stamp % RING]
	local known = h and h.stamp == stamp
	if not known and not stale and (gs.synced or CurTime() - gs.openedAt <= 0.5) then return false end

	local shownTension = gs.lineTension - gs.offTension
	local shownProgress = gs.catchProgress - gs.offProgress
	local shownFishPos = gs.fishPosition - gs.offFishPos
	local shownDepth = gs.fishDepth - gs.offDepth
	local shownPhase = gs.zonePhase - gs.offPhase

	Adopt(gs, pkt)

	local P = gs.P
	local latest = gs.latestStamp
	local n = (known and latest) and ((latest - stamp) % 65536) or 0
	if n > MAX_REPLAY then n = 0 end

	local m = stamp
	for _ = 1, n do
		m = (m + 1) % 65536
		local e = hist[m % RING]
		local left, right
		if e.stamp == m then
			left, right = e.left, e.right
		else
			left, right = gs.leftClicking, gs.rightClicking
		end
		FISHING.FightStep(gs, P, TICK, left, right, true, false)
	end

	if known and gs.frac > 0 then
		FISHING.FightStep(gs, P, math.min(gs.frac, TICK), gs.leftClicking, gs.rightClicking, true, false)
	end

	gs.offTension = gs.lineTension - shownTension
	gs.offProgress = gs.catchProgress - shownProgress
	gs.offFishPos = gs.fishPosition - shownFishPos
	gs.offDepth = gs.fishDepth - shownDepth
	gs.offPhase = gs.zonePhase - shownPhase
	gs.synced = true
	return true
end

local function StartMinigame(fishName, fishRarity, baitType, isCOTD, cotdDay, zonePhase0)
	if IsValid(activeFrame) then
		activeFrame:Remove()
	end

	hook.Run("Fishing:ReelingStarted")

	local frame = vgui.Create("XeninUI.Frame")
	frame:SetSize(S(840), S(620))
	frame:Center()
	frame:SetTitle("")
	frame:ShowCloseButton(false)
	frame:MakePopup()
	frame.MtyHwWebOptOut = true

	local fish = {name = fishName, rarity = fishRarity}
	local rarityData
	if isCOTD then
		rarityData = {
			name = "Catch of the Day   Day " .. tostring(cotdDay or 1),
			color = FISHING.COTDConfig and FISHING.COTDConfig.color or Color(255, 195, 70)
		}
	else
		rarityData = FISHING.Rarities[fishRarity] or {name = tostring(fishRarity), color = Color(200, 200, 200)}
	end

	local P = FISHING.FightParams(fishRarity, baitType, isCOTD, cotdDay)
	local zoneWidth = P.zoneWidth

	local zoneSafe = Color(46, 204, 113, 42)
	local zoneEdge = Color(230, 58, 64, 42)

	local barJitterX = math.Rand(-0.01, 0.01)
	local rodOriginFrac = math.Rand(0.06, 0.26)

	local gameState = FISHING.FightNewState(zonePhase0, P)
	gameState.rarity = fishRarity
	gameState.waterParticles = {}
	gameState.bubbles = {}
	gameState.splashes = {}
	gameState.lightBeams = {}
	gameState.shakeAmount = 0
	gameState.gameOver = false
	gameState.gameOverTime = 0
	gameState.won = false
	gameState.leftClicking = false
	gameState.rightClicking = false
	gameState.leftLatch = false
	gameState.rightLatch = false
	gameState.offTension = 0
	gameState.offProgress = 0
	gameState.offFishPos = 0
	gameState.offDepth = 0
	gameState.offPhase = 0
	gameState.synced = false
	gameState.lastStamp = nil
	gameState.latestStamp = nil
	gameState.frac = 0
	gameState.P = P
	gameState.openedAt = CurTime()
	gameState.hookSide = nil

	local hist = {}
	for i = 0, RING - 1 do
		hist[i] = {stamp = -1, left = false, right = false}
	end

	frame.FishingFightFrame = true
	activeFrame = frame
	activeState = gameState
	activeHist = hist
	FISHING.FightOpen = true

	for i = 1, 22 do
		table.insert(gameState.waterParticles, {
			u = math.Rand(0, 1),
			v = math.Rand(0.05, 0.8),
			size = math.Rand(2, 6),
			speed = math.Rand(0.5, 1.5),
			offset = math.random(0, 360)
		})
	end

	for i = 1, 5 do
		table.insert(gameState.lightBeams, {
			u = math.Rand(0.1, 0.9),
			width = math.Rand(20, 50),
			alpha = 0,
			speed = math.Rand(0.5, 1.5)
		})
	end

	local gamePanel = frame:Add("Panel")
	gamePanel:Dock(FILL)
	gamePanel:DockMargin(S(18), S(14), S(18), S(18))

	local fishInfo = FISHING.FishIndex[fishName]
	if not fishInfo and FISHING.COTDSpeciesIndex then
		fishInfo = FISHING.COTDSpeciesIndex[fishName]
	end
	local fishModelPath = fishInfo and fishInfo.model or FISHING.DefaultFishModel

	local fishModelPanel = gamePanel:Add("DModelPanel")
	fishModelPanel:SetSize(S(110), S(110))
	fishModelPanel:SetModel(fishModelPath)
	fishModelPanel:SetFOV(35)
	fishModelPanel:SetMouseInputEnabled(false)
	fishModelPanel:SetPaintedManually(true)
	fishModelPanel:SetAmbientLight(Color(90, 100, 110))
	fishModelPanel:SetDirectionalLight(BOX_TOP, Color(220, 230, 240))
	fishModelPanel:SetDirectionalLight(BOX_FRONT, Color(150, 165, 180))
	fishModelPanel.LayoutEntity = function(s, ent)
		if not IsValid(ent) then return end
		local yaw = gameState.fishDirection > 0 and 90 or -90
		ent:SetAngles(Angle(0, yaw, math.sin(CurTime() * 8) * 15))
	end
	if IsValid(fishModelPanel.Entity) then
		local mn, mx = fishModelPanel.Entity:GetRenderBounds()
		local sz = math.max(math.abs(mn.x) + math.abs(mx.x), math.abs(mn.y) + math.abs(mx.y), math.abs(mn.z) + math.abs(mx.z))
		fishModelPanel:SetCamPos(Vector(sz * 1.4, 0, sz * 0.1))
		fishModelPanel:SetLookAt((mn + mx) / 2)
	end
	if FISHING.HalloweenV2 and FISHING.HalloweenV2.AttachPanel then
		FISHING.HalloweenV2.AttachPanel(fishModelPanel, fishModelPath, "flop")
	end
	gameState.fishModelPanel = fishModelPanel

	local function Horizon(h)
		return math.floor(h * 0.36)
	end

	local function CreateSplash(x, y, intensity)
		for i = 1, intensity do
			table.insert(gameState.splashes, {
				x = x, y = y,
				vx = math.Rand(-100, 100),
				vy = math.Rand(-200, -50),
				life = 1,
				size = math.Rand(3, 8)
			})
		end
	end

	local function CreateBubble()
		local w = gamePanel:GetWide()
		local h = gamePanel:GetTall()
		table.insert(gameState.bubbles, {
			x = S(50) + gameState.fishPosition * (w - S(100)),
			y = Horizon(h) + S(150),
			size = math.Rand(4, 12),
			speed = math.Rand(30, 60),
			wobble = math.Rand(0, 360),
			life = 1
		})
	end

	gameState.CreateSplash = CreateSplash
	gameState.CreateBubble = CreateBubble
	gameState.panel = gamePanel

	local function FishScreenX()
		local w = gamePanel:GetWide()
		return S(50) + mathClamp(gameState.fishPosition - gameState.offFishPos, 0, 1) * (w - S(100))
	end

	local function SplashAtFish(intensity)
		CreateSplash(FishScreenX(), Horizon(gamePanel:GetTall()) + S(50), intensity)
	end

	gameState.SplashAtFish = SplashAtFish

	timer.Create("FishingBubbles", 0.5, 0, function()
		if not IsValid(frame) or gameState.gameOver then
			timer.Remove("FishingBubbles")
			return
		end
		if math.random() < 0.3 + (gameState.fishEnergy * 0.5) then CreateBubble() end
	end)

	gamePanel.OnMousePressed = function(_, code)
		if not gameState.gameOver then
			if code == MOUSE_LEFT then
				gameState.leftClicking = true
				gameState.leftLatch = true
			elseif code == MOUSE_RIGHT then
				gameState.rightClicking = true
				gameState.rightLatch = true
			end
		end
	end
	gamePanel.OnMouseReleased = function(_, code)
		if code == MOUSE_LEFT then gameState.leftClicking = false
		elseif code == MOUSE_RIGHT then gameState.rightClicking = false end
	end

	local function DisplayZoneCenter()
		return FISHING.FightZoneCenter(gameState.zonePhase - gameState.offPhase, P.zoneAmp)
	end

	local function GetZoneBounds()
		return FISHING.FightZoneBounds(DisplayZoneCenter(), zoneWidth)
	end

	local percentValue, percentText = -1, ""
	local particleCirc = {}
	for i = 1, 11 do particleCirc[i] = {u = 0, v = 0} end
	local bubbleCirc = {}
	for i = 1, 21 do bubbleCirc[i] = {u = 0, v = 0} end
	local shineCirc = {}
	for i = 1, 11 do shineCirc[i] = {u = 0, v = 0} end

	local function DrawMinigame(pnl, w, h)
		local ss = ScrH() / 1080
		local shakeX = math.sin(CurTime() * 50) * gameState.shakeAmount
		local shakeY = math.cos(CurTime() * 45) * gameState.shakeAmount
		local time = CurTime()
		local horizon = Horizon(h)

		local tensionView = mathClamp(gameState.lineTension - gameState.offTension, 0, 1)
		local progressView = mathClamp(gameState.catchProgress - gameState.offProgress, 0, 1)
		local fishPosView = mathClamp(gameState.fishPosition - gameState.offFishPos, 0, 1)
		local fishDepthView = mathClamp(gameState.fishDepth - gameState.offDepth, 0, 1)

		surface.SetDrawColor(255, 255, 255, 255)

		local zStart, zEnd = GetZoneBounds()
		local inZone = tensionView >= zStart and tensionView <= zEnd

		surface.SetDrawColor(96, 126, 158)
		surface.DrawRect(shakeX, shakeY, w, horizon)
		surface.SetDrawColor(56, 78, 104)
		surface.SetMaterial(gradient)
		surface.DrawTexturedRectRotated(w * 0.5 + shakeX, horizon * 0.5 + shakeY, horizon, w, 90)

		local waterH = h - horizon
		if gameState.fishPulling then
			surface.SetDrawColor(14, 32, 52)
			surface.DrawRect(shakeX, horizon + shakeY, w, waterH)
			surface.SetDrawColor(36, 74, 108)
		else
			surface.SetDrawColor(10, 34, 58)
			surface.DrawRect(shakeX, horizon + shakeY, w, waterH)
			surface.SetDrawColor(22, 76, 114)
		end
		surface.SetMaterial(gradient)
		surface.DrawTexturedRectRotated(w * 0.5 + shakeX, horizon + waterH * 0.5 + shakeY, waterH, w, 90)

		local waveStep = math.max(4, S(6))
		local waveH = math.max(1, S(2))
		surface.SetDrawColor(255, 255, 255, 26)
		for i = 1, 3 do
			local waveY = horizon + math.sin(time * (0.5 + i * 0.2) + i * 50) * S(10)
			for x = 0, w, waveStep do
				local y = waveY + math.sin(x * 0.02 + time + i * 100) * S(5)
				surface.DrawRect(x + shakeX, y + shakeY, waveStep, waveH)
			end
		end

		for _, particle in ipairs(gameState.waterParticles) do
			local px = particle.u * w + math.sin(time * particle.speed + particle.offset) * S(20)
			local py = horizon + particle.v * (h - horizon) + math.cos(time * particle.speed * 0.7 + particle.offset) * S(10)
			local size = S(particle.size)

			surface.SetDrawColor(255, 255, 255, 18)
			draw.NoTexture()
			for i = 0, 10 do
				local angle = (i / 10) * math.pi * 2
				local p = particleCirc[i + 1]
				p.x = px + math.cos(angle) * size + shakeX
				p.y = py + math.sin(angle) * size + shakeY
			end
			surface.DrawPoly(particleCirc)
		end

		surface.SetMaterial(centerGradient)
		for i, beam in ipairs(gameState.lightBeams) do
			beam.alpha = math.sin(time * beam.speed) * 26 + 18
			local bw = S(beam.width)
			surface.SetDrawColor(255, 255, 210, math.max(0, beam.alpha))
			surface.DrawTexturedRect(beam.u * w - bw / 2 + shakeX, horizon + shakeY, bw, h - horizon)
		end

		local plateW = math.min(S(420), w - S(40))
		local plateH = S(76)
		local plateX = (w - plateW) / 2 + shakeX
		local plateY = S(8) + shakeY
		GlassPlate(plateX, plateY, plateW, plateH, rarityData.color)
		draw.SimpleText(FISHING.FitText(fish.name, jf(28), plateW - S(28)), jf(28), w / 2 + shakeX, plateY + S(24), C.Text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		draw.SimpleText(FISHING.FitText(rarityData.name, jf(16), plateW - S(28)), jf(16), w / 2 + shakeX, plateY + S(52), rarityData.color, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

		local pad = S(56)
		local progX = pad + shakeX
		local progY = plateY + plateH + S(22)
		local progW = w - pad * 2
		local progH = S(28)

		draw.RoundedBox(progH / 2, progX, progY, progW, progH, SHADE)
		if progressView > 0 then
			local fillW = math.max(progH, progW * progressView)
			draw.RoundedBox(progH / 2, progX, progY, fillW, progH, rarityData.color)
			if inZone then
				local glowPulse = math.sin(time * 8) * 0.5 + 0.5
				glowWhite.a = 18 + 26 * glowPulse
				draw.RoundedBox(progH / 2, progX, progY, fillW, progH, glowWhite)
			end
		end
		draw.SimpleText("PROGRESS", jf(14), progX, progY - S(16), LABEL, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
		local percent = math.floor(progressView * 100)
		if percent ~= percentValue then percentValue, percentText = percent, percent .. "%" end
		FISHING.Num(percentText, jf(14), progX + progW, progY - S(16), LABEL, TEXT_ALIGN_RIGHT, TEXT_ALIGN_BOTTOM)

		local tensionX = pad + barJitterX * w + shakeX
		local tensionY = h - S(94) + shakeY
		local tensionW = w - pad * 2
		local tensionH = S(36)

		draw.RoundedBox(S(6), tensionX, tensionY, tensionW, tensionH, SHADE)

		surface.SetDrawColor(zoneEdge)
		surface.DrawRect(tensionX, tensionY, tensionW * zStart, tensionH)
		surface.DrawRect(tensionX + tensionW * zEnd, tensionY, tensionW * (1 - zEnd), tensionH)

		surface.SetDrawColor(zoneSafe)
		surface.DrawRect(tensionX + tensionW * zStart, tensionY, tensionW * (zEnd - zStart), tensionH)

		if tensionView > 0 then
			local tensionColor = inZone and C.Green or C.Red
			local indX = tensionX + tensionW * tensionView
			local indW = math.max(2, S(4))
			for i = 1, 4 do
				surface.SetDrawColor(tensionColor.r, tensionColor.g, tensionColor.b, 44 - i * 9)
				surface.DrawRect(indX - indW / 2 - i * S(2), tensionY - i * S(1), indW + i * S(4), tensionH + i * S(2))
			end
			surface.SetDrawColor(tensionColor)
			surface.DrawRect(indX - indW / 2, tensionY, indW, tensionH)
		end

		draw.SimpleText("TENSION", jf(14), tensionX, tensionY - S(8), LABEL, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
		draw.SimpleText(inZone and "HOLDING" or "OUT OF THE ZONE", jf(14), tensionX + tensionW, tensionY - S(8), inZone and C.Green or C.Red, TEXT_ALIGN_RIGHT, TEXT_ALIGN_BOTTOM)

		local fishX = S(50) + fishPosView * (w - S(100))
		local fishY = horizon + S(60) + fishDepthView * S(120)
		local fishSize = S(110)
		local wiggle = math.sin(time * 10) * S(6)

		if IsValid(gameState.fishModelPanel) then
			if gameState.fishModelPanel:GetTall() ~= fishSize then
				gameState.fishModelPanel:SetSize(fishSize, fishSize)
			end
			gameState.fishModelPanel:SetPos(fishX - fishSize / 2 + shakeX, fishY - fishSize / 2 + wiggle + shakeY)
		end

		for i = #gameState.bubbles, 1, -1 do
			local bubble = gameState.bubbles[i]
			bubble.y = bubble.y - bubble.speed * ss * FrameTime()
			bubble.wobble = bubble.wobble + 100 * FrameTime()
			bubble.x = bubble.x + math.sin(bubble.wobble) * S(20) * FrameTime()
			bubble.life = bubble.life - FrameTime() * 0.5

			if bubble.y < horizon or bubble.life <= 0 then
				table.remove(gameState.bubbles, i)
			else
				local size = S(bubble.size)
				surface.SetDrawColor(255, 255, 255, 90 * bubble.life)
				draw.NoTexture()
				for j = 0, 20 do
					local angle = (j / 20) * math.pi * 2
					local p = bubbleCirc[j + 1]
					p.x = bubble.x + math.cos(angle) * size + shakeX
					p.y = bubble.y + math.sin(angle) * size + shakeY
				end
				surface.DrawPoly(bubbleCirc)

				surface.SetDrawColor(255, 255, 255, 180 * bubble.life)
				for j = 0, 10 do
					local angle = (j / 10) * math.pi * 2
					local p = shineCirc[j + 1]
					p.x = bubble.x - size / 3 + math.cos(angle) * size / 3 + shakeX
					p.y = bubble.y - size / 3 + math.sin(angle) * size / 3 + shakeY
				end
				surface.DrawPoly(shineCirc)
			end
		end

		for i = #gameState.splashes, 1, -1 do
			local splash = gameState.splashes[i]
			splash.x = splash.x + splash.vx * ss * FrameTime()
			splash.y = splash.y + splash.vy * ss * FrameTime()
			splash.vy = splash.vy + 500 * FrameTime()
			splash.life = splash.life - FrameTime() * 2

			if splash.life <= 0 then
				table.remove(gameState.splashes, i)
			else
				local size = S(splash.size)
				surface.SetDrawColor(255, 255, 255, 190 * splash.life)
				surface.DrawRect(splash.x - size / 2 + shakeX, splash.y - size / 2 + shakeY, size, size)
			end
		end

		do
			local fishDir = gameState.fishDirection or 1
			gameState.hookSide = gameState.hookSide or -fishDir
			gameState.hookSide = Lerp(FrameTime() * 8, gameState.hookSide, -fishDir)
			local mouthX = fishX + gameState.hookSide * fishSize * 0.30
			local mouthY = fishY + wiggle - fishSize * 0.04
			local snapped = gameState.gameOver and not gameState.won
			local snapAge = snapped and (time - gameState.gameOverTime) or 0
			local snapProgress = mathClamp(snapAge * 1.4, 0, 1)
			local lineFade = snapped and (1 - snapProgress) or 1

			local rodX = rodOriginFrac * w
			local rodY = -S(60)
			local entryX = rodX + (mouthX - rodX) * 0.18
			local entryY = horizon

			local lineThick = math.max(1.5, S(2))

			if snapped then
				local breakT = 0.45
				local breakX = mouthX
				local breakY = Lerp(breakT, mouthY, entryY)
				local sagDrop = snapProgress * S(22)
				local fishDriftX = (gameState.fishDirection or 1) * snapProgress * S(28)

				local segsTop = 14
				local prevX, prevY
				for i = 0, segsTop do
					local t = i / segsTop
					local sourceX, sourceY
					if t < 0.5 then
						local tt = t / 0.5
						sourceX = Lerp(tt, rodX, entryX)
						sourceY = Lerp(tt, rodY, entryY)
					else
						local tt = (t - 0.5) / 0.5
						sourceX = Lerp(tt, entryX, breakX)
						sourceY = Lerp(tt, entryY, breakY)
					end
					local sag = math.sin(t * math.pi) * snapProgress * S(14)
					local sway = math.sin(time * 1.6 + t * 5) * (1 - t) * S(2)
					local lx = sourceX + sway
					local ly = sourceY + sag
					if prevX then
						DrawThickSeg(prevX + shakeX, prevY + shakeY, lx + shakeX, ly + shakeY, lineThick, 200 * lineFade)
					end
					prevX, prevY = lx, ly
				end

				local segsBot = 14
				prevX, prevY = nil, nil
				for i = 0, segsBot do
					local t = i / segsBot
					local sag = math.sin(t * math.pi) * snapProgress * S(18)
					local sway = math.sin(time * 1.6 + t * 5) * t * S(2)
					local lx = Lerp(t, mouthX, breakX - fishDriftX) + sway
					local ly = Lerp(t, mouthY, breakY + sagDrop) + sag
					if prevX then
						DrawThickSeg(prevX + shakeX, prevY + shakeY, lx + shakeX, ly + shakeY, lineThick, 200 * lineFade)
					end
					prevX, prevY = lx, ly
				end

				DrawHook(mouthX, mouthY, S(5), shakeX, shakeY, lineThick, 200 * lineFade)
			else
				local cpX = entryX + (rodX - entryX) * 0.4
				local cpY = entryY - S(60)

				local segs = 48
				local prevX, prevY
				for i = 0, segs do
					local t = i / segs
					local omt = 1 - t
					local w0 = omt * omt
					local w1 = 2 * omt * t
					local w2 = t * t

					local lx = rodX * w0 + cpX * w1 + mouthX * w2
					local ly = rodY * w0 + cpY * w1 + mouthY * w2

					if ly > entryY then
						local underT = mathClamp((ly - entryY) / math.max(1, mouthY - entryY), 0, 1)
						local taper = math.sin(underT * math.pi)
						lx = lx + math.sin(time * 1.4 + underT * 4) * taper * S(3)
					end

					if prevX then
						DrawThickSeg(prevX + shakeX, prevY + shakeY, lx + shakeX, ly + shakeY, lineThick, 210)
					end
					prevX, prevY = lx, ly
				end

				DrawHook(mouthX, mouthY, S(5), shakeX, shakeY, lineThick, 220)

				local rippleT = (time * 0.7) % 1
				local rippleR = S(4) + rippleT * S(18)
				local rippleA = (1 - rippleT) * 75
				local rsegs = 22
				for i = 0, rsegs - 1 do
					local a1 = (i / rsegs) * math.pi * 2
					local a2 = ((i + 1) / rsegs) * math.pi * 2
					surface.SetDrawColor(255, 255, 255, rippleA)
					surface.DrawLine(
						entryX + math.cos(a1) * rippleR + shakeX,
						entryY + math.sin(a1) * rippleR * 0.4 + shakeY,
						entryX + math.cos(a2) * rippleR + shakeX,
						entryY + math.sin(a2) * rippleR * 0.4 + shakeY
					)
				end
			end
		end

		draw.SimpleText("Hold LMB to ease off   Hold RMB to pull harder   ESC to cut the line", jf(14), w / 2 + shakeX, h - S(22) + shakeY, HINT, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

		if IsValid(gameState.fishModelPanel) then
			gameState.fishModelPanel:PaintManual()
		end

		if gameState.gameOver then
			local since = time - gameState.gameOverTime
			local fade = mathClamp(since * 2, 0, 1)
			draw.RoundedBox(S(8), 0, 0, w, h, Color(0, 0, 0, 205 * fade))

			local resultCol = gameState.won and C.Green or C.Red
			local plateResW = math.min(S(420), w - S(60))
			local plateResH = S(120)
			GlassPlate((w - plateResW) / 2, h / 2 - plateResH / 2, plateResW, plateResH, ColorAlpha(resultCol, 255 * fade), S(10))

			if gameState.won then
				draw.SimpleText("Landed", jf(28), w / 2, h / 2 - S(24), ColorAlpha(resultCol, 255 * fade), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
				draw.SimpleText(fish.name, jf(20), w / 2, h / 2 + S(6), ColorAlpha(C.Text, 255 * fade), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
				draw.SimpleText(rarityData.name, jf(14), w / 2, h / 2 + S(30), ColorAlpha(rarityData.color, 255 * fade), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			else
				draw.SimpleText("Line snapped", jf(28), w / 2, h / 2 - S(16), ColorAlpha(resultCol, 255 * fade), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
				draw.SimpleText("It got away", jf(16), w / 2, h / 2 + S(18), ColorAlpha(C.Second, 255 * fade), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			end
		end
	end

	gamePanel.Paint = function(pnl, w, h)
		local sx, sy = pnl:LocalToScreen(0, 0)
		render.SetScissorRect(sx, sy, sx + w, sy + h, true)
		render.PushFilterMag(TEXFILTER.ANISOTROPIC)
		render.PushFilterMin(TEXFILTER.ANISOTROPIC)

		pcall(DrawMinigame, pnl, w, h)

		render.PopFilterMin()
		render.PopFilterMag()
		render.SetScissorRect(0, 0, 0, 0, false)
	end

	gamePanel.Think = function()
		local dt = FrameTime()

		gameState.offTension = DecayOffset(gameState.offTension, dt)
		gameState.offProgress = DecayOffset(gameState.offProgress, dt)
		gameState.offFishPos = DecayOffset(gameState.offFishPos, dt)
		gameState.offDepth = DecayOffset(gameState.offDepth, dt)
		gameState.offPhase = DecayOffset(gameState.offPhase, dt)

		if gameState.gameOver then
			gameState.shakeAmount = math.max(0, gameState.shakeAmount - dt * S(20))
			return
		end

		gameState.frac = gameState.frac + dt
		local ev = FISHING.FightStep(gameState, P, dt, gameState.leftClicking, gameState.rightClicking, true, false)

		if band(ev, 1) ~= 0 then
			SplashAtFish(10)
			gameState.shakeAmount = S(5)
		end
		if band(ev, 2) ~= 0 then
			SplashAtFish(20)
			gameState.shakeAmount = S(10)
		end

		gameState.shakeAmount = math.max(0, gameState.shakeAmount - dt * S(20))
	end

	frame.OnKeyCodePressed = function(_, key)
		if key == KEY_ESCAPE and not gameState.gameOver then
			net.Start("Fishing:MinigameResult")
				net.WriteBool(false)
			net.SendToServer()
			frame:Remove()
		end
	end

	local baseRemove = frame.OnRemove
	frame.OnRemove = function(s)
		if baseRemove then baseRemove(s) end
		hook.Remove("CreateMove", "zz_Fishing.Fight.Input")
		timer.Remove("FishingBubbles")
		if activeFrame == s then
			activeFrame = nil
			activeState = nil
			activeHist = nil
			FISHING.FightOpen = false
		end
		hook.Run("Fishing:ReelingEnded")
	end

	hook.Add("CreateMove", "zz_Fishing.Fight.Input", function(cmd)
		if not IsValid(frame) or gameState.gameOver then return end

		local left = gameState.leftClicking or gameState.leftLatch
		local right = gameState.rightClicking or gameState.rightLatch
		gameState.leftLatch = false
		gameState.rightLatch = false

		if left then cmd:AddKey(IN_GRENADE1) end
		if right then cmd:AddKey(IN_GRENADE2) end

		local stamp = cmd:TickCount()
		if stamp <= 0 then return end
		stamp = stamp % 65536

		local h = hist[stamp % RING]
		h.stamp = stamp
		h.left = left
		h.right = right
		gameState.latestStamp = stamp
		gameState.frac = 0
	end)
end

net.Receive("Fishing:StartMinigame", function()
	local fishName = net.ReadString()
	local fishRarity = net.ReadString()
	local baitType = net.ReadString()
	local isCOTD = net.ReadBool()
	local cotdDay = net.ReadUInt(8)
	local zonePhase = net.ReadFloat()

	StartMinigame(fishName, fishRarity, baitType, isCOTD, cotdDay, zonePhase)
end)

net.Receive("Fishing:MgState", function()
	local stamp = net.ReadUInt(16)
	local pkt = {
		simTime = net.ReadFloat(),
		lineTension = net.ReadFloat(),
		catchProgress = net.ReadFloat(),
		fishPosition = net.ReadFloat(),
		fishVelocity = net.ReadFloat(),
		fishDepth = net.ReadFloat(),
		fishEnergy = net.ReadFloat(),
		pullStrength = net.ReadFloat(),
		zonePhase = net.ReadFloat(),
		speedMod = net.ReadFloat(),
		pattern = PATTERN_NAMES[net.ReadUInt(3)] or "steady",
		fishDirection = net.ReadBool() and 1 or -1,
		pullDirection = net.ReadBool() and 1 or -1
	}

	local gs = activeState
	if not gs or not IsValid(activeFrame) or gs.gameOver then return end

	local stale = CurTime() - (gs.acceptedAt or gs.openedAt) > 0.5
	if not stale and gs.lastStamp and stamp ~= gs.lastStamp and ((stamp - gs.lastStamp) % 65536) >= 32768 then return end

	if Reconcile(gs, activeHist, stamp, pkt, stale) then
		gs.lastStamp = stamp
		gs.acceptedAt = CurTime()
	end
end)

net.Receive("Fishing:MgEnd", function()
	local result = net.ReadUInt(2)

	local gs = activeState
	local frame = activeFrame
	if not gs or not IsValid(frame) or gs.gameOver then return end

	if result == 3 then
		frame:Remove()
		return
	end

	gs.gameOver = true
	gs.gameOverTime = CurTime()
	gs.won = result == 1

	if gs.won then
		gs.catchProgress = 1
		gs.offProgress = 0
		gs.shakeAmount = S(15)
		surface.PlaySound("garrysmod/content_downloaded.wav")
		if gs.rarity == "mythic" or gs.rarity == "legendary" then
			surface.PlaySound("garrysmod/save_load1.wav")
		end
		for i = 1, 20 do
			timer.Simple(i * 0.05, function()
				if IsValid(frame) and gs.CreateBubble then gs.CreateBubble() end
			end)
		end
		timer.Simple(2, function()
			if IsValid(frame) then frame:Remove() end
		end)
	else
		gs.shakeAmount = S(20)
		surface.PlaySound("physics/wood/wood_box_break1.wav")
		surface.PlaySound("physics/metal/metal_box_break1.wav")
		if gs.SplashAtFish then gs.SplashAtFish(30) end
		timer.Simple(1.5, function()
			if IsValid(frame) then frame:Remove() end
		end)
	end
end)

FISHING.FightReconcileVersion = 3

