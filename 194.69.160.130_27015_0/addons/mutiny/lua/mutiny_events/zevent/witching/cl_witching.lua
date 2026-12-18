-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/zevent/witching/cl_witching.lua

if SERVER then return end

local IsValid = IsValid
local LocalPlayer = LocalPlayer
local CurTime = CurTime
local RealTime = RealTime
local FrameTime = FrameTime
local ipairs = ipairs
local math = math
local draw = draw
local render = render
local hook = hook
local file = file
local string = string

zpn = zpn or {}
zpn.Witching = zpn.Witching or {}
zpn.Witching.Client = zpn.Witching.Client or { factor = 0, flashAt = -1, nextFlash = 0, loopRetry = 0 }

local S = zpn.Witching.Client

local function Cfg()
    return zpn.config.Witching
end

local function Suppressed()
    return MutinyBackrooms ~= nil and MutinyBackrooms.Client ~= nil and MutinyBackrooms.Client.inside == true
end

local colourTab = {
    ["$pp_colour_addr"] = 0,
    ["$pp_colour_addg"] = 0,
    ["$pp_colour_addb"] = 0,
    ["$pp_colour_brightness"] = 0,
    ["$pp_colour_contrast"] = 1,
    ["$pp_colour_colour"] = 1,
    ["$pp_colour_mulr"] = 0,
    ["$pp_colour_mulg"] = 0,
    ["$pp_colour_mulb"] = 0,
}

local function Pulse()
    if S.flashAt < 0 then return 0 end

    local rise = Cfg().Flash.Rise
    local t = RealTime() - S.flashAt

    if t < rise then return t / rise end
    if t < rise * 2 then return 1 - (t - rise) / rise end

    S.flashAt = -1

    return 0
end

local function AmbientPath()
    if S.ambientPath == nil then
        S.ambientPath = false

        for _, path in ipairs(Cfg().Ambient.Paths) do
            if file.Exists("sound/" .. path, "GAME") then
                S.ambientPath = path
                break
            end
        end
    end

    return S.ambientPath
end

local function StartLoop()
    local lp = LocalPlayer()
    if not IsValid(lp) then return end

    local path = AmbientPath()
    if not path then return end

    local patch = CreateSound(lp, path)
    if not patch then return end

    local ambient = Cfg().Ambient
    patch:PlayEx(0, 100)
    patch:ChangeVolume(ambient.Volume, ambient.Fade)

    S.loop = patch
end

local function StopLoop(instant)
    local patch = S.loop
    if patch == nil then return end

    S.loop = nil

    if instant then
        patch:Stop()
    else
        patch:FadeOut(Cfg().Ambient.Fade)
    end
end

local function CreateBanner()
    if IsValid(S.banner) then return end

    local cfg = Cfg()
    local ss = ScrH() / 1080

    local panel = vgui.Create("DPanel")
    panel:SetSize(cfg.Banner.Width * ss, cfg.Banner.Height * ss)
    MutinyHUD.BannerSlot(panel, cfg.Banner.Priority)
    panel:SetMouseInputEnabled(false)
    panel:SetAlpha(0)
    panel:AlphaTo(255, 0.5)

    S.banner = panel

    function panel:Paint(w, h)
        local banner = Cfg().Banner
        local accent = Cfg().Accent
        local s = ScrH() / 1080

        local startTime, endTime = zpn.Witching.StartTime(), zpn.Witching.EndTime()
        local left = math.max(0, endTime - CurTime())
        local frac = endTime > startTime and left / (endTime - startTime) or 0

        MutinyHUD.EventPlate(self, w, h, accent, { ss = s, frac = frac })

        local pad = math.Round(22 * s)

        draw.SimpleText(banner.Title, MutinyHUD.Font(22, s), pad, h * 0.34, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(banner.Line, MutinyHUD.Font(15, s), pad, h * 0.66, accent, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(string.format("%02d:%02d", math.floor(left / 60), math.floor(left % 60)), MutinyHUD.Font(30, s), w - pad, h * 0.5, color_white, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end
end

local function RemoveBanner()
    local panel = S.banner
    if not IsValid(panel) then return end

    S.banner = nil

    panel:AlphaTo(0, 0.4, 0, function()
        if IsValid(panel) then
            MutinyHUD.BannerRelease(panel)
            panel:Remove()
        end
    end)
end

hook.Add("Think", "zpn_Witching_Client", function()
    local cfg = Cfg()
    local active = zpn.Witching.IsActive()
    local suppressed = Suppressed()
    local wanted = active and not suppressed
    local target = wanted and 1 or 0

    if suppressed then
        S.factor = 0
    elseif S.factor ~= target then
        local span = target > S.factor and cfg.Fog.FadeIn or cfg.Fog.FadeOut
        S.factor = math.Approach(S.factor, target, FrameTime() / math.max(span, 0.01))
    end

    if not wanted then
        if S.loop ~= nil then StopLoop(suppressed) end
        if IsValid(S.banner) then RemoveBanner() end

        S.nextFlash = 0
        S.flashAt = -1

        return
    end

    local now = RealTime()

    if S.loop == nil and now >= S.loopRetry then
        S.loopRetry = now + 2
        StartLoop()
    end

    if not IsValid(S.banner) then
        CreateBanner()
    end

    if S.nextFlash <= 0 then
        S.nextFlash = now + math.Rand(cfg.Flash.GapMin, cfg.Flash.GapMax)
    elseif now >= S.nextFlash then
        S.nextFlash = now + math.Rand(cfg.Flash.GapMin, cfg.Flash.GapMax)
        S.flashAt = now

        local lp = LocalPlayer()
        if IsValid(lp) then
            lp:EmitSound(cfg.Flash.Sounds[math.random(#cfg.Flash.Sounds)], 75, 100, cfg.Flash.Volume)
        end
    end
end)

local function Fog(scale)
    local fog = Cfg().Fog

    render.FogMode(MATERIAL_FOG_LINEAR)
    render.FogStart(fog.Start * scale)
    render.FogEnd(fog.End * scale)
    render.FogMaxDensity(fog.Density * S.factor)
    render.FogColor(fog.Color.r, fog.Color.g, fog.Color.b)
end

hook.Add("SetupWorldFog", "zpn_Witching_Fog", function()
    if S.factor <= 0 then return end

    Fog(1)

    return true
end)

hook.Add("SetupSkyboxFog", "zpn_Witching_SkyFog", function(scale)
    if S.factor <= 0 then return end

    Fog(scale)

    return true
end)

hook.Add("RenderScreenspaceEffects", "zpn_Witching_Colour", function()
    local f = S.factor
    if f <= 0 then return end

    local colour = Cfg().Colour

    colourTab["$pp_colour_colour"] = Lerp(f, 1, colour.Saturation)
    colourTab["$pp_colour_contrast"] = Lerp(f, 1, colour.Contrast)
    colourTab["$pp_colour_addr"] = colour.Add[1] * f
    colourTab["$pp_colour_addg"] = colour.Add[2] * f
    colourTab["$pp_colour_addb"] = colour.Add[3] * f
    colourTab["$pp_colour_brightness"] = Cfg().Flash.Brightness * Pulse() * f

    DrawColorModify(colourTab)
end)

