-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_casino/extras/cl_plinko_recorder.lua
PlinkoRecorder = PlinkoRecorder or {}

PlinkoRecorder.Rows          = 16
PlinkoRecorder.TargetPerSlot = 300
PlinkoRecorder.MaxFrames     = 900
PlinkoRecorder.MinFrames     = 120
PlinkoRecorder.Dt            = 1 / 60
PlinkoRecorder.SimsPerTick   = 10

PlinkoRecorder.BoardWidth    = 900
PlinkoRecorder.BoardHeight   = 600

PlinkoRecorder.Trajectories  = {}
PlinkoRecorder.Counts        = {}
PlinkoRecorder.Attempts      = 0
PlinkoRecorder.MaxAttemptsOverall = 5000000

function PlinkoRecorder:BuildBoard()
    local rows = self.Rows
    local w    = self.BoardWidth
    local h    = self.BoardHeight

    PlinkoPhysics.BOARD_WIDTH = w
    PlinkoPhysics.BOARD_HEIGHT = h
    PlinkoPhysics.PADDING_TOP = 50
    PlinkoPhysics.PADDING_BOTTOM = 100

    PlinkoPhysics.GRAVITY = 980
    PlinkoPhysics.BALL_RADIUS = 9
    PlinkoPhysics.PEG_RADIUS = 4
    PlinkoPhysics.BOUNCE_DAMPING = 0.7
    PlinkoPhysics.FRICTION = 0.998
    PlinkoPhysics.MAX_VELOCITY = 350
    PlinkoPhysics.PHYSICS_SUBSTEPS = 8

    self.Pegs, self.PegsByRow = PlinkoPhysics:GetPegPositions(rows, w, h)

    self.SlotCenters = {}
    local lastRowPegs = self.PegsByRow[rows - 1]

    if lastRowPegs and #lastRowPegs > 0 then
        local firstPeg = lastRowPegs[1]
        local lastPeg = lastRowPegs[#lastRowPegs]
        local totalWidth = lastPeg.x - firstPeg.x
        local slotWidth = totalWidth / 16

        for i = 0, rows do
            self.SlotCenters[i] = firstPeg.x + slotWidth * i
        end

        self.MaxSlotDeviation = slotWidth * 0.1
    end

    print(string.format("[PlinkoRecorder] Built board with %d pegs at %dx%d", #self.Pegs, w, h))
    print(string.format("[PlinkoRecorder] Created %d slot positions", #self.SlotCenters + 1))
end

function PlinkoRecorder:Init(targetPerSlot)
    self.TargetPerSlot = targetPerSlot or self.TargetPerSlot

    self.Trajectories = {}
    self.Counts       = {}
    self.Attempts     = 0

    local slots = self.Rows + 1
    for s = 0, slots - 1 do
        self.Trajectories[s] = {}
        self.Counts[s]       = 0
    end

    if not self.Pegs or not self.PegsByRow then
        self:BuildBoard()
    end

    print("[Plinko Recorder] Recording trajectories at " .. self.BoardWidth .. "x" .. self.BoardHeight)
end

function PlinkoRecorder:IsComplete()
    local slots = self.Rows + 1
    for s = 0, slots - 1 do
        if (self.Counts[s] or 0) < self.TargetPerSlot then
            return false
        end
    end
    return true
end

function PlinkoRecorder:CreateRandomBall()
    local w = self.BoardWidth
    local startY = 10

    local needsLeftEdge = (self.Counts[0] or 0) < self.TargetPerSlot
    local needsRightEdge = (self.Counts[16] or 0) < self.TargetPerSlot

    local centerX = w / 2
    local startX, vx

    if needsLeftEdge and math.random() < 0.3 then
        startX = centerX + math.Rand(-80, -30)
        vx = math.Rand(-50, -20)
    elseif needsRightEdge and math.random() < 0.3 then
        startX = centerX + math.Rand(30, 80)
        vx = math.Rand(20, 50)
    else
        startX = centerX + math.Rand(-50, 50)
        vx = math.Rand(-35, 35)
    end

    local ball = PlinkoPhysics:CreateBall(startX, startY, nil)

    ball.x = startX
    ball.y = startY
    ball.vx = vx
    ball.vy = 25
    ball.finished   = false
    ball.currentRow = -1
    ball.lastPegHit = nil
    ball.finalSlot  = nil

    return ball
end

function PlinkoRecorder:ValidateTrajectory(finalX, targetSlot)
    if not self.SlotCenters[targetSlot] then
        return false
    end

    local slotCenter = self.SlotCenters[targetSlot]
    local deviation = math.abs(finalX - slotCenter)

    return deviation <= self.MaxSlotDeviation
end

function PlinkoRecorder:RecordOne()
    local rows = self.Rows
    local w    = self.BoardWidth
    local h    = self.BoardHeight

    local ball   = self:CreateRandomBall()
    local frames = {}

    for i = 1, self.MaxFrames do
        table.insert(frames, {
            x = ball.x,
            y = ball.y
        })

        PlinkoPhysics:SimulateBall(ball, self.Pegs, self.PegsByRow, self.Dt, rows, w, h)

        if ball.finished then
            if #frames < self.MinFrames then
                return nil, nil
            end

            local slot = ball.finalSlot
            if slot == nil then
                return nil, nil
            end

            if slot < 0 or slot > 16 then
                return nil, nil
            end

            local finalX = frames[#frames].x
            if not self:ValidateTrajectory(finalX, slot) then
                return nil, nil
            end

            return slot, frames
        end
    end

    return nil, nil
end

function PlinkoRecorder:SaveToFile()
    if not file.IsDir("plinko", "DATA") then
        file.CreateDir("plinko")
    end

    local pegData = {}
    for i, peg in ipairs(self.Pegs) do
        table.insert(pegData, {
            x = peg.x,
            y = peg.y,
            row = peg.row,
            col = peg.col
        })
    end

    local payload = {
        rows          = self.Rows,
        boardWidth    = self.BoardWidth,
        boardHeight   = self.BoardHeight,
        targetPerSlot = self.TargetPerSlot,
        trajectories  = self.Trajectories,
        pegs          = pegData
    }

    local json = util.TableToJSON(payload, true)
    file.Write("plinko/trajectories.json", json or "{}")

    MutinyChat.AddText("Plinko", Color(0, 200, 0), "[Plinko] Trajectories saved (board: " .. self.BoardWidth .. "x" .. self.BoardHeight .. ")")

    print("[Plinko] Recording complete. Counts per slot:")
    for s = 0, self.Rows do
        print(string.format("  Slot %d: %d trajectories", s, self.Counts[s] or 0))
    end
end

function PlinkoRecorder:Step()
    self.Attempts = self.Attempts + 1

    if self.Attempts >= self.MaxAttemptsOverall then
        MutinyChat.AddText("Plinko", Color(255, 200, 0), "[Plinko] Reached max attempts. Saving...")
        hook.Remove("Think", "PlinkoRecorder.Run")
        self:SaveToFile()
        return
    end

    if self.Attempts % 10000 == 0 then
        local outerSlotsNeed = false
        local slot0Count = self.Counts[0] or 0
        local slot16Count = self.Counts[16] or 0

        if slot0Count < self.TargetPerSlot or slot16Count < self.TargetPerSlot then
            print(string.format("[Plinko] Attempts: %d, Slot 0: %d/%d, Slot 16: %d/%d",
                self.Attempts, slot0Count, self.TargetPerSlot,
                slot16Count, self.TargetPerSlot))
        end
    end

    local slot, frames = self:RecordOne()
    if not slot or not frames then return end

    local currentCount = self.Counts[slot] or 0
    if currentCount < self.TargetPerSlot then
        self.Counts[slot] = currentCount + 1
        table.insert(self.Trajectories[slot], {
            frames = frames
        })

        if slot == 0 or slot == 16 then
            print(string.format("[Plinko] EDGE SLOT %d: %d/%d", slot, self.Counts[slot], self.TargetPerSlot))
        elseif self.Counts[slot] % 20 == 0 then
            print(string.format("[Plinko] Slot %d: %d/%d", slot, self.Counts[slot], self.TargetPerSlot))
        end
    end

    if self:IsComplete() then
        hook.Remove("Think", "PlinkoRecorder.Run")
        self:SaveToFile()
    end
end

concommand.Add("plinko_record_trajectories", function(ply, cmd, args)
    if IsValid(ply) and not ply:IsSuperAdmin() then
        MutinyChat.AddText("Plinko", Color(255, 0, 0), "[Plinko] Superadmin required to record trajectories.")
        return
    end

    local target = tonumber(args[1] or "") or PlinkoRecorder.TargetPerSlot

    PlinkoRecorder:Init(target)
    MutinyChat.AddText("Plinko", Color(0, 200, 255),
        string.format("[Plinko] Recording %d trajectories per slot at %dx%d...",
            PlinkoRecorder.TargetPerSlot, PlinkoRecorder.BoardWidth, PlinkoRecorder.BoardHeight))

    hook.Add("Think", "PlinkoRecorder.Run", function()
        for i = 1, PlinkoRecorder.SimsPerTick do
            PlinkoRecorder:Step()
        end
    end)
end)
