-- oink.industries
-- lua source: addons/mutiny/lua/plinko/ui/game_board.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local S, MenuScale = MutinyUI.M, MutinyUI.MenuScale

local function CreateFonts()
    XeninUI:CreateFont("Plinko.Board.MultiplierSmall", S(16))
    XeninUI:CreateFont("Plinko.Board.MultiplierTiny", S(13))
    XeninUI:CreateFont("Plinko.Board.MultiplierMicro", S(11))
    XeninUI:CreateFont("Plinko.Board.Results", S(22))
end
CreateFonts()
hook.Add("OnScreenSizeChanged", "Plinko.Board.Fonts", CreateFonts)

local SLOT_LABELS = {
    { "Plinko.Board.MultiplierSmall", true },
    { "Plinko.Board.MultiplierTiny", true },
    { "Plinko.Board.MultiplierSmall", false },
    { "Plinko.Board.MultiplierTiny", false },
    { "Plinko.Board.MultiplierMicro", false }
}

local cvCasinoMute = CreateClientConVar("mutiny_casino_muted", "0", true, false, "Mute all casino game sounds", 0, 1)

local lastWinAt, lastBigAt = 0, 0

local function OutcomeSound(big)
    if cvCasinoMute:GetBool() then return end
    local now = RealTime()
    if big then
        if now - lastBigAt < 0.4 then return end
        lastBigAt = now
    elseif now - lastWinAt < 0.4 or now - lastBigAt < 0.4 then
        return
    end
    lastWinAt = now
    UnifiedGambling.Audio.PlaySound("garrysmod/content_downloaded.wav")
    if not big then return end
    local lp = LocalPlayer()
    timer.Simple(0.15, function()
        if IsValid(lp) then UnifiedGambling.Audio.EmitSound(lp, "ambient/levels/labs/coinslot1.wav", 75, 110, 0.6, CHAN_STATIC) end
    end)
end

local function MultText(mult, bare)
    local text
    if mult >= 10 then
        text = tostring(math.floor(mult + 0.5))
    else
        text = (string.gsub(string.format("%.1f", mult), "%.0$", ""))
    end
    return bare and text or text .. "x"
end

local MULT_TIERS = {
    { 1000, Color(255, 89, 89), Color(220, 38, 38), Color(255, 255, 255) },
    { 100, Color(255, 109, 109), Color(239, 68, 68), Color(255, 255, 255) },
    { 10, Color(255, 145, 52), Color(249, 115, 22), Color(255, 255, 255) },
    { 2, Color(255, 179, 87), Color(251, 146, 60), Color(40, 40, 40) },
    { 1, Color(255, 213, 77), Color(251, 191, 36), Color(40, 40, 40) },
    { 0.5, Color(255, 234, 132), Color(250, 204, 21), Color(40, 40, 40) },
    { -math.huge, Color(255, 245, 187), Color(250, 204, 21), Color(40, 40, 40) }
}

local function GetMultiplierStyle(mult)
    for i = 1, #MULT_TIERS do
        local tier = MULT_TIERS[i]
        if mult >= tier[1] then
            return tier[2], tier[3], tier[4]
        end
    end
end

local gradientDown = Material("gui/gradient_down")

local function DrawTopGradient(col, x, y, w, h)
    surface.SetMaterial(gradientDown)
    surface.SetDrawColor(col.r, col.g, col.b, 102)
    surface.DrawTexturedRect(x, y, w, h * 0.6)
end

local function Kit()
    local T = UnifiedGambling and UnifiedGambling.Table
    if T and T.Dot and T.Sheet and T.Sheet("kit") then return T end
end

local pegShadow = Color(0, 0, 0, 100)
local pegBody = Color(220, 230, 240, 255)
local pegHit = Color(220, 230, 240, 255)
local dotShadow = Color(0, 0, 0, 255)
local dotBall = Color(239, 68, 68, 255)
local dotShine = Color(252, 165, 165, 255)
local dotSocial = Color(147, 112, 219, 255)
local slotFlash = Color(255, 255, 255, 0)
local tooltipBg = Color(0, 0, 0, 220)

local PANEL = {}

PlinkoPhysics = PlinkoPhysics or {}

PlinkoPhysics.RecordedTrajectories = PlinkoPhysics.RecordedTrajectories or nil
PlinkoPhysics.RecordedPegs = PlinkoPhysics.RecordedPegs or nil
PlinkoPhysics.RECORDER_DT = 1 / 60
PlinkoPhysics.RECORDED_WIDTH = 900
PlinkoPhysics.RECORDED_HEIGHT = 600
if PlinkoPhysics.TrajectoriesLoaded == nil then PlinkoPhysics.TrajectoriesLoaded = false end
if PlinkoPhysics.DownloadProgress == nil then PlinkoPhysics.DownloadProgress = 0 end
if PlinkoPhysics.IsDownloading == nil then PlinkoPhysics.IsDownloading = false end
if PlinkoPhysics.DownloadStartTime == nil then PlinkoPhysics.DownloadStartTime = 0 end
PlinkoPhysics.Waiters = PlinkoPhysics.Waiters or {}

local TRAJECTORY_PATH = "plinko/trajectories.json"

local function FinishLoad(self, success)
    self.IsDownloading = false
    self.Fetching = false
    self.DownloadProgress = 100
    local waiters = self.Waiters
    self.Waiters = {}
    for i = 1, #waiters do waiters[i](success) end
end

local function ApplyTrajectories(self, body)
    local decoded = util.JSONToTable(body or "") or {}
    if not decoded.trajectories then return false end
    local normalized = {}
    for key, value in pairs(decoded.trajectories) do
        normalized[tostring(key)] = value
        local numKey = tonumber(key)
        if numKey then
            normalized[numKey] = value
        end
    end
    self.RecordedTrajectories = normalized
    self.RecordedPegs = decoded.pegs
    self.TrajectoriesLoaded = true
    return true
end

function PlinkoPhysics:GetDownloadProgress()
    if not self.Fetching then return self.DownloadProgress end
    local elapsed = CurTime() - self.DownloadStartTime
    if elapsed < 0.5 then return math.min(elapsed * 40, 20) end
    if elapsed < 1.5 then return 20 + math.min((elapsed - 0.5) * 30, 30) end
    if elapsed < 3 then return 50 + math.min((elapsed - 1.5) * 20, 30) end
    if elapsed < 5 then return 80 + math.min((elapsed - 3) * 5, 10) end
    return math.min(90 + (elapsed - 5) * 0.5, 98)
end

function PlinkoPhysics:LoadTrajectories(onComplete)
    if self.TrajectoriesLoaded then
        if onComplete then onComplete(true) end
        return
    end

    if onComplete then self.Waiters[#self.Waiters + 1] = onComplete end
    if self.IsDownloading then return end

    local json = file.Exists(TRAJECTORY_PATH, "DATA") and file.Read(TRAJECTORY_PATH, "DATA")
    if json then
        self.IsDownloading = true
        self.DownloadProgress = 95
        timer.Simple(0, function()
            FinishLoad(self, ApplyTrajectories(self, json))
        end)
        return
    end

    self.IsDownloading = true
    self.Fetching = true
    self.DownloadProgress = 0
    self.DownloadStartTime = CurTime()

    http.Fetch("https://plinko.mty.gg/trajectories.json",
        function(body, size, headers, code)
            if code == 200 and body then
                file.CreateDir("plinko")
                file.Write(TRAJECTORY_PATH, body)
                timer.Simple(0, function()
                    FinishLoad(self, ApplyTrajectories(self, body))
                end)
            else
                FinishLoad(self, false)
            end
        end,
        function()
            FinishLoad(self, false)
        end
    )
end

local PEG_SEGMENTS = 16
local PEG_SHADOW_SEGMENTS = 14
local PEG_HIGHLIGHT_SEGMENTS = 10

local function BuildCircleVerts(cx, cy, r, segs)
    local verts = {}
    local step = math.pi * 2 / segs
    for i = 1, segs do
        local a = (i - 1) * step
        verts[i] = {  x = cx + math.cos(a) * r, y = cy + math.sin(a) * r, u = 0, v = 0 }
    end
    return verts
end

local TRAIL_MAX = 30

local function NewTrail(x, y)
    return {n = 1, head = 1, xs = {x}, ys = {y}}
end

local function PushTrail(trail, x, y)
    local head = trail.head % TRAIL_MAX + 1
    trail.head = head
    trail.xs[head], trail.ys[head] = x, y
    if trail.n < TRAIL_MAX then trail.n = trail.n + 1 end
end

PlinkoPhysics.GRAVITY = 980
PlinkoPhysics.BALL_RADIUS = 9
PlinkoPhysics.PEG_RADIUS = 4
PlinkoPhysics.BOUNCE_DAMPING = 0.7
PlinkoPhysics.FRICTION = 0.998
PlinkoPhysics.MAX_VELOCITY = 350
PlinkoPhysics.PHYSICS_SUBSTEPS = 8

PlinkoPhysics.BOARD_WIDTH = 900
PlinkoPhysics.BOARD_HEIGHT = 600
PlinkoPhysics.PADDING_TOP = 50
PlinkoPhysics.PADDING_BOTTOM = 100

function PlinkoPhysics:CreateBall(startX, startY, path)
    return {
        x = startX,
        y = startY,
        vx = (math.random() - 0.5) * 20,
        vy = 30,
        radius = self.BALL_RADIUS,
        trail = NewTrail(startX, startY),
        finished = false,
        path = path,
        currentRow = -1,
        lastPegHit = nil,
        collisionLog = {},
        hasClipped = false,
        pegHitCount = {},
        rotation = 0,
        angularVelocity = 0
    }
end

function PlinkoPhysics:GetPegPositions(rows, w, h)
    local pegs = {}
    local pegsByRow = {}

    local padTop = S(self.PADDING_TOP)
    local boardH = h - padTop - S(self.PADDING_BOTTOM)

    local bottomRowPegs = 3 + (rows - 1)

    local bottomRowWidth = w * 0.82
    local pegSpacing = bottomRowWidth / (bottomRowPegs - 1)

    for row = 0, rows - 1 do
        pegsByRow[row] = {}
        local pegCount = 3 + row
        local y = padTop + (boardH / (rows - 1)) * row

        local rowWidth = pegSpacing * (pegCount - 1)
        local startX = (w - rowWidth) / 2

        for col = 0, pegCount - 1 do
            local x = startX + pegSpacing * col

            local pegData = { 
                x = x,
                y = y,
                row = row,
                col = col,
                radius = self.PEG_RADIUS,
                hitTime = 0,
                hitIntensity = 0,
                id = row * 100 + col, u = 0, v = 0 }

            table.insert(pegs, pegData)
            table.insert(pegsByRow[row], pegData)
        end
    end

    return pegs, pegsByRow
end

function PlinkoPhysics:CheckPegCollision(ball, peg)
    local dx = ball.x - peg.x
    local dy = ball.y - peg.y
    local distance = math.sqrt(dx * dx + dy * dy)

    return distance < (ball.radius + peg.radius)
end

function PlinkoPhysics:ResolvePegCollision(ball, peg, decision)
    local dx = ball.x - peg.x
    local dy = ball.y - peg.y
    local distance = math.sqrt(dx * dx + dy * dy)

    if distance == 0 then
        dx = 1
        dy = 0
        distance = 1
    end

    dx = dx / distance
    dy = dy / distance

    local minDistance = ball.radius + peg.radius
    local overlap = minDistance - distance

    if overlap > 0 then
        ball.x = peg.x + dx * (minDistance + 1)
        ball.y = peg.y + dy * (minDistance + 1)
    end

    local relativeVelocity = ball.vx * dx + ball.vy * dy

    if relativeVelocity < 0 then
        ball.vx = ball.vx - 2 * relativeVelocity * dx * self.BOUNCE_DAMPING
        ball.vy = ball.vy - 2 * relativeVelocity * dy * self.BOUNCE_DAMPING

        local bounceDirection = decision == 1 and 1 or -1
        local lateralForce = 35 + math.random() * 10
        ball.vx = ball.vx + bounceDirection * lateralForce

        ball.vx = ball.vx + (math.random() - 0.5) * 8

        if math.abs(ball.vy) < 50 then
            ball.vy = 50
        end

        ball.angularVelocity = ball.angularVelocity + (bounceDirection * 4)
        ball.angularVelocity = ball.angularVelocity * 0.92

        ball.vx = math.max(-150, math.min(150, ball.vx))
    end

    return true
end

function PlinkoPhysics:SimulateBall(ball, pegs, pegsByRow, deltaTime, rows, w, h, validateCollisions)
    if ball.finished then return end

    local subStepDt = deltaTime / self.PHYSICS_SUBSTEPS
    local frictionFactor = math.pow(self.FRICTION, subStepDt * 60)
    local maxVel = self.MAX_VELOCITY
    local gravityStep = self.GRAVITY * subStepDt
    local ballRadius = ball.radius
    local now = CurTime()
    local wallPadding = 25
    local wallRight = w - wallPadding

    for step = 1, self.PHYSICS_SUBSTEPS do
        ball.vy = ball.vy + gravityStep

        ball.vx = ball.vx * frictionFactor
        ball.vy = ball.vy * frictionFactor

        local speedSq = ball.vx * ball.vx + ball.vy * ball.vy
        if speedSq > maxVel * maxVel then
            local scale = maxVel / math.sqrt(speedSq)
            ball.vx = ball.vx * scale
            ball.vy = ball.vy * scale
        end

        ball.x = ball.x + ball.vx * subStepDt
        ball.y = ball.y + ball.vy * subStepDt

        ball.rotation = ball.rotation + ball.angularVelocity * subStepDt
        ball.angularVelocity = ball.angularVelocity * 0.98

        local startRow = math.max(0, ball.currentRow)
        local endRow = math.min(rows - 1, startRow + 2)
        for r = startRow, endRow do
            local rowPegs = pegsByRow[r]
            if rowPegs then
                for j = 1, #rowPegs do
                    local peg = rowPegs[j]
                    local dx = ball.x - peg.x
                    local dy = ball.y - peg.y
                    local distSq = dx * dx + dy * dy
                    local minD = ballRadius + peg.radius
                    if distSq < minD * minD then
                        if peg.row > ball.currentRow then
                            local decision
                            if ball.path and ball.path[peg.row + 1] then
                                decision = ball.path[peg.row + 1]
                            else
                                decision = math.random() > 0.5 and 1 or 0
                            end

                            self:ResolvePegCollision(ball, peg, decision)
                            ball.currentRow = peg.row
                            ball.lastPegHit = peg

                            peg.hitTime = now
                            peg.hitIntensity = math.min(1, math.sqrt(speedSq) / 200)
                        else
                            self:ResolvePegCollision(ball, peg, 0)
                        end
                    end
                end
            end
        end

        if ball.x - ballRadius < wallPadding then
            ball.x = wallPadding + ballRadius
            ball.vx = math.abs(ball.vx) * 0.4
            ball.angularVelocity = -ball.angularVelocity * 0.8
        elseif ball.x + ballRadius > wallRight then
            ball.x = wallRight - ballRadius
            ball.vx = -math.abs(ball.vx) * 0.4
            ball.angularVelocity = -ball.angularVelocity * 0.8
        end
    end

    PushTrail(ball.trail, ball.x, ball.y)

    if ball.y > h - 60 then
        ball.finished = true

        local lastRowPegs = pegsByRow[rows - 1]
        if lastRowPegs and #lastRowPegs > 0 then
            local slotWidth = w * 0.82 / 17
            local firstBinX = (w - slotWidth * 17) / 2 + slotWidth / 2

            local closestSlot = 0
            local minDist = math.abs(ball.x - firstBinX)
            for i = 1, rows do
                local dist = math.abs(ball.x - (firstBinX + slotWidth * i))
                if dist < minDist then
                    minDist = dist
                    closestSlot = i
                end
            end

            ball.finalSlot = closestSlot
        end
    end
end

function PlinkoPhysics:CreateReplayBall(slot, trajectoryIndex, w, h)
    if not self.RecordedTrajectories then
        return nil
    end

    local slotList = self.RecordedTrajectories[slot] or self.RecordedTrajectories[tostring(slot)]

    if not slotList or #slotList == 0 then
        return nil
    end

    local count = #slotList
    local idx = math.Clamp(trajectoryIndex or math.random(1, count), 1, count)
    local traj = slotList[idx]
    if not traj or not traj.frames or #traj.frames == 0 then return nil end

    local scaleX = w / self.RECORDED_WIDTH
    local scaleY = h / self.RECORDED_HEIGHT

    local f = traj.frames[1]
    local ball = {
        mode = "replay",
        frames = traj.frames,
        frameTime = 0,
        frameIndex = 1,
        playbackSpeed = 1.0,
        x = f.x * scaleX,
        y = f.y * scaleY,
        radius = self.BALL_RADIUS,
        trail = NewTrail(f.x * scaleX, f.y * scaleY),
        finished = false,
        serverSlot = slot,
        finishTime = nil,
        scaleX = scaleX,
        scaleY = scaleY,
        rotation = 0,
        angularVelocity = (math.random() - 0.5) * 8
    }
    return ball
end

function PlinkoPhysics:SimulateReplayBall(ball, deltaTime)
    if ball.finished then return end
    if not ball.frames or #ball.frames == 0 then
        ball.finished = true
        return
    end

    local dt = self.RECORDER_DT
    local speed = ball.playbackSpeed or 1
    ball.frameTime = ball.frameTime + deltaTime * speed

    local idx = math.floor(ball.frameTime / dt) + 1
    if idx >= #ball.frames then
        idx = #ball.frames
        ball.finished = true
    end

    ball.frameIndex = idx
    local f = ball.frames[idx]
    if f then
        local prevX = ball.x or f.x * ball.scaleX
        ball.x = f.x * ball.scaleX
        ball.y = f.y * ball.scaleY

        local dx = ball.x - prevX
        ball.angularVelocity = dx * 2
        ball.rotation = ball.rotation + ball.angularVelocity * deltaTime
    end

    PushTrail(ball.trail, ball.x, ball.y)
end

function PANEL:Init()
    self.Rows = 16
    self.Risk = "high"
    self.Multipliers = {}
    self.Balls = {}
    self.Pegs = {}
    self.PegsByRow = {}
    self.Slots = {}
    self.SlotAnimations = {}
    self.RecentResults = {}
    self.LastThink = CurTime()
    self.Initialized = false
    self.TopRowWidth = 0
    self.TopRowCenter = 450

    self:UpdateMultipliers()
end

function PANEL:SetRows(rows, risk)
    self.Rows = 16
    self.Risk = risk
    self:UpdateMultipliers()
    self:CalculatePegPositions()
end

function PANEL:UpdateMultipliers()
    self.Multipliers = Plinko:GetMultipliers(16, self.Risk)
end

function PANEL:CalculatePegPositions()
    local w, h = self:GetSize()

    if PlinkoPhysics.RecordedPegs then
        self.Pegs = {}
        self.PegsByRow = {}

        local scaleX = w / PlinkoPhysics.RECORDED_WIDTH
        local scaleY = h / PlinkoPhysics.RECORDED_HEIGHT

        for row = 0, 15 do
            self.PegsByRow[row] = {}
        end

        for _, recordedPeg in ipairs(PlinkoPhysics.RecordedPegs) do
            local pegData = { 
                x = recordedPeg.x * scaleX,
                y = recordedPeg.y * scaleY,
                row = recordedPeg.row,
                col = recordedPeg.col,
                radius = PlinkoPhysics.PEG_RADIUS,
                hitTime = 0,
                hitIntensity = 0,
                id = recordedPeg.row * 100 + recordedPeg.col, u = 0, v = 0 }

            table.insert(self.Pegs, pegData)
            if self.PegsByRow[recordedPeg.row] then
                table.insert(self.PegsByRow[recordedPeg.row], pegData)
            end
        end
    else
        self.Pegs, self.PegsByRow = PlinkoPhysics:GetPegPositions(16, w, h)
    end

    local topRowPegs = self.PegsByRow[0]
    if topRowPegs and #topRowPegs >= 2 then
        local leftPeg = topRowPegs[1]
        local rightPeg = topRowPegs[#topRowPegs]
        self.TopRowWidth = rightPeg.x - leftPeg.x
        self.TopRowCenter = (leftPeg.x + rightPeg.x) / 2
        self.MaxStartOffset = self.TopRowWidth * 0.55
    end

    local k = MenuScale()
    for i = 1, #self.Pegs do
        local peg = self.Pegs[i]
        local r = peg.radius * k
        peg.polyBody = BuildCircleVerts(peg.x, peg.y, r, PEG_SEGMENTS)
        peg.polyShadow = BuildCircleVerts(peg.x + 1, peg.y + 1, r + 1, PEG_SHADOW_SEGMENTS)
        peg.polyHighlight = BuildCircleVerts(peg.x - 1, peg.y - 1, r * 0.35, PEG_HIGHLIGHT_SEGMENTS)
    end

    self:CalculateSlotPositions()
end

function PANEL:CalculateSlotPositions()
    self.Slots = {}
    local w, h = self:GetSize()

    local lastRowPegs = self.PegsByRow[15]
    if lastRowPegs and #lastRowPegs > 0 then
        local firstPeg = lastRowPegs[1]
        local lastPeg = lastRowPegs[#lastRowPegs]
        local totalWidth = lastPeg.x - firstPeg.x

        local slotWidth = totalWidth / 16
        local slotHeight = S(38)

        local slotY = lastRowPegs[1].y + S(50)

        for i = 0, 16 do
            local slotCenterX = firstPeg.x + slotWidth * i
            self.Slots[i] = { 
                x = slotCenterX - slotWidth * 0.45,
                y = slotY,
                width = slotWidth * 0.9,
                height = slotHeight,
                index = i,
                multiplier = self.Multipliers[i + 1],
                centerX = slotCenterX, u = 0, v = 0 }
        end

        self:FitSlotLabels()
    end
end

function PANEL:FitSlotLabels()
    local choice = SLOT_LABELS[#SLOT_LABELS]
    for c = 1, #SLOT_LABELS do
        local option = SLOT_LABELS[c]
        surface.SetFont(option[1])
        local fits = true
        for i = 0, 16 do
            local slot = self.Slots[i]
            if slot and surface.GetTextSize(MultText(slot.multiplier or 0, not option[2])) > slot.width - 3 then
                fits = false
                break
            end
        end
        if fits then
            choice = option
            break
        end
    end
    self.SlotFont = choice[1]
    for i = 0, 16 do
        local slot = self.Slots[i]
        if slot then slot.text = MultText(slot.multiplier or 0, not choice[2]) end
    end
end

function PANEL:AnimateBall(path, finalSlot, ballId)
    if !self.Initialized then
        timer.Simple(0.1, function()
            if IsValid(self) then
                self:AnimateBall(path, finalSlot, ballId)
            end
        end)
        return
    end

    local w, h = self:GetSize()
    local ball

    if PlinkoPhysics.RecordedTrajectories then
        ball = PlinkoPhysics:CreateReplayBall(finalSlot, nil, w, h)
    end

    if not ball then

        local centerX = self.TopRowCenter or (w / 2)
        local maxOffset = self.MaxStartOffset or 100
        local startX = centerX + math.Rand(-maxOffset, maxOffset)
        local startY = 10

        ball = PlinkoPhysics:CreateBall(startX, startY, path)
        ball.serverSlot = finalSlot
    end

    ball.ballId = ballId

    table.insert(self.Balls, ball)
end

function PANEL:AnimateBallSilent(path, finalSlot, onLanded)
    if not IsValid(self) then return end
    if not self.Initialized then
        timer.Simple(0.1, function()
            if IsValid(self) then
                self:AnimateBallSilent(path, finalSlot, onLanded)
            end
        end)
        return
    end

    local w, h = self:GetSize()
    local ball
    if PlinkoPhysics.RecordedTrajectories then
        ball = PlinkoPhysics:CreateReplayBall(finalSlot, nil, w, h)
    end
    if not ball then
        local centerX = self.TopRowCenter or (w / 2)
        local maxOffset = self.MaxStartOffset or 100
        local startX = centerX + math.Rand(-maxOffset, maxOffset)
        ball = PlinkoPhysics:CreateBall(startX, 10, path)
        ball.serverSlot = finalSlot
    end
    ball.suppressResult = true
    ball.onLanded = onLanded
    table.insert(self.Balls, ball)
end

function PANEL:AnimateSocialBall(ply, finalSlot)
    if not IsValid(self) or not IsValid(ply) then return end
    if not self.Initialized then
        timer.Simple(0.1, function()
            if IsValid(self) and IsValid(ply) then
                self:AnimateSocialBall(ply, finalSlot)
            end
        end)
        return
    end

    local w, h = self:GetSize()
    local ball

    if PlinkoPhysics.RecordedTrajectories then
        ball = PlinkoPhysics:CreateReplayBall(finalSlot, nil, w, h)
    end

    if not ball then
        local centerX = self.TopRowCenter or (w / 2)
        local maxOffset = self.MaxStartOffset or 100
        local startX = centerX + math.Rand(-maxOffset, maxOffset)
        ball = PlinkoPhysics:CreateBall(startX, 10, nil)
        ball.serverSlot = finalSlot
    end

    if ball.playbackSpeed then
        ball.playbackSpeed = 1.0
    end

    ball.isSocial = true
    ball.ownerNick = ply:Nick()

    local container = vgui.Create("Panel", self)
    local size = S(24)
    container:SetSize(size, size)
    container:SetMouseInputEnabled(false)
    container:SetZPos(50)

    local avatar = vgui.Create("AvatarImage", container)
    avatar:SetSize(size, size)
    avatar:SetPlayer(ply, size > 32 and 64 or 32)
    avatar:SetMouseInputEnabled(false)
    avatar:SetPaintedManually(true)

    local mask = BuildCircleVerts(size / 2, size / 2, size / 2, 24)
    container.Paint = function()
        render.ClearStencil()
        render.SetStencilEnable(true)
        render.SetStencilWriteMask(0xFF)
        render.SetStencilTestMask(0xFF)
        render.SetStencilReferenceValue(1)
        render.SetStencilCompareFunction(STENCIL_NEVER)
        render.SetStencilFailOperation(STENCIL_REPLACE)
        render.SetStencilPassOperation(STENCIL_KEEP)
        render.SetStencilZFailOperation(STENCIL_KEEP)

        draw.NoTexture()
        surface.SetDrawColor(255, 255, 255, 255)
        surface.DrawPoly(mask)

        render.SetStencilCompareFunction(STENCIL_EQUAL)
        render.SetStencilFailOperation(STENCIL_KEEP)
        avatar:PaintManual()

        render.SetStencilEnable(false)
        render.ClearStencil()
    end

    ball.avatarPanel = container

    table.insert(self.Balls, ball)
end

function PANEL:Think()
    local currentTime = CurTime()
    local deltaTime = currentTime - self.LastThink
    self.LastThink = currentTime

    deltaTime = math.min(deltaTime, 0.05)

    local w, h = self:GetSize()

    for _, ball in ipairs(self.Balls) do
        if !ball.finished then
            if ball.mode == "replay" then
                PlinkoPhysics:SimulateReplayBall(ball, deltaTime)
            else
                PlinkoPhysics:SimulateBall(ball, self.Pegs, self.PegsByRow, deltaTime, 16, w, h, false)
            end

            if ball.finished then
                local slotIndex = ball.serverSlot
                if self.Slots[slotIndex] then
                    self.SlotAnimations[slotIndex] = {
                        startTime = CurTime(),
                        duration = 0.5,
                        multiplier = self.Slots[slotIndex].multiplier
                    }

                    if not ball.isSocial and not ball.suppressResult then
                        local landedMult = self.Slots[slotIndex].multiplier
                        table.insert(self.RecentResults, 1, {
                            multiplier = landedMult,
                            text = MultText(landedMult),
                            time = CurTime()
                        })

                        while #self.RecentResults > 3 do
                            table.remove(self.RecentResults)
                        end

                        local mult = self.Slots[slotIndex].multiplier
                        if mult >= 2 then
                            OutcomeSound(mult >= 10)
                        end

                        hook.Run("Plinko.BallLanded", ball.serverSlot, mult, ball.ballId)
                    end

                    if ball.onLanded and not ball.onLandedFired then
                        ball.onLandedFired = true
                        ball.onLanded()
                    end
                end
            end
        end

        if ball.avatarPanel and IsValid(ball.avatarPanel) then
            local size = ball.avatarPanel:GetWide()
            ball.avatarPanel:SetPos(ball.x - size/2, ball.y - size/2)
        end
    end

    local balls = self.Balls
    for i = #balls, 1, -1 do
        local ball = balls[i]
        if ball.finished then
            if not ball.finishTime then
                ball.finishTime = currentTime
            elseif currentTime - ball.finishTime > 2 then
                if IsValid(ball.avatarPanel) then
                    ball.avatarPanel:Remove()
                end
                table.remove(balls, i)
            end
        end
    end
end

function PANEL:PlayOutcome(big)
    OutcomeSound(big)
end

function PANEL:OnRemove()
    for _, ball in ipairs(self.Balls or {}) do
        if ball.avatarPanel and IsValid(ball.avatarPanel) then
            ball.avatarPanel:Remove()
        end
    end
end

function PANEL:BuildBackgroundBands(w, h, navbarColor)
    local topR = math.Clamp(navbarColor.r + 5, 0, 255)
    local topG = math.Clamp(navbarColor.g + 5, 0, 255)
    local topB = math.Clamp(navbarColor.b + 5, 0, 255)
    local botR = math.Clamp(navbarColor.r - 5, 0, 255)
    local botG = math.Clamp(navbarColor.g - 5, 0, 255)
    local botB = math.Clamp(navbarColor.b - 5, 0, 255)

    local bandCount = 24
    local bands = {}
    for b = 0, bandCount - 1 do
        local i0 = math.floor(b * h / bandCount)
        local i1 = math.floor((b + 1) * h / bandCount)
        if i1 > i0 then
            local fraction = ((i0 + i1) * 0.5) / h
            local r = Lerp(fraction, topR, botR)
            local g = Lerp(fraction, topG, botG)
            local bl = Lerp(fraction, topB, botB)
            bands[#bands + 1] = { r, g, bl, 8 + i0, i1 - i0 }
        end
    end

    self.bgBands = bands
    self.bgBandW = w
    self.bgBandH = h
    self.bgBandR = navbarColor.r
    self.bgBandG = navbarColor.g
    self.bgBandB = navbarColor.b
end

function PANEL:Paint(w, h)
    local navbarColor = XeninUI.Theme.Navbar
    draw.RoundedBox(S(6), 0, 0, w, h, navbarColor)

    if self.bgBandW ~= w or self.bgBandH ~= h or self.bgBandR ~= navbarColor.r or self.bgBandG ~= navbarColor.g or self.bgBandB ~= navbarColor.b then
        self:BuildBackgroundBands(w, h, navbarColor)
    end

    draw.NoTexture()
    local bands = self.bgBands
    for i = 1, #bands do
        local band = bands[i]
        surface.SetDrawColor(band[1], band[2], band[3], 255)
        surface.DrawRect(8, band[4], w - 16, band[5])
    end

    surface.SetDrawColor(navbarColor.r - 10, navbarColor.g - 10, navbarColor.b - 10, 120)
    local step = S(40)
    for i = 0, h, step do
        surface.DrawLine(0, i, w, i)
    end
    for i = 0, w, step do
        surface.DrawLine(i, 0, i, h)
    end

    self:DrawPegs()
    self:DrawSlots(w, h)
    self:DrawBalls()
    self:DrawResults(w, h)
end

function PANEL:DrawPegs()
    local now = CurTime()
    local pegs = self.Pegs
    local scale = MenuScale()

    local T = Kit()
    if T then
        for i = 1, #pegs do
            local peg = pegs[i]
            local r = peg.radius * scale
            local body = pegBody
            local age = peg.hitTime and now - peg.hitTime or 1
            if age < 0.3 then
                local progress = age / 0.3
                local k = (1 - progress) * peg.hitIntensity
                r = r * (1 + math.sin(progress * math.pi) * 0.3)
                pegHit.r, pegHit.g, pegHit.b = 220 + 35 * k, 230 + 25 * k, 240 + 15 * k
                body = pegHit
            end
            T.Dot(peg.x + 1, peg.y + 1, r + 1, pegShadow)
            T.Dot(peg.x, peg.y, r, body)
        end
        return
    end

    draw.NoTexture()

    for i = 1, #pegs do
        local peg = pegs[i]
        if not peg.hitTime or now - peg.hitTime >= 0.3 then
            surface.SetDrawColor(0, 0, 0, 100)
            surface.DrawPoly(peg.polyShadow)

            surface.SetDrawColor(220, 230, 240, 255)
            surface.DrawPoly(peg.polyBody)

            surface.SetDrawColor(255, 255, 255, 220)
            surface.DrawPoly(peg.polyHighlight)
        end
    end

    for i = 1, #pegs do
        local peg = pegs[i]
        if peg.hitTime and now - peg.hitTime < 0.3 then
            local progress = (now - peg.hitTime) / 0.3
            local pulse = 1 + math.sin(progress * math.pi) * 0.3
            local radius = peg.radius * scale * pulse

            local intensity = (1 - progress) * peg.hitIntensity
            local r = 220 + 35 * intensity
            local g = 230 + 25 * intensity
            local b = 240 + 15 * intensity

            local shadow = BuildCircleVerts(peg.x + 1, peg.y + 1, radius + 1, PEG_SHADOW_SEGMENTS)
            local body = BuildCircleVerts(peg.x, peg.y, radius, PEG_SEGMENTS)
            local highlight = BuildCircleVerts(peg.x - 1, peg.y - 1, radius * 0.35, PEG_HIGHLIGHT_SEGMENTS)

            surface.SetDrawColor(0, 0, 0, 100)
            surface.DrawPoly(shadow)

            surface.SetDrawColor(r, g, b, 255)
            surface.DrawPoly(body)

            surface.SetDrawColor(255, 255, 255, 220)
            surface.DrawPoly(highlight)
        end
    end
end

function PANEL:DrawSlots(w, h)
    for i = 0, 16 do
        local slot = self.Slots[i]
        if not slot then continue end

        local mult = slot.multiplier

        local bounce = 0
        local flash = 0
        local anim = self.SlotAnimations[i]

        if anim and CurTime() - anim.startTime < anim.duration then
            local progress = (CurTime() - anim.startTime) / anim.duration
            local bounceProgress = math.min(progress * 2, 1)
            bounce = math.sin(bounceProgress * math.pi) * S(8)
            flash = 1 - progress
        end

        local gradientTop, gradientBottom, textColor = GetMultiplierStyle(mult)

        draw.RoundedBox(S(6), slot.x, slot.y - bounce, slot.width, slot.height, gradientBottom)

        DrawTopGradient(gradientTop, slot.x + 2, slot.y + 2 - bounce, slot.width - 4, slot.height)

        if flash > 0 then
            slotFlash.a = 70 * flash
            draw.RoundedBox(S(6), slot.x, slot.y - bounce, slot.width, slot.height, slotFlash)
        end

        draw.SimpleText(slot.text or MultText(mult), self.SlotFont or "Plinko.Board.MultiplierSmall",
            slot.x + slot.width / 2,
            slot.y + slot.height / 2 - bounce,
            textColor,
            TEXT_ALIGN_CENTER,
            TEXT_ALIGN_CENTER)
    end
end

function PANEL:DrawResults(w, h)
    local panelX = w - S(130)
    local panelY = S(25)
    local panelW = S(105)
    local resultH = S(58)
    local gap = S(10)

    for i, result in ipairs(self.RecentResults) do
        local y = panelY + (i - 1) * (resultH + gap)

        local mult = result.multiplier
        local gradientTop, gradientBottom, textColor = GetMultiplierStyle(mult)

        draw.RoundedBox(S(6), panelX, y, panelW, resultH, gradientBottom)

        DrawTopGradient(gradientTop, panelX + 2, y + 2, panelW - 4, resultH)

        draw.SimpleText(result.text, "Plinko.Board.Results",
            panelX + panelW/2,
            y + resultH/2,
            textColor,
            TEXT_ALIGN_CENTER,
            TEXT_ALIGN_CENTER)
    end
end

function PANEL:DrawBalls()
    local k = MenuScale()
    for _, ball in ipairs(self.Balls) do
        if !ball.finished or (ball.finishTime and CurTime() - ball.finishTime < 1) then
            local alpha = 255
            if ball.finished then
                alpha = 255 * (1 - (CurTime() - ball.finishTime))
            end

            local trailR, trailG, trailB
            if ball.isSocial then
                trailR, trailG, trailB = 147, 112, 219
            else
                trailR, trailG, trailB = 239, 68, 68
            end

            local trail = ball.trail
            local n = trail.n
            if n > 2 then
                local xs, ys = trail.xs, trail.ys
                local base = trail.head - n
                local first = base % TRAIL_MAX + 1
                local x1, y1 = xs[first], ys[first]
                for i = 2, n do
                    local idx = (base + i - 1) % TRAIL_MAX + 1
                    local x2, y2 = xs[idx], ys[idx]

                    surface.SetDrawColor(trailR, trailG, trailB, (i / n) * alpha * 0.4)
                    surface.DrawLine(x1, y1, x2, y2)
                    surface.DrawLine(x1 + 1, y1, x2 + 1, y2)

                    if i > n - 5 then
                        surface.DrawLine(x1 + 2, y1, x2 + 2, y2)
                    end
                    x1, y1 = x2, y2
                end
            end

            local br = ball.radius * k
            local T = Kit()
            if T then
                if ball.isSocial then
                    dotShadow.a = alpha * 0.4
                    dotSocial.a = alpha
                    T.Dot(ball.x + 1, ball.y + 1, br + 3, dotShadow)
                    T.Dot(ball.x, ball.y, br + 2, dotSocial)
                    if ball.avatarPanel and IsValid(ball.avatarPanel) then
                        ball.avatarPanel:SetAlpha(alpha)
                    end
                else
                    dotShadow.a = alpha * 0.5
                    dotBall.a = alpha
                    dotShine.a = alpha * 0.9
                    T.Dot(ball.x + 2, ball.y + 2, br + 1, dotShadow)
                    T.Dot(ball.x, ball.y, br, dotBall)
                    T.Dot(ball.x - 2 + math.cos(ball.rotation or 0), ball.y - 2 + math.sin(ball.rotation or 0), br * 0.35, dotShine)
                end
            elseif ball.isSocial then
                draw.NoTexture()
                surface.SetDrawColor(0, 0, 0, alpha * 0.4)
                surface.DrawPoly(BuildCircleVerts(ball.x + 1, ball.y + 1, br + 3, 18))

                surface.SetDrawColor(trailR, trailG, trailB, alpha)
                surface.DrawPoly(BuildCircleVerts(ball.x, ball.y, br + 2, 18))

                if ball.avatarPanel and IsValid(ball.avatarPanel) then
                    ball.avatarPanel:SetAlpha(alpha)
                end
            else
                draw.NoTexture()

                surface.SetDrawColor(0, 0, 0, alpha * 0.5)
                surface.DrawPoly(BuildCircleVerts(ball.x + 2, ball.y + 2, br + 1, 18))

                surface.SetDrawColor(239, 68, 68, alpha)
                surface.DrawPoly(BuildCircleVerts(ball.x, ball.y, br, 18))

                local highlightX = ball.x - 2 + math.cos(ball.rotation or 0) * 1
                local highlightY = ball.y - 2 + math.sin(ball.rotation or 0) * 1

                surface.SetDrawColor(252, 165, 165, alpha * 0.9)
                surface.DrawPoly(BuildCircleVerts(highlightX, highlightY, br * 0.35, 12))
            end
        end
    end
end

function PANEL:PaintOver(w, h)
    local mx, my = self:CursorPos()
    if mx < 0 or my < 0 or mx > w or my > h then return end

    local hovered, bestDist
    for _, ball in ipairs(self.Balls) do
        if ball.isSocial and not ball.finished and ball.ownerNick then
            local r = (ball.radius or 8) * MenuScale() + S(4)
            local dx, dy = mx - ball.x, my - ball.y
            local d2 = dx * dx + dy * dy
            if d2 <= r * r and (not bestDist or d2 < bestDist) then
                hovered = ball
                bestDist = d2
            end
        end
    end

    if not hovered then return end

    surface.SetFont("Plinko.Game.Info")
    local tw, th = surface.GetTextSize(hovered.ownerNick)
    local padX, padY = S(8), S(4)
    local boxW, boxH = tw + padX * 2, th + padY * 2
    local bx = math.Clamp(hovered.x - boxW / 2, 2, w - boxW - 2)
    local hr = (hovered.radius or 8) * MenuScale()
    local by = hovered.y - hr - boxH - S(6)
    if by < 2 then by = hovered.y + hr + S(6) end

    draw.RoundedBox(S(6), bx, by, boxW, boxH, tooltipBg)
    surface.SetTextColor(255, 255, 255, 255)
    surface.SetTextPos(bx + padX, by + padY)
    surface.DrawText(hovered.ownerNick)
end

function PANEL:PerformLayout(w, h)
    if w > 100 and h > 100 then
        PlinkoPhysics.BOARD_WIDTH = w
        PlinkoPhysics.BOARD_HEIGHT = h
        self:CalculatePegPositions()
        self.Initialized = true
    end
end

vgui.Register("Plinko.GameBoard", PANEL)

