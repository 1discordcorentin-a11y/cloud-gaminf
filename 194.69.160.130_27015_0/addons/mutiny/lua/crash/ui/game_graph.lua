-- oink.industries
-- lua source: addons/mutiny/lua/crash/ui/game_graph.lua
local Sc = MutinyUI.M

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local PANEL = {}

local function catmullRom(p0, p1, p2, p3, t)
    local t2 = t * t
    local t3 = t2 * t
    return 0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2 + (-p0 + 3 * p1 - 3 * p2 + p3) * t3)
end

local quadScratch = { { x=0,y=0, u = 0, v = 0 }, { x=0,y=0, u = 0, v = 0 }, { x=0,y=0, u = 0, v = 0 }, { x=0,y=0, u = 0, v = 0 } }
local function DrawThickLine(x1, y1, x2, y2, thickness)
    local dx = x2 - x1
    local dy = y2 - y1
    local len = math.sqrt(dx * dx + dy * dy)
    if len < 0.01 then return end
    local inv = thickness * 0.5 / len
    local nx = -dy * inv
    local ny = dx * inv
    quadScratch[1].x = x1 - nx; quadScratch[1].y = y1 - ny
    quadScratch[2].x = x2 - nx; quadScratch[2].y = y2 - ny
    quadScratch[3].x = x2 + nx; quadScratch[3].y = y2 + ny
    quadScratch[4].x = x1 + nx; quadScratch[4].y = y1 + ny
    surface.DrawPoly(quadScratch)
end

local function CreateFonts()
    XeninUI:CreateFont("Crash.Graph.Multiplier", Sc(48))
    XeninUI:CreateFont("Crash.Graph.Status", Sc(22))
    XeninUI:CreateFont("Crash.Graph.Info", Sc(14))
    XeninUI:CreateFont("Crash.Graph.Axis", Sc(12))
    XeninUI:CreateFont("Crash.Graph.CashoutMult", Sc(11))
end
CreateFonts()
hook.Add("OnScreenSizeChanged", "Crash.Graph.Fonts", CreateFonts)

CreateClientConVar("crash_social_cashouts", "1", true, false, "Show other players' cashouts on the graph")

Crash.GraphState = Crash.GraphState or {
    Points = {},
    StartTime = 0,
    AnimatedMultiplier = 1.00,
    CrashAnimation = 0,
    CurrentMaxMult = 3,
    TargetMaxMult = 3
}

function PANEL:Init()
    self.GraphPoints = Crash.GraphState.Points or {}
    self.MaxPoints = 500
    self.StartTime = Crash.GraphState.StartTime or 0
    self.AnimatedMultiplier = Crash.GraphState.AnimatedMultiplier or 1.00
    self.CrashAnimation = Crash.GraphState.CrashAnimation or 0
    self.CurrentMaxMult = Crash.GraphState.CurrentMaxMult or 3
    self.TargetMaxMult = Crash.GraphState.TargetMaxMult or 3
    self.MaxMultSpeed = 0
    self.LastPointTime = 0
    self.Cashouts = {}
    self.PointsRemoved = 0
    self.SmoothMults = {}
    self.HighestMultiplier = 1
    self.TextCache = {}
    self:RebuildSmoothFromRaw()
    self:RecomputeHighest()

    if Crash.GameState == "active" and Crash.StartTime > 0 then
        self.StartTime = Crash.StartTime
        if self.StartTime != Crash.GraphState.StartTime then
            self.GraphPoints = {}
            self.AnimatedMultiplier = 1.00
            self.CurrentMaxMult = 3
            self.TargetMaxMult = 3
            Crash.GraphState.StartTime = self.StartTime
        else
            self.AnimatedMultiplier = Crash.CurrentMultiplier
        end
    end

    hook.Add("Crash.PlayerCashedOut", self, self.OnPlayerCashedOut)
end

function PANEL:OnPlayerCashedOut(sid64, mult)
    if not GetConVar("crash_social_cashouts"):GetBool() then return end
    if sid64 == LocalPlayer():SteamID64() then return end

    local ply = player.GetBySteamID64 and player.GetBySteamID64(sid64)
    if not IsValid(ply) then
        for _, p in ipairs(player.GetAll()) do
            if p:SteamID64() == sid64 then ply = p break end
        end
    end
    if not IsValid(ply) then return end

    local avatar = vgui.Create("AvatarImage", self)
    avatar:SetSize(Sc(22), Sc(22))
    avatar:SetPlayer(ply, Sc(22) > 32 and 64 or 32)
    avatar:SetMouseInputEnabled(false)
    avatar:SetZPos(100)

    self.Cashouts[#self.Cashouts + 1] = {
        sid64 = sid64,
        mult = mult,
        text = string.format("%.2fx", mult),
        index = #self.GraphPoints + self.PointsRemoved,
        avatar = avatar,
        createdAt = CurTime()
    }
end

function PANEL:RecomputeHighest()
    local highest = 1
    local gp = self.GraphPoints
    for i = 1, #gp do
        if gp[i] > highest then highest = gp[i] end
    end
    self.HighestMultiplier = highest
end

function PANEL:RebuildSmoothFromRaw()
    local sm = self.SmoothMults or {}
    self.SmoothMults = sm
    local gp = self.GraphPoints
    local n = #gp
    local len = 0
    if n > 0 then
        sm[1] = gp[1]
        len = 1
        for i = 2, n do
            local p0 = gp[math.max(1, i - 2)]
            local p1 = gp[i - 1]
            local p2 = gp[i]
            local p3 = gp[math.min(n, i + 1)]
            sm[len + 1] = catmullRom(p0, p1, p2, p3, 0.33)
            sm[len + 2] = catmullRom(p0, p1, p2, p3, 0.66)
            sm[len + 3] = p2
            len = len + 3
        end
    end
    for i = #sm, len + 1, -1 do sm[i] = nil end
end

function PANEL:AppendGraphPoint(mult)
    local gp = self.GraphPoints
    gp[#gp + 1] = mult
    local n = #gp

    if mult > self.HighestMultiplier then
        self.HighestMultiplier = mult
    end

    local sm = self.SmoothMults
    if n == 1 then
        sm[1] = mult
    else
        if n >= 3 then
            local p0 = gp[math.max(1, n - 3)]
            local p1 = gp[n - 2]
            local p2 = gp[n - 1]
            local p3 = gp[n]
            local idx1 = 3 * n - 7
            sm[idx1] = catmullRom(p0, p1, p2, p3, 0.33)
            sm[idx1 + 1] = catmullRom(p0, p1, p2, p3, 0.66)
        end

        local p0 = gp[math.max(1, n - 2)]
        local p1 = gp[n - 1]
        local p2 = gp[n]
        local len = #sm
        sm[len + 1] = catmullRom(p0, p1, p2, p2, 0.33)
        sm[len + 2] = catmullRom(p0, p1, p2, p2, 0.66)
        sm[len + 3] = p2
    end

    if n > self.MaxPoints then
        local removed = gp[1]
        table.remove(gp, 1)
        self.PointsRemoved = self.PointsRemoved + 1
        if removed >= self.HighestMultiplier then
            self:RecomputeHighest()
        end
        self:RebuildSmoothFromRaw()
    end
end

function PANEL:ResetGraph()
    self.GraphPoints = {}
    self.SmoothMults = {}
    self.HighestMultiplier = 1
end

function PANEL:ClearCashouts()
    for i = 1, #self.Cashouts do
        local c = self.Cashouts[i]
        if c.avatar and IsValid(c.avatar) then c.avatar:Remove() end
    end
    self.Cashouts = {}
    self.PointsRemoved = 0
end

local BG = Color(25, 25, 25, 255)
local GREY = Color(150, 150, 150)
local INFO = Color(180, 180, 180)
local ORANGE = Color(255, 165, 0)
local AMBER = Color(255, 200, 0)
local RED = Color(255, 100, 100)
local GREEN = Color(100, 255, 100)
local multColor = Color(100, 255, 100)
local crashColor = Color(255, 100, 100, 255)
local multMatrix = Matrix()
local toCenter, toScale, fromCenter = Vector(), Vector(), Vector()

local function Cached(self, key, value, build)
    local entry = self.TextCache[key]
    if not entry then
        entry = {}
        self.TextCache[key] = entry
    end
    if entry.value ~= value then
        entry.value = value
        entry.text = build(value)
    end
    return entry.text
end

local function CountdownText(n) return "Starting in " .. n .. "..." end
local function CrashedText(p) return "Crashed @ x" .. string.format("%.2f", p) end
local function RoundText(id) return "Round #" .. id end
local function MultText(mult) return string.format("%.2fx", mult) end
local function AxisText(mult) return string.format("%.1fx", mult) end

function PANEL:Paint(w, h)
    XeninUI:DrawRoundedBox(Sc(6), 0, 0, w, h, BG)

    if Crash.GameState == "waiting" then
        draw.SimpleText("Waiting for players...",
            "Crash.Graph.Status", w/2, h/2, GREY, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    elseif Crash.GameState == "countdown" then
        local color = ORANGE
        if Crash.CountdownTime <= 3 then
            color = RED
        elseif Crash.CountdownTime <= 10 then
            color = AMBER
        end

        draw.SimpleText(Cached(self, "countdown", Crash.CountdownTime, CountdownText),
            "Crash.Graph.Status", w/2, h/2, color, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    elseif Crash.GameState == "active" then
        self:DrawGraph(w, h)
        self:DrawMultiplier(w, h)
    elseif Crash.GameState == "crashed" then
        self:DrawGraph(w, h)
        self:DrawCrashed(w, h)
    end

    self:DrawRoundInfo(w, h)
end

function PANEL:DrawGraph(w, h)
    local graphX = Sc(55)
    local graphY = Sc(45)
    local graphW = w - Sc(70)
    local graphH = h - Sc(90)

    surface.SetDrawColor(35, 35, 35, 255)
    surface.DrawRect(graphX, graphY, graphW, graphH)

    local maxMult = self.CurrentMaxMult

    surface.SetDrawColor(50, 50, 50, 255)
    local gridLines = 5
    for i = 1, gridLines do
        local y = graphY + graphH - (graphH / gridLines) * i
        surface.DrawLine(graphX, y, graphX + graphW, y)

        local mult = 1 + ((maxMult - 1) / gridLines) * i
        draw.SimpleText(Cached(self, i, mult, AxisText), "Crash.Graph.Axis",
            graphX - Sc(6), y, GREY, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end

    draw.SimpleText("1.0x", "Crash.Graph.Axis",
        graphX - Sc(6), graphY + graphH, GREY, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

    local sm = self.SmoothMults
    local smN = #sm
    if smN > 1 then
        local targetWidth = graphW * 0.75
        local fillPoints = 150
        local rawN = #self.GraphPoints

        local compressionRatio = 1
        if rawN > fillPoints then
            compressionRatio = fillPoints / rawN
        end

        local xStep = compressionRatio * targetWidth / fillPoints / 3
        local yScale = graphH / (maxMult - 1)
        local yBase = graphY + graphH
        local graphYMin = graphY
        local graphYMax = graphY + graphH

        draw.NoTexture()

        local crashed = Crash.GameState == "crashed"
        local prevX, prevY, prevMult
        local step = math.max(1, math.ceil(smN / targetWidth))
        local k = 1
        while k <= smN do
            local mult = sm[k]
            local x = graphX + (k - 1) * xStep
            local y = yBase - (mult - 1) * yScale
            if y < graphYMin then y = graphYMin elseif y > graphYMax then y = graphYMax end

            if k > 1 then
                local r, g, b
                if crashed then
                    r, g, b = 255, 100, 100
                else
                    local gradient = math.min(255, 100 + (mult - 1) * 50)
                    r, g, b = gradient, 255 - gradient / 2, 0
                end
                surface.SetDrawColor(r, g, b, 255)
                DrawThickLine(prevX, prevY, x, y, Sc(3))
            end

            prevX, prevY, prevMult = x, y, mult
            if k == smN then break end
            k = math.min(k + step, smN)
        end

        if prevX then
            local r, g, b
            if crashed then
                r, g, b = 255, 100, 100
            else
                local gradient = math.min(255, 100 + (prevMult - 1) * 50)
                r, g, b = gradient, 255 - gradient / 2, 0
            end
            surface.SetDrawColor(r, g, b, 255)
            for j = 1, Sc(4) do
                surface.DrawCircle(prevX, prevY, j)
            end
        end
    elseif #self.GraphPoints == 1 then
        local x = graphX
        local y = graphY + graphH - ((self.GraphPoints[1] - 1) / (maxMult - 1)) * graphH

        surface.SetDrawColor(100, 255, 100)
        for j = 1, Sc(4) do
            surface.DrawCircle(x, y, j)
        end
    end

    self:DrawCashouts(graphX, graphY, graphW, graphH, maxMult)
end

function PANEL:DrawCashouts(graphX, graphY, graphW, graphH, maxMult)
    local cashouts = self.Cashouts
    if not cashouts or #cashouts == 0 then return end

    local targetWidth = graphW * 0.75
    local fillPoints = 150
    local total = #self.GraphPoints
    local compressionRatio = 1
    if total > fillPoints then
        compressionRatio = fillPoints / total
    end

    for i = 1, #cashouts do
        local c = cashouts[i]
        local idx = c.index - self.PointsRemoved

        if idx >= 1 and idx <= total and c.avatar and IsValid(c.avatar) then
            local x = graphX + ((idx - 1) * compressionRatio * targetWidth / fillPoints)
            local y = graphY + graphH - ((c.mult - 1) / (maxMult - 1)) * graphH
            y = math.max(graphY, math.min(graphY + graphH, y))

            surface.SetDrawColor(100, 255, 100, 200)
            local ring = Sc(13)
            for j = 0, Sc(2) do
                surface.DrawCircle(x, y, ring + j)
            end

            c.avatar:SetPos(x - Sc(11), y - Sc(11))
            c.avatar:SetVisible(true)

            draw.SimpleText(c.text, "Crash.Graph.CashoutMult",
                x, y + Sc(16), GREEN, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
        elseif c.avatar and IsValid(c.avatar) then
            c.avatar:SetVisible(false)
        end
    end
end

function PANEL:DrawMultiplier(w, h)
    local mult = self.AnimatedMultiplier
    multColor.r = 100 + math.min(155, (mult - 1) * 50)

    local pulse = math.sin(CurTime() * 1.5) * 0.015
    local scale = 1 + pulse + math.min(0.08, (mult - 1) * 0.005)

    multMatrix:Identity()
    toCenter:SetUnpacked(w/2, h/2, 0)
    toScale:SetUnpacked(scale, scale, 1)
    fromCenter:SetUnpacked(-w/2, -h/2, 0)
    multMatrix:Translate(toCenter)
    multMatrix:Scale(toScale)
    multMatrix:Translate(fromCenter)

    cam.PushModelMatrix(multMatrix)
    draw.SimpleText(Cached(self, "mult", mult, MultText), "Crash.Graph.Multiplier", w/2, h/2, multColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    cam.PopModelMatrix()
end

function PANEL:DrawCrashed(w, h)
    self.CrashAnimation = math.min(1, self.CrashAnimation + FrameTime() * 3)

    local shake = (1 - self.CrashAnimation) * 10
    local offsetX = math.sin(CurTime() * 50) * shake
    local offsetY = math.cos(CurTime() * 50) * shake
    crashColor.a = self.CrashAnimation * 255

    draw.SimpleText(Cached(self, "crashed", Crash.CrashPoint, CrashedText),
        "Crash.Graph.Status", w/2 + offsetX, h/2 + offsetY,
        crashColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

function PANEL:DrawRoundInfo(w, h)
    draw.SimpleText(Cached(self, "round", Crash.RoundID, RoundText),
        "Crash.Graph.Info", Sc(10), Sc(10), INFO, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
end

function PANEL:Think()
    local now = CurTime()
    local resumed = now - (self.LastThinkAt or 0) > 0.5
    self.LastThinkAt = now

    if Crash.GameState == "active" then
        if self.StartTime != Crash.StartTime then
            self.StartTime = Crash.StartTime
            self:ResetGraph()
            self.AnimatedMultiplier = Crash.CurrentMultiplier or 1.00
            self.CrashAnimation = 0
            self.LastPointTime = CurTime()
            self:ClearCashouts()
            Crash.GraphState.StartTime = self.StartTime
        end

        if CurTime() - self.LastPointTime >= 0.05 then
            self:AppendGraphPoint(Crash.CurrentMultiplier)
            self.LastPointTime = CurTime()
        end

        local diff = Crash.CurrentMultiplier - self.AnimatedMultiplier
        self.AnimatedMultiplier = self.AnimatedMultiplier + diff * FrameTime() * 6

        if resumed then
            self.AnimatedMultiplier = Crash.CurrentMultiplier or self.AnimatedMultiplier
        end

        local newTargetMult = 3
        if #self.GraphPoints > 0 then
            local highest = self.HighestMultiplier

            if highest <= 2 then
                newTargetMult = 2.5
            elseif highest <= 3 then
                newTargetMult = 4
            elseif highest <= 5 then
                newTargetMult = 6
            elseif highest <= 10 then
                newTargetMult = 12
            elseif highest <= 20 then
                newTargetMult = 25
            elseif highest <= 50 then
                newTargetMult = 60
            else
                newTargetMult = highest * 1.2
            end
        end

        if newTargetMult != self.TargetMaxMult then
            self.TargetMaxMult = newTargetMult
        end

        if self.CurrentMaxMult != self.TargetMaxMult then
            local diff = self.TargetMaxMult - self.CurrentMaxMult
            local smoothSpeed = math.max(0.5, math.abs(diff) * 0.8)
            local step = diff * FrameTime() * smoothSpeed
            if math.abs(diff) < 0.01 then
                self.CurrentMaxMult = self.TargetMaxMult
            else
                self.CurrentMaxMult = self.CurrentMaxMult + step
            end
        end

        Crash.GraphState.Points = self.GraphPoints
        Crash.GraphState.AnimatedMultiplier = self.AnimatedMultiplier
        Crash.GraphState.CurrentMaxMult = self.CurrentMaxMult
        Crash.GraphState.TargetMaxMult = self.TargetMaxMult
    elseif Crash.GameState == "crashed" then
        if self.AnimatedMultiplier != Crash.CrashPoint then
            self.AnimatedMultiplier = Crash.CrashPoint
            Crash.GraphState.AnimatedMultiplier = self.AnimatedMultiplier
        end
        Crash.GraphState.CrashAnimation = self.CrashAnimation
    else
        if self.StartTime != 0 then
            self.StartTime = 0
            self:ResetGraph()
            self.AnimatedMultiplier = 1.00
            self.CurrentMaxMult = 3
            self.TargetMaxMult = 3
            self:ClearCashouts()

            Crash.GraphState = {
                Points = {},
                StartTime = 0,
                AnimatedMultiplier = 1.00,
                CrashAnimation = 0,
                CurrentMaxMult = 3,
                TargetMaxMult = 3
            }
        end
    end
end

function PANEL:OnRemove()
    Crash.GraphState.Points = self.GraphPoints
    Crash.GraphState.AnimatedMultiplier = self.AnimatedMultiplier
    Crash.GraphState.CurrentMaxMult = self.CurrentMaxMult
    Crash.GraphState.TargetMaxMult = self.TargetMaxMult
    Crash.GraphState.CrashAnimation = self.CrashAnimation

    for i = 1, #(self.Cashouts or {}) do
        local c = self.Cashouts[i]
        if c.avatar and IsValid(c.avatar) then c.avatar:Remove() end
    end
end

vgui.Register("Crash.GameGraph", PANEL)
