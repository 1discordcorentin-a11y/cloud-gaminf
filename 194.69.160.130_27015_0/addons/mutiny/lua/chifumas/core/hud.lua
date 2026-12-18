-- oink.industries
-- lua source: addons/mutiny/lua/chifumas/core/hud.lua
local shadowColor = Color(0, 0, 0, 200)

local FONT_MIN = 1
local FONT_MAX = 100

local function ScaledFont(size, scale)
    return "JobCreator:" .. math.Clamp(math.Round(size * scale), FONT_MIN, FONT_MAX)
end

local hud_ss = ScrH() / 1080
local hud_shadow_offset = math.Round(2 * hud_ss)

local panel_ss = -1
local panel_font17 = ScaledFont(17, hud_ss)
local panel_shadow = hud_shadow_offset

local chip_ss = -1
local chip_shadow = hud_shadow_offset

local function RefreshPanelMetrics(ss)
    panel_ss = ss
    panel_font17 = ScaledFont(17, ss)
    panel_shadow = math.Round(2 * ss)
end

local chipTextWidths = {}
local luckTextCache = {}
local purgeTextCache = {}

local math_exp = math.exp
local RealTime = RealTime

local function OutQuart(t)
    t = 1 - t
    return 1 - t * t * t * t
end

local function Approach(cur, target, k, dt)
    return cur + (target - cur) * (1 - math_exp(-k * dt))
end

local function Progress(now, t0, d)
    local p = (now - t0) / d
    if p <= 0 then return 0 end
    if p >= 1 then return 1 end
    return p
end

local function ShadowText(text, font, x, y, col, alignx, aligny, offset)
    local offset = offset or hud_shadow_offset
    text = tostring(text)
    surface.SetFont(font)
    local dx, dy = 0, 0
    if alignx == TEXT_ALIGN_CENTER or alignx == TEXT_ALIGN_RIGHT or aligny == TEXT_ALIGN_CENTER or aligny == TEXT_ALIGN_BOTTOM then
        local tw, th = surface.GetTextSize(text)
        if alignx == TEXT_ALIGN_CENTER then dx = tw / 2 elseif alignx == TEXT_ALIGN_RIGHT then dx = tw end
        if aligny == TEXT_ALIGN_CENTER then dy = th / 2 elseif aligny == TEXT_ALIGN_BOTTOM then dy = th end
    end
    surface.SetTextPos(math.ceil(x + offset - dx), math.ceil(y + offset - dy))
    surface.SetTextColor(shadowColor.r, shadowColor.g, shadowColor.b, shadowColor.a)
    surface.DrawText(text)
    surface.SetTextPos(math.ceil(x - dx), math.ceil(y - dy))
    if col then
        surface.SetTextColor(col.r, col.g, col.b, col.a)
    else
        surface.SetTextColor(255, 255, 255, 255)
    end
    surface.DrawText(text)
end

local colors = {
    main = {
        bg = Color(13, 13, 13, 220),
        accent = Color(88, 209, 187),
        text = Color(255, 255, 255),
        text_gray = Color(150, 150, 150),
        health = Color(230, 52, 52),
        armor = Color(0, 138, 255),
        hunger = Color(241, 196, 15),
        money_text = Color(46, 204, 113),
    },
    default = {
        red = Color(252, 29, 59),
        green = Color(30, 215, 96),
        shadow = Color(0, 0, 0, 255),
    }
}

local function CrispIcon(path)
    if not path or path == "" then return nil end
    local alt
    if string.sub(path, 1, 8) == "../data/" then
        alt = string.sub(path, 4)
    elseif string.sub(path, 1, 5) == "data/" then
        alt = "../" .. path
    elseif string.sub(path, 1, 3) ~= "../" then
        alt = "../materials/" .. path
    end
    if alt then
        local mat = Material(alt, "smooth")
        if mat and not mat:IsError() then return mat end
    end
    return Material(path, "smooth")
end

local picmip = GetConVar("mat_picmip")
local function LowTextureDetail()
    return picmip ~= nil and picmip:GetInt() > 0
end

local materials = {
    health = Material("chifumas/hud/health.png"),
    armor = Material("chifumas/hud/armor.png"),
    hunger = Material("chifumas/hud/hunger.png"),
    props = CrispIcon("icon16/brick.png"),
    lockdown = CrispIcon("icon16/lock.png"),
    license = CrispIcon("icon16/page_white_text.png"),
    wanted = CrispIcon("icon16/error.png"),
    purge = CrispIcon("icon16/exclamation.png"),
    luck = CrispIcon("icon16/star.png"),
    boost = CrispIcon("icon16/money_dollar.png"),
    newplayer = CrispIcon("icon16/user_green.png"),
}

MutinyEvent = MutinyEvent or {}
MutinyEvent.CustomChips = MutinyEvent.CustomChips or {}

function MutinyEvent.SetChip(id, data)
    if not id then return end
    if not data then MutinyEvent.CustomChips[id] = nil return end
    data._iconMat = CrispIcon(data.icon)
    data._key = "custom:" .. tostring(id)
    MutinyEvent.CustomChips[id] = data
end

for id, chip in pairs(MutinyEvent.CustomChips) do
    chip._iconMat = CrispIcon(chip.icon)
    chip._key = "custom:" .. tostring(id)
end

function MutinyEvent.RemoveChip(id)
    MutinyEvent.CustomChips[id] = nil
end

local mat_wash = Material("gui/gradient_up")

local function Wash(x, y, w, h, r, g, b, a)
    surface.SetDrawColor(r, g, b, a)
    surface.SetMaterial(mat_wash)
    surface.DrawTexturedRectUV(math.Round(x), math.Round(y), math.Round(w), math.Round(h), 0, 0.004, 1, 0.996)
end
local healthBgColor = Color(colors.main.health.r * 0.3, colors.main.health.g * 0.3, colors.main.health.b * 0.3)
local armorBgColor = Color(colors.main.armor.r * 0.3, colors.main.armor.g * 0.3, colors.main.armor.b * 0.3)
local avatarBorderColor = Color(0, 0, 0)
local wanted_color_cache = Color(0, 0, 0)
local lockdown_color_cache = Color(0, 0, 0)
local purge_color_cache = Color(0, 0, 0)
local luck_color_cache = Color(255, 0, 0)
local boost_color_cache = Color(80, 200, 130)
local night_color_cache = Color(120, 180, 255)
local chip_pulse_cache = Color(0, 0, 0)
local defaultChipColor = Color(200, 200, 220)
local newPlayerColor = Color(92, 214, 128)
local newPlayerOffColor = Color(255, 170, 60)
local newPlayerSecs, newPlayerText = -1, ""

do
    MutinyEvent.Timers = MutinyEvent.Timers or {}
    local activeTimers = MutinyEvent.Timers

    local TIMER_KINDS = {
        { match = "^Bank Raid", icon = "mty_timer_bank", silk = "icon16/money.png", col = Color(255, 170, 60) },
        { match = "^PD Raid", icon = "mty_timer_pd", silk = "icon16/shield.png", col = Color(60, 130, 255) },
        { match = "^Mayor Godmode", icon = "mty_timer_mayor", silk = "icon16/award_star_gold_3.png", col = Color(241, 196, 15) },
        { match = "^Banker Protection", icon = "mty_timer_banker", silk = "icon16/lock.png", col = Color(88, 209, 187) },
    }
    local TIMER_DEFAULT = { icon = "mty_timer_timer", silk = "icon16/clock.png", col = Color(200, 200, 220) }

    local function TimerKind(title)
        for _, kind in ipairs(TIMER_KINDS) do
            if string.find(title, kind.match) then return kind end
        end
        return TIMER_DEFAULT
    end

    local function AddTimer(title, duration, endTime)
        local kind = TimerKind(title)
        kind.silkMat = kind.silkMat or CrispIcon(kind.silk)
        local label = string.gsub(title, " Cooldown$", "")

        for i = #activeTimers, 1, -1 do
            if activeTimers[i].title == title then table.remove(activeTimers, i) end
        end

        activeTimers[#activeTimers + 1] = {
            title = title,
            key = "timer:" .. title,
            label = label,
            measure = label .. " 88:88",
            kind = kind,
            duration = duration,
            endTime = endTime,
        }
    end

    function CreateGlobalTimer(material, title, duration)
        duration = tonumber(duration) or 0
        if duration <= 0 then return end
        AddTimer(tostring(title or "Timer"), duration, CurTime() + duration)
    end

    function GlobalTimer(material, title, duration)
        CreateGlobalTimer(material, title, duration)
    end
    MutinyEvent._timerWrapped = true

    for i = #activeTimers, 1, -1 do
        local entry = activeTimers[i]
        if not entry.title then
            table.remove(activeTimers, i)
            if IsValid(entry.panel) then
                local title, duration
                for n = 1, 64 do
                    local name, value = debug.getupvalue(entry.panel.Paint, n)
                    if not name then break end
                    if name == "title" then title = value elseif name == "duration" then duration = value end
                end
                entry.panel:Remove()
                if isstring(title) and isnumber(duration) and duration > 0 and isnumber(entry.endTime) and entry.endTime > CurTime() then
                    AddTimer(title, duration, entry.endTime)
                end
            end
        elseif not entry.key then
            entry.key = "timer:" .. entry.title
        end
    end
end

net.Receive("PDRaidTransit", function()
    local cooldown = net.ReadInt(32)
    GlobalTimer("icon16/shield.png", "PD Raid Cooldown", cooldown)
end)

net.Receive("BankRaidTransit", function()
    local cooldown = net.ReadInt(32)
    GlobalTimer("icon16/money.png", "Bank Raid Cooldown", cooldown)
end)

net.Receive("MayorTransit", function()
    local cooldown = net.ReadInt(32)
    GlobalTimer("icon16/award_star_gold_3.png", "Mayor Godmode", cooldown)
end)

net.Receive("BankerTransit", function()
    local cooldown = net.ReadInt(32)
    GlobalTimer("icon16/lock.png", "Banker Protection", cooldown)
end)

hook.Add("OnPlayerChat", "Chifumas_CustomTimer", function(ply, text)
    if ply ~= LocalPlayer() then return end

    local args = string.Explode(" ", text)
    if string.lower(args[1]) ~= "!timer" then return end

    if #args < 3 then
        chat.AddText(Color(100, 255, 100), "MUTINY Timer", Color(255, 255, 255), " | Usage: !timer <name> <seconds>")
        return
    end

    local seconds = tonumber(args[#args])
    if not seconds then
        chat.AddText(Color(100, 255, 100), "MUTINY Timer", Color(255, 255, 255), " | Invalid duration. Use a number in seconds.")
        return
    end

    if seconds < 1 then
        chat.AddText(Color(100, 255, 100), "MUTINY Timer", Color(255, 255, 255), " | Duration must be at least 1 second.")
        return
    end

    if seconds > 3600 then
        chat.AddText(Color(100, 255, 100), "MUTINY Timer", Color(255, 255, 255), " | Maximum duration is 1 hour (3600 seconds).")
        return
    end

    table.remove(args, 1)
    table.remove(args, #args)
    local timerName = table.concat(args, " ")

    if timerName == "" then
        timerName = "Custom Timer"
    end

    GlobalTimer("icon16/clock.png", timerName, seconds)
    chat.AddText(Color(100, 255, 100), "MUTINY Timer", Color(255, 255, 255), " | Started: " .. timerName .. " (" .. seconds .. "s)")
end)

local job
local money
local salary
local jobcolour = colors.main.accent
local jobInk = Color(colors.main.accent.r, colors.main.accent.g, colors.main.accent.b)
local jobInkPrimed = false
local moneyInk = Color(colors.main.money_text.r, colors.main.money_text.g, colors.main.money_text.b)
local moneyUp = Color(205, 255, 220)
local moneyDown = Color(255, 130, 130)
local deltaGain = Color(120, 240, 160)
local deltaLoss = Color(255, 92, 105)
local rpJobcolour
local hud_k = chifumas.GetLanguage("hud_k")
local hud_lockdown = chifumas.GetLanguage("hud_lockdown")
local hud_license = chifumas.GetLanguage("hud_license")
local hud_wanted = chifumas.GetLanguage("hud_wanted")

local displayMaxHealth = 100
local displayMaxArmor = 100
local panel_alpha = 0
local wanted_pulse = 0

local HEAL_TIME, TRAIL_HOLD, HIT_TIME = 0.45, 0.32, 0.4

local function NewBar()
    return { fill = 0, trail = 0, lead = 0, from = 0, t0 = -10, hold = 0, hit = -10, last = nil }
end

local hpBar, apBar = NewBar(), NewBar()

local function StepBar(b, value, now, dt)
    if b.last == nil then
        b.last, b.fill, b.trail, b.lead = value, value, value, value
        return
    end

    if value < b.last then
        if b.fill > b.trail then b.trail = b.fill end
        b.fill, b.lead = value, value
        b.hold = now + TRAIL_HOLD
        b.hit = now
    elseif value > b.last then
        b.from, b.lead, b.t0 = b.fill, value, now
    end

    b.last = value

    if b.fill < b.lead then
        local p = Progress(now, b.t0, HEAL_TIME)
        b.fill = p >= 1 and b.lead or b.from + (b.lead - b.from) * OutQuart(p)
    end

    if b.trail > b.fill then
        if now > b.hold then
            b.trail = Approach(b.trail, b.fill, 10, dt)
            if b.trail - b.fill < 0.25 then b.trail = b.fill end
        end
    else
        b.trail = b.fill
    end
end

local panelY = 0

local MONEY_IN, MONEY_HOLD, MONEY_OUT = 0.22, 1.3, 0.4
local moneyValue, moneyFrom, moneyTo, moneyT0, moneyDur, moneyShown = nil, 0, 0, 0, 0, 0
local moneyW, moneyWKey, moneyFont
local deltaValue, deltaIn, deltaUntil, deltaBump, deltaLine = 0, -10, -10, -10, ""
local moneyFalling = false

local function CompactMoney(n)
    local s
    if n >= 1e9 then
        s = string.format("$%.2fB", n / 1e9)
    elseif n >= 1e6 then
        s = string.format("$%.2fM", n / 1e6)
    elseif n >= 1e4 then
        s = string.format("$%.1fK", n / 1e3)
    else
        return DarkRP.formatMoney(n)
    end
    return (string.gsub(s, "%.?0+([KMB])$", "%1"))
end

local function SetJob(new)
    job = (#new > 25 and new:Left(25).."...") or new
end

local function SetMoney(new)
    new = tonumber(new) or 0

    if moneyValue == nil then
        moneyValue, moneyFrom, moneyTo, moneyDur, moneyShown = new, new, new, 0, new
        money = DarkRP.formatMoney(new)
        return
    end

    local diff = new - moneyTo
    if diff == 0 then return end

    local now = RealTime()
    local p = moneyDur > 0 and Progress(now, moneyT0, moneyDur) or 1

    moneyFrom = moneyFrom + (moneyTo - moneyFrom) * OutQuart(p)
    moneyTo, moneyValue, moneyT0, moneyFalling = new, new, now, diff < 0
    moneyDur = math.Clamp(0.3 + 0.09 * math.log10(math.abs(diff) + 1), 0.3, 0.9)

    if now < deltaUntil + MONEY_OUT * 0.5 then
        deltaValue = deltaValue + diff
        deltaBump = now
    else
        deltaValue = diff
        deltaIn = now
    end

    deltaUntil = deltaValue == 0 and now or now + MONEY_HOLD
    if deltaValue ~= 0 then
        deltaLine = "  " .. (deltaValue > 0 and "+" or "-") .. CompactMoney(math.abs(deltaValue))
    end
end

local function SetSalary(new)
    salary = (new > 0 and ", +" .. DarkRP.formatMoney(new)) or false
end

local function SetTeamColour(t)
    local teamColor = team.GetColor(t)

    if teamColor.r == 88 and teamColor.g == 209 and teamColor.b == 187 then
        jobcolour = Color(150, 150, 150)
    else
        jobcolour = teamColor
    end
    rpJobcolour = jobcolour
end

hook.Add("DarkRPVarChanged", "Chifumas_VarsChanged", function(ply, var, old, new)
    if ply ~= LocalPlayer() then return end

    if var == "job" then
        SetJob(new)
    elseif var == "money" then
        SetMoney(new)
    elseif var == "salary" then
        SetSalary(new)
    end
end)

hook.Add("OnPlayerChangedTeam", "Chifumas_JobChanged", function(ply, before, after)
    if ply == LocalPlayer() then
        SetTeamColour(after)
    end
end)

do
    local lp = LocalPlayer()

    if IsValid(lp) and lp.getDarkRPVar then
        local j, m, s = lp:getDarkRPVar("job"), lp:getDarkRPVar("money"), lp:getDarkRPVar("salary")
        if j then SetJob(j) end
        if m then SetMoney(m) end
        if s then SetSalary(s) end
        SetTeamColour(lp:Team())

        displayMaxHealth = lp:GetMaxHealth()

        local _, oy = MutinyHUD.Origin("chifumas.mainpanel")
        panelY = oy
    end
end

local function DrawIcon(x, y, w, h, color, icon)
    surface.SetMaterial(icon)
    surface.SetDrawColor(color)
    render.PushFilterMag(TEXFILTER.ANISOTROPIC)
    render.PushFilterMin(TEXFILTER.ANISOTROPIC)
    surface.DrawTexturedRect(math.Round(x), math.Round(y), math.Round(w), math.Round(h))
    render.PopFilterMag()
    render.PopFilterMin()
end

local blur = Material("pp/blurscreen")
blur:SetFloat("$blur", 3)
blur:Recompute()
local function DrawBlur(x, y, w, h, amount)
    MutinyHUD.Blur(x, y, w, h, amount)
end

local barInk = Color(0, 0, 0, 255)
local barTrail = Color(0, 0, 0, 255)
local barLead = Color(0, 0, 0, 255)
local barEdge = Color(255, 255, 255, 255)
local iconInk = Color(0, 0, 0, 255)
local numInk = Color(255, 255, 255, 255)
local hitInk = Color(255, 120, 120)
local healInk = Color(170, 255, 190)
local armorInk = Color(175, 210, 255)

local function Mix(out, a, b, t)
    out.r = a.r + (b.r - a.r) * t
    out.g = a.g + (b.g - a.g) * t
    out.b = a.b + (b.b - a.b) * t
    return out
end

local function DrawBar(b, max, x, y, w, h, radius, col, bg, now)
    draw.RoundedBox(radius, x, y, w, h, bg)

    local inv = max > 0 and w / max or 0
    local fw = math.Clamp(b.fill * inv, 0, w)
    local tw = math.Clamp(b.trail * inv, 0, w)
    local lw = math.Clamp(b.lead * inv, 0, w)

    if tw > fw + 0.5 then
        barTrail.r = col.r + (255 - col.r) * 0.6
        barTrail.g = col.g + (255 - col.g) * 0.6
        barTrail.b = col.b + (255 - col.b) * 0.6
        draw.RoundedBox(radius, x, y, tw, h, barTrail)
    end

    local heal = lw > fw + 0.5 and 1 - Progress(now, b.t0, HEAL_TIME) or 0

    if heal > 0 then
        barLead.r, barLead.g, barLead.b, barLead.a = col.r, col.g, col.b, 90
        draw.RoundedBox(radius, x, y, lw, h, barLead)
    end

    if fw > 0 then
        barInk.r = col.r + (255 - col.r) * 0.25 * heal
        barInk.g = col.g + (255 - col.g) * 0.25 * heal
        barInk.b = col.b + (255 - col.b) * 0.25 * heal
        draw.RoundedBox(radius, x, y, fw, h, barInk)
    end

    if heal > 0 and fw > 2 then
        local ew = math.max(1, math.Round(h / 3))
        barEdge.a = 230 * heal
        surface.SetDrawColor(barEdge)
        surface.DrawRect(math.Round(x + fw - ew), y, ew, h)
    end
end

local function BarInks(b, col, now, healCol)
    local hit = 1 - Progress(now, b.hit, HIT_TIME)
    local heal = b.lead > b.fill and 1 - Progress(now, b.t0, HEAL_TIME) or 0

    if hit > 0 then
        Mix(iconInk, col, color_white, hit)
        Mix(numInk, color_white, hitInk, hit)
    else
        iconInk.r, iconInk.g, iconInk.b = col.r, col.g, col.b
        Mix(numInk, color_white, healCol, heal)
    end

    return iconInk, numInk
end

local CHIP_H = 30
local CHIP_GAP = 4
local CHIP_WRAP = 489
local CHIP_ICON = 17
local CHIP_ICON_X = 8
local CHIP_TEXT_X = 33
local CHIP_PAD = 45

local BOOST_CHIPS = {
    printer2x = true,
    printer4x = true,
    fishing2x = true,
    bankboost = true,
    drugboost = true,
    challengeboost = true,
}

local chip_font15 = ScaledFont(15, hud_ss)
local chipWidthCount = 0

local accentColour = Color(255, 255, 255)
local timerTrack = Color(255, 255, 255, 60)

local function AccentLine(radius, x, y, w, h, thickness, col, lineW)
    if not col then return end

    if MutinyHUD.SeasonPattern then
        MutinyHUD.SeasonPattern(x, y, w, h)
    end

    accentColour.r = col.r or 255
    accentColour.g = col.g or 255
    accentColour.b = col.b or 255
    accentColour.a = col.a or 255

    if accentColour.a <= 0 then return end

    draw.RoundedBox(0, x, y + h - thickness, math.Round(lineW or w), thickness, accentColour)
end

local CHIP_IN, CHIP_OUT, CHIP_LINE, CHIP_FLASH = 0.24, 0.18, 0.36, 0.45
local chipStates = {}
local chipFrame = 0
local chipsPrimed = false
local chipFlash = Color(255, 255, 255, 255)

local function RefreshChipMetrics(ss)
    chip_ss = ss
    chip_font15 = ScaledFont(15, ss)
    chip_shadow = math.Round(2 * ss)

    table.Empty(chipTextWidths)
    chipWidthCount = 0
end

local function ChipTextWidth(text)
    local tw = chipTextWidths[text]
    if tw then return tw end

    if chipWidthCount > 512 then
        table.Empty(chipTextWidths)
        chipWidthCount = 0
    end

    surface.SetFont(chip_font15)
    tw = surface.GetTextSize((string.gsub(text, "%d", "8")))
    chipTextWidths[text] = tw
    chipWidthCount = chipWidthCount + 1

    return tw
end

local chipList = {}
local chipCount = 0
local chipFlow = { used = 0, row = 0, cum = 0, wrap = 0 }
local chipRowUsed = {}
local chipRowWeight = {}

local function ChipPresence(st, now)
    local p = st.d > 0 and Progress(now, st.t, st.d) or 1
    return st.a + (st.b - st.a) * OutQuart(p), p >= 1
end

local function QueueChip(text, col, icon, plain, boost, frac, measure, key)
    chipCount = chipCount + 1

    local chip = chipList[chipCount]
    if not chip then
        chip = { col = Color(255, 255, 255) }
        chipList[chipCount] = chip
    end

    chip.hudOpacityID = nil
    chip.text = text
    chip.col.r, chip.col.g, chip.col.b, chip.col.a = col.r, col.g, col.b, col.a or 255
    chip.icon = icon
    chip.plain = plain
    chip.boost = boost
    chip.frac = frac
    chip.measure = measure
    chip.rank = chipCount
    chip.st = nil

    if not key then return end

    local st = chipStates[key]
    if not st then
        st = { col = Color(255, 255, 255), a = 0, b = 0, t = 0, d = 0, born = -10 }
        chipStates[key] = st
    end

    if st.b ~= 1 then
        if chipsPrimed then
            local now = RealTime()
            st.a = ChipPresence(st, now)
            st.b, st.t, st.d, st.born = 1, now, CHIP_IN, now
        else
            st.a, st.b, st.d, st.born = 1, 1, 0, -10
        end
    end

    st.seen = chipFrame
    st.rank = chipCount
    st.text, st.icon, st.plain, st.boost, st.frac, st.measure, st.opacityID = text, icon, plain, boost, frac, measure, nil
    st.col.r, st.col.g, st.col.b, st.col.a = chip.col.r, chip.col.g, chip.col.b, chip.col.a
    chip.st = st
end

local function QueueGhosts(now)
    for key, st in pairs(chipStates) do
        if st.seen ~= chipFrame then
            if st.b == 1 then
                st.a = ChipPresence(st, now)
                st.b, st.t, st.d = 0, now, CHIP_OUT
            end

            local pres, done = ChipPresence(st, now)
            if done or pres <= 0 then
                chipStates[key] = nil
            else
                QueueChip(st.text, st.col, st.icon, st.plain, st.boost, st.frac, st.measure)
                local chip = chipList[chipCount]
                chip.st = st
                chip.rank = st.rank - 0.5
                chip.hudOpacityID = st.opacityID
            end
        end
    end

    for i = 2, chipCount do
        local chip = chipList[i]
        local j = i - 1
        while j >= 1 and chipList[j].rank > chip.rank do
            chipList[j + 1] = chipList[j]
            j = j - 1
        end
        chipList[j + 1] = chip
    end
end

local function PlaceChip(chip, ss)
    local pres = chip.pres
    local w = (ChipTextWidth(chip.measure or chip.text) + CHIP_PAD * ss) * pres
    chip.w = w

    if chipFlow.used > 0 and chipFlow.used + w > chipFlow.wrap then
        chipFlow.row = chipFlow.row + 1
        chipFlow.used = 0
        chipFlow.cum = 0
    end

    chip.x = chipFlow.used
    chip.row = chipFlow.row
    chip.cum = chipFlow.cum
    chipFlow.cum = chipFlow.cum + pres
    chipRowUsed[chipFlow.row] = chipFlow.used + w
    chipRowWeight[chipFlow.row] = chipFlow.cum
    chipFlow.used = chipFlow.used + w + CHIP_GAP * ss * pres
end

local function DrawChip(chip, x, y, ss, now)
    local col = chip.col
    local w, h = chip.w, CHIP_H * ss
    if w < 1 then return end

    local inner = h - 2 * ss
    local ink = chip.plain and colors.main.text or col
    local shift = chip.extra * 0.5
    local pres = chip.pres
    local born = chip.st and chip.st.born or -10
    local oldAlpha

    if pres < 1 then
        oldAlpha = surface.GetAlphaMultiplier()
        surface.SetAlphaMultiplier(oldAlpha * pres)
    end

    DrawBlur(x, y, w, h)
    Wash(x, y, w, h, col.r, col.g, col.b, col.a * 0.3)
    draw.RoundedBoxEx(8 * ss, x, y, w, h, colors.main.bg, true, true, false, false)

    local flash = 1 - Progress(now, born, CHIP_FLASH)
    if flash > 0 then
        chipFlash.r, chipFlash.g, chipFlash.b, chipFlash.a = col.r, col.g, col.b, 60 * flash * flash
        draw.RoundedBoxEx(8 * ss, x, y, w, h, chipFlash, true, true, false, false)
    end

    if chip.frac then
        local t = 2 * ss
        if MutinyHUD.SeasonPattern then MutinyHUD.SeasonPattern(x, y, w, h) end
        timerTrack.r, timerTrack.g, timerTrack.b = col.r, col.g, col.b
        draw.RoundedBox(0, x, y + h - t, w, t, timerTrack)
        draw.RoundedBox(0, x, y + h - t, math.Round(w * math.Clamp(chip.frac, 0, 1)), t, col)
    else
        AccentLine(8 * ss, x, y, w, h, 2 * ss, col, w * OutQuart(Progress(now, born, CHIP_LINE)))
    end

    if oldAlpha then MutinyHUD.ScissorRect(x, y, x + w, y + h, true) end

    if chip.icon then
        local size = math.Round(CHIP_ICON * ss)
        DrawIcon(x + shift + CHIP_ICON_X * ss, y + (inner - size) / 2, size, size, ink, chip.icon)
    end

    ShadowText(chip.text, chip_font15, math.Round(x + shift + CHIP_TEXT_X * ss), y + inner / 2, ink, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER, chip_shadow)

    if oldAlpha then
        MutinyHUD.ScissorRect(0, 0, 0, 0, false)
        surface.SetAlphaMultiplier(oldAlpha)
    end
end

local lastPropCount, lastPropLimit, propText

local DrawIndicators = function()
    if MutinyHUD.Hidden("chifumas.chiprow") then
        MutinyHUD.ChipStackTop = nil
        return
    end

    local ox, oy, elementScale = MutinyHUD.Origin("chifumas.chiprow")
    local ss = MutinyHUD.DesignScale() * elementScale

    if ss ~= chip_ss then
        RefreshChipMetrics(ss)
    end

    chipCount = 0
    chipFrame = chipFrame + 1

    local client = LocalPlayer()
    local propCount = client:GetNW2Int("MutinyPropCount", 0)
    local propLimit = client.GetLimit and client:GetLimit("props") or -1
    if propCount ~= lastPropCount or propLimit ~= lastPropLimit then
        lastPropCount = propCount
        lastPropLimit = propLimit
        propText = tostring(propCount)
        if propLimit > 0 then propText = propText .. " / " .. propLimit end
    end

    wanted_pulse = Lerp(FrameTime() * 5, wanted_pulse, client:getDarkRPVar("wanted") and 1 or 0)

    if propCount > 0 then
        QueueChip(propText, jobInk, materials.props, true, false, nil, nil, "props")
    end

    if client:getDarkRPVar("HasGunlicense") then
        QueueChip(hud_license, jobInk, materials.license, true, false, nil, nil, "license")
    end

    if client:GetNW2Bool("MutinyNew", false) then
        local left = client:GetNW2Float("MutinyNewExposed", 0) - CurTime()
        local icon = MutinyHUD.Icon("mty_ovh_leaf") or materials.newplayer
        if left > 0 then
            local secs = math.ceil(left)
            if secs ~= newPlayerSecs then
                newPlayerSecs = secs
                newPlayerText = string.format("Protection off %d:%02d", math.floor(secs / 60), secs % 60)
            end
            QueueChip(newPlayerText, newPlayerOffColor, icon, false, false, left / 120, "Protection off 8:88", "newplayer")
        else
            QueueChip("New player", newPlayerColor, icon, false, false, nil, nil, "newplayer")
        end
    end

    if client:getDarkRPVar("wanted") then
        local pulse_effect = math.sin(CurTime() * 4) * 0.5 + 0.5
        wanted_color_cache.r = colors.default.red.r
        wanted_color_cache.g = colors.default.red.g * (0.5 + pulse_effect * 0.5)
        wanted_color_cache.b = colors.default.red.b * (0.5 + pulse_effect * 0.5)
        QueueChip(hud_wanted, wanted_color_cache, materials.wanted, false, false, nil, nil, "wanted")
    end

    if GetGlobalBool("DarkRP_LockDown") then
        local pulse_effect = math.sin(CurTime() * 3) * 0.5 + 0.5
        lockdown_color_cache.r = colors.default.red.r
        lockdown_color_cache.g = colors.default.red.g * (0.5 + pulse_effect * 0.5)
        lockdown_color_cache.b = colors.default.red.b * (0.5 + pulse_effect * 0.5)
        QueueChip(hud_lockdown, lockdown_color_cache, materials.lockdown, false, false, nil, nil, "lockdown")
    end

    if Eradication and Eradication.Status == Eradication.States.IDLE then
        local playerCount = player.GetCount()
        local minPlayers = Eradication.Settings and Eradication.Settings.Minimum_Player_Count or 5

        if playerCount <= 89 then
            local purgeText = "Purge In: 00:00"
            purge_color_cache.r = 150
            purge_color_cache.g = 150
            purge_color_cache.b = 150

            if playerCount >= minPlayers and Eradication.Idle_Start and Eradication.Idle_Length then
                local timeLeft = math.max(0, Eradication.Idle_Length - (CurTime() - Eradication.Idle_Start))
                local secsLeft = math.floor(timeLeft)
                purgeText = purgeTextCache[secsLeft]
                if not purgeText then
                    purgeText = string.format("Purge In: %02d:%02d", math.floor(secsLeft / 60), secsLeft % 60)
                    purgeTextCache[secsLeft] = purgeText
                end

                local pulse_effect = math.sin(CurTime() * 2) * 0.5 + 0.5
                purge_color_cache.r = 200 + (55 * pulse_effect)
                purge_color_cache.g = 50
                purge_color_cache.b = 50
            end

            QueueChip(purgeText, purge_color_cache, materials.purge, false, false, nil, nil, "purge")
        end
    end

    local timers = MutinyEvent and MutinyEvent.Timers
    if timers and #timers > 0 and not MutinyHUD.Hidden("chifumas.timers") then
        local now = CurTime()

        for i = #timers, 1, -1 do
            local t = timers[i]
            if not t.title or t.endTime <= now then table.remove(timers, i) end
        end

        for i = 1, #timers do
            local t = timers[i]
            local secsLeft = math.ceil(t.endTime - now)
            if t.secs ~= secsLeft then
                t.secs = secsLeft
                t.text = string.format("%s %02d:%02d", t.label, math.floor(secsLeft / 60), secsLeft % 60)
            end
            QueueChip(t.text, t.kind.col, MutinyHUD.Icon(t.kind.icon) or t.kind.silkMat, false, false, (t.endTime - now) / t.duration, t.measure, t.key)
            chipList[chipCount].hudOpacityID = "chifumas.timers"
            if chipList[chipCount].st then chipList[chipCount].st.opacityID = "chifumas.timers" end
        end
    end

    if GetGlobalBool("MutinyLuckEvent", false) then
        local luckMult = GetGlobalInt("MutinyLuckMultiplier", 2)
        local is4x = luckMult == 4
        local pulse_effect = math.sin(CurTime() * (is4x and 4 or 3)) * 0.5 + 0.5
        if is4x then
            luck_color_cache.r = 255
            luck_color_cache.g = 80 + (80 * pulse_effect)
            luck_color_cache.b = 255
        else
            luck_color_cache.r = 255
            luck_color_cache.g = 185 + (70 * pulse_effect)
            luck_color_cache.b = 50
        end
        local luckText = luckTextCache[luckMult]
        if not luckText then
            luckText = luckMult .. "x Case Luck"
            luckTextCache[luckMult] = luckText
        end
        QueueChip(luckText, luck_color_cache, materials.luck, false, true, nil, nil, "luck")
    end

    if GetGlobalBool("MutinyPrinterBoost", false) then
        local pulse_effect = math.sin(CurTime() * 2.5) * 0.5 + 0.5
        boost_color_cache.r = 80
        boost_color_cache.g = 200 + (40 * pulse_effect)
        boost_color_cache.b = 130
        QueueChip("Printer Boost", boost_color_cache, materials.boost, false, true, nil, nil, "boost")
    end

    if GetGlobalBool("MutinyNighttimeBoost", false) then
        local pulse_effect = math.sin(CurTime() * 2) * 0.5 + 0.5
        night_color_cache.r = 120 + (40 * pulse_effect)
        night_color_cache.g = 180
        night_color_cache.b = 255
        QueueChip("Overnight Boost", night_color_cache, materials.boost, false, true, nil, nil, "night")
    end

    if MutinyEvent and MutinyEvent.CustomChips then
        for id, chip in pairs(MutinyEvent.CustomChips) do
            local col = chip.color or defaultChipColor
            if chip.pulse then
                local pulse_effect = math.sin(CurTime() * (chip.pulseSpeed or 3)) * 0.5 + 0.5
                chip_pulse_cache.r = col.r
                chip_pulse_cache.g = col.g
                chip_pulse_cache.b = math.min(255, col.b + (60 * pulse_effect))
                col = chip_pulse_cache
            end
            QueueChip(chip.text or "Event", col, chip.iconId and MutinyHUD.Icon(chip.iconId) or chip._iconMat, false, BOOST_CHIPS[id] == true, chip.frac, chip.measure, chip._key)
        end
    end

    local now = RealTime()
    QueueGhosts(now)
    chipsPrimed = true

    if chipCount == 0 then
        MutinyHUD.ChipStackTop = nil
        return
    end

    for i = 1, chipCount do
        local chip = chipList[i]
        chip.pres = chip.st and ChipPresence(chip.st, now) or 1
    end

    local wrap = CHIP_WRAP * ss
    chipFlow.used, chipFlow.row, chipFlow.cum, chipFlow.wrap = 0, 0, 0, wrap

    for i = 1, chipCount do
        if not chipList[i].boost then PlaceChip(chipList[i], ss) end
    end

    for i = 1, chipCount do
        if chipList[i].boost then PlaceChip(chipList[i], ss) end
    end

    local step = (CHIP_H + CHIP_GAP) * ss
    local baseY = oy + (36 - CHIP_H) * ss
    local up = baseY - chipFlow.row * step >= 0
    local widest = wrap

    for i = 1, chipCount do
        local chip = chipList[i]
        local used = chipRowUsed[chip.row]
        local weight = chipRowWeight[chip.row]
        local unit = weight > 0 and math.max(0, (wrap - used) / weight) or 0
        local x = math.Round(ox + chip.x + unit * chip.cum)

        chip.extra = unit * chip.pres
        chip.w = math.Round(ox + chip.x + unit * (chip.cum + chip.pres) + chip.w) - x
        if used > widest then widest = used end

        if MutinyHUD.BeginOpacity("chifumas.chiprow") then
            local oldAlpha = surface.GetAlphaMultiplier()
            if chip.hudOpacityID then surface.SetAlphaMultiplier(oldAlpha * MutinyHUD.Opacity(chip.hudOpacityID)) end
            DrawChip(chip, x, up and baseY - chip.row * step or baseY + chip.row * step, ss, now)
            MutinyHUD.End()
        end
    end

    MutinyHUD.ChipStackTop = up and baseY - chipFlow.row * step or baseY
    MutinyHUD.ChipStackFrame = FrameNumber()
    MutinyHUD.ChipRowWidth = widest / ss
end

local hudAvatar

local function PositionAvatar(originX, originY, w, h, scale)
    if not IsValid(hudAvatar) then return end

    local ss = MutinyHUD.DesignScale()
    hudAvatar:SetSize(math.Round(64 * ss * scale), math.Round(64 * ss * scale))
    hudAvatar:SetAlpha(255 * MutinyHUD.Opacity("chifumas.mainpanel"))
    hudAvatar:SetPos(math.Round(originX + 10 * ss * scale), math.Round(originY + 10 * ss * scale))
end

MutinyHUD.Bind("chifumas.mainpanel", PositionAvatar)

local function CreateAvatar()
    local avatar = vgui.Create("AvatarImage")
    hudAvatar = avatar
    MutinyHUD.ChifumasAvatar = avatar
    avatar:ParentToHUD()

    local hudRoot = avatar:GetParent()
    if IsValid(hudRoot) then
        for _, child in ipairs(hudRoot:GetChildren()) do
            if child ~= avatar and IsValid(child) and child:GetClassName() == "AvatarImage" then
                child:Remove()
            end
        end
    end

    avatar:SetPlayer(LocalPlayer(), 64)
    avatar:SetMouseInputEnabled(false)

    MutinyHUD.Resolve("chifumas.mainpanel")

    timer.Create("Chifumas_CheckAvatar", 0.1, 0, function()
        local shoulddraw = hook.Call("HUDShouldDraw", GAMEMODE, "CHudGMod")
        local mutinySpectating = MutinyComp and MutinyComp.IsSpectating and MutinyComp.IsSpectating()
        local hidden = MutinyHUD.Hidden("chifumas.mainpanel")

        if shoulddraw and not mutinySpectating and not hidden and not avatar:IsVisible() then
            avatar:Show()
            panel_alpha = 0
        end

        if (not shoulddraw or mutinySpectating or hidden) and avatar:IsVisible() then
            avatar:Hide()
        end
    end)
end

hook.Add("InitPostEntity", "Chifumas_CreateAvatar", function()
    CreateAvatar()
end)

if IsValid(MutinyHUD.ChifumasAvatar) then
    hudAvatar = MutinyHUD.ChifumasAvatar
    MutinyHUD.Resolve("chifumas.mainpanel")
elseif IsValid(LocalPlayer()) then
    CreateAvatar()
end

local function Chifumas_RescaleHUD()
    hud_ss = ScrH() / 1080
    hud_shadow_offset = math.Round(2 * hud_ss)

    panel_ss = -1
    chip_ss = -1

    table.Empty(chipTextWidths)
end
hook.Add("OnScreenSizeChanged", "Chifumas_HUD_Rescale", Chifumas_RescaleHUD)

hook.Add("HUDPaint", "Chifumas_HUDPaint", function()
    if not (_lplualoader.status == "finished") then return end
    if MutinyComp and MutinyComp.IsSpectating and MutinyComp.IsSpectating() then return end
    local client = LocalPlayer()
    local now = RealTime()
    local dt = FrameTime()

    local compTeam = MutinyComp and MutinyComp.GetLocalTeam and MutinyComp.GetLocalTeam() or "none"
    if (compTeam == "attackers" or compTeam == "defenders") and MutinyComp.GetTeamColor then
        jobcolour = MutinyComp.GetTeamColor(compTeam)
    elseif rpJobcolour then
        jobcolour = rpJobcolour
    end

    if jobInkPrimed then
        jobInk.r = Approach(jobInk.r, jobcolour.r, 9, dt)
        jobInk.g = Approach(jobInk.g, jobcolour.g, 9, dt)
        jobInk.b = Approach(jobInk.b, jobcolour.b, 9, dt)
    else
        jobInk.r, jobInk.g, jobInk.b = jobcolour.r, jobcolour.g, jobcolour.b
        jobInkPrimed = true
    end
    jobInk.a = jobcolour.a or 255

    local ox, oy, elementScale = MutinyHUD.Origin("chifumas.mainpanel")
    local ss = MutinyHUD.DesignScale() * elementScale

    if ss ~= panel_ss then
        RefreshPanelMetrics(ss)
    end

    local scaledFont17 = panel_font17

    panel_alpha = Approach(panel_alpha, 255, 10, dt)

    panelY = Approach(panelY, oy, 10, dt)

    local total_width = 489 * ss

    if MutinyHUD.BeginOpacity("chifumas.mainpanel") then
        DrawBlur(ox, panelY, total_width, 84 * ss, 1)

        Wash(ox, panelY, total_width, 84 * ss, jobInk.r, jobInk.g, jobInk.b, jobInk.a * 0.3)

        draw.RoundedBoxEx(8 * ss, ox, panelY, total_width, 84 * ss, colors.main.bg, true, true, false, false)

        AccentLine(8 * ss, ox, panelY, total_width, 84 * ss, 2 * ss, jobInk)

        avatarBorderColor.r = jobInk.r * 0.3
        avatarBorderColor.g = jobInk.g * 0.3
        avatarBorderColor.b = jobInk.b * 0.3
        draw.RoundedBox(8 * ss, ox + 8 * ss, panelY + 8 * ss, 68 * ss, 68 * ss, avatarBorderColor)

        ShadowText(client:Nick(), scaledFont17, ox + 87 * ss, panelY + 10 * ss, colors.main.text, nil, nil, panel_shadow)
        ShadowText(job, scaledFont17, ox + 87 * ss, panelY + 31 * ss, jobInk, nil, nil, panel_shadow)

        if money then
            local roll = moneyDur > 0 and Progress(now, moneyT0, moneyDur) or 1

            if roll < 1 then
                local shown = math.floor(moneyFrom + (moneyTo - moneyFrom) * OutQuart(roll) + 0.5)
                if shown ~= moneyShown then
                    moneyShown = shown
                    money = DarkRP.formatMoney(shown)
                end
            elseif moneyShown ~= moneyTo then
                moneyShown = moneyTo
                money = DarkRP.formatMoney(moneyTo)
            end

            Mix(moneyInk, colors.main.money_text, moneyFalling and moneyDown or moneyUp, (1 - roll) * 0.8)

            local mx, my = ox + 87 * ss, panelY + 52 * ss
            ShadowText(money, scaledFont17, mx, my, moneyInk, nil, nil, panel_shadow)

            if moneyWKey ~= money or moneyFont ~= scaledFont17 then
                surface.SetFont(scaledFont17)
                moneyW = surface.GetTextSize(money)
                moneyWKey, moneyFont = money, scaledFont17
            end

            local enter = OutQuart(Progress(now, deltaIn + 0.08, MONEY_IN))
            local leave = Progress(now, deltaUntil, MONEY_OUT * 0.5)
            local show = enter * (1 - leave)
            local back = math.max(1 - Progress(now, deltaIn, 0.08), Progress(now, deltaUntil + MONEY_OUT * 0.5, MONEY_OUT * 0.5))
            local baseAlpha = surface.GetAlphaMultiplier()

            if salary and back > 0 then
                surface.SetAlphaMultiplier(baseAlpha * back)
                ShadowText(salary, scaledFont17, mx + moneyW, my + (1 - OutQuart(back)) * 4 * ss, colors.main.money_text, nil, nil, panel_shadow)
            end

            if show > 0 then
                local rise = (1 - enter) * 6 * ss - leave * 4 * ss - (1 - OutQuart(Progress(now, deltaBump, 0.18))) * 2 * ss
                surface.SetAlphaMultiplier(baseAlpha * show)
                ShadowText(deltaLine, scaledFont17, mx + moneyW, my + rise, deltaValue < 0 and deltaLoss or deltaGain, nil, nil, panel_shadow)
            end

            surface.SetAlphaMultiplier(baseAlpha)
        end

        local health = math.Clamp(client:Health(), 0, 999000)
        local maxhealth = client:GetMaxHealth()
        local armor = math.Clamp(client:Armor(), 0, 999000)

        StepBar(hpBar, health, now, dt)
        StepBar(apBar, armor, now, dt)
        displayMaxHealth = Approach(displayMaxHealth, maxhealth, 4, dt)
        displayMaxArmor = Approach(displayMaxArmor, 100, 4, dt)

        local healthX = ox + 250 * ss
        local barX = healthX + 42 * ss
        local bar_height = 6 * ss
        local barW = 140 * ss

        local icon, num = BarInks(hpBar, colors.main.health, now, healInk)
        DrawIcon(healthX + 13 * ss, panelY + 22 * ss, 16 * ss, 16 * ss, icon, materials.health)
        DrawBar(hpBar, displayMaxHealth, barX, panelY + 26 * ss, barW, bar_height, 4 * ss, colors.main.health, healthBgColor, now)
        ShadowText((health < 1000 and health) or math.floor(health / 1000) .. hud_k, scaledFont17, healthX + 195 * ss, panelY + 29 * ss, num, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER, panel_shadow)

        icon, num = BarInks(apBar, colors.main.armor, now, armorInk)
        DrawIcon(healthX + 13 * ss, panelY + 47 * ss, 16 * ss, 16 * ss, icon, materials.armor)
        DrawBar(apBar, displayMaxArmor, barX, panelY + 51 * ss, barW, bar_height, 4 * ss, colors.main.armor, armorBgColor, now)
        ShadowText((armor < 1000 and armor) or math.floor(armor / 1000) .. hud_k, scaledFont17, healthX + 195 * ss, panelY + 54 * ss, num, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER, panel_shadow)

        MutinyHUD.End()
    end

    if DrawIndicators and not (MutinyComp and MutinyComp.IsParticipant and MutinyComp.IsParticipant()) then
        DrawIndicators()
    end
end)

hook.Add("InitPostEntity", "Chifumas_InitJobColor", function()
    timer.Simple(0.1, function()
        local client = LocalPlayer()
        if IsValid(client) then
            SetTeamColour(client:Team())
        end
    end)
end)

hook.Add("PlayerSpawn", "Chifumas_CleanupSwooshes", function(ply)
    if ply == LocalPlayer() then
        hpBar.trail, hpBar.hit = hpBar.fill, -10
        apBar.trail, apBar.hit = apBar.fill, -10
    end
end)

