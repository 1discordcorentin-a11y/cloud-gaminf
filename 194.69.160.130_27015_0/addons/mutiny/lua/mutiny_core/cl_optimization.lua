-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_core/cl_optimization.lua
MutinyPerf = MutinyPerf or {}
local P = MutinyPerf
P.Overrides = P.Overrides or {}
P.JoinRendererSafe = true
P.RendererPresetSafe = true
if IsValid(P.Frame) then P.Frame:Remove() end

local IsValid = IsValid
local ipairs = ipairs
local pairs = pairs
local math = math
local string = string
local draw = draw
local surface = surface
local CurTime = CurTime
local RealTime = RealTime
local FrameTime = FrameTime
local Lerp = Lerp
local EF_NOSHADOW = EF_NOSHADOW

local C = {
    Text = Color(255, 255, 255),
    Body = Color(220, 220, 220),
    Muted = Color(150, 150, 150),
    Faint = Color(105, 105, 105),
    Green = Color(46, 204, 113),
    Yellow = Color(240, 180, 60),
    Red = Color(230, 58, 64),
    Row = Color(49, 49, 49),
    Track = Color(30, 30, 30),
}

local SETTINGS = {
    { key = "multicore", section = "Engine", title = "Multicore rendering", default = true, presets = false },
    { key = "showfps", section = "Engine", title = "FPS counter", default = false },
    { key = "skybox", section = "Engine", title = "3D skybox", default = true, fast = false },
    { key = "propshadows", section = "World", title = "Prop shadows", default = true, fast = false },
    { key = "playershadows", section = "World", title = "Player shadows", default = true, fast = false },
    { key = "lights", section = "World", title = "Placed lights", default = true, fast = false },
    { key = "sprays", section = "World", title = "Sprays", default = true, fast = false },
    { key = "gibs", section = "World", title = "Gore and debris", default = true, fast = false },
}

local BY_KEY = {}
for _, s in ipairs(SETTINGS) do
    BY_KEY[s.key] = s
    s.cvar = CreateClientConVar("mutiny_perf_" .. s.key, s.default and "1" or "0", true, false)
end

local seenCvar = CreateClientConVar("mutiny_perf_seen", "0", true, false)
local migratedCvar = CreateClientConVar("mutiny_perf_migrated", "0", true, false)

function P.Setting(key)
    local s = BY_KEY[key]
    if not s then return false end
    if key == "multicore" then
        local current = GetConVar("gmod_mcore_test")
        if current then return current:GetBool() end
    end
    return s.cvar:GetBool()
end

function P.Get(key)
    local o = P.Overrides[key]
    if o ~= nil then return o end
    return P.Setting(key)
end

local function Run(cmd, value)
    local cv = GetConVar(cmd)
    if not cv then return end
    value = tostring(value)
    if cv:GetString() == value then return end
    if tonumber(cv:GetString()) and tonumber(value) and tonumber(cv:GetString()) == tonumber(value) then return end
    pcall(RunConsoleCommand, cmd, value)
end

local function RunDefault(cmd)
    local cv = GetConVar(cmd)
    if not cv then return end
    Run(cmd, cv:GetDefault())
end

local ENGINE = {
    multicore = function(on)
        if on then
            Run("gmod_mcore_test", 1)
            local q = GetConVar("mat_queue_mode")
            local qv = q and tonumber(q:GetString()) or 0
            if qv ~= -1 and qv ~= 2 then Run("mat_queue_mode", 2) end
        else
            Run("gmod_mcore_test", 0)
            Run("mat_queue_mode", 0)
        end
    end,
    showfps = function(on)
        Run("cl_showfps", on and 1 or 0)
    end,
    skybox = function(on)
        if on then RunDefault("r_3dsky") else Run("r_3dsky", 0) end
    end,
    sprays = function(on)
        if on then RunDefault("r_spray_lifetime") else Run("r_spray_lifetime", 0) end
    end,
    gibs = function(on)
        for _, cmd in ipairs({ "props_break_max_pieces", "violence_agibs", "violence_hgibs" }) do
            if on then RunDefault(cmd) else Run(cmd, 0) end
        end
    end,
}

local tracked = {}
local trackedList = {}
local lights = {}
local suppressed = setmetatable({}, { __mode = "k" })
P.LightNoWorld = P.LightNoWorld or {}

local PROP_CLASSES = {
    prop_physics = true,
    sprinter_rack = true,
    zbf_bot = true,
    zbf_rack = true,
}

local function Track(ent)
    if not IsValid(ent) then return end
    local kind
    if ent:IsPlayer() then
        kind = "l"
    else
        local class = ent:GetClass()
        if PROP_CLASSES[class] then
            kind = "p"
        elseif class == "gmod_light" then
            lights[ent] = true
            return
        else
            return
        end
    end
    if tracked[ent] then return end
    tracked[ent] = kind
    trackedList[#trackedList + 1] = ent
end

local function WantNoShadow(ent, kind)
    if kind == "p" then return not P.Get("propshadows") end
    return not P.Get("playershadows")
end

local function ApplyShadow(ent, kind)
    if WantNoShadow(ent, kind) then
        if not ent:IsEffectActive(EF_NOSHADOW) then
            ent:DrawShadow(false)
            if kind == "p" and ent.DestroyShadow then ent:DestroyShadow() end
            suppressed[ent] = true
        end
    elseif suppressed[ent] then
        suppressed[ent] = nil
        ent:DrawShadow(true)
        if ent.CreateShadow then ent:CreateShadow() end
    end
end

local cursor = 0

local function Sweep(count)
    local n = #trackedList
    if n == 0 then return end
    local busy = not P.Get("propshadows") or not P.Get("playershadows") or next(suppressed) ~= nil
    for _ = 1, math.min(count, n) do
        cursor = cursor + 1
        if cursor > #trackedList then cursor = 1 end
        local ent = trackedList[cursor]
        if not IsValid(ent) then
            local last = #trackedList
            trackedList[cursor] = trackedList[last]
            trackedList[last] = nil
            if ent ~= nil then tracked[ent] = nil end
            cursor = cursor - 1
            if #trackedList == 0 then return end
        elseif busy then
            ApplyShadow(ent, tracked[ent])
        end
    end
end

local function SweepAll()
    Sweep(#trackedList)
end

local function UpdateLights()
    local out = P.LightNoWorld
    for k in pairs(out) do out[k] = nil end
    if P.Get("lights") then return end
    local lp = LocalPlayer()
    if not IsValid(lp) then return end
    local eye = lp:EyePos()
    local list = {}
    for ent in pairs(lights) do
        if not IsValid(ent) then
            lights[ent] = nil
        elseif ent.GetOn and ent:GetOn() and not ent:IsDormant() then
            local d = ent:GetPos():DistToSqr(eye)
            if d < 6250000 then list[#list + 1] = { ent, d } end
        end
    end
    if #list <= 8 then return end
    table.sort(list, function(a, b) return a[2] < b[2] end)
    for i = 9, #list do out[list[i][1]] = true end
end

if SH_ACC and P.AccBase ~= nil then
    SH_ACC.RenderDistance = P.AccBase
    P.AccBase = nil
end

function P.ApplyLua()
    SweepAll()
    UpdateLights()
end

function P.Set(key, value)
    local s = BY_KEY[key]
    if not s then return end
    s.cvar:SetBool(value)
    if ENGINE[key] then ENGINE[key](value) end
    P.ApplyLua()
end

function P.Override(key, value)
    P.Overrides[key] = value
    UpdateLights()
end

local function ApplyJoin()
    for _, s in ipairs(SETTINGS) do
        local fn = ENGINE[s.key]
        if fn and s.key ~= "multicore" then
            local on = s.cvar:GetBool()
            if on ~= s.default then fn(on) end
        end
    end
    Run("r_drawmodeldecals", 0)
    Run("M9KGasEffect", 0)
end

local function Migrate()
    if migratedCvar:GetBool() then return end
    local function cookieOn(name)
        return cookie.GetNumber("gmodadminsuite:FPSBooster:" .. name, 0) == 1
    end
    if cookieOn("show_fps") then BY_KEY.showfps.cvar:SetBool(true) end
    if cookieOn("disable_skybox") then BY_KEY.skybox.cvar:SetBool(false) end
    if cookieOn("sprays") then BY_KEY.sprays.cvar:SetBool(false) end
    if cookieOn("gibs") then BY_KEY.gibs.cvar:SetBool(false) end
    migratedCvar:SetBool(true)
end

local UI = MutinyUI
local S, jf, Fit, Hover, Over, Button = UI.S, UI.Font, UI.Fit, UI.Hover, UI.Over, UI.Button

local function Section(list, label, frame)
    local pnl = list:Add("Panel")
    pnl:Dock(TOP)
    pnl:SetTall(S(22))
    pnl:DockMargin(0, S(6), S(6), S(4))
    pnl.Paint = function(s, w, h)
        draw.SimpleText(string.upper(label), jf(14), S(2), h / 2, C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        if frame then
            local fps = math.Round(frame.FPS)
            local col = fps >= 60 and C.Green or (fps >= 30 and C.Yellow or C.Red)
            draw.SimpleText(fps .. " FPS", jf(14), w - S(2), h / 2, col, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end
    end
    return pnl
end

local function SettingRow(list, setting)
    local row = list:Add("Panel")
    row:Dock(TOP)
    row:SetTall(S(46))
    row:DockMargin(0, 0, S(6), S(6))
    row:SetCursor("hand")
    row.Knob = P.Setting(setting.key) and 1 or 0
    row.OnMousePressed = function(s, code)
        if code ~= MOUSE_LEFT then return end
        P.Set(setting.key, not P.Setting(setting.key))
        surface.PlaySound("ui/buttonclickrelease.wav")
    end
    row.Paint = function(s, w, h)
        local A = Hover(s, Over(s), 12)
        local on = P.Setting(setting.key)
        s.Knob = Lerp(FrameTime() * 14, s.Knob, on and 1 or 0)
        draw.RoundedBox(S(6), 0, 0, w, h, C.Row)

        local tw, th = S(46), S(24)
        local tx, ty = w - tw - S(16), math.Round(h / 2 - th / 2)
        local trackCol = on and C.Green or C.Track
        draw.RoundedBox(th / 2, tx, ty, tw, th, trackCol)
        local kd = th - S(6)
        local kx = tx + S(3) + math.Round((tw - kd - S(6)) * s.Knob)
        draw.RoundedBox(kd / 2, kx, ty + S(3), kd, kd, C.Text)

        draw.SimpleText(Fit(setting.title, jf(16), tx - S(30)), jf(16), S(14), h / 2, C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        if A > 0.01 then
            draw.RoundedBox(S(6), 0, 0, w, h, ColorAlpha(color_white, 8 * A))
        end
    end
    return row
end

local function IsPreset(field)
    for _, s in ipairs(SETTINGS) do
        local want = s[field]
        if s.presets ~= false and want ~= nil and P.Setting(s.key) ~= want then return false end
    end
    return true
end

local function ApplyPreset(field)
    for _, s in ipairs(SETTINGS) do
        local want = s[field]
        if s.presets ~= false and want ~= nil and P.Setting(s.key) ~= want then P.Set(s.key, want) end
    end
end

function P.Open()
    if IsValid(P.Frame) then P.Frame:Remove() end
    seenCvar:SetBool(true)
    for _, size in ipairs({ 14, 16 }) do jf(size) end

    local sections = 0
    local last
    for _, s in ipairs(SETTINGS) do
        if s.section ~= last then
            sections = sections + 1
            last = s.section
        end
    end
    local bodyH = S(8) + sections * S(32) + #SETTINGS * S(52) + S(46) + S(12)
    local frameH = 40 + S(14) + bodyH + S(16)

    local frame = vgui.Create("XeninUI.Frame")
    P.Frame = frame
    frame.MutinyNoPiP = true
    frame.MutinyNoResize = true
    frame:SetSize(S(440), math.min(frameH, ScrH() - S(40)))
    frame:Center()
    frame:SetTitle("Performance")
    frame:MakePopup()
    frame:SetAlpha(0)
    frame:AlphaTo(255, 0.18, 0)
    frame.FPS = 1 / math.max(FrameTime(), 0.001)

    local body = frame:Add("Panel")
    body:Dock(FILL)
    body:DockMargin(S(16), S(14), S(16), S(16))
    body.Think = function(s)
        frame.FPS = Lerp(FrameTime() * 3, frame.FPS, 1 / math.max(FrameTime(), 0.001))
    end
    body:DockPadding(S(12), S(8), S(6), S(12))
    body.Paint = function(s, w, h)
        draw.RoundedBox(S(8), 0, 0, w, h, XeninUI.Theme.Navbar)
    end

    local bar = body:Add("Panel")
    bar:Dock(BOTTOM)
    bar:SetTall(S(40))
    bar:DockMargin(0, S(6), S(6), 0)

    local defaults = Button(bar, "Defaults", "secondary", function()
        ApplyPreset("default")
    end)
    defaults:Dock(LEFT)
    defaults:SetWide(S(130))
    defaults:DockMargin(0, 0, S(8), 0)

    local fast = Button(bar, "Max FPS", "confirm", function()
        ApplyPreset("fast")
    end)
    fast:Dock(FILL)

    bar.Think = function()
        local kind = IsPreset("fast") and "disabled" or "confirm"
        if fast.Kind ~= kind then fast:SetKind(kind) end
        local dkind = IsPreset("default") and "disabled" or "secondary"
        if defaults.Kind ~= dkind then defaults:SetKind(dkind) end
    end

    local list = body:Add("XeninUI.ScrollPanel")
    list:Dock(FILL)

    local current
    for _, s in ipairs(SETTINGS) do
        if s.section ~= current then
            Section(list, s.section, current == nil and frame or nil)
            current = s.section
        end
        SettingRow(list, s)
    end

    return frame
end

local COMMANDS = {
    ["!fps"] = true, ["/fps"] = true,
    ["!perf"] = true, ["/perf"] = true,
    ["!performance"] = true, ["/performance"] = true,
    ["!fpsboost"] = true, ["/fpsboost"] = true,
}

hook.Add("OnPlayerChat", "MutinyPerf.ChatCommand", function(ply, text)
    if ply ~= LocalPlayer() then return end
    if COMMANDS[string.lower(string.Trim(text or ""))] then
        timer.Simple(0, P.Open)
        return true
    end
end)

concommand.Add("mutiny_fps", function() P.Open() end)
concommand.Add("mutiny_optimize", function() P.Open() end)

hook.Add("OnEntityCreated", "MutinyPerf.Track", function(ent)
    Track(ent)
    if not tracked[ent] then return end
    timer.Simple(0.5, function()
        if IsValid(ent) and tracked[ent] then ApplyShadow(ent, tracked[ent]) end
    end)
end)

hook.Add("OnEntityCreated", "MUTINY.Optimization.OnEntityCreated", function(ent)
    if ent:IsWidget() then
        hook.Add("PlayerTick", "TickWidgets", function(ply, mv)
            widgets.PlayerTick(ply, mv)
        end)
        hook.Remove("OnEntityCreated", "WidgetInit")
    end
end)

timer.Create("MutinyPerf.Sweep", 0.2, 0, function()
    Sweep(200)
end)

timer.Create("MutinyPerf.Lights", 0.5, 0, UpdateLights)

local function ScanAll()
    for _, ent in ipairs(ents.GetAll()) do Track(ent) end
end

local function RemoveSandboxHooks()
    for _, h in ipairs({
        { "NeedsDepthPass", "NeedsDepthPass_Bokeh" }, { "RenderScreenspaceEffects", "RenderTexturize" }, { "RenderScreenspaceEffects", "RenderBloom" },
        { "RenderScreenspaceEffects", "RenderMotionBlur" }, { "PreRender", "PreRenderFrameBlend" }, { "DrawOverlay", "sandbox_search_progress" },
        { "RenderScreenspaceEffects", "RenderColorModify" }, { "RenderScreenspaceEffects", "RenderToyTown" }, { "RenderScreenspaceEffects", "RenderSunbeams" },
        { "RenderScreenspaceEffects", "RenderSobel" }, { "RenderScreenspaceEffects", "RenderSharpen" }, { "RenderScreenspaceEffects", "RenderMaterialOverlay" },
        { "RenderScene", "RenderStereoscopy" }, { "RenderScene", "RenderSuperDoF" }, { "RenderScreenspaceEffects", "RenderBokeh" },
        { "PostDrawEffects", "RenderWidgets" }, { "PostRender", "RenderFrameBlend" }, { "Think", "DOFThink" }, { "CalcView", "rp_deathPOV" },
        { "PlayerBindPress", "PlayerOptionInput" }, { "NeedsDepthPass", "NeedsDepthPassBokeh" }, { "OnGamemodeLoaded", "CreateMenuBar" },
        { "PreDrawHalos", "PropertiesHover" }, { "PreRender", "PreRenderFlameBlend" },
    }) do
        hook.Remove(h[1], h[2])
    end
end

local function FirstOpen(tries)
    if seenCvar:GetBool() then return end
    if tries > 0 and vgui.CursorVisible() then
        timer.Simple(5, function() FirstOpen(tries - 1) end)
        return
    end
    P.Open()
end

hook.Add("InitPostEntity", "MUTINY.Optimization.Init", function()
    Migrate()
    ApplyJoin()
    RemoveSandboxHooks()
    ScanAll()
    P.ApplyLua()
    timer.Simple(12, function() FirstOpen(10) end)
end)

Migrate()
if IsValid(LocalPlayer()) then
    ScanAll()
    P.ApplyLua()
end

