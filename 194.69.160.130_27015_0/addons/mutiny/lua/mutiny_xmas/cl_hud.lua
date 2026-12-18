-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_xmas/cl_hud.lua
local X = MutinyXmas

X.Client = X.Client or { balance = 0, earned = 0 }
X.Events = X.Events or {}

local S = X.Client
local Events = X.Events

local themeVar = CreateClientConVar("mutiny_xmas_theme", "1", true, false, "Christmas HUD pattern", 0, 1)

local MUTED = Color(166, 171, 176)
local SHADOW = Color(0, 0, 0, 190)

local PATTERN = "christmas/xmas_hud_pattern_v1"

local function ThemeOn()
    if not themeVar:GetBool() then return false end

    return X.Active() or (X.Config.Season.ThemeFrom and X.Now() >= X.Config.Season.ThemeFrom and X.Before())
end

X.ThemeOn = ThemeOn

MutinyHUD = MutinyHUD or {}
MutinyHUD.SeasonProviders = MutinyHUD.SeasonProviders or {}
MutinyHUD.SeasonProviders.christmas = function()
    if not MutinyHUD.Icon or not ThemeOn() then return end

    local mat = MutinyHUD.Icon(PATTERN)
    if mat then return mat, 1 end
end

net.Receive(X.Net.State, function()
    S.balance = net.ReadUInt(32)
    S.earned = net.ReadUInt(32)
    hook.Run("MutinyXmas.ClientState", S.balance, S.earned)
end)

local function Shadowed(text, font, x, y, col, ax, ay, alpha)
    draw.SimpleText(text, font, x + 1, y + 1, MutinyHUD.Fade(SHADOW, alpha), ax, ay)
    draw.SimpleText(text, font, x, y, MutinyHUD.Fade(col, alpha), ax, ay)
end

X.Shadowed = Shadowed

local chips = {
    balance = { id = "xmas_balance", chip = { text = "", color = Color(150, 206, 255) } },
    boost = { id = "xmas_boost", chip = { text = "", color = Color(240, 196, 102), pulse = true, pulseSpeed = 2.5 } },
    countdown = { id = "xmas_countdown", chip = { text = "", color = Color(232, 92, 110) } },
}

local function Chip(key, text, icon)
    local entry = chips[key]
    local chip = entry.chip

    if not text then
        if MutinyEvent.CustomChips[entry.id] then MutinyEvent.RemoveChip(entry.id) end
        return
    end

    if MutinyEvent.CustomChips[entry.id] ~= chip or chip.icon ~= icon then
        chip.icon = icon
        MutinyEvent.SetChip(entry.id, chip)
    end

    chip.text = text
end

local function Hidden()
    return MutinyBackrooms ~= nil and MutinyBackrooms.Client ~= nil and MutinyBackrooms.Client.inside == true
end

local function BoostLeft()
    local lp = LocalPlayer()
    local now = CurTime()
    local global = math.max(0, GetGlobal2Float("MutinyXmas.BoostUntil", 0) - now)
    local personal = IsValid(lp) and math.max(0, lp:GetNW2Float("MutinyXmas.BoostUntil", 0) - now) or 0

    return global, personal
end

timer.Create("MutinyXmas.Chips", 1, 0, function()
    if not MutinyEvent or not MutinyEvent.SetChip or not MutinyEvent.CustomChips then return end

    if X.Active() and not Hidden() then
        Chip("balance", X.Currency(S.balance), "scb/emojis/snowflake.png")

        local global, personal = BoostLeft()
        if global > 0 then
            local label = GetGlobal2String("MutinyXmas.BoostLabel", "")
            local mul = GetGlobal2Float("MutinyXmas.BoostMul", 2)
            Chip("boost", (label ~= "" and label or (string.format("%gx", mul) .. " " .. X.Config.Currency.Plural)) .. " " .. X.Clock(global), "bricks_server/multiplier.png")
        elseif personal > 0 then
            local lp = LocalPlayer()
            local mul = IsValid(lp) and lp:GetNW2Float("MutinyXmas.BoostMul", 1.5) or 1.5
            Chip("boost", string.format("%gx", mul) .. " " .. X.Config.Currency.Plural .. " " .. X.Clock(personal), "bricks_server/multiplier.png")
        else
            Chip("boost")
        end

        Chip("countdown")
        return
    end

    Chip("balance")
    Chip("boost")

    local from = X.Config.Season.CountdownFrom
    if GetGlobalBool("MutinyAdvent26.Suspended",false) or MutinyAdventCountdown and not MutinyAdventCountdown.Enabled then
        Chip("countdown")
        return
    end
    if not Hidden() and MutinyAdventCountdown and MutinyAdventCountdown.Visible() then
        local left = MutinyAdventCountdown.Start - X.Now()
        local text = left > 0 and ("Playtime rewards in " .. X.Clock(left) .. "  !advent") or "Playtime rewards  !advent"
        Chip("countdown", text, "bricks_server/unboxing_rewards.png")
        return
    end
    if X.Before() and from and X.Now() >= from and not Hidden() then
        local left = X.SeasonStart() - X.Now()

        if left > 0 then
            Chip("countdown", "Christmas In: " .. X.Clock(left), "bricks_server/time.png")
            return
        end
    end

    Chip("countdown")
end)

local toasts = {}
local TOAST_LIFE = 2.4

net.Receive(X.Net.Gain, function()
    local amount = net.ReadUInt(16)
    local label = net.ReadString()
    if amount <= 0 then return end

    local now = RealTime()
    local last = toasts[#toasts]

    if last and last.label == label and now - last.born < 1.2 then
        last.amount = last.amount + amount
        last.born = now
        last.bump = now
    else
        toasts[#toasts + 1] = { amount = amount, label = label, born = now, bump = now }
        while #toasts > 4 do table.remove(toasts, 1) end
    end
end)

local GAIN = Color(150, 206, 255)

hook.Add("HUDPaint", "MutinyXmas.Toasts", function()
    if #toasts == 0 then return end
    if Hidden() then return end

    local now = RealTime()
    local ss = ScrH() / 1080
    local cx = ScrW() * 0.5
    local baseY = ScrH() * 0.64
    local step = math.Round(26 * ss)
    local amountFont = MutinyHUD.Font(20, ss)
    local labelFont = MutinyHUD.Font(14, ss)

    for i = #toasts, 1, -1 do
        local t = toasts[i]
        local age = now - t.born
        if age > TOAST_LIFE then table.remove(toasts, i) end
    end

    local count = #toasts
    for i = 1, count do
        local t = toasts[i]
        local age = now - t.born
        local alpha = math.Clamp(math.min(age / 0.15, (TOAST_LIFE - age) / 0.6), 0, 1)
        local rise = math.min(age, 0.4) / 0.4
        local pop = 1 + math.max(0, 0.25 - (now - t.bump)) * 0.6
        local y = baseY - (count - i) * step - rise * 6 * ss

        local amount = "+" .. X.Comma(t.amount)
        surface.SetFont(amountFont)
        local aw = surface.GetTextSize(amount)
        surface.SetFont(labelFont)
        local lw = surface.GetTextSize(t.label)
        local gap = math.Round(8 * ss)
        local x = cx - (aw + gap + lw) * 0.5

        local m = Matrix()
        if pop > 1 then
            m:Translate(Vector(x + aw * 0.5, y, 0))
            m:Scale(Vector(pop, pop, 1))
            m:Translate(Vector(-(x + aw * 0.5), -y, 0))
            cam.PushModelMatrix(m, true)
        end

        Shadowed(amount, amountFont, x, y, GAIN, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER, alpha)

        if pop > 1 then cam.PopModelMatrix() end

        Shadowed(t.label, labelFont, x + aw + gap, y + math.Round(1 * ss), MUTED, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER, alpha)
    end
end)

local noticeBody=Color(232,235,238)
local noticeWarn=Color(240,175,125)
local noticeReward=Color(105,213,158)
local noticeKey=Color(252,211,111)
local noticePlace=Color(136,203,240)

local phrases={
    ["Rime spire"]=noticePlace,["rime spire"]=noticePlace,["aurora"]=noticePlace,
    ["Frost Giant"]=noticePlace,["Whiteout"]=noticePlace,["Snowball Brawl"]=noticePlace,
    ["Town Tree"]=noticePlace,["Nice List"]=noticePlace,["Main Street"]=noticePlace,
    ["Town Square"]=noticePlace,["the Park"]=noticePlace,["the Beach"]=noticePlace,
    ["Tinsel Winch"]=noticeReward,["Snowglobe Launcher"]=noticeReward,["Hearthfire Lantern"]=noticeReward,
    ["Hearthfire Ward"]=noticeReward,["Festive Case"]=noticeReward,["Christmas Pet Egg"]=noticeReward,
    ["USE"]=noticeKey,["Press E"]=noticeKey,["Left click"]=noticeKey,["Right click"]=noticeKey,
}
local patterns={
    {"![%w_]+",noticeKey},{"[%d,]+ Snowflakes?",noticeReward},
    {"[%d,]+ custom%-job credits?",noticeReward},{"%d+x ",noticeReward},
    {"%d+%%",noticeReward},{"%d+ minutes?",noticeKey},{"%d+ seconds?",noticeKey},{"%d+s%f[%W]",noticeKey},
}

function X.ChatNotice(text,good)
    local message=tostring(text or ""):gsub("[{}]",""):gsub("[\r\n]"," ")
    local body=good and noticeBody or noticeWarn
    local parts={}
    local cursor=1
    while cursor<=#message do
        local first,last,color
        local function pick(a,b,c)
            if a and (not first or a<first or a==first and b>last) then first,last,color=a,b,c end
        end
        for phrase,c in pairs(phrases) do
            local a,b=message:find(phrase,cursor,true)
            pick(a,b,c)
        end
        for _,entry in ipairs(patterns) do
            local a,b=message:find(entry[1],cursor)
            pick(a,b,entry[2])
        end
        if not first then
            parts[#parts+1]=body
            parts[#parts+1]=message:sub(cursor)
            break
        end
        if first>cursor then
            parts[#parts+1]=body
            parts[#parts+1]=message:sub(cursor,first-1)
        end
        parts[#parts+1]=color
        parts[#parts+1]=message:sub(first,last)
        cursor=last+1
    end
    MutinyChat.AddText("Christmas",unpack(parts))
end

net.Receive(X.Net.Notice, function()
    local text=net.ReadString()
    local good=net.ReadBool()
    local toast=net.ReadBool()
    if toast and XeninUI and XeninUI.PushNotify then
        XeninUI:PushNotify(text,good and "success" or "error",4)
        return
    end
    X.ChatNotice(text,good)
end)

net.Receive(X.Net.Event, function()
    local id = net.ReadString()

    if not net.ReadBool() then
        Events[id] = nil
        hook.Run("MutinyXmas.EventChanged", id, nil)
        return
    end

    local ev = Events[id] or {}
    ev.id = id
    ev.start = net.ReadFloat()
    ev.finish = net.ReadFloat()
    ev.title = net.ReadString()
    ev.line = net.ReadString()
    ev.right = net.ReadString()
    ev.value = net.ReadUInt(32)
    ev.goal = net.ReadUInt(32)
    ev.accent = net.ReadString()
    ev.banner = net.ReadBool()
    ev.priority = net.ReadUInt(7)
    ev.pos = net.ReadBool() and net.ReadVector() or nil
    ev.shown = ev.shown or ev.value

    Events[id] = ev
    hook.Run("MutinyXmas.EventChanged", id, ev)
end)

local banners = X.EventBanners or {}
X.EventBanners = banners

for id, panel in pairs(banners) do
    if IsValid(panel) then
        MutinyHUD.BannerRelease(panel)
        panel:Remove()
    end
    banners[id] = nil
end

local function FitText(text, font, width)
    return (MutinyHUD.TrimTo(text, font, width))
end

local function Paint(self, w, h)
    if self.EventId == "whiteout" then
        if X.StormPaint then X.StormPaint(self, w, h) end
        return
    end

    local ev = Events[self.EventId]
    if not ev then return end

    local s = ScrH() / 1080
    local accent = X.Color(ev.accent ~= "" and ev.accent or "Frost")
    local now = CurTime()
    local left = math.max(0, ev.finish - now)
    local frac

    if ev.goal > 0 then
        ev.shown = Lerp(math.min(FrameTime() * 5, 1), ev.shown or 0, ev.value)
        frac = math.Clamp(ev.shown / ev.goal, 0, 1)
    elseif ev.finish > ev.start then
        frac = math.Clamp(left / (ev.finish - ev.start), 0, 1)
    else
        frac = 1
    end

    MutinyHUD.EventPlate(self, w, h, accent, { ss = s, frac = frac })

    local pad = math.Round(22 * s)
    local titleFont = MutinyHUD.Font(22, s)
    local lineFont = MutinyHUD.Font(15, s)
    local clockFont = MutinyHUD.Font(28, s)

    local clock = ""
    if ev.goal > 0 then
        clock = X.Comma(math.floor((ev.shown or 0) + 0.5)) .. " / " .. X.Comma(ev.goal)
        if self.EventId == "giant" then clock = clock .. " HP" end
    elseif ev.finish > now then
        clock = string.format("%02d:%02d", math.floor(left / 60), math.floor(left % 60))
    end

    local clockW = 0
    if clock ~= "" then
        surface.SetFont(ev.goal > 0 and lineFont or clockFont)
        clockW = surface.GetTextSize(clock)
    end

    local subtitle, right = ev.line, ev.right
    if self.EventId == "giant" and ev.value > 0 then
        local ply = LocalPlayer()
        if IsValid(ply) and ply:GetNWInt("SH_SZ.Safe", 0) > 0 then
            subtitle, right = "Leave the safe zone to fight", ev.line
        end
    end
    local rightW = 0
    if right ~= "" then
        surface.SetFont(lineFont)
        rightW = surface.GetTextSize(right)
    end

    local gap = math.Round(24 * s)
    local title = FitText(ev.title, titleFont, w - pad * 2 - clockW - gap)
    local line = FitText(subtitle, lineFont, w - pad * 2 - rightW - gap)

    draw.SimpleText(title, titleFont, pad, h * 0.32, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    if clock ~= "" then
        draw.SimpleText(clock, ev.goal > 0 and lineFont or clockFont, w - pad, h * 0.32, color_white, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end
    draw.SimpleText(line, lineFont, pad, h * 0.64, accent, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    if right ~= "" then
        draw.SimpleText(right, lineFont, w - pad, h * 0.64, MUTED, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end
end

local function CreateBanner(id, ev)
    local ss = ScrH() / 1080
    local panel = vgui.Create("DPanel")

    panel:SetSize(math.Round(560 * ss), math.Round(76 * ss))
    MutinyHUD.BannerSlot(panel, ev.priority > 0 and ev.priority or 45)
    panel:SetMouseInputEnabled(false)
    panel:SetAlpha(0)
    panel:AlphaTo(255, 0.5)
    panel.EventId = id
    panel.Paint = Paint

    banners[id] = panel
end

local function DropBanner(id)
    local panel = banners[id]
    banners[id] = nil
    if not IsValid(panel) then return end

    panel:AlphaTo(0, 0.4, 0, function()
        if IsValid(panel) then
            MutinyHUD.BannerRelease(panel)
            panel:Remove()
        end
    end)
end

local function revealTime(id,ev)
    if id ~= "giant" or not ev.pos or not X.Giant then return 0 end
    if ev.giantBreach ~= ev.start then
        local clock = X.Giant.Cfg().Arrival
        ev.giantBreach = ev.start
        ev.giantReveal = ev.start + clock.Plant-clock.Breach + math.min(5,EyePos():Distance(ev.pos)/1750)
    end
    return ev.giantReveal
end

hook.Add("Think", "MutinyXmas.Banners", function()
    if not MutinyHUD.BannerSlot or not MutinyHUD.EventPlate then return end

    local hidden = Hidden()

    for id, panel in pairs(banners) do
        local ev = Events[id]
        if hidden or not ev or not ev.banner or (ev.finish > 0 and ev.finish < CurTime() and ev.goal == 0) then
            DropBanner(id)
        end
    end

    if hidden then return end

    for id, ev in pairs(Events) do
        if ev.banner and not IsValid(banners[id]) and CurTime() >= revealTime(id,ev)
            and (ev.finish == 0 or ev.finish > CurTime() or ev.goal > 0) then
            CreateBanner(id, ev)
        end
    end
end)

hook.Add("InitPostEntity", "MutinyXmas.Hello", function()
    timer.Simple(6, function()
        net.Start(X.Net.Advent)
        net.SendToServer()
    end)
end)

