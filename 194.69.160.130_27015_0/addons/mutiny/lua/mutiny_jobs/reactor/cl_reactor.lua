-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/reactor/cl_reactor.lua
MReactor = MReactor or {}
MReactor.UI = MReactor.UI or {}

local UI = MReactor.UI
local C = MReactor.Config
local Econ = MReactor.Config.Econ
local Clamp = math.Clamp
local Lerp = Lerp

UI.Data = UI.Data or { zones = {}, rods = {}, rodsCmd = {}, zoneT = {}, zoneVoid = {}, zoneXe = {} }
UI.Data.rodsCmd = UI.Data.rodsCmd or {}
UI.Sm = UI.Sm or {}
UI.loc = UI.loc or {}
UI.locT = UI.locT or {}
UI.Queue = UI.Queue or {}
UI.rodCmd = UI.rodCmd or {}
UI.rodCmdT = UI.rodCmdT or {}

local D = UI.Data
local Sm = UI.Sm

UI.Trend = UI.Trend or { n = {}, temp = {}, rho = {}, void = {} }
UI.LongTrend = UI.LongTrend or { n = {}, temp = {}, rho = {}, void = {}, xe = {}, orm = {}, excess = {}, pressure = {}, flow = {}, drum = {} }
local TREND_MAX = 120
local SHORT_DT = 2
local LONG_MAX = 180
local LONG_DT = 5

local function pushTrend(buf, v)
    buf[#buf + 1] = v
    if #buf > TREND_MAX then table.remove(buf, 1) end
end

local function pushLong(buf, v)
    buf[#buf + 1] = v
    if #buf > LONG_MAX then table.remove(buf, 1) end
end

local function dominantThreat()
    local p = D.period or 99999
    if p > 0 and p < C.PeriodScramThreshold then return "PERIOD COLLAPSING", true end
    if (D.n or 0) > C.PowerScram then return "POWER RUNAWAY", true end
    if (D.rhoDollars or 0) > 0.8 then return "REACTIVITY CRITICAL", true end
    if (D.maxFuelTemp or 0) > C.FuelTempAlarm then return "FUEL OVERHEATING", (D.maxFuelTemp or 0) > C.FuelTempRupture * 0.9 end
    if D.state == MReactor.STATE_ONLINE and (D.flowAvg or 1) < (D.reqFlow or 0) * 0.85 then
        return "COOLANT FLOW LOW", (D.flowAvg or 1) < (D.reqFlow or 0) * 0.55
    end
    if (D.pressure or 7) > C.PressureAlarmHigh then return "STEAM PRESSURE HIGH", (D.pressure or 7) > C.PressureRupture * 0.9 end
    if (D.voidAvg or 0) > 0.35 then return "VOID FRACTION RISING", (D.voidAvg or 0) > 0.6 end
    if (D.peak or 1) > 1.8 then return "FLUX PEAKING", (D.peak or 1) > C.PeakRuptureFactor * 0.9 end
    if p > 0 and p < 25 then return "PERIOD SHORTENING", false end
    return nil
end

local function fmtMoney(n) return zclib.Money.Display(math.Round(n)) end

local XeEquilFull = (C.XenonYield + C.IodineYield) / ((math.log(2) / C.XenonHalfLife) + C.XenonAbsorption)

local _nwFrame, _nwText, _nwCol, _nwFrac = -1, "STANDBY, CORE COLD", nil, 1
function UI.NearestWall()
    local fn = FrameNumber()
    if fn == _nwFrame then return _nwText, _nwCol or zclib.colors["green01"], _nwFrac end
    _nwFrame = fn
    if not D.state or D.state == MReactor.STATE_OFFLINE then
        _nwText, _nwCol, _nwFrac = "STANDBY, CORE COLD", zclib.colors["green01"], 1
        return _nwText, _nwCol, _nwFrac
    end
    local p = Sm.period or 99999
    local periodFrac = (p > 0) and ((p - C.PeriodScramThreshold) / (25 - C.PeriodScramThreshold)) or 5
    local walls = {
        { "FUEL TEMP", (C.FuelTempRupture - (Sm.maxFuelTemp or 270)) / (C.FuelTempRupture - C.FuelTempAlarm), math.Round(Sm.maxFuelTemp or 270) .. "C" },
        { "VOID", (0.60 - (Sm.voidAvg or 0)) / (0.60 - 0.35), math.Round((Sm.voidAvg or 0) * 100) .. "%" },
        { "PRESSURE", (C.PressureRupture - (Sm.pressure or 7)) / (C.PressureRupture - C.PressureAlarmHigh), string.format("%.1f MPa", Sm.pressure or 7) },
        { "DRUM", (160 - math.abs(Sm.drum or 0)) / 140, math.Round(math.abs(Sm.drum or 0)) .. "mm" },
        { "PEAKING", (C.PeakRuptureFactor - (Sm.peak or 1)) / (C.PeakRuptureFactor - 1.8), string.format("%.2f", Sm.peak or 1) },
        { "PERIOD", periodFrac, MReactor.FormatPeriod(p) .. "s" },
    }
    if (Sm.n or 0) > C.OrmPowerThreshold then
        walls[#walls + 1] = { "ORM", ((Sm.orm or 90) - C.OrmFloor) / (C.OrmNormal - C.OrmFloor), math.Round(Sm.orm or 90) .. " rods" }
    end
    local best, bestF
    for _, wdef in ipairs(walls) do
        if not bestF or wdef[2] < bestF then bestF = wdef[2]; best = wdef end
    end
    _nwFrac = Clamp(bestF, 0, 1)
    _nwCol = bestF < 0.25 and zclib.colors["red01"]
        or (bestF < 0.6 and zclib.colors["orange01"] or zclib.colors["green01"])
    _nwText = best[1] .. "   " .. math.Round(_nwFrac * 100) .. "% margin"
    return _nwText, _nwCol, _nwFrac
end

local _pfFrame, _pfPeak, _pfT = -1, 1, 0
function UI.PitForecast()
    local fn = FrameNumber()
    if fn == _pfFrame then return _pfPeak, _pfT end
    _pfFrame = fn
    local ln2 = math.log(2)
    local LambdaI = ln2 / C.IodineHalfLife
    local LambdaXe = ln2 / C.XenonHalfLife
    local IEq = C.IodineYield / LambdaI
    local xe = (D.xenonAvg or 0) * XeEquilFull
    local iod = (D.iodineAvg or 0) * IEq
    local peak, peakT, t = xe, 0, 0
    local step = 15
    for _ = 1, 200 do
        local dtx = step * C.XenonTimeScale
        local dI = -LambdaI * iod
        local dXe = LambdaI * iod - LambdaXe * xe
        iod = math.max(0, iod + dI * dtx)
        xe = math.max(0, xe + dXe * dtx)
        t = t + step
        if xe > peak then peak = xe; peakT = t end
    end
    _pfPeak, _pfT = peak / math.max(XeEquilFull, 1e-9), peakT
    return _pfPeak, _pfT
end

net.Receive("mr_state", function()
    local core = net.ReadEntity()
    UI.ActiveCore = core
    D.state = net.ReadUInt(3)
    D.alarmLevel = net.ReadUInt(2)
    D.alarms = net.ReadUInt(16)
    D.n = net.ReadFloat()
    D.rhoDollars = net.ReadFloat()
    D.period = net.ReadFloat()
    D.maxFuelTemp = net.ReadFloat()
    D.voidAvg = net.ReadFloat()
    D.flowAvg = net.ReadFloat()
    D.reqFlow = net.ReadFloat()
    D.pressure = net.ReadFloat()
    D.drum = net.ReadFloat()
    D.steamRate = net.ReadFloat()
    D.steamQuality = net.ReadFloat()
    D.orm = net.ReadFloat()
    D.xenonAvg = net.ReadFloat()
    D.iodineAvg = net.ReadFloat()
    D.alphaP = net.ReadFloat()
    D.peak = net.ReadFloat()
    D.elecMW = net.ReadFloat()
    D.graphiteTemp = net.ReadFloat()
    D.axialTilt = net.ReadFloat()
    D.decayHeat = net.ReadFloat()
    D.excess = net.ReadFloat()
    D.marketDemand = net.ReadFloat()
    D.marketNext = net.ReadFloat()
    D.trackFactor = net.ReadFloat()
    D.effFactor = net.ReadFloat()
    D.earnings = net.ReadUInt(32)
    D.moneyRate = net.ReadUInt(32)
    D.fuelDeposit = net.ReadUInt(32)
    D.rodCount = net.ReadUInt(4)
    D.auto = net.ReadBool()
    D.setpoint = net.ReadFloat()
    D.shortRod = net.ReadFloat()
    D.feedwater = net.ReadFloat()
    D.turbine = net.ReadFloat()
    D.scramRods = net.ReadFloat()
    D.pump1 = net.ReadFloat()
    D.pump2 = net.ReadFloat()
    for z = 1, C.Zones do
        D.rods[z] = net.ReadFloat()
        D.rodsCmd[z] = net.ReadFloat()
        D.zones[z] = net.ReadFloat()
        D.zoneT[z] = net.ReadFloat()
        D.zoneVoid[z] = net.ReadFloat()
        D.zoneXe[z] = net.ReadFloat()
    end
    local i1 = net.ReadUInt(8)
    local s1 = net.ReadUInt(2)
    local p1 = net.ReadUInt(3)
    local r1 = net.ReadUInt(16)
    local pr1 = net.ReadUInt(7)
    local pd1 = net.ReadBool()
    local ld1 = net.ReadUInt(8)
    D.ev1 = { idx = i1, sev = s1, param = p1, rem = r1 / 10, progress = pr1 / 100, pending = pd1, leadRem = ld1 / 10 }
    local i2 = net.ReadUInt(8)
    local s2 = net.ReadUInt(2)
    local p2 = net.ReadUInt(3)
    local r2 = net.ReadUInt(16)
    local pr2 = net.ReadUInt(7)
    local pd2 = net.ReadBool()
    local ld2 = net.ReadUInt(8)
    D.ev2 = { idx = i2, sev = s2, param = p2, rem = r2 / 10, progress = pr2 / 100, pending = pd2, leadRem = ld2 / 10 }
    if (CurTime() - (UI.shortSampleT or 0)) >= SHORT_DT then
        UI.shortSampleT = CurTime()
        pushTrend(UI.Trend.n, D.n or 0)
        pushTrend(UI.Trend.temp, D.maxFuelTemp or 270)
        pushTrend(UI.Trend.rho, D.rhoDollars or 0)
        pushTrend(UI.Trend.void, D.voidAvg or 0)
    end
    if (CurTime() - (UI.longSampleT or 0)) >= LONG_DT then
        UI.longSampleT = CurTime()
        pushLong(UI.LongTrend.n, D.n or 0)
        pushLong(UI.LongTrend.temp, D.maxFuelTemp or 270)
        pushLong(UI.LongTrend.rho, D.rhoDollars or 0)
        pushLong(UI.LongTrend.void, D.voidAvg or 0)
        pushLong(UI.LongTrend.xe, D.xenonAvg or 0)
        pushLong(UI.LongTrend.orm, D.orm or 90)
        pushLong(UI.LongTrend.excess, D.excess or 0)
        pushLong(UI.LongTrend.pressure, D.pressure or 7)
        pushLong(UI.LongTrend.flow, D.flowAvg or 0)
        pushLong(UI.LongTrend.drum, D.drum or 0)
    end
    if D.state == MReactor.STATE_OFFLINE then
        D.peakMW, D.peakElec, D.bestTrack = 0, 0, 0
        Sm.rhoLag = D.rhoDollars or 0
        UI.MTrace = {}
        UI.MRef = nil
        UI.rodCmd = {}
        UI.rodCmdT = {}
        for k in pairs(UI.LongTrend) do UI.LongTrend[k] = {} end
    else
        D.peakMW = math.max(D.peakMW or 0, (D.n or 0) * C.RatedPowerMW)
        D.peakElec = math.max(D.peakElec or 0, D.elecMW or 0)
        D.bestTrack = math.max(D.bestTrack or 0, D.trackFactor or 0)
        if (D.n or 0) < 1.0 then
            local meanRod = 0
            for z = 1, C.Zones do meanRod = meanRod + (D.rods[z] or 1) end
            meanRod = meanRod / C.Zones
            local withdrawal = 1 - meanRod
            UI.MTrace = UI.MTrace or {}
            if not UI.MRef and meanRod > 0.9 then UI.MRef = math.max(D.n or C.Source, C.Source) end
            if UI.MRef then
                local invM = math.Clamp(UI.MRef / math.max(D.n or 1e-12, 1e-12), 0, 1.25)
                local last = UI.MTrace[#UI.MTrace]
                if not last or math.abs(withdrawal - last.x) > 0.008 then
                    UI.MTrace[#UI.MTrace + 1] = { x = withdrawal, y = invM }
                    if #UI.MTrace > 80 then table.remove(UI.MTrace, 1) end
                end
            end
        end
    end
    D.lastUpdate = CurTime()
end)

UI.EventInfo = UI.EventInfo or {}

local EV_FONTS = { "zclib_font_mediumsmall", "zclib_font_small", "zclib_font_smoll" }
local function evFitFont(text, maxW)
    local f
    for i = 1, #EV_FONTS do
        f = zclib.GetFont(EV_FONTS[i])
        surface.SetFont(f)
        local tw = surface.GetTextSize(text)
        if tw <= maxW then return f end
    end
    return f
end

local function evTrunc(text, font, maxW)
    surface.SetFont(font)
    local tw = surface.GetTextSize(text)
    if tw <= maxW then return text end
    local t = text
    while #t > 4 do
        t = string.sub(t, 1, #t - 4)
        surface.SetFont(font)
        if surface.GetTextSize(t .. "...") <= maxW then return t .. "..." end
    end
    return t
end

local function evPing(pitch)
    local lp = LocalPlayer()
    if IsValid(lp) then lp:EmitSound("buttons/blip1.wav", 68, pitch, 0.5) end
end

net.Receive("mr_event", function()
    local core = net.ReadEntity()
    local idx = net.ReadUInt(8)
    local sev = net.ReadUInt(2)
    local sub = net.ReadString()
    local telegraph = net.ReadString()
    local recover = net.ReadString()
    local desc = net.ReadString()
    local hint = net.ReadString()
    local param = net.ReadUInt(3)
    local slot = net.ReadUInt(2)
    if slot < 1 then slot = 1 end
    UI.EventInfo[slot] = { idx = idx, sev = sev, sub = sub, telegraph = telegraph, recover = recover, desc = desc, hint = hint, param = param, flash = CurTime() }
    if sev >= 3 then
        surface.PlaySound("ambient/alarms/klaxon1.wav")
    elseif sev == 2 then
        surface.PlaySound("ambient/alarms/warningbell1.wav")
    else
        surface.PlaySound("buttons/button17.wav")
    end
end)

net.Receive("mr_event_clear", function()
    net.ReadEntity()
    surface.PlaySound("buttons/button9.wav")
end)

net.Receive("mr_dispatch", function()
    net.ReadEntity()
    local target = net.ReadFloat()
    local current = net.ReadFloat()
    local rising = target >= current
    local emergency = target >= 1.0 or target <= 0.45
    evPing(rising and 122 or 104)
    timer.Simple(0.16, function() evPing(rising and 150 or 88) end)
    if emergency then timer.Simple(0.32, function() evPing(rising and 168 or 76) end) end
end)

UI.Annun = UI.Annun or { acked = 0, last = 0, firstOut = 0, muteBuzzer = false }

local function annunUpdate()
    local a = D.alarms or 0
    local newly = bit.band(a, bit.bnot(UI.Annun.last))
    if newly ~= 0 then
        UI.Annun.muteBuzzer = false
        if UI.Annun.firstOut == 0 then
            for i = 1, MReactor.ALARM_COUNT do
                if bit.band(newly, bit.lshift(1, i - 1)) ~= 0 then UI.Annun.firstOut = i break end
            end
        end
    end
    if a == 0 then
        UI.Annun.firstOut = 0
        UI.Annun.acked = 0
        UI.Annun.muteBuzzer = false
    end
    UI.Annun.acked = bit.band(UI.Annun.acked, a)
    UI.Annun.last = a
end

local function ctlServer(key)
    if key == "setpoint" then return D.setpoint or 0 end
    if key == "shortRod" then return D.shortRod or 0.5 end
    if key == "feedwater" then return D.feedwater or 0.5 end
    if key == "turbine" then return D.turbine or 0 end
    if key == "pump1" then return D.pump1 or 0 end
    if key == "pump2" then return D.pump2 or 0 end
    return 0
end

local function getCtl(key)
    if UI.loc[key] == nil then UI.loc[key] = ctlServer(key) end
    return UI.loc[key]
end

local function setCtl(key, v)
    UI.loc[key] = v
    UI.locT[key] = CurTime()
end

local function rodCmd(z)
    if UI.rodCmd[z] == nil then UI.rodCmd[z] = D.rodsCmd[z] or D.rods[z] or 1 end
    return UI.rodCmd[z]
end

local function setRodCmd(z, v)
    UI.rodCmd[z] = v
    UI.rodCmdT[z] = CurTime()
end

local function send(action, writeFn, immediate)
    local core = UI.ActiveCore
    if not IsValid(core) then return end
    if immediate then
        net.Start("mr_input")
        net.WriteEntity(core)
        net.WriteUInt(action, 5)
        if writeFn then writeFn() end
        net.SendToServer()
    end
end

local function queue(key, action, writeFn)
    UI.Queue[key] = { action = action, fn = writeFn }
end

local function startDrain()
    timer.Create("mr_send", 0.1, 0, function()
        if not IsValid(UI.ActiveCore) then return end
        for key, item in pairs(UI.Queue) do
            UI.Queue[key] = nil
            net.Start("mr_input")
            net.WriteEntity(UI.ActiveCore)
            net.WriteUInt(item.action, 5)
            item.fn()
            net.SendToServer()
        end
    end)
end

local function stopDrain()
    timer.Remove("mr_send")
    UI.Queue = {}
end

local SMOOTH_KEYS = { "n", "rhoDollars", "maxFuelTemp", "voidAvg", "flowAvg", "reqFlow",
    "pressure", "drum", "orm", "xenonAvg", "iodineAvg", "alphaP", "peak", "elecMW", "graphiteTemp", "axialTilt", "scramRods", "decayHeat",
    "marketDemand", "trackFactor", "effFactor" }
local CTL_KEYS = { "setpoint", "shortRod", "feedwater", "turbine", "pump1", "pump2" }

local function smooth()
    local ft = FrameTime() * 9
    for _, k in ipairs(SMOOTH_KEYS) do
        Sm[k] = Lerp(ft, Sm[k] or (D[k] or 0), D[k] or 0)
    end
    local rawInv = 0
    local dp = D.period or 99999
    if dp ~= 0 and math.abs(dp) < 99999 then rawInv = 1 / dp end
    Sm.invPeriod = Lerp(ft, Sm.invPeriod or rawInv, rawInv)
    Sm.period = (math.abs(Sm.invPeriod) > 1e-6) and (1 / Sm.invPeriod) or 99999
    Sm.rhoLag = Lerp(FrameTime() * 0.4, Sm.rhoLag or (D.rhoDollars or 0), D.rhoDollars or 0)
    Sm.zones = Sm.zones or {}
    for z = 1, C.Zones do
        Sm.zones[z] = Lerp(ft, Sm.zones[z] or (D.zones[z] or 1 / C.Zones), D.zones[z] or 1 / C.Zones)
    end
    for _, k in ipairs(CTL_KEYS) do
        if (CurTime() - (UI.locT[k] or 0)) > 0.45 then UI.loc[k] = ctlServer(k) end
    end
    for z = 1, C.Zones do
        if (CurTime() - (UI.rodCmdT[z] or 0)) > 0.45 then UI.rodCmd[z] = D.rodsCmd[z] or UI.rodCmd[z] end
    end
end

local function statusColor()
    if D.alarmLevel == 2 then return zclib.colors["red01"] end
    if D.alarmLevel == 1 then return zclib.colors["orange01"] end
    if D.state == MReactor.STATE_SCRAM then return zclib.colors["blue01"] end
    return zclib.colors["green01"]
end

local function readout(parent, label, getText, getColor, tall)
    local p = vgui.Create("DPanel", parent)
    p:SetTall((tall or 30) * zclib.hM)
    p:Dock(TOP)
    p:DockMargin(0, 0, 0, 4 * zclib.hM)
    p.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, zclib.colors["black_a50"])
        draw.SimpleText(label, zclib.GetFont("zclib_font_small"), 8 * zclib.wM, h * 0.5,
            zclib.colors["text01"], TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(getText(), zclib.GetFont("zclib_font_mediumsmall"), w - 8 * zclib.wM, h * 0.5,
            getColor and getColor() or color_white, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end
    return p
end

local function addScramButton(parent)
    local scram = UI.ActionButton(parent, "EMERGENCY SCRAM  (AZ-5)", zclib.colors["red01"], function(s)
        send(10, nil, true)
        s:Lock(1)
    end, function() return D.state == MReactor.STATE_ONLINE end)
    scram.Paint = function(s, w, h)
        local enabled = D.state == MReactor.STATE_ONLINE
        local locked = CurTime() < s.lockUntil
        s.hv = Lerp(FrameTime() * 10, s.hv or 0, (enabled and not locked and s:IsHovered()) and 1 or 0)
        local col = enabled and zclib.colors["red01"] or zclib.colors["ui02_grey"]
        zclib.util.DrawOutlinedBox(0, 0, w, h, 2, col)
        draw.RoundedBox(4, 2, 2, w - 4, h - 4, ColorAlpha(col, (enabled and 22 or 8) + (s.hv or 0) * 26))
        local tc = (locked or not enabled) and zclib.colors["ui02_grey"] or zclib.colors["red01"]
        draw.SimpleText("EMERGENCY SCRAM  (AZ-5)", zclib.GetFont("zclib_font_mediumsmall"), w * 0.5, h * 0.5,
            tc, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        if locked then
            local f = (s.lockUntil - CurTime()) / 1.5
            surface.SetDrawColor(0, 0, 0, 120)
            surface.DrawRect(0, 0, w * Clamp(f, 0, 1), h)
        end
    end
    return scram
end

local function addStartButton(parent)
    local startBtn = UI.ActionButton(parent, "START UP", zclib.colors["green01"], function(s)
        if D.state == MReactor.STATE_SCRAM then
            send(11, nil, true)
        else
            send(9, nil, true)
        end
        s:Lock(1)
    end, function()
        return (D.state == MReactor.STATE_OFFLINE and (D.rodCount or 0) > 0) or D.state == MReactor.STATE_SCRAM
    end)
    startBtn.Paint = function(s, w, h)
        local scrammed = D.state == MReactor.STATE_SCRAM
        local offline = D.state == MReactor.STATE_OFFLINE
        local enabled = (offline and (D.rodCount or 0) > 0) or scrammed
        local col = not enabled and zclib.colors["ui02_grey"]
            or (scrammed and zclib.colors["blue01"] or zclib.colors["green01"])
        s.hv = Lerp(FrameTime() * 10, s.hv or 0, (enabled and s:IsHovered()) and 1 or 0)
        zclib.util.DrawOutlinedBox(0, 0, w, h, 2, col)
        draw.RoundedBox(4, 2, 2, w - 4, h - 4, ColorAlpha(col, (enabled and 22 or 8) + (s.hv or 0) * 26))
        draw.SimpleText(scrammed and "RESET SCRAM" or (offline and "START UP" or "RUNNING"),
            zclib.GetFont("zclib_font_mediumsmall"), w * 0.5, h * 0.5, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    return startBtn
end

local function buildReactorTab(panel)
    panel:DockPadding(10 * zclib.wM, 10 * zclib.hM, 10 * zclib.wM, 10 * zclib.hM)

    local left = vgui.Create("DPanel", panel)
    left:SetWide(360 * zclib.wM)
    left:Dock(LEFT)
    left.Paint = function() end

    local gauges = vgui.Create("DPanel", left)
    gauges:SetTall(168 * zclib.hM)
    gauges:Dock(TOP)
    gauges.Paint = function(s, w, h)
        draw.RoundedBox(5, 0, 0, w, h, zclib.colors["ui00"])
        local r = h * 0.30
        local y = h * 0.40
        UI.ArcGauge(w * 0.17, y, r, Clamp((Sm.n or 0) / 1.3, 0, 1), UI.DangerColor((Sm.n or 0) / 1.3),
            math.Round((Sm.n or 0) * 100) .. "%", "POWER", 1.0 / 1.3)
        UI.ArcGauge(w * 0.5, y, r, ((Sm.rhoLag or 0) + 1) / 2, UI.DangerColor(Clamp((Sm.rhoLag or 0), 0, 1)),
            string.format("%+.2f", Sm.rhoLag or 0), "REACTIVITY $", 0.9)
        UI.ArcGauge(w * 0.83, y, r, Clamp(((Sm.maxFuelTemp or 270) - 270) / (C.FuelTempRupture - 270), 0, 1),
            UI.DangerColor(((Sm.maxFuelTemp or 270) - 270) / (C.FuelTempRupture - 270)),
            math.Round(Sm.maxFuelTemp or 270) .. "C", "CORE TEMP", 0.85)
        local gp = Sm.period or 99999
        if gp > 0 and gp < 400 then
            UI.GhostNeedle(w * 0.17, y, r, Clamp((Sm.n or 0) * math.exp(6 / gp), 0, 1.3) / 1.3, zclib.colors["text01"])
        elseif gp < 0 and gp > -400 then
            UI.GhostNeedle(w * 0.17, y, r, Clamp((Sm.n or 0) * math.exp(6 / gp), 0, 1.3) / 1.3, zclib.colors["blue01"])
        end
        local threat, crit = dominantThreat()
        if threat then
            local pulse = 0.5 + 0.5 * math.sin(CurTime() * (crit and 9 or 4))
            local col = crit and zclib.colors["red01"] or zclib.colors["orange01"]
            draw.SimpleText(threat, zclib.GetFont("zclib_font_small"), w * 0.5, h - 6 * zclib.hM,
                ColorAlpha(col, 150 + 105 * pulse), TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)
        end
    end

    local digi = vgui.Create("DPanel", left)
    digi:Dock(FILL)
    digi:DockMargin(0, 8 * zclib.hM, 0, 0)
    digi:DockPadding(8 * zclib.wM, 8 * zclib.hM, 8 * zclib.wM, 8 * zclib.hM)
    digi.Paint = function(s, w, h) draw.RoundedBox(5, 0, 0, w, h, zclib.colors["ui00"]) end

    local nwPanel = vgui.Create("DPanel", digi)
    nwPanel:SetTall(48 * zclib.hM)
    nwPanel:Dock(TOP)
    nwPanel:DockMargin(0, 0, 0, 4 * zclib.hM)
    nwPanel.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, zclib.colors["black_a50"])
        local txt, col, frac = UI.NearestWall()
        draw.SimpleText("NEAREST LIMIT", zclib.GetFont("zclib_font_small"), 8 * zclib.wM, 12 * zclib.hM,
            zclib.colors["text01"], TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(txt, zclib.GetFont("zclib_font_mediumsmall"), 8 * zclib.wM, h - 19 * zclib.hM,
            col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        UI.HBar(8 * zclib.wM, h - 8 * zclib.hM, w - 16 * zclib.wM, 3 * zclib.hM, frac or 1, col)
    end
    readout(digi, "REACTOR PERIOD", function()
        local p = Sm.period or 99999
        return MReactor.FormatPeriod(p) .. " s"
    end, function()
        local p = Sm.period or 99999
        if p > 0 and p < C.PeriodScramThreshold then return zclib.colors["red01"] end
        if p > 0 and p < 25 then return zclib.colors["orange01"] end
        return zclib.colors["green01"]
    end)
    readout(digi, "STARTUP RATE", function()
        local p = Sm.period or 99999
        if math.abs(p) >= 9999 then return "0.0 DPM" end
        return string.format("%+.2f DPM", 26 / p)
    end)
    readout(digi, "OPER. MARGIN (ORM)", function()
        if (Sm.n or 0) <= C.OrmPowerThreshold then return math.Round(Sm.orm or 90) .. " rods  (idle)" end
        return math.Round(Sm.orm or 90) .. " rods"
    end, function()
        if (Sm.n or 0) <= C.OrmPowerThreshold then return zclib.colors["text01"] end
        local o = Sm.orm or 90
        if o < C.OrmFloor then return zclib.colors["red01"] end
        if o < C.OrmNormal then return zclib.colors["orange01"] end
        return zclib.colors["green01"]
    end)
    readout(digi, "XENON POISON", function()
        return math.Round((Sm.xenonAvg or 0) * 100) .. "%"
    end, function()
        return (Sm.xenonAvg or 0) > 1.3 and zclib.colors["orange01"] or zclib.colors["text01"]
    end)
    readout(digi, "IODINE-135 (pit fuel)", function()
        return math.Round((Sm.iodineAvg or 0) * 100) .. "%"
    end, function()
        return (Sm.iodineAvg or 0) > 1.2 and zclib.colors["orange01"] or zclib.colors["text01"]
    end)
    readout(digi, "VOID FRACTION", function()
        return math.Round((Sm.voidAvg or 0) * 100) .. "%"
    end, function()
        return (Sm.voidAvg or 0) > 0.35 and zclib.colors["orange01"] or zclib.colors["blue01"]
    end)

    local center = vgui.Create("DPanel", panel)
    center:Dock(FILL)
    center:DockMargin(10 * zclib.wM, 0, 10 * zclib.wM, 0)
    center:DockPadding(0, 8 * zclib.hM, 0, 0)
    center.Paint = function(s, w, h) draw.RoundedBox(5, 0, 0, w, h, zclib.colors["ui00"]) end

    UI.loc.coreLayer = UI.loc.coreLayer or 1
    local layerRow = vgui.Create("DPanel", center)
    layerRow:Dock(TOP)
    layerRow:SetTall(26 * zclib.hM)
    layerRow:DockMargin(10 * zclib.wM, 0, 10 * zclib.wM, 0)
    layerRow.Paint = function() end
    for i, name in ipairs({ "FLUX", "VOID", "XENON" }) do
        local b = UI.TabButton(layerRow, name, function() UI.loc.coreLayer = i end)
        b:Dock(LEFT)
        b:SetWide(78 * zclib.wM)
        b:DockMargin(0, 0, 5 * zclib.wM, 0)
        b.Think = function(s) s:SetSelected(UI.loc.coreLayer == i) end
    end

    local map = vgui.Create("DPanel", center)
    map:Dock(FILL)
    map.Paint = function(s, w, h)
        local layer = UI.loc.coreLayer or 1
        local title = layer == 1 and "CORE FLUX  (zone peaking)"
            or (layer == 2 and "VOID FRACTION  (by zone)" or "XENON-135 POISON  (by zone)")
        draw.SimpleText(title, zclib.GetFont("zclib_font_medium"), w * 0.5, 12 * zclib.hM,
            zclib.colors["orange01"], TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        local sz = math.min(w, h) * 0.74
        local mx, my = (w - sz) * 0.5, h * 0.5 - sz * 0.5 + 6 * zclib.hM
        if layer == 1 then
            local flux = {}
            for z = 1, C.Zones do flux[z] = (Sm.zones and Sm.zones[z] or D.zones[z] or 1 / C.Zones) * C.Zones end
            UI.CartogramLayer(mx, my, sz, flux, function(v) return UI.ZoneColor(v) end,
                function(v) return string.format("%.1f", v) end)
        elseif layer == 2 then
            UI.CartogramLayer(mx, my, sz, D.zoneVoid, function(v) return UI.DangerColor((v or 0) / 0.6) end,
                function(v) return math.Round((v or 0) * 100) .. "%" end)
        else
            local xe = {}
            for z = 1, C.Zones do xe[z] = (D.zoneXe[z] or 0) / XeEquilFull end
            UI.CartogramLayer(mx, my, sz, xe, function(v) return UI.DangerColor((v or 0) / 1.3) end,
                function(v) return math.Round((v or 0) * 100) .. "%" end)
        end
        local peak = Sm.peak or 1
        local pc = peak > C.PeakRuptureFactor * 0.9 and zclib.colors["red01"]
            or (peak > 1.8 and zclib.colors["orange01"] or zclib.colors["green01"])
        draw.SimpleText("PEAKING FACTOR  " .. string.format("%.2f", peak), zclib.GetFont("zclib_font_mediumsmall"),
            w * 0.5, h - 12 * zclib.hM, pc, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    local right = vgui.Create("DPanel", panel)
    right:SetWide(360 * zclib.wM)
    right:Dock(RIGHT)
    right.Paint = function() end

    local masterRow = vgui.Create("DPanel", right)
    masterRow:SetTall(44 * zclib.hM)
    masterRow:Dock(TOP)
    masterRow:DockMargin(0, 0, 0, 8 * zclib.hM)
    masterRow.Paint = function() end

    local onlineOnly = function() return D.state == MReactor.STATE_ONLINE end
    local function nudgeMaster(d)
        for z = 1, C.Zones do
            setRodCmd(z, Clamp(math.Round(rodCmd(z) * 100) / 100 + d, 0, 1))
            local zz = z
            queue("rod" .. zz, 1, function() net.WriteUInt(zz, 3) net.WriteFloat(UI.rodCmd[zz]) end)
        end
    end
    local mMinus = UI.StepButton(masterRow, "- 1%", function() nudgeMaster(-0.01) end, onlineOnly)
    mMinus:Dock(LEFT)
    mMinus:SetWide(46 * zclib.wM)
    local mPlus = UI.StepButton(masterRow, "+ 1%", function() nudgeMaster(0.01) end, onlineOnly)
    mPlus:Dock(RIGHT)
    mPlus:SetWide(46 * zclib.wM)

    local master = UI.HSlider(masterRow, "MASTER RODS", function()
        local sum = 0
        for z = 1, C.Zones do sum = sum + rodCmd(z) end
        return sum / C.Zones
    end, function(v)
        for z = 1, C.Zones do setRodCmd(z, v) end
        queue("master", 2, function() net.WriteFloat(v) end)
    end, function(val) return math.Round(val * 100) .. "% in" end,
        onlineOnly, function()
            local sum = 0
            for z = 1, C.Zones do sum = sum + (D.rods[z] or 1) end
            return sum / C.Zones
        end, { grab = true })
    master:Dock(FILL)
    master:DockMargin(6 * zclib.wM, 0, 6 * zclib.wM, 0)

    local rodsBox = vgui.Create("DPanel", right)
    rodsBox:SetTall(160 * zclib.hM)
    rodsBox:Dock(TOP)
    rodsBox:DockPadding(8 * zclib.wM, 22 * zclib.hM, 8 * zclib.wM, 8 * zclib.hM)
    rodsBox.Paint = function(s, w, h)
        draw.RoundedBox(5, 0, 0, w, h, zclib.colors["ui00"])
        if D.state == MReactor.STATE_SCRAM then
            local p = Sm.scramRods or 0
            local pulse = 0.5 + 0.5 * math.sin(CurTime() * 8)
            draw.SimpleText("AZ-5 EMERGENCY RODS  " .. math.Round(p * 100) .. "%", zclib.GetFont("zclib_font_small"),
                8 * zclib.wM, 10 * zclib.hM, ColorAlpha(zclib.colors["red01"], 180 + 75 * pulse),
                TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            UI.HBar(8 * zclib.wM, 18 * zclib.hM, w - 16 * zclib.wM, 3 * zclib.hM, p, zclib.colors["red01"])
        else
            draw.SimpleText("ROD TRIM (per zone)", zclib.GetFont("zclib_font_small"), 8 * zclib.wM, 11 * zclib.hM,
                zclib.colors["orange01"], TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    end
    for z = 1, C.Zones do
        local rs = UI.VRodSlider(rodsBox, "Z" .. z, function() return rodCmd(z) end, function(v)
            setRodCmd(z, v)
            local zz = z
            queue("rod" .. zz, 1, function() net.WriteUInt(zz, 3) net.WriteFloat(v) end)
        end, function() return D.state == MReactor.STATE_ONLINE end,
            function() return D.rods[z] or 1 end)
        rs:Dock(LEFT)
        rs:DockMargin(2 * zclib.wM, 0, 2 * zclib.wM, 0)
        rs:SetWide(42 * zclib.wM)
    end

    local arBox = vgui.Create("DPanel", right)
    arBox:Dock(FILL)
    arBox:DockMargin(0, 8 * zclib.hM, 0, 0)
    arBox:DockPadding(8 * zclib.wM, 8 * zclib.hM, 8 * zclib.wM, 8 * zclib.hM)
    arBox.Paint = function(s, w, h) draw.RoundedBox(5, 0, 0, w, h, zclib.colors["ui00"]) end

    UI.SectionTitle(arBox, "AXIAL FLUX")

    local axView = vgui.Create("DPanel", arBox)
    axView:Dock(TOP)
    axView:SetTall(40 * zclib.hM)
    axView:DockMargin(0, 2 * zclib.hM, 0, 0)
    axView.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, zclib.colors["black_a50"])
        local tilt = Clamp(Sm.axialTilt or 0, -1, 1)
        local bx, bw = 12 * zclib.wM, w - 24 * zclib.wM
        local by, bh = 14 * zclib.hM, 10 * zclib.hM
        draw.RoundedBox(2, bx, by, bw, bh, zclib.colors["black_a100"])
        local cx = bx + bw * 0.5
        local col = tilt > 0.4 and zclib.colors["orange01"] or zclib.colors["blue01"]
        if tilt >= 0 then
            surface.SetDrawColor(col)
            surface.DrawRect(cx, by, bw * 0.5 * tilt, bh)
        else
            surface.SetDrawColor(zclib.colors["blue01"])
            surface.DrawRect(cx + bw * 0.5 * tilt, by, -bw * 0.5 * tilt, bh)
        end
        surface.SetDrawColor(210, 210, 210)
        surface.DrawRect(cx - 1, by - 3 * zclib.hM, 2, bh + 6 * zclib.hM)
        draw.SimpleText("bottom peaked", zclib.GetFont("zclib_font_smoll"), bx, by + bh + 3 * zclib.hM,
            zclib.colors["ui02_grey"], TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        draw.SimpleText("top peaked", zclib.GetFont("zclib_font_smoll"), bx + bw, by + bh + 3 * zclib.hM,
            zclib.colors["ui02_grey"], TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
    end

    local short = UI.HSlider(arBox, "Axial Trim", function() return getCtl("shortRod") end, function(v)
        setCtl("shortRod", v)
        queue("shortRod", 5, function() net.WriteFloat(v) end)
    end, function(val)
        if val < 0.42 then return "BOTTOM" elseif val > 0.58 then return "TOP" else return "FLAT" end
    end, function() return D.state == MReactor.STATE_ONLINE end)
    short:SetTall(40 * zclib.hM)
    short:Dock(TOP)
    short:DockMargin(0, 6 * zclib.hM, 0, 0)

    local bottom = vgui.Create("DPanel", panel)
    bottom:SetTall(56 * zclib.hM)
    bottom:Dock(BOTTOM)
    bottom:DockMargin(0, 10 * zclib.hM, 0, 0)
    bottom.Paint = function() end

    local scram = UI.ActionButton(bottom, "EMERGENCY SCRAM  (AZ-5)", zclib.colors["red01"], function(s)
        send(10, nil, true)
        s:Lock(1)
    end, function() return D.state == MReactor.STATE_ONLINE end)
    scram:Dock(FILL)
    scram.Paint = function(s, w, h)
        local enabled = D.state == MReactor.STATE_ONLINE
        local locked = CurTime() < s.lockUntil
        s.hv = Lerp(FrameTime() * 10, s.hv or 0, (enabled and not locked and s:IsHovered()) and 1 or 0)
        local col = enabled and zclib.colors["red01"] or zclib.colors["ui02_grey"]
        zclib.util.DrawOutlinedBox(0, 0, w, h, 2, col)
        draw.RoundedBox(4, 2, 2, w - 4, h - 4, ColorAlpha(col, (enabled and 22 or 8) + (s.hv or 0) * 26))
        local tc = (locked or not enabled) and zclib.colors["ui02_grey"] or zclib.colors["red01"]
        draw.SimpleText("EMERGENCY SCRAM  (AZ-5)", zclib.GetFont("zclib_font_mediumsmall"), w * 0.5, h * 0.5,
            tc, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        if locked then
            local f = (s.lockUntil - CurTime()) / 1.5
            surface.SetDrawColor(0, 0, 0, 120)
            surface.DrawRect(0, 0, w * Clamp(f, 0, 1), h)
        end
    end

    local startBtn = UI.ActionButton(bottom, "START UP", zclib.colors["green01"], function(s)
        if D.state == MReactor.STATE_SCRAM then
            send(11, nil, true)
        else
            send(9, nil, true)
        end
        s:Lock(1)
    end, function()
        return (D.state == MReactor.STATE_OFFLINE and (D.rodCount or 0) > 0) or D.state == MReactor.STATE_SCRAM
    end)
    startBtn:SetWide(150 * zclib.wM)
    startBtn:Dock(LEFT)
    startBtn:DockMargin(0, 0, 10 * zclib.wM, 0)
    startBtn.Paint = function(s, w, h)
        local scrammed = D.state == MReactor.STATE_SCRAM
        local offline = D.state == MReactor.STATE_OFFLINE
        local enabled = (offline and (D.rodCount or 0) > 0) or scrammed
        local col = not enabled and zclib.colors["ui02_grey"]
            or (scrammed and zclib.colors["blue01"] or zclib.colors["green01"])
        s.hv = Lerp(FrameTime() * 10, s.hv or 0, (enabled and s:IsHovered()) and 1 or 0)
        zclib.util.DrawOutlinedBox(0, 0, w, h, 2, col)
        draw.RoundedBox(4, 2, 2, w - 4, h - 4, ColorAlpha(col, (enabled and 22 or 8) + (s.hv or 0) * 26))
        draw.SimpleText(scrammed and "RESET SCRAM" or (offline and "START UP" or "RUNNING"),
            zclib.GetFont("zclib_font_mediumsmall"), w * 0.5, h * 0.5, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

local function buildCoolantTab(panel)
    panel:DockPadding(12 * zclib.wM, 12 * zclib.hM, 12 * zclib.wM, 12 * zclib.hM)

    local left = vgui.Create("DPanel", panel)
    left:Dock(LEFT)
    left:SetWide(420 * zclib.wM)
    left:DockPadding(10 * zclib.wM, 10 * zclib.hM, 10 * zclib.wM, 10 * zclib.hM)
    left.Paint = function(s, w, h) draw.RoundedBox(5, 0, 0, w, h, zclib.colors["ui00"]) end

    UI.SectionTitle(left, "MAIN CIRCULATION PUMPS")
    for loop = 1, 2 do
        local key = "pump" .. loop
        local ps = UI.HSlider(left, "Pump Loop " .. loop, function() return getCtl(key) end, function(v)
            setCtl(key, v)
            local ll = loop
            queue(key, 6, function() net.WriteUInt(ll, 2) net.WriteFloat(v) end)
        end)
        ps:SetTall(40 * zclib.hM)
        ps:Dock(TOP)
        ps:DockMargin(0, 4 * zclib.hM, 0, 0)
    end

    local flowInfo = vgui.Create("DPanel", left)
    flowInfo:SetTall(36 * zclib.hM)
    flowInfo:Dock(TOP)
    flowInfo:DockMargin(0, 8 * zclib.hM, 0, 0)
    flowInfo.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, zclib.colors["black_a50"])
        local flow = Sm.flowAvg or 0
        local req = Sm.reqFlow or 0
        local ok = flow >= req * 0.9
        draw.SimpleText("FLOW vs REQUIRED", zclib.GetFont("zclib_font_small"), 8 * zclib.wM, h * 0.32,
            zclib.colors["text01"], TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(math.Round(flow * 100) .. "% / " .. math.Round(req * 100) .. "%",
            zclib.GetFont("zclib_font_small"), w - 8 * zclib.wM, h * 0.32,
            ok and zclib.colors["green01"] or zclib.colors["red01"], TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        UI.HBar(8 * zclib.wM, h * 0.66, w - 16 * zclib.wM, 6 * zclib.hM, flow,
            ok and zclib.colors["blue01"] or zclib.colors["red01"])
        local rx = 8 * zclib.wM + (w - 16 * zclib.wM) * Clamp(req, 0, 1)
        surface.SetDrawColor(255, 255, 255)
        surface.DrawRect(rx, h * 0.66 - 3 * zclib.hM, 2, 12 * zclib.hM)
    end

    UI.SectionTitle(left, "FEEDWATER")
    local fwRow = vgui.Create("DPanel", left)
    fwRow:SetTall(40 * zclib.hM)
    fwRow:Dock(TOP)
    fwRow:DockMargin(0, 4 * zclib.hM, 0, 0)
    fwRow.Paint = function() end

    local function setFeedwater(v)
        setCtl("feedwater", v)
        queue("feedwater", 7, function() net.WriteFloat(v) end)
    end
    local function nudgeFeedwater(d)
        setFeedwater(Clamp(math.Round(getCtl("feedwater") * 1000) / 1000 + d, 0, 1))
    end
    local fwMinus = UI.StepButton(fwRow, "- 1%", function() nudgeFeedwater(-0.01) end)
    fwMinus:Dock(LEFT)
    fwMinus:SetWide(46 * zclib.wM)
    local fwPlus = UI.StepButton(fwRow, "+ 1%", function() nudgeFeedwater(0.01) end)
    fwPlus:Dock(RIGHT)
    fwPlus:SetWide(46 * zclib.wM)

    local fw = UI.HSlider(fwRow, "Feedwater Valve", function() return getCtl("feedwater") end, setFeedwater,
        function(val) return string.format("%.1f", val * 100) .. "%" end, nil, nil, { step = 0.001 })
    fw:Dock(FILL)
    fw:DockMargin(6 * zclib.wM, 0, 6 * zclib.wM, 0)

    local fwFineRow = vgui.Create("DPanel", left)
    fwFineRow:SetTall(24 * zclib.hM)
    fwFineRow:Dock(TOP)
    fwFineRow:DockMargin(0, 4 * zclib.hM, 0, 0)
    fwFineRow.Paint = function() end

    local fwFineMinus = UI.StepButton(fwFineRow, "- 0.1%", function() nudgeFeedwater(-0.001) end)
    fwFineMinus:Dock(LEFT)
    fwFineMinus:SetWide(46 * zclib.wM)
    local fwFinePlus = UI.StepButton(fwFineRow, "+ 0.1%", function() nudgeFeedwater(0.001) end)
    fwFinePlus:Dock(RIGHT)
    fwFinePlus:SetWide(46 * zclib.wM)

    local fwFineHint = vgui.Create("DPanel", fwFineRow)
    fwFineHint:Dock(FILL)
    fwFineHint:DockMargin(6 * zclib.wM, 0, 6 * zclib.wM, 0)
    fwFineHint.Paint = function(s, w, h)
        draw.SimpleText("fine trim", zclib.GetFont("zclib_font_smoll"), w * 0.5, h * 0.5,
            zclib.colors["ui02_grey"], TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    local right = vgui.Create("DPanel", panel)
    right:Dock(FILL)
    right:DockMargin(12 * zclib.wM, 0, 0, 0)
    right:DockPadding(10 * zclib.wM, 10 * zclib.hM, 10 * zclib.wM, 10 * zclib.hM)
    right.Paint = function(s, w, h) draw.RoundedBox(5, 0, 0, w, h, zclib.colors["ui00"]) end

    UI.SectionTitle(right, "STEAM / TURBINE")
    local turbRow = vgui.Create("DPanel", right)
    turbRow:SetTall(40 * zclib.hM)
    turbRow:Dock(TOP)
    turbRow:DockMargin(0, 4 * zclib.hM, 0, 0)
    turbRow.Paint = function() end

    local turbOnline = function() return D.state == MReactor.STATE_ONLINE end
    local function setTurbine(v)
        setCtl("turbine", v)
        queue("turbine", 8, function() net.WriteFloat(v) end)
    end
    local function nudgeTurbine(d)
        setTurbine(Clamp(math.Round(getCtl("turbine") * 100) / 100 + d, 0, 1))
    end
    local tMinus = UI.StepButton(turbRow, "- 1%", function() nudgeTurbine(-0.01) end, turbOnline)
    tMinus:Dock(LEFT)
    tMinus:SetWide(46 * zclib.wM)
    local tPlus = UI.StepButton(turbRow, "+ 1%", function() nudgeTurbine(0.01) end, turbOnline)
    tPlus:Dock(RIGHT)
    tPlus:SetWide(46 * zclib.wM)

    local turb = UI.HSlider(turbRow, "Turbine Valve", function() return getCtl("turbine") end, setTurbine, nil, turbOnline)
    turb:Dock(FILL)
    turb:DockMargin(6 * zclib.wM, 0, 6 * zclib.wM, 0)

    local market = vgui.Create("DPanel", right)
    market:SetTall(64 * zclib.hM)
    market:Dock(TOP)
    market:DockMargin(0, 10 * zclib.hM, 0, 4 * zclib.hM)
    market.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, zclib.colors["black_a50"])
        local out = (Sm.elecMW or 0) / C.RatedElectricMW
        local dem = Sm.marketDemand or C.MarketBase
        local nxt = D.marketNext or dem
        local capF = math.Clamp((D.rodCount or 0) / Econ.FuelRodSlots, C.CapScaleMin, 1)
        local tol = C.MarketTol * math.max(capF, 0.4)
        local onband = math.abs(out - dem) < tol
        draw.SimpleText("GRID DEMAND", zclib.GetFont("zclib_font_small"), 8 * zclib.wM, 12 * zclib.hM,
            zclib.colors["text01"], TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(onband and "SELLING" or "CURTAILED",
            zclib.GetFont("zclib_font_small"), w - 8 * zclib.wM, 12 * zclib.hM,
            onband and zclib.colors["green01"] or zclib.colors["red01"], TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        local scale = 1.2
        local bx, bw = 8 * zclib.wM, w - 16 * zclib.wM
        local by, bh = h - 32 * zclib.hM, 16 * zclib.hM
        draw.RoundedBox(2, bx, by, bw, bh, zclib.colors["black_a100"])
        local d0 = bx + bw * Clamp((dem - tol) / scale, 0, 1)
        local d1 = bx + bw * Clamp((dem + tol) / scale, 0, 1)
        surface.SetDrawColor(70, 200, 120, 70)
        surface.DrawRect(d0, by, d1 - d0, bh)
        local ox = bx + bw * Clamp(out / scale, 0, 1)
        surface.SetDrawColor(onband and 90 or 235, onband and 220 or 90, onband and 130 or 70, 235)
        surface.DrawRect(bx, by, ox - bx, bh)
        local dc = bx + bw * Clamp(dem / scale, 0, 1)
        surface.SetDrawColor(120, 240, 160, 255)
        surface.DrawRect(dc - 1, by - 5 * zclib.hM, 2, bh + 10 * zclib.hM)
        local nx = bx + bw * Clamp(nxt / scale, 0, 1)
        surface.SetDrawColor(210, 200, 90, 160)
        surface.DrawRect(nx - 1, by - 5 * zclib.hM, 2, bh + 10 * zclib.hM)
        surface.SetDrawColor(245, 245, 245, 230)
        surface.DrawRect(ox - 1, by - 3 * zclib.hM, 2, bh + 6 * zclib.hM)
        draw.SimpleText("output " .. math.Round(out * 100) .. "%    demand " .. math.Round(dem * 100) .. "%    next " .. math.Round(nxt * 100) .. "%",
            zclib.GetFont("zclib_font_small"), w * 0.5, by + bh + 8 * zclib.hM,
            zclib.colors["ui02_grey"], TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    readout(right, "GRID TRACKING", function()
        local pct = math.Round((Sm.trackFactor or 0) * 100) .. "%"
        if D.state ~= MReactor.STATE_ONLINE then return pct end
        local out = (Sm.elecMW or 0) / C.RatedElectricMW
        local dem = Sm.marketDemand or C.MarketBase
        local capF = Clamp((D.rodCount or 0) / Econ.FuelRodSlots, C.CapScaleMin, 1)
        local tol = C.MarketTol * math.max(capF, 0.4)
        if out > dem + tol then return pct .. "   OVER" end
        if out < dem - tol then return pct .. "   UNDER" end
        return pct .. "   ON BAND"
    end, function()
        local t = Sm.trackFactor or 0
        if t <= 0.02 then return zclib.colors["red01"] end
        if t < 0.6 then return zclib.colors["orange01"] end
        return zclib.colors["green01"]
    end)
    readout(right, "CORE STABILITY", function()
        return math.Round((Sm.effFactor or 0) * 100) .. "%"
    end, function()
        local e = Sm.effFactor or 0
        if e < 0.45 then return zclib.colors["red01"] end
        if e < 0.80 then return zclib.colors["orange01"] end
        return zclib.colors["green01"]
    end)

    readout(right, "STEAM PRESSURE", function()
        return string.format("%.2f MPa", Sm.pressure or 7)
    end, function()
        local p = Sm.pressure or 7
        if p > C.PressureRupture * 0.9 or p < C.PressureAlarmLow then return zclib.colors["red01"] end
        if p > C.PressureAlarmHigh then return zclib.colors["orange01"] end
        return zclib.colors["green01"]
    end)
    readout(right, "DRUM SEPARATOR LEVEL", function()
        return string.format("%+d mm", math.Round(Sm.drum or 0))
    end, function()
        local d = math.abs(Sm.drum or 0)
        if d > 160 then return zclib.colors["red01"] end
        if d > 80 then return zclib.colors["orange01"] end
        return zclib.colors["green01"]
    end)
    readout(right, "ELECTRICAL OUTPUT", function()
        return math.Round(Sm.elecMW or 0) .. " MWe"
    end, function() return zclib.colors["green01"] end)
    readout(right, "LIVE PAYOUT", function()
        return fmtMoney(D.moneyRate or 0) .. " /hr"
    end, function()
        return (D.moneyRate or 0) > 0 and zclib.colors["green01"] or zclib.colors["red01"]
    end)
end

local function nextCollateral()
    return Econ.FuelRodPrice or 0
end

local function buildFuelTab(panel)
    panel:DockPadding(24 * zclib.wM, 14 * zclib.hM, 24 * zclib.wM, 14 * zclib.hM)

    local info = vgui.Create("DPanel", panel)
    info:Dock(TOP)
    info:SetTall(64 * zclib.hM)
    info.Paint = function(s, w, h)
        draw.RoundedBox(5, 0, 0, w, h, zclib.colors["ui00"])
        draw.SimpleText("Buy fuel rods from Nuclear Nadal, drop one and touch it against the top of the reactor to load a channel. Loading is free.",
            zclib.GetFont("zclib_font_mediumsmall_thin"), w * 0.5, h * 0.32, zclib.colors["text01"], TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText("A clean shutdown returns your rods to sell back. A meltdown destroys them and wrecks your party's and gang's gear nearby.",
            zclib.GetFont("zclib_font_mediumsmall_thin"), w * 0.5, h * 0.66, zclib.colors["red01"], TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    local grid = vgui.Create("DPanel", panel)
    grid:Dock(TOP)
    grid:SetTall(210 * zclib.hM)
    grid:DockMargin(0, 10 * zclib.hM, 0, 0)
    grid:DockPadding(12 * zclib.wM, 30 * zclib.hM, 12 * zclib.wM, 12 * zclib.hM)
    grid.Paint = function(s, w, h)
        draw.RoundedBox(5, 0, 0, w, h, zclib.colors["ui00"])
        draw.SimpleText("FUEL CHANNELS", zclib.GetFont("zclib_font_medium"), 14 * zclib.wM, 16 * zclib.hM,
            zclib.colors["orange01"], TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText((D.rodCount or 0) .. " / " .. Econ.FuelRodSlots .. " loaded   -   fuel at risk " .. fmtMoney(D.fuelDeposit or 0),
            zclib.GetFont("zclib_font_small"), w - 14 * zclib.wM, 16 * zclib.hM,
            zclib.colors["text01"], TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end

    local slotPanels = {}
    local inner = vgui.Create("DPanel", grid)
    inner:Dock(FILL)
    inner.Paint = function() end
    inner.PerformLayout = function(s, w, h)
        local cols, rows, gap = 4, 2, 8 * zclib.wM
        local cw = (w - gap * (cols - 1)) / cols
        local ch = (h - gap * (rows - 1)) / rows
        for i = 1, Econ.FuelRodSlots do
            local c = (i - 1) % cols
            local r = math.floor((i - 1) / cols)
            slotPanels[i]:SetPos(c * (cw + gap), r * (ch + gap))
            slotPanels[i]:SetSize(cw, ch)
        end
    end

    local function rodRemovable()
        return (D.n or 0) < 0.02 and (D.rhoDollars or -1) < -0.5 and (D.maxFuelTemp or 0) < 320
            and (D.pressure or 7) < C.PressureAlarmHigh and (D.decayHeat or 0) < 0.02
    end

    for i = 1, Econ.FuelRodSlots do
        local sp = vgui.Create("DPanel", inner)
        sp:SetCursor("hand")
        sp.OnMousePressed = function(s2)
            local fs = D.fuelSlots and D.fuelSlots[i]
            if not (fs and fs.present) then return end
            send(16, function() net.WriteUInt(i, 4) end, true)
        end
        sp.Paint = function(s, w, h)
            local fs = D.fuelSlots and D.fuelSlots[i]
            local present = fs and fs.present
            draw.RoundedBox(4, 0, 0, w, h, (s:IsHovered() and present) and zclib.colors["ui01"] or zclib.colors["black_a50"])
            draw.SimpleText("CH " .. i, zclib.GetFont("zclib_font_smoll"), 8 * zclib.wM, 8 * zclib.hM,
                zclib.colors["ui02_grey"], TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
            if present then
                local burn = fs.burn or 0
                local col = UI.DangerColor(burn)
                draw.SimpleText(math.Round(burn * 100) .. "%", zclib.GetFont("zclib_font_medium"),
                    w * 0.5, h * 0.42, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                draw.SimpleText("depleted", zclib.GetFont("zclib_font_smoll"), w * 0.5, h * 0.42 + 16 * zclib.hM,
                    zclib.colors["ui02_grey"], TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                UI.HBar(10 * zclib.wM, h - 18 * zclib.hM, w - 20 * zclib.wM, 3 * zclib.hM, burn, col)
                if s:IsHovered() and rodRemovable() then
                    draw.SimpleText("pull to inventory", zclib.GetFont("zclib_font_smoll"), w * 0.5, h * 0.42 + 16 * zclib.hM,
                        zclib.colors["green01"], TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                end
            else
                draw.SimpleText("EMPTY", zclib.GetFont("zclib_font_mediumsmall"), w * 0.5, h * 0.5,
                    zclib.colors["ui02_grey"], TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
        end
        slotPanels[i] = sp
    end

    local loadRow = vgui.Create("DPanel", panel)
    loadRow:Dock(TOP)
    loadRow:SetTall(54 * zclib.hM)
    loadRow:DockMargin(0, 10 * zclib.hM, 0, 0)
    loadRow.Paint = function(s, w, h)
        draw.RoundedBox(5, 0, 0, w, h, zclib.colors["ui00"])
        draw.SimpleText("SPARE RODS IN INVENTORY", zclib.GetFont("zclib_font_smoll"), 14 * zclib.wM, h * 0.32,
            zclib.colors["text01"], TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(tostring(D.spareRods or 0), zclib.GetFont("zclib_font_mediumsmall"), 14 * zclib.wM, h * 0.70,
            (D.spareRods or 0) > 0 and zclib.colors["green01"] or zclib.colors["ui02_grey"], TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        if (D.rodCount or 0) < Econ.FuelRodSlots then
            draw.SimpleText("VALUE PER ROD", zclib.GetFont("zclib_font_smoll"), w * 0.46, h * 0.32,
                zclib.colors["text01"], TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText(fmtMoney(nextCollateral()), zclib.GetFont("zclib_font_mediumsmall"), w * 0.46, h * 0.70,
                zclib.colors["orange01"], TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
        local hint = (D.state == MReactor.STATE_OFFLINE)
            and "Touch a rod to the reactor top to load" or "Shut down to refuel"
        draw.SimpleText(hint, zclib.GetFont("zclib_font_smoll"), w - 14 * zclib.wM, h * 0.5,
            zclib.colors["ui02_grey"], TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end

    local manage = vgui.Create("DPanel", panel)
    manage:Dock(BOTTOM)
    manage:SetTall(150 * zclib.hM)
    manage:DockPadding(16 * zclib.wM, 12 * zclib.hM, 16 * zclib.wM, 12 * zclib.hM)
    manage.Paint = function(s, w, h)
        draw.RoundedBox(5, 0, 0, w, h, zclib.colors["ui00"])
    end

    local earnRow = vgui.Create("DPanel", manage)
    earnRow:Dock(TOP)
    earnRow:SetTall(40 * zclib.hM)
    earnRow.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, zclib.colors["black_a50"])
        draw.SimpleText("ACCRUED EARNINGS", zclib.GetFont("zclib_font_small"), 12 * zclib.wM, h * 0.5,
            zclib.colors["text01"], TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(fmtMoney(D.earnings or 0), zclib.GetFont("zclib_font_medium"), w - 12 * zclib.wM, h * 0.5,
            zclib.colors["green01"], TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end

    local withdraw = UI.ActionButton(manage, "WITHDRAW EARNINGS", zclib.colors["green01"], function(s)
        send(14, nil, true)
        s:Lock(0.5)
    end, function() return (D.earnings or 0) > 0 end)
    withdraw:Dock(TOP)
    withdraw:SetTall(34 * zclib.hM)
    withdraw:DockMargin(0, 10 * zclib.hM, 0, 0)

    local decom = UI.ActionButton(manage, "DECOMMISSION (return rods)", zclib.colors["blue01"], function(s)
        send(13, nil, true)
        s:Lock(0.8)
    end, function()
        return ((D.rodCount or 0) > 0 or (D.earnings or 0) > 0) and (D.n or 0) < 0.02 and (D.rhoDollars or -1) < -0.5
            and (D.maxFuelTemp or 0) < 320 and (D.pressure or 7) < C.PressureAlarmHigh
            and (D.decayHeat or 0) < 0.02
    end)
    decom:Dock(TOP)
    decom:SetTall(34 * zclib.hM)
    decom:DockMargin(0, 8 * zclib.hM, 0, 0)

    local decomNote = vgui.Create("DPanel", manage)
    decomNote:Dock(TOP)
    decomNote:SetTall(16 * zclib.hM)
    decomNote:DockMargin(0, 4 * zclib.hM, 0, 0)
    decomNote.Paint = function(s, w, h)
        if (D.decayHeat or 0) >= 0.02 and (D.n or 0) < 0.05 and (D.rodCount or 0) > 0 then
            draw.SimpleText("Decay heat venting " .. string.format("%.1f%%", (D.decayHeat or 0) * 100) .. ", hold cooling until under 2%",
                zclib.GetFont("zclib_font_smoll"), w * 0.5, h * 0.5, zclib.colors["orange01"], TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end
end

local function buildStatusTab(panel)
    panel:DockPadding(16 * zclib.wM, 12 * zclib.hM, 16 * zclib.wM, 12 * zclib.hM)

    local alarms = vgui.Create("DPanel", panel)
    alarms:Dock(LEFT)
    alarms:SetWide(420 * zclib.wM)
    alarms:DockPadding(10 * zclib.wM, 10 * zclib.hM, 10 * zclib.wM, 10 * zclib.hM)
    alarms.Think = function() annunUpdate() end
    alarms.Paint = function(s, w, h)
        draw.RoundedBox(5, 0, 0, w, h, zclib.colors["ui00"])
        draw.SimpleText("ALARM ANNUNCIATOR", zclib.GetFont("zclib_font_medium"), 10 * zclib.wM, 14 * zclib.hM,
            zclib.colors["orange01"], TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        if UI.Annun.firstOut > 0 then
            draw.SimpleText("Root cause: " .. (MReactor.AlarmNames[UI.Annun.firstOut] or "?"),
                zclib.GetFont("zclib_font_smoll"), 10 * zclib.wM, 33 * zclib.hM,
                zclib.colors["orange01"], TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            local hint = MReactor.AlarmHints and MReactor.AlarmHints[UI.Annun.firstOut]
            if hint then
                draw.SimpleText(evTrunc(hint, zclib.GetFont("zclib_font_smoll"), w - 20 * zclib.wM),
                    zclib.GetFont("zclib_font_smoll"), 10 * zclib.wM, 48 * zclib.hM,
                    zclib.colors["text01"], TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end
        end
        local cols = 2
        local cellW = (w - 20 * zclib.wM) / cols
        local cellH = 30 * zclib.hM
        local fast = 0.5 + 0.5 * math.sin(CurTime() * 9)
        local a = D.alarms or 0
        for i = 1, MReactor.ALARM_COUNT do
            local bitv = bit.lshift(1, i - 1)
            local active = bit.band(a, bitv) ~= 0
            local acked = bit.band(UI.Annun.acked, bitv) ~= 0
            local row = math.floor((i - 1) / cols)
            local col = (i - 1) % cols
            local x = 10 * zclib.wM + col * cellW
            local y = 64 * zclib.hM + row * (cellH + 4 * zclib.hM)
            local cwd = cellW - 6 * zclib.wM
            local bg
            if active and not acked then
                bg = ColorAlpha(zclib.colors["red02"], 110 + 120 * fast)
            elseif active and acked then
                bg = ColorAlpha(zclib.colors["red02"], 150)
            else
                bg = zclib.colors["black_a100"]
            end
            draw.RoundedBox(3, x, y, cwd, cellH, bg)
            if active and i == UI.Annun.firstOut then
                surface.SetDrawColor(zclib.colors["orange01"])
                surface.DrawOutlinedRect(x, y, cwd, cellH, 2)
            end
            draw.SimpleText(MReactor.AlarmNames[i] or "?", zclib.GetFont("zclib_font_smoll"),
                x + 8 * zclib.wM, y + cellH * 0.5, active and color_white or zclib.colors["ui02_grey"],
                TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    end

    local ackBtn = UI.ActionButton(alarms, "ACKNOWLEDGE  (silence)", zclib.colors["orange01"], function()
        UI.Annun.acked = D.alarms or 0
        UI.Annun.muteBuzzer = true
    end, function() return (D.alarms or 0) ~= 0 end)
    ackBtn:Dock(BOTTOM)
    ackBtn:SetTall(32 * zclib.hM)

    local detail = vgui.Create("DPanel", panel)
    detail:Dock(FILL)
    detail:DockMargin(12 * zclib.wM, 0, 0, 0)
    detail:DockPadding(10 * zclib.wM, 10 * zclib.hM, 10 * zclib.wM, 10 * zclib.hM)
    detail.Paint = function(s, w, h) draw.RoundedBox(5, 0, 0, w, h, zclib.colors["ui00"]) end

    UI.SectionTitle(detail, "DIAGNOSTICS")
    readout(detail, "Thermal Power", function() return math.Round((Sm.n or 0) * C.RatedPowerMW) .. " MWt" end)
    readout(detail, "Graphite Temperature", function() return math.Round(Sm.graphiteTemp or 400) .. " C" end)
    readout(detail, "Decay Heat", function() return string.format("%.1f%%", (Sm.decayHeat or 0) * 100) end, function()
        if (D.state == MReactor.STATE_SCRAM or D.state == MReactor.STATE_OFFLINE) and (D.decayHeat or 0) > 0.02 then
            return zclib.colors["orange01"]
        end
        return zclib.colors["text01"]
    end)
    readout(detail, "Xenon Pit (if scrammed now)", function()
        local peak, t = UI.PitForecast()
        return string.format("+%d%% xe in ~%dm", math.Round(peak * 100), math.Round(t / 60))
    end, function()
        local peak = UI.PitForecast()
        return peak > 1.6 and zclib.colors["red01"] or (peak > 1.15 and zclib.colors["orange01"] or zclib.colors["text01"])
    end)
    readout(detail, "Axial Flux Tilt", function()
        local t = Sm.axialTilt or 0
        if t > 0.15 then return "BOTTOM-PEAKED" elseif t < -0.15 then return "TOP-PEAKED" else return "BALANCED" end
    end, function() return (Sm.axialTilt or 0) > 0.4 and zclib.colors["orange01"] or zclib.colors["text01"] end)
    readout(detail, "Scram Rods Inserted", function() return math.Round((Sm.scramRods or 0) * 100) .. "%" end)
    readout(detail, "Coolant Flow", function() return math.Round((Sm.flowAvg or 0) * 100) .. "%" end)
    readout(detail, "Fuel Rods Loaded", function() return (D.rodCount or 0) .. " / " .. Econ.FuelRodSlots end)
    readout(detail, "Fuel at Risk", function() return fmtMoney(D.fuelDeposit or 0) end, function() return zclib.colors["orange01"] end)

    UI.SectionTitle(detail, "SESSION RECORDS")
    readout(detail, "Peak Thermal Power", function() return math.Round(D.peakMW or 0) .. " MWt" end)
    readout(detail, "Peak Output", function() return math.Round(D.peakElec or 0) .. " MWe" end)
    readout(detail, "Best Grid Tracking", function() return math.Round((D.bestTrack or 0) * 100) .. "%" end, function()
        local t = D.bestTrack or 0
        return t > 0.85 and zclib.colors["green01"] or zclib.colors["text01"]
    end)

    UI.SectionTitle(detail, "TRENDS (recent)")
    local tr = vgui.Create("DPanel", detail)
    tr:Dock(FILL)
    tr:DockMargin(0, 4 * zclib.hM, 0, 0)
    tr.Paint = function(s, w, h)
        local rows = {
            { "POWER", UI.Trend.n, 0, 1.3, Color(225, 175, 70), 1.0, function(v) return math.Round(v * 100) .. "%" end },
            { "CORE TEMP", UI.Trend.temp, 270, C.FuelTempRupture, Color(225, 120, 80), C.FuelTempAlarm, function(v) return math.Round(v) .. "C" end },
            { "REACTIVITY", UI.Trend.rho, -1, 1, Color(120, 180, 220), 0.8, function(v) return string.format("%+.2f", v) end },
            { "VOID", UI.Trend.void, 0, 1, Color(120, 180, 220), 0.35, function(v) return math.Round(v * 100) .. "%" end },
        }
        local rowH = h / #rows
        for i, row in ipairs(rows) do
            local ry = (i - 1) * rowH
            draw.SimpleText(row[1], zclib.GetFont("zclib_font_smoll"), 2 * zclib.wM, ry + rowH * 0.5,
                zclib.colors["text01"], TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            local buf = row[2]
            local cur = buf[#buf] or row[3]
            draw.SimpleText(row[7](cur), zclib.GetFont("zclib_font_smoll"), w - 2 * zclib.wM, ry + 9 * zclib.hM,
                color_white, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
            UI.Sparkline(98 * zclib.wM, ry + 4 * zclib.hM, w - 102 * zclib.wM, rowH - 10 * zclib.hM,
                buf, row[3], row[4], row[5], row[6])
        end
    end
end

local CHART_SERIES = {
    { key = "n", label = "Thermal power", color = Color(225, 175, 70), fmt = function(v) return math.Round(v * 100) .. "%" end },
    { key = "temp", label = "Core temperature", color = Color(225, 120, 80), fmt = function(v) return math.Round(v) .. " C" end },
    { key = "rho", label = "Reactivity", color = Color(120, 180, 220), fmt = function(v) return string.format("%+.2f $", v) end },
    { key = "void", label = "Void fraction", color = Color(120, 180, 220), fmt = function(v) return math.Round(v * 100) .. "%" end },
    { key = "xe", label = "Xenon poison", color = Color(180, 130, 220), fmt = function(v) return math.Round(v * 100) .. "%" end },
    { key = "orm", label = "Operating margin", color = Color(120, 200, 140), fmt = function(v) return math.Round(v) .. " rods" end },
    { key = "pressure", label = "Steam pressure", color = Color(120, 180, 220), fmt = function(v) return string.format("%.2f MPa", v) end },
    { key = "flow", label = "Coolant flow", color = Color(120, 180, 220), fmt = function(v) return math.Round(v * 100) .. "%" end },
    { key = "drum", label = "Drum level", color = Color(150, 180, 210), fmt = function(v) return string.format("%+d mm", math.Round(v)) end },
}

local function chartAxisLabel(v)
    if math.abs(v) >= 100 then return tostring(math.Round(v)) end
    if math.abs(v) >= 10 then return string.format("%.1f", v) end
    return string.format("%.2f", v)
end

local function buildChartsTab(panel)
    panel:DockPadding(16 * zclib.wM, 12 * zclib.hM, 16 * zclib.wM, 12 * zclib.hM)
    UI.loc.chartIdx = UI.loc.chartIdx or 1
    local function cyc(d)
        local n = #CHART_SERIES
        UI.loc.chartIdx = ((UI.loc.chartIdx - 1 + d) % n) + 1
    end

    local nav = vgui.Create("DPanel", panel)
    nav:Dock(TOP)
    nav:SetTall(52 * zclib.hM)
    nav.Paint = function(s, w, h)
        draw.RoundedBox(6, 0, 0, w, h, zclib.colors["ui00"])
        local series = CHART_SERIES[UI.loc.chartIdx]
        draw.SimpleText(series.label, zclib.GetFont("zclib_font_medium"), w * 0.5, h * 0.38,
            zclib.colors["orange01"], TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText(UI.loc.chartIdx .. " / " .. #CHART_SERIES, zclib.GetFont("zclib_font_smoll"),
            w * 0.5, h * 0.80, zclib.colors["ui02_grey"], TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    local prev = UI.TabButton(nav, "<  PREV", function() cyc(-1) end)
    prev:Dock(LEFT)
    prev:SetWide(130 * zclib.wM)
    prev:DockMargin(6 * zclib.wM, 6 * zclib.hM, 0, 6 * zclib.hM)
    local nxt = UI.TabButton(nav, "NEXT  >", function() cyc(1) end)
    nxt:Dock(RIGHT)
    nxt:SetWide(130 * zclib.wM)
    nxt:DockMargin(0, 6 * zclib.hM, 6 * zclib.wM, 6 * zclib.hM)

    local graph = vgui.Create("DPanel", panel)
    graph:Dock(FILL)
    graph:DockMargin(0, 10 * zclib.hM, 0, 0)
    graph.Paint = function(s, w, h)
        draw.RoundedBox(6, 0, 0, w, h, zclib.colors["ui00"])
        local series = CHART_SERIES[UI.loc.chartIdx]
        local buf = UI.LongTrend[series.key] or {}
        local cur = buf[#buf]
        if cur then
            draw.SimpleText("now  " .. series.fmt(cur), zclib.GetFont("zclib_font_mediumsmall"),
                w - 18 * zclib.wM, 18 * zclib.hM, color_white, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end
        local gx, gy = 66 * zclib.wM, 34 * zclib.hM
        local gw, gh = w - gx - 26 * zclib.wM, h - gy - 32 * zclib.hM
        local lo, hi = 0, 1
        if #buf >= 1 then
            lo, hi = buf[1], buf[1]
            for i = 1, #buf do local v = buf[i] if v < lo then lo = v end if v > hi then hi = v end end
            if hi - lo < 1e-6 then lo = lo - 0.5 hi = hi + 0.5 end
            local pad = (hi - lo) * 0.1
            lo = lo - pad
            hi = hi + pad
        end
        for i = 0, 4 do
            local fy = gy + gh * (i / 4)
            local val = hi - (hi - lo) * (i / 4)
            surface.SetDrawColor(38, 42, 50)
            surface.DrawLine(gx, fy, gx + gw, fy)
            draw.SimpleText(chartAxisLabel(val), zclib.GetFont("zclib_font_smoll"), gx - 8 * zclib.wM, fy,
                zclib.colors["ui02_grey"], TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end
        surface.SetDrawColor(70, 75, 85)
        surface.DrawRect(gx, gy, 1, gh)
        local span = math.max(1e-6, hi - lo)
        if #buf >= 2 then
            surface.SetDrawColor(series.color.r, series.color.g, series.color.b, 255)
            local px, py
            for i = 1, #buf do
                local fx = gx + gw * (i - 1) / (#buf - 1)
                local fy = gy + gh - gh * math.Clamp((buf[i] - lo) / span, 0, 1)
                if px then surface.DrawLine(px, py, fx, fy) surface.DrawLine(px, py + 1, fx, fy + 1) end
                px, py = fx, fy
            end
        else
            draw.SimpleText("collecting data", zclib.GetFont("zclib_font_smoll"), gx + gw * 0.5, gy + gh * 0.5,
                zclib.colors["ui02_grey"], TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        local mins = LONG_MAX * LONG_DT / 60
        draw.SimpleText("oldest, about " .. math.Round(mins) .. " min", zclib.GetFont("zclib_font_smoll"),
            gx, gy + gh + 7 * zclib.hM, zclib.colors["ui02_grey"], TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        draw.SimpleText("now", zclib.GetFont("zclib_font_smoll"),
            gx + gw, gy + gh + 7 * zclib.hM, zclib.colors["ui02_grey"], TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
    end
end

local function buildOverviewTab(panel)
    panel:DockPadding(14 * zclib.wM, 12 * zclib.hM, 14 * zclib.wM, 12 * zclib.hM)

    local head = vgui.Create("DPanel", panel)
    head:Dock(TOP)
    head:SetTall(70 * zclib.hM)
    head.Paint = function(s, w, h)
        draw.RoundedBox(6, 0, 0, w, h, zclib.colors["ui00"])
        local c = statusColor()
        local pulse = D.alarmLevel == 2 and (0.45 + 0.55 * math.abs(math.sin(CurTime() * 8))) or 1
        draw.SimpleText("REACTOR STATE", zclib.GetFont("zclib_font_smoll"), 20 * zclib.wM, 18 * zclib.hM,
            zclib.colors["text01"], TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(MReactor.StateNames[D.state or 0] or "OFFLINE", zclib.GetFont("zclib_font_medium"),
            20 * zclib.wM, h * 0.62, ColorAlpha(c, 255 * pulse), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        local n = Sm.n or 0
        draw.SimpleText("THERMAL POWER", zclib.GetFont("zclib_font_smoll"), w * 0.5, 18 * zclib.hM,
            zclib.colors["text01"], TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText(math.Round(n * 100) .. "%   " .. math.Round(n * C.RatedPowerMW) .. " MWt",
            zclib.GetFont("zclib_font_medium"), w * 0.5, h * 0.62, UI.DangerColor(n / 1.3),
            TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        local txt, col, frac = UI.NearestWall()
        draw.SimpleText("NEAREST LIMIT", zclib.GetFont("zclib_font_smoll"), w - 20 * zclib.wM, 18 * zclib.hM,
            zclib.colors["text01"], TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        draw.SimpleText(txt, zclib.GetFont("zclib_font_small"), w - 20 * zclib.wM, h * 0.55,
            col, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        UI.HBar(w - 20 * zclib.wM - 220 * zclib.wM, h - 12 * zclib.hM, 220 * zclib.wM, 4 * zclib.hM, frac or 1, col)
    end

    if UI.Full then
        local act = vgui.Create("DPanel", panel)
        act:Dock(BOTTOM)
        act:SetTall(46 * zclib.hM)
        act:DockMargin(0, 10 * zclib.hM, 0, 0)
        act.Paint = function() end
        local startB = addStartButton(act)
        startB:Dock(LEFT)
        startB:SetWide(160 * zclib.wM)
        startB:DockMargin(0, 0, 10 * zclib.wM, 0)
        local scram = addScramButton(act)
        scram:Dock(FILL)
    else
        local note = vgui.Create("DPanel", panel)
        note:Dock(BOTTOM)
        note:SetTall(40 * zclib.hM)
        note:DockMargin(0, 10 * zclib.hM, 0, 0)
        note.Paint = function(s, w, h)
            draw.RoundedBox(6, 0, 0, w, h, zclib.colors["ui00"])
            draw.SimpleText("Use the control panel to start up, scram and operate the reactor.",
                zclib.GetFont("zclib_font_mediumsmall_thin"), w * 0.5, h * 0.5,
                zclib.colors["orange01"], TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end

    local function paintStrip(s, w, h, title, subtitle, rows)
        draw.RoundedBox(6, 0, 0, w, h, zclib.colors["ui00"])
        draw.SimpleText(title, zclib.GetFont("zclib_font_medium"), 12 * zclib.wM, 16 * zclib.hM,
            zclib.colors["orange01"], TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(subtitle, zclib.GetFont("zclib_font_smoll"), w - 12 * zclib.wM, 16 * zclib.hM,
            zclib.colors["ui02_grey"], TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        local top = 32 * zclib.hM
        local rowH = (h - top - 8 * zclib.hM) / #rows
        for i, row in ipairs(rows) do
            local ry = top + (i - 1) * rowH
            draw.SimpleText(row[1], zclib.GetFont("zclib_font_smoll"), 12 * zclib.wM, ry + rowH * 0.5,
                zclib.colors["text01"], TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            local buf = row[2]
            local cur = buf[#buf]
            if cur then
                draw.SimpleText(row[7](cur), zclib.GetFont("zclib_font_small"), w - 14 * zclib.wM, ry + 5 * zclib.hM,
                    color_white, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
            end
            local lo, hi = row[3], row[4]
            if #buf >= 2 then
                lo, hi = buf[1], buf[1]
                for k = 1, #buf do local v = buf[k] if v < lo then lo = v end if v > hi then hi = v end end
                local floorR = (row[4] - row[3]) * 0.06
                if (hi - lo) < floorR then local mid = (hi + lo) * 0.5 lo = mid - floorR * 0.5 hi = mid + floorR * 0.5 end
                local pad = (hi - lo) * 0.18
                lo = lo - pad
                hi = hi + pad
            end
            UI.Sparkline(112 * zclib.wM, ry + 5 * zclib.hM, w - 178 * zclib.wM, rowH - 11 * zclib.hM,
                buf, lo, hi, row[5], row[6])
        end
    end

    local body = vgui.Create("DPanel", panel)
    body:Dock(FILL)
    body:DockMargin(0, 12 * zclib.hM, 0, 0)
    body.Paint = function() end

    local maxExcess = C.ExcessPerRod * Econ.FuelRodSlots

    local live = vgui.Create("DPanel", body)
    live:Dock(TOP)
    live.Paint = function(s, w, h)
        paintStrip(s, w, h, "LIVE", "last few minutes", {
            { "POWER", UI.Trend.n, 0, 1.3, Color(225, 175, 70), 1.0, function(v) return math.Round(v * 100) .. "%" end },
            { "CORE TEMP", UI.Trend.temp, 270, C.FuelTempRupture, Color(225, 120, 80), C.FuelTempAlarm, function(v) return math.Round(v) .. "C" end },
            { "REACTIVITY", UI.Trend.rho, -1, 1, Color(120, 180, 220), 0.8, function(v) return string.format("%+.2f $", v) end },
            { "VOID", UI.Trend.void, 0, 1, Color(120, 180, 220), 0.35, function(v) return math.Round(v * 100) .. "%" end },
        })
    end

    local sess = vgui.Create("DPanel", body)
    sess:Dock(FILL)
    sess:DockMargin(0, 12 * zclib.hM, 0, 0)
    sess.Paint = function(s, w, h)
        paintStrip(s, w, h, "SESSION", "last several minutes, manage the core", {
            { "POWER", UI.LongTrend.n, 0, 1.3, Color(225, 175, 70), nil, function(v) return math.Round(v * 100) .. "%" end },
            { "XENON POISON", UI.LongTrend.xe, 0, 2, Color(180, 130, 220), 1.0, function(v) return math.Round(v * 100) .. "%" end },
            { "OPER. MARGIN", UI.LongTrend.orm, 0, 90, Color(120, 200, 140), C.OrmFloor, function(v) return math.Round(v) .. " rods" end },
            { "FUEL REMAINING", UI.LongTrend.excess, 0, maxExcess, Color(150, 180, 210), nil, function(v) return math.Round(v / math.max(maxExcess, 1e-9) * 100) .. "%" end },
        })
    end

    body.PerformLayout = function(s, w, h)
        live:SetTall(h * 0.5 - 6 * zclib.hM)
    end
end

function UI.Open(core, full)
    UI.ActiveCore = core
    UI.Full = full and true or false
    startDrain()

    local TABS
    if UI.Full then
        TABS = {
            { id = "overview", name = "OVERVIEW", build = buildOverviewTab },
            { id = "reactor", name = "REACTOR", build = buildReactorTab },
            { id = "charts", name = "CHARTS", build = buildChartsTab },
            { id = "coolant", name = "COOLANT", build = buildCoolantTab },
            { id = "fuel", name = "FUEL", build = buildFuelTab },
            { id = "status", name = "STATUS", build = buildStatusTab },
        }
    else
        TABS = {
            { id = "fuel", name = "FUEL", build = buildFuelTab },
            { id = "overview", name = "MONITOR", build = buildOverviewTab },
            { id = "status", name = "STATUS", build = buildStatusTab },
        }
    end

    zclib.vgui.Page(UI.Full and "REACTOR CONTROL" or "REACTOR  -  FUEL & MONITOR", function(main, top)
        main:SetSize(1300 * zclib.wM, 840 * zclib.hM)

        local close = zclib.vgui.ImageButton(0, 0, 50 * zclib.wM, 50 * zclib.hM, top,
            zclib.Materials.Get("close"), function() main:Close() end, false)
        close:Dock(RIGHT)
        close:DockMargin(10 * zclib.wM, 0, 0, 0)
        close.IconColor = zclib.colors["red01"]

        local status = vgui.Create("DPanel", top)
        status:SetWide(360 * zclib.wM)
        status:Dock(RIGHT)
        status:DockMargin(10 * zclib.wM, 12 * zclib.hM, 10 * zclib.wM, 12 * zclib.hM)
        status.Paint = function(s, w, h)
            draw.RoundedBox(5, 0, 0, w, h, zclib.colors["black_a50"])
            local c = statusColor()
            local pulse = D.alarmLevel == 2 and (0.4 + 0.6 * math.abs(math.sin(CurTime() * 8))) or 1
            draw.SimpleText(MReactor.StateNames[D.state or 0] or "OFFLINE", zclib.GetFont("zclib_font_mediumsmall"),
                12 * zclib.wM, h * 0.5, ColorAlpha(c, 255 * pulse), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText(math.Round((Sm.n or 0) * C.RatedPowerMW) .. " MWt", zclib.GetFont("zclib_font_mediumsmall"),
                w - 12 * zclib.wM, h * 0.5, color_white, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end

        local content = vgui.Create("DPanel", main)
        content:Dock(FILL)
        content:DockMargin(20 * zclib.wM, 4 * zclib.hM, 20 * zclib.wM, 16 * zclib.hM)
        content.Paint = function() end

        local banner = vgui.Create("DPanel", content)
        banner:Dock(TOP)
        banner.Paint = function() end
        local function evData(slot) return (slot == 1) and D.ev1 or D.ev2 end
        local evRows = {}
        for slot = 1, 2 do
            local row = vgui.Create("DPanel", banner)
            row:Dock(TOP)
            row:SetTall(54 * zclib.hM)
            row:DockMargin(0, 0, 0, 4 * zclib.hM)
            local rec = vgui.Create("DButton", row)
            rec:Dock(RIGHT)
            rec:SetWide(250 * zclib.wM)
            rec:DockMargin(8 * zclib.wM, 8 * zclib.hM, 5 * zclib.wM, 8 * zclib.hM)
            rec:SetText("")
            rec:SetCursor("arrow")
            rec.lockUntil = 0
            rec.DoClick = function(s) end
            rec.Paint = function(s, w, h)
                local info = UI.EventInfo[slot]
                local ev = evData(slot)
                if ev and ev.pending then
                    local col = zclib.colors["orange01"]
                    zclib.util.DrawOutlinedBox(0, 0, w, h, 2, col)
                    local label = "IMPACT IN " .. math.max(0, math.ceil(ev.leadRem or 0)) .. "s"
                    local lf = evFitFont(label, w - 14 * zclib.wM)
                    draw.SimpleText(evTrunc(label, lf, w - 14 * zclib.wM), lf, w * 0.5, h * 0.5, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                    return
                end
                if not (info and info.recover and info.recover ~= "") then return end
                local prog = (ev and ev.progress) or 0
                local holding = prog > 0
                local col = holding and zclib.colors["orange01"] or Color(116, 116, 124)
                zclib.util.DrawOutlinedBox(0, 0, w, h, 2, col)
                if holding then
                    draw.RoundedBox(4, 2, 2, math.max(0, (w - 4) * prog), h - 4, ColorAlpha(col, 70))
                end
                local label = holding and (info.recover .. "  " .. math.floor(prog * 100) .. "%") or "STABILISE TO RECOVER"
                local lf = evFitFont(label, w - 14 * zclib.wM)
                draw.SimpleText(evTrunc(label, lf, w - 14 * zclib.wM), lf, w * 0.5, h * 0.5, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
            row.Paint = function(s, w, h)
                local info = UI.EventInfo[slot]
                local ev = evData(slot)
                local sev = (ev and ev.sev) or (info and info.sev) or 1
                local col = (sev >= 3) and zclib.colors["red01"] or ((sev == 2) and zclib.colors["orange01"] or Color(220, 200, 90))
                local pulse = (sev >= 3) and (0.55 + 0.45 * math.abs(math.sin(CurTime() * 6))) or 1
                draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(col, 20))
                zclib.util.DrawOutlinedBox(0, 0, w, h, 2, ColorAlpha(col, 255 * pulse))
                local textW = w - 330 * zclib.wM
                local title = (info and info.telegraph) or "Active fault"
                local tf = evFitFont(title, textW)
                draw.SimpleText(evTrunc(title, tf, textW), tf, 12 * zclib.wM, h * 0.30, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                local sub
                if ev and ev.pending then
                    sub = (info and info.desc and info.desc ~= "") and info.desc or "Brace the plant now."
                elseif info and info.recover and info.recover ~= "" and info.hint and info.hint ~= "" then
                    sub = "Stabilise: " .. info.hint .. ", hold until the bar fills"
                elseif info and info.desc and info.desc ~= "" then
                    sub = info.desc
                end
                if sub then
                    local f2 = zclib.GetFont("zclib_font_smoll")
                    draw.SimpleText(evTrunc(sub, f2, textW), f2, 12 * zclib.wM, h * 0.72,
                        zclib.colors["text01"], TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                end
                if ev and ev.rem and ev.rem > 0.5 and not ev.pending then
                    draw.SimpleText(math.ceil(ev.rem) .. "s", zclib.GetFont("zclib_font_small"),
                        w - 272 * zclib.wM, h * 0.5, zclib.colors["text01"], TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
                end
            end
            evRows[slot] = row
        end
        banner.Think = function(s)
            local active = 0
            for slot = 1, 2 do
                local ev = evData(slot)
                local on = ev and ev.idx and ev.idx > 0
                evRows[slot]:SetVisible(on and true or false)
                if on then active = active + 1 end
            end
            s:SetTall(active > 0 and (active * 58 * zclib.hM + 2 * zclib.hM) or 0)
            s:DockMargin(0, 0, 0, active > 0 and 8 * zclib.hM or 0)
        end

        local tabRow = vgui.Create("DPanel", content)
        tabRow:SetTall(34 * zclib.hM)
        tabRow:Dock(TOP)
        tabRow.Paint = function() end

        local body = vgui.Create("DPanel", content)
        body:Dock(FILL)
        body:DockMargin(0, 10 * zclib.hM, 0, 0)
        body.Paint = function(s, w, h) draw.RoundedBox(6, 0, 0, w, h, zclib.colors["ui01"]) end
        body.Think = function() smooth() annunUpdate() end

        local tabBtns = {}
        local function showTab(t)
            body:Clear()
            for _, b in pairs(tabBtns) do b:SetSelected(b.tabid == t.id) end
            t.build(body)
        end
        for _, t in ipairs(TABS) do
            local b = UI.TabButton(tabRow, t.name, function() showTab(t) end)
            b.tabid = t.id
            b:Dock(LEFT)
            b:SetWide(150 * zclib.wM)
            b:DockMargin(0, 0, 6 * zclib.wM, 0)
            if t.id == "status" then
                b.PaintOver = function(s, w, h)
                    if bit.band(D.alarms or 0, bit.bnot(UI.Annun.acked or 0)) == 0 then return end
                    local pulse = 0.4 + 0.6 * math.abs(math.sin(CurTime() * 8))
                    surface.SetDrawColor(225, 70, 60, 235 * pulse)
                    surface.DrawOutlinedRect(0, 0, w, h, 2)
                    local d = 7 * zclib.hM
                    draw.RoundedBox(d * 0.5, w - d - 7 * zclib.wM, 6 * zclib.hM, d, d,
                        ColorAlpha(zclib.colors["red01"], 235 * pulse))
                end
            end
            tabBtns[t.id] = b
        end

        showTab(TABS[1])
    end)

    if IsValid(zclib_main_panel) then
        zclib_main_panel.OnRemove = function()
            stopDrain()
        end
    end
end

net.Receive("mr_open", function()
    local core = net.ReadEntity()
    local full = net.ReadBool()
    if not IsValid(core) then return end
    UI.Open(core, full)
end)

net.Receive("mr_fuel", function()
    local core = net.ReadEntity()
    local fs = {}
    for i = 1, Econ.FuelRodSlots do
        local present = net.ReadBool()
        if present then
            fs[i] = { present = true, burn = net.ReadFloat(), xe = net.ReadFloat() }
        else
            fs[i] = { present = false }
        end
    end
    D.spareRods = net.ReadUInt(6)
    D.fuelSlots = fs
end)

net.Receive("mr_rodinsert", function()
    local core = net.ReadEntity()
    local slot = net.ReadUInt(4)
    local fromPos = net.ReadVector()
    local fromAng = net.ReadAngle()
    if not IsValid(core) then return end
    if MReactor.UI and MReactor.UI.StartRodInsert then
        MReactor.UI.StartRodInsert(core, slot, fromPos, fromAng)
    end
end)

net.Receive("mr_close", function()
    local core = net.ReadEntity()
    if IsValid(zclib_main_panel) and UI.ActiveCore == core then
        zclib_main_panel:Remove()
        stopDrain()
    end
end)

