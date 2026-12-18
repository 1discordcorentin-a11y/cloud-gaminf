-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_xmas/cl_blizzard.lua
local X = MutinyXmas

local enabled = CreateClientConVar("mutiny_xmas_wind", "1", true, false, "Play the Whiteout wind", 0, 1)

X.WindClient = X.WindClient or {}

local W = X.WindClient

if W.loop then W.loop:Stop() end
if W.high then W.high:Stop() end

W.loop, W.high, W.owner = nil, nil, nil
W.vol, W.highVol, W.pitch = 0, 0, 100
W.nextGust = 0
W.nextTick = 0

local MUTED = Color(166, 171, 176)

local function Cfg()
    return X.Config.Blizzard
end

local function Hidden()
    return MutinyBackrooms ~= nil and MutinyBackrooms.Client ~= nil and MutinyBackrooms.Client.inside == true
end

local function Patch(owner, path)
    local snd = CreateSound(owner, path)
    if not snd then return end

    snd:SetSoundLevel(0)
    snd:PlayEx(0.01, W.pitch or 100)

    return snd
end

local function StopAll()
    if W.gustPath and IsValid(W.owner) then W.owner:StopSound(W.gustPath) end
    W.gustPath=nil
    if W.loop then W.loop:Stop() end
    if W.high then W.high:Stop() end

    W.loop, W.high, W.owner = nil, nil, nil
    W.vol, W.highVol = 0, 0
end

local function Ensure(lp, wind)
    if W.owner ~= lp then StopAll() end

    W.owner = lp

    if not W.loop or not W.loop:IsPlaying() then
        if W.loop then W.loop:Stop() end
        W.loop = Patch(lp, wind.Loop)
        W.vol = 0.01
    end

    if not W.high or not W.high:IsPlaying() then
        if W.high then W.high:Stop() end
        W.high = Patch(lp, wind.High)
        W.highVol = 0.01
    end
end

local function Gust(lp, wind, i, now, mix)
    if now < W.nextGust then return end

    W.nextGust = now + math.Rand(wind.GustGap[1], wind.GustGap[2])

    local path = wind.Gusts[math.random(#wind.Gusts)]
    local vol = wind.GustVolume * math.Clamp((i - wind.GustFrom) / (1 - wind.GustFrom), 0.35, 1)

    W.gustPath=path
    lp:EmitSound(path, 0, math.random(92, 110), vol*mix, CHAN_STATIC)
end

local function Tick()
    local now = RealTime()
    if now < W.nextTick then return end
    W.nextTick = now + 0.1

    local lp = LocalPlayer()
    if not IsValid(lp) then return end

    local wind = Cfg().Wind
    local i = 0

    if enabled:GetBool() and X.Active() and not Hidden() then i = X.StormIntensity() end

    if i <= 0.005 then
        if W.loop or W.high then
            if W.vol > 0 or W.highVol > 0 then
                if W.loop then W.loop:ChangeVolume(0, 1.5) end
                if W.high then W.high:ChangeVolume(0, 1.5) end
                W.vol, W.highVol = 0, 0
                W.stopAt = now + 1.6
            elseif now >= (W.stopAt or 0) then
                StopAll()
            end
        end

        return
    end

    W.stopAt = nil

    Ensure(lp, wind)

    local out = X.PlayerOutdoors(lp)
    local mix=1
    if X.Giant and X.Giant.ArrivalWeather then
        local _,volume=X.Giant.ArrivalWeather()
        mix=volume
    end
    if mix<.05 and W.gustPath then
        lp:StopSound(W.gustPath)
        W.gustPath=nil
    end
    local room = (out and 1 or wind.Indoor)*mix
    local body = wind.Volume * (i ^ 1.3) * room
    local highFrac = math.Clamp((i - wind.HighFrom) / (1 - wind.HighFrom), 0, 1)
    local high = wind.HighVolume * highFrac * (out and 1 or wind.Indoor * 0.5)*mix
    local pitch = Lerp(i, wind.Pitch[1], wind.Pitch[2])

    if W.loop and (math.abs(body-W.vol)>.01 or (body==0 and W.vol~=0)) then
        W.loop:ChangeVolume(body, 1)
        W.vol = body
    end

    if W.high and (math.abs(high-W.highVol)>.01 or (high==0 and W.highVol~=0)) then
        W.high:ChangeVolume(high, 1)
        W.highVol = high
    end

    if math.abs(pitch - W.pitch) > 1 then
        if W.loop then W.loop:ChangePitch(pitch, 1) end
        if W.high then W.high:ChangePitch(pitch + 6, 1) end
        W.pitch = pitch
    end

    if out and mix>.4 and i >= wind.GustFrom then Gust(lp, wind, i, now, mix) end
end

local function Capital(text)
    return (string.gsub(text or "", "^%l", string.upper))
end

local function StormPaint(self, w, h)
    local ev = X.Events and X.Events.whiteout
    if not ev then return end

    local s = ScrH() / 1080
    local accent = X.Color(ev.accent ~= "" and ev.accent or "Frost")
    local i = X.StormIntensity()

    self.Shown = Lerp(math.min(FrameTime() * 3, 1), self.Shown or i, i)

    MutinyHUD.EventPlate(self, w, h, accent, { ss = s, frac = self.Shown })

    local pad = math.Round(22 * s)
    local gap = math.Round(24 * s)
    local titleFont = MutinyHUD.Font(22, s)
    local lineFont = MutinyHUD.Font(15, s)

    local lp = LocalPlayer()
    local out = IsValid(lp) and X.PlayerOutdoors(lp)
    local right, rightCol = "", MUTED

    if i > 0.01 then
        local mul = string.format("%.1fx %s", X.StormMultiplier(i), X.Config.Currency.Plural)
        if out then
            right, rightCol = mul, color_white
        else
            right = mul .. " outside"
        end
    end

    local rightW = 0
    if right ~= "" then
        surface.SetFont(lineFont)
        rightW = surface.GetTextSize(right)
    end

    local title = MutinyHUD.TrimTo(ev.title, titleFont, w - pad * 2)
    local line = MutinyHUD.TrimTo(Capital(ev.line), lineFont, w - pad * 2 - rightW - gap)

    draw.SimpleText(title, titleFont, pad, h * 0.32, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    draw.SimpleText(line, lineFont, pad, h * 0.64, accent, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

    if right ~= "" then
        draw.SimpleText(right, lineFont, w - pad, h * 0.64, rightCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end
end

X.StormPaint = StormPaint

hook.Add("Think", "MutinyXmas.Whiteout", Tick)

hook.Add("ShutDown", "MutinyXmas.Whiteout", StopAll)

