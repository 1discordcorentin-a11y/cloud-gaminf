-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_hud/radio/cl_radio.lua
MutinyRadio = MutinyRadio or {}
MutinyRadio.Talking = MutinyRadio.Talking or {}

if IsValid(MutinyRadio.Menu) then MutinyRadio.Menu:Remove() end

if MutinyRadio.StaticPatch then
    MutinyRadio.StaticPatch:Stop()
    MutinyRadio.StaticPatch = nil
end

local Config = MutinyRadio.Config
local Talking = MutinyRadio.Talking
local matIcon = Material(Config.Icon or "icon16/transmit.png", "smooth mips")
local matGangIcon = Material(Config.GangIcon or "icon16/group.png", "smooth mips")

local CH_GOV = MutinyRadio.CH_GOV
local CH_GANG = MutinyRadio.CH_GANG

local cv_static = CreateClientConVar("mutiny_radio_static", "0", true, false)
local cv_enabled = CreateClientConVar("mutiny_radio_enabled", "-1", true, false)
local cv_key = CreateClientConVar("mutiny_radio_key", tostring(Config.DefaultKey or KEY_B), true, false)
local cv_gangkey = CreateClientConVar("mutiny_radio_gang_key", tostring(Config.DefaultGangKey or KEY_N), true, false)

local radioChannel = MutinyRadio.GetRadioChannel and MutinyRadio.GetRadioChannel()

local function ChannelAccent(channel)
    if channel == CH_GANG then return Config.GangAccent, Config.GangAccentActive end
    return Config.AccentColor, Config.AccentActive
end

local function ChannelIcon(channel)
    if channel == CH_GANG then return matGangIcon, (Config.GangIcon or "icon16/group.png") end
    return matIcon, (Config.Icon or "icon16/transmit.png")
end

local function HasChannel(ply, channel)
    if channel == CH_GANG then return MutinyRadio.PlayerHasGangRadio(ply) end
    return MutinyRadio.PlayerHasRadio(ply)
end

function MutinyRadio.SystemEnabled()
    local mode = cv_enabled:GetInt()
    if mode == 0 then return false end
    if mode == 1 then return true end

    local lp = LocalPlayer()
    return IsValid(lp) and MutinyRadio.PlayerHasRadio(lp) or false
end

function MutinyRadio.SystemIsAuto()
    return cv_enabled:GetInt() < 0
end

local function playCue(snd, vol, lvl)
    if not snd then return end
    local lp = LocalPlayer()
    if IsValid(lp) then
        lp:EmitSound(snd, lvl or 60, 100, vol or 1, CHAN_STATIC)
    else
        surface.PlaySound(snd)
    end
end

local function canInput()
    return not gui.IsGameUIVisible() and not gui.IsConsoleVisible() and vgui.GetKeyboardFocus() == nil
end

local function sendMode(state, channel)
    net.Start("MutinyRadio.SetRadioMode")
        net.WriteBool(state)
        net.WriteUInt(channel, 2)
    net.SendToServer()
end

local function radioPref()
    local mode = cv_enabled:GetInt()
    if mode == 0 or mode == 1 then return mode end
    return -1
end

local lastSentPref
local function sendPref(force)
    local pref = radioPref()
    if not force and lastSentPref == pref then return end
    lastSentPref = pref

    net.Start("MutinyRadio.SetPref")
        net.WriteInt(pref, 3)
    net.SendToServer()
end

local function setRadio(channel, fromServer)
    if radioChannel == channel then return end

    local previous = radioChannel
    radioChannel = channel

    if not fromServer then
        if previous ~= nil and channel == nil then
            sendMode(false, previous)
        elseif channel ~= nil then
            sendMode(true, channel)
        end
    end

    if Config.PlaySquelch then
        if channel ~= nil then
            playCue(Config.SquelchOn, (Config.SquelchVolume or 0.45) * 0.8, Config.SquelchLevel)
        elseif Config.SquelchOff[1] then
            playCue(Config.SquelchOff[math.random(#Config.SquelchOff)], (Config.SquelchVolume or 0.45) * 0.7, Config.SquelchLevel)
        end
    end
end

MutinyRadio.IsRadioOn = function() return radioChannel ~= nil end
MutinyRadio.GetRadioChannel = function() return radioChannel end

local wasDown = {}
local function pollKey(lp, convar, channel)
    local key = convar:GetInt()
    local down = key > 0 and input.IsButtonDown(key) and canInput()

    if down and not wasDown[channel] then
        if radioChannel == channel then
            setRadio(nil)
        elseif IsValid(lp) and lp:Alive() and HasChannel(lp, channel) then
            setRadio(channel)
        end
    end

    wasDown[channel] = down
end

hook.Add("Think", "MutinyRadio.Toggle", function()
    local lp = LocalPlayer()

    if not MutinyRadio.SystemEnabled() then
        if radioChannel ~= nil then setRadio(nil) end
        wasDown[CH_GOV], wasDown[CH_GANG] = false, false
        return
    end

    if radioChannel ~= nil and (not IsValid(lp) or not lp:Alive() or not HasChannel(lp, radioChannel)) then
        setRadio(nil)
    end

    pollKey(lp, cv_key, CH_GOV)
    pollKey(lp, cv_gangkey, CH_GANG)
end)

local function setStatic(on)
    local patch = MutinyRadio.StaticPatch

    if on and cv_static:GetBool() and MutinyRadio.SystemEnabled() then
        if not patch then
            local lp = LocalPlayer()
            if not IsValid(lp) then return end
            patch = CreateSound(lp, Config.StaticSound)
            MutinyRadio.StaticPatch = patch
        end
        if patch then
            patch:PlayEx(Config.StaticVolume, 100)
            if Config.StaticDSP and Config.StaticDSP > 0 then patch:SetDSP(Config.StaticDSP) end
        end
    elseif patch then
        patch:Stop()
    end
end

local function anyTalking()
    return next(Talking) ~= nil
end

net.Receive("MutinyRadio.Transmit", function()
    local ply = net.ReadEntity()
    local channel = net.ReadUInt(2)
    local state = net.ReadBool()
    if not IsValid(ply) then return end
    if not MutinyRadio.SystemEnabled() then return end

    local other = ply ~= LocalPlayer()

    if state then
        local wasEmpty = not anyTalking()
        Talking[ply] = { time = CurTime(), channel = channel }
        if other and Config.PlaySquelch and Config.SquelchOn then
            playCue(Config.SquelchOn, Config.SquelchVolume, Config.SquelchLevel)
        end
        if wasEmpty then setStatic(true) end
    else
        if Talking[ply] then
            Talking[ply] = nil
            if other and Config.PlaySquelch and Config.SquelchOff[1] then
                playCue(Config.SquelchOff[math.random(#Config.SquelchOff)], Config.SquelchVolume, Config.SquelchLevel)
            end
        end
        if not anyTalking() then setStatic(false) end
    end
end)

net.Receive("MutinyRadio.Listeners", function()
    local channel = net.ReadUInt(2)
    local list = {}
    for _ = 1, net.ReadUInt(8) do
        local ply = net.ReadEntity()
        if IsValid(ply) then list[#list + 1] = ply end
    end
    table.sort(list, function(a, b) return string.lower(a:Nick()) < string.lower(b:Nick()) end)
    MutinyRadio.Listeners, MutinyRadio.ListenersChannel = list, channel
end)

function MutinyRadio.HearRow()
    if radioChannel == nil or not MutinyRadio.SystemEnabled() then return nil end
    local list = MutinyRadio.ListenersChannel == radioChannel and MutinyRadio.Listeners or nil
    return radioChannel == CH_GANG and "Gang radio" or "Police radio", (ChannelAccent(radioChannel)), (ChannelIcon(radioChannel)), list
end

timer.Create("MutinyRadio.Clean", 2, 0, function()
    local now = CurTime()
    local changed = false
    for ply, entry in pairs(Talking) do
        local since = istable(entry) and entry.time or 0
        if not IsValid(ply) or now - since > 600 then
            Talking[ply] = nil
            changed = true
        end
    end
    if changed and not anyTalking() then setStatic(false) end
end)

net.Receive("MutinyRadio.Mode", function()
    local on = net.ReadBool()
    local channel = net.ReadUInt(2)
    setRadio(on and channel or nil, true)
end)

hook.Add("OnPlayerChangedTeam", "MutinyRadio.Demote", function(ply, _, newTeam)
    if ply ~= LocalPlayer() then return end
    if radioChannel == CH_GANG or MutinyRadio.TeamHasRadio(newTeam) then return end

    setRadio(nil)
    for k in pairs(Talking) do Talking[k] = nil end
    setStatic(false)
end)

cvars.AddChangeCallback("mutiny_radio_enabled", function()
    sendPref()
    if not MutinyRadio.SystemEnabled() then
        setRadio(nil)
        for k in pairs(Talking) do Talking[k] = nil end
        setStatic(false)
    end
end, "MutinyRadio.Enabled")

local function syncServer()
    sendPref(true)
    if radioChannel ~= nil then sendMode(true, radioChannel) end
end

hook.Add("InitPostEntity", "MutinyRadio.SyncEnabled", function()
    timer.Simple(3, syncServer)
end)

timer.Simple(3, syncServer)

local chipColor = Color(236, 239, 245)
local chipState

local CHIP_TEXT = {
    off = "Radio Off",
    gov_on = "Police Radio",
    gov_air = "Police On Air",
    gang_on = "Gang Radio",
    gang_air = "Gang On Air",
}

local function updateChip(lp)
    if not (MutinyEvent and MutinyEvent.SetChip) then return end

    local want, accent

    if MutinyRadio.SystemEnabled() then
        local alive = IsValid(lp) and lp:Alive()
        local hasGov = alive and MutinyRadio.PlayerHasRadio(lp)
        local hasGang = alive and MutinyRadio.PlayerHasGangRadio(lp)

        if radioChannel ~= nil then
            local onair = lp:GetNWInt("mr_air", 0) == radioChannel + 1
            local prefix = radioChannel == CH_GANG and "gang" or "gov"
            want = prefix .. (onair and "_air" or "_on")
            accent = select(2, ChannelAccent(radioChannel))
        elseif hasGov or hasGang then
            want = "off"
        end
    end

    if want == "off" then
        chipColor.r, chipColor.g, chipColor.b = 132, 136, 146
    elseif want and string.sub(want, -4) == "_air" then
        local p = math.sin(CurTime() * 6) * 0.5 + 0.5
        chipColor.r = math.min(255, accent.r + (255 - accent.r) * p * 0.6)
        chipColor.g = math.min(255, accent.g + (255 - accent.g) * p * 0.35)
        chipColor.b = accent.b
    elseif want then
        chipColor.r, chipColor.g, chipColor.b = 236, 239, 245
    end

    if want == chipState then return end
    chipState = want

    if not want then
        MutinyEvent.RemoveChip("mutiny_radio")
        return
    end

    local _, iconPath = ChannelIcon(radioChannel or CH_GOV)

    MutinyEvent.SetChip("mutiny_radio", {
        text = CHIP_TEXT[want],
        icon = iconPath,
        color = chipColor,
    })
end

hook.Add("Think", "MutinyRadio.Chip", function()
    updateChip(LocalPlayer())
end)

function MutinyRadio.PaintCardRadio(card, w, h)
    local talker = card.Talker
    if not IsValid(talker) then return end

    local air = MutinyRadio.SystemEnabled() and talker:GetNWInt("mr_air", 0) or 0
    local onair = air > 0
    local mdl = card.TalkerModel
    if IsValid(mdl) and mdl:IsVisible() == onair then
        mdl:SetVisible(not onair)
    end
    if not onair then return end

    local channel = air - 1
    local accent = ChannelAccent(channel)
    local mat = ChannelIcon(channel)

    local ss = ScrH() / 1080
    local s = math.Round(24 * ss)
    local off = math.Round(4 * ss + (44 * ss - s) * 0.5)
    surface.SetMaterial(mat)
    surface.SetDrawColor(accent.r, accent.g, accent.b, 255)
    render.PushFilterMag(TEXFILTER.ANISOTROPIC)
    render.PushFilterMin(TEXFILTER.ANISOTROPIC)
    surface.DrawTexturedRect(off, off, s, s)
    render.PopFilterMag()
    render.PopFilterMin()
end

local function patchVoiceCards()
    if not derma or not derma.GetControlTable then return false end
    local ctl = derma.GetControlTable("Chifumas_Voice")
    if not ctl then return false end
    if not ctl._mrOrigPaint then
        ctl._mrOrigPaint = ctl.Paint
        ctl.Paint = function(self, pw, ph)
            if ctl._mrOrigPaint then ctl._mrOrigPaint(self, pw, ph) end
            MutinyRadio.PaintCardRadio(self, pw, ph)
        end
    end
    return true
end

if not patchVoiceCards() then
    timer.Create("MutinyRadio.CardPatch", 1, 60, function()
        if patchVoiceCards() then timer.Remove("MutinyRadio.CardPatch") end
    end)
end


local MENU = {
    Text = Color(255, 255, 255),
    Body = Color(220, 220, 220),
    Muted = Color(150, 150, 150),
    Faint = Color(105, 105, 105),
    Green = Color(46, 204, 113),
    Orange = Color(255, 140, 45),
    Row = Color(49, 49, 49),
}

local FOOTER = "Tap a key to turn the radio on, tap it again to turn it off"

local UI = MutinyUI
local S, jf, Fit, Hover = UI.S, UI.Font, UI.Fit, UI.Hover

local function textW(text, font)
    surface.SetFont(font)
    return (surface.GetTextSize(text))
end

local function fontH(font)
    surface.SetFont(font)
    local _, h = surface.GetTextSize("Ag")
    return h
end

local function paintRow(pnl, w, h)
    draw.RoundedBox(S(6), 0, 0, w, h, MENU.Row)

    if Hover(pnl, pnl:IsHovered()) > 0.01 then
        draw.RoundedBox(S(6), 0, 0, w, h, ColorAlpha(color_white, 8 * pnl.HoverAmt))
    end
end

local trackCol, knobCol = Color(0, 0, 0), Color(0, 0, 0)

local function paintSwitch(x, y, amt)
    local off, on = XeninUI.Theme.Background, MENU.Green
    trackCol.r = Lerp(amt, off.r, on.r)
    trackCol.g = Lerp(amt, off.g, on.g)
    trackCol.b = Lerp(amt, off.b, on.b)
    draw.RoundedBox(S(10), x, y, S(36), S(20), trackCol)

    local k = Lerp(amt, 150, 255)
    knobCol.r, knobCol.g, knobCol.b = k, k, k
    draw.RoundedBox(S(7), x + S(3) + S(16) * amt, y + S(3), S(14), S(14), knobCol)
end

local function keyName(key)
    if key <= 0 then return nil end

    local name = input.GetKeyName(key)
    if not name or name == "" then return "Key " .. key end

    return string.upper(name)
end

local function paintKeyCap(w, h, text, font, col)
    local cw = textW(text, font) + S(24)
    local ch = S(30)
    local x = w - S(14) - cw
    local y = math.floor((h - ch) / 2)

    draw.RoundedBox(S(6), x, y, cw, ch, XeninUI.Theme.Background)
    draw.SimpleText(text, font, x + cw / 2, y + ch / 2, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

    return cw
end

local function openMenu()
    if IsValid(MutinyRadio.Menu) then MutinyRadio.Menu:Remove() end

    local lp = LocalPlayer()
    local capturing

    local labelFont, noteFont, kickFont = jf(15), jf(13), jf(14)
    local rowH = math.max(S(46), fontH(labelFont) + S(16))
    local sectionH = math.max(S(22), fontH(kickFont) + S(2))
    local footH = math.max(S(18), fontH(noteFont))
    local cardH = rowH * 2 + S(6) + S(12)
    local capW = textW("Press a key", labelFont) + S(24)
    local inset = S(32) + S(12) + S(14)

    local switches = {
        {
            label = "Use the radio",
            get = function() return MutinyRadio.SystemEnabled() end,
            toggle = function() RunConsoleCommand("mutiny_radio_enabled", MutinyRadio.SystemEnabled() and "0" or "1") end,
        },
        {
            label = "Static while someone talks",
            get = function() return cv_static:GetBool() end,
            toggle = function() RunConsoleCommand("mutiny_radio_static", cv_static:GetBool() and "0" or "1") end,
        },
    }

    local channels = {
        { channel = CH_GOV, label = "Police radio", note = "Government jobs only", convar = cv_key, command = "mutiny_radio_key" },
        { channel = CH_GANG, label = "Gang radio", note = "Join a gang or party first", convar = cv_gangkey, command = "mutiny_radio_gang_key" },
    }

    local wide = math.max(S(440), S(32) + S(4) + textW(FOOTER, noteFont))
    for _, sw in ipairs(switches) do
        wide = math.max(wide, inset + textW(sw.label, labelFont) + S(16) + S(36) + S(14))
    end
    for _, ch in ipairs(channels) do
        wide = math.max(wide, inset + textW(ch.label, labelFont) + S(8) + textW(ch.note, noteFont) + S(12) + capW + S(14))
    end

    local frame = vgui.Create("XeninUI.Frame")
    frame:SetSize(math.min(math.ceil(wide), ScrW()), 40 + S(12) + sectionH + S(6) + cardH + S(12) + sectionH + S(6) + cardH + S(10) + footH + S(16))
    frame:Center()
    frame:SetTitle("Radio")
    frame:MakePopup()
    frame:SetAlpha(0)
    frame:AlphaTo(255, 0.18, 0)
    frame.MutinyNoResize = true
    frame.MutinyNoPiP = true
    MutinyRadio.Menu = frame

    local content = frame:Add("Panel")
    content:Dock(FILL)
    content:DockPadding(S(16), S(12), S(16), S(16))

    local function section(text, first)
        local pnl = content:Add("Panel")
        pnl:Dock(TOP)
        pnl:SetTall(sectionH)
        pnl:DockMargin(0, first and 0 or S(12), 0, S(6))
        pnl.Paint = function(_, w, h)
            draw.SimpleText(string.upper(text), kickFont, S(2), h / 2, MENU.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    end

    local function card()
        local pnl = content:Add("Panel")
        pnl:Dock(TOP)
        pnl:SetTall(cardH)
        pnl:DockPadding(S(6), S(6), S(6), S(6))
        pnl.Paint = function(_, w, h)
            draw.RoundedBox(S(8), 0, 0, w, h, XeninUI.Theme.Navbar)
        end
        return pnl
    end

    local function addRow(parent, last)
        local btn = parent:Add("DButton")
        btn:SetText("")
        btn:Dock(TOP)
        btn:SetTall(rowH)
        btn:DockMargin(0, 0, 0, last and 0 or S(6))
        return btn
    end

    section("Settings", true)
    local settings = card()

    for i, sw in ipairs(switches) do
        local btn = addRow(settings, i == #switches)
        btn.Paint = function(s, w, h)
            paintRow(s, w, h)
            draw.SimpleText(sw.label, labelFont, S(14), h / 2, MENU.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

            local target = sw.get() and 1 or 0
            s.Amt = s.Amt and Lerp(FrameTime() * 12, s.Amt, target) or target
            paintSwitch(w - S(14) - S(36), math.floor((h - S(20)) / 2), s.Amt)
        end
        btn.DoClick = function()
            surface.PlaySound("UI/buttonclick.wav")
            sw.toggle()
        end
    end

    section("Keys")
    local keys = card()

    for i, ch in ipairs(channels) do
        local btn = addRow(keys, i == #channels)
        btn.Paint = function(s, w, h)
            paintRow(s, w, h)

            local text, col
            if capturing == ch.command then
                text, col = "Press a key", MENU.Orange
            else
                text = keyName(ch.convar:GetInt())
                col = text and MENU.Text or MENU.Faint
                text = text or "Not set"
            end

            local cw = paintKeyCap(w, h, text, labelFont, col)
            local have = IsValid(lp) and HasChannel(lp, ch.channel)
            local x = S(14)
            local lw = draw.SimpleText(ch.label, labelFont, x, h / 2, have and MENU.Body or MENU.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

            if not have then
                local nx = x + lw + S(8)
                local maxW = w - S(14) - cw - S(12) - nx
                if maxW > 0 then
                    draw.SimpleText(Fit(ch.note, noteFont, maxW, true), noteFont, nx, h / 2, MENU.Faint, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                end
            end
        end
        btn.DoClick = function()
            surface.PlaySound("UI/buttonclick.wav")
            capturing = capturing ~= ch.command and ch.command or nil
        end
        btn.Think = function()
            if capturing ~= ch.command then return end
            if input.IsKeyDown(KEY_ESCAPE) then capturing = nil return end
            for kc = KEY_FIRST, KEY_LAST do
                if kc ~= KEY_ESCAPE and input.IsKeyDown(kc) then
                    RunConsoleCommand(ch.command, tostring(kc))
                    capturing = nil
                    break
                end
            end
        end
    end

    local foot = content:Add("Panel")
    foot:Dock(TOP)
    foot:SetTall(footH)
    foot:DockMargin(0, S(10), 0, 0)
    foot.Paint = function(_, w, h)
        draw.SimpleText(Fit(FOOTER, noteFont, w - S(2), true), noteFont, S(2), h / 2, MENU.Faint, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
end

concommand.Add("mutiny_radio_menu", openMenu)
net.Receive("MutinyRadio.OpenMenu", openMenu)

