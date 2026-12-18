-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_hud/cl_topnotify.lua
local STACK = "_XeninTopNotifyStack"
local FONT_KEY = "XeninUI.TopNotify.Font"
local SUB_FONT_KEY = "XeninUI.TopNotify.SubFont"
local MAX_NOTIFS = 5
local BASE_H = 48
local BAR_H = 2
local NOTIF_GAP = 8
local FADE_TIME = 0.18

local blur = Material("pp/blurscreen")
local gradient = Material("gui/gradient")

local colors = {
    bg = Color(13, 13, 13, 220),
    text = Color(255, 255, 255),
    muted = Color(150, 150, 150),
    accent = Color(88, 209, 187),
    error = Color(230, 52, 52),
    warning = Color(241, 196, 15),
    success = Color(46, 204, 113),
    undo = Color(0, 138, 255),
}

local icons = {
    [NOTIFY_GENERIC] = Material("chifumas/notifications/generic.png"),
    [NOTIFY_ERROR] = Material("chifumas/notifications/error.png"),
    [NOTIFY_UNDO] = Material("chifumas/notifications/undo.png"),
    [NOTIFY_HINT] = Material("chifumas/notifications/hint.png"),
    [NOTIFY_CLEANUP] = Material("chifumas/notifications/cleanup.png")
}

local fontCache = {}

local function ensureFont(scale)
    scale = scale or 1

    local key, subKey = FONT_KEY, SUB_FONT_KEY

    if scale ~= 1 then
        local tag = "." .. math.Round(scale * 100)
        key = FONT_KEY .. tag
        subKey = SUB_FONT_KEY .. tag
    end

    if fontCache[key] then return key, subKey end

    local size = math.Round(18 * scale)
    local subSize = math.Round(12 * scale)

    if XeninUI and XeninUI.CreateFont then
        fontCache[key] = true
        XeninUI:CreateFont(key, size)
        XeninUI:CreateFont(subKey, subSize)
    else
        surface.CreateFont(key, {font = "Nunito", size = size, weight = 500, antialias = true})
        surface.CreateFont(subKey, {font = "Nunito", size = subSize, weight = 500, antialias = true})
    end

    return key, subKey
end

local function ensureStack()
    _G[STACK] = _G[STACK] or {}
    return _G[STACK]
end

local function wrapText(text, font, width)
    surface.SetFont(font)
    local lines = {}
    for paragraph in string.gmatch(string.Replace(text, "\r", "") .. "\n", "(.-)\n") do
        local line = ""
        for word in string.gmatch(paragraph, "%S+") do
            local nextLine = line == "" and word or line .. " " .. word
            if surface.GetTextSize(nextLine) <= width then
                line = nextLine
            else
                if line ~= "" then lines[#lines + 1] = line end
                line = ""
                for char in string.gmatch(word, "[%z\1-\127\194-\244][\128-\191]*") do
                    if line ~= "" and surface.GetTextSize(line .. char) > width then
                        lines[#lines + 1] = line
                        line = ""
                    end
                    line = line .. char
                end
            end
        end
        lines[#lines + 1] = line
    end
    return lines
end

local function sizeNotification(panel, scale)
    if panel.LayoutScale == scale and panel.LayoutScreenW == ScrW() then return end
    panel.LayoutScale = scale
    panel.LayoutScreenW = ScrW()
    panel.Scale = scale
    panel.Font = ensureFont(scale)
    surface.SetFont(panel.Font)
    local textWidth = 0
    for line in string.gmatch(panel.Text .. "\n", "(.-)\n") do
        textWidth = math.max(textWidth, surface.GetTextSize(line))
    end
    local maxWidth = math.max(1, math.min(540 * scale, ScrW() - 32))
    local wide = math.ceil(math.Clamp(textWidth + 76 * scale, math.min(260 * scale, maxWidth), maxWidth))
    panel.TextLines = wrapText(panel.Text, panel.Font, math.max(1, wide - 58 * scale))
    local _, fontHeight = surface.GetTextSize("Ag")
    panel.LineHeight = math.ceil(fontHeight + 2 * scale)
    local tall = math.ceil(math.max(BASE_H * scale, #panel.TextLines * panel.LineHeight + 24 * scale + BAR_H * scale))
    panel.TargetWide = wide
    panel.TargetTall = tall
    panel:SetSize(wide, tall)
end

local function drawBlur(pnl, w, h, amount)
    amount = amount or 3
    local x, y = pnl:LocalToScreen(0, 0)
    surface.SetDrawColor(255, 255, 255)
    surface.SetMaterial(blur)

    local scrw, scrh = ScrW(), ScrH()
    for i = 1, amount do
        blur:SetFloat("$blur", (i / amount) * 3)
        blur:Recompute()
        render.UpdateScreenEffectTexture()
        render.SetScissorRect(x, y, x + w, y + h, true)
        surface.DrawTexturedRect(-x, -y, scrw, scrh)
        render.SetScissorRect(0, 0, 0, 0, false)
    end
end

local function clipRounded(radius, w, h, drawFn)
    if not (XeninUI and XeninUI.Mask and XeninUI.DrawRoundedBox) then
        drawFn()
        return
    end
    XeninUI:Mask(function()
        XeninUI:DrawRoundedBox(radius, 0, 0, w, h, color_white)
    end, drawFn)
end

local shadow = Color(0, 0, 0, 200)
local function shadowText(text, font, x, y, col, ax, ay)
    draw.SimpleText(text, font, x + 1, y + 1, shadow, ax or TEXT_ALIGN_LEFT, ay or TEXT_ALIGN_CENTER)
    draw.SimpleText(text, font, x, y, col, ax or TEXT_ALIGN_LEFT, ay or TEXT_ALIGN_CENTER)
end

local function typeFromKind(kind)
    if kind == NOTIFY_ERROR or kind == "error" then return NOTIFY_ERROR end
    if kind == NOTIFY_HINT or kind == "warning" then return NOTIFY_HINT end
    if kind == NOTIFY_UNDO or kind == "undo" then return NOTIFY_UNDO end
    if kind == NOTIFY_CLEANUP or kind == "cleanup" then return NOTIFY_CLEANUP end
    return NOTIFY_GENERIC
end

local function accentFromKind(kind, accent)
    if accent then return accent end
    if kind == NOTIFY_ERROR or kind == "error" then return colors.error end
    if kind == NOTIFY_HINT or kind == "warning" then return colors.warning end
    if kind == "success" then return colors.success end
    if kind == NOTIFY_UNDO or kind == "undo" then return colors.undo end
    return colors.accent
end

local function bannerFloor(centre, top, scale)
    local banners = MutinyHUD.Banners
    if not banners or #banners == 0 or MutinyHUD.Hidden("events.banner") then return top end

    local bx, by, bscale = MutinyHUD.Origin("events.banner")
    local ss = MutinyHUD.DesignScale()
    local bcentre = bx + 280 * ss * bscale
    local bottom, widest = by, 0

    for i = 1, #banners do
        local banner = banners[i]
        if IsValid(banner) and banner:IsVisible() then
            local w, h = banner:GetSize()
            bottom = bottom + (h + 6 * ss) * bscale
            widest = math.max(widest, w * bscale)
        end
    end

    if bottom == by or top >= bottom or top + BASE_H * scale <= by then return top end

    local half = 270 * scale
    if centre + half <= bcentre - widest * 0.5 or centre - half >= bcentre + widest * 0.5 then return top end

    return math.Round(bottom)
end

local function stackLayout()
    local state = MutinyHUD.Get("xenin.topnotify")
    local centre, top, scale

    if state then
        centre, top, scale = state.x + state.w / 2, state.y, MutinyHUD.DesignScale() * state.scale
    else
        centre, top, scale = ScrW() / 2, 50 * MutinyHUD.DesignScale(), MutinyHUD.DesignScale()
    end

    return centre, bannerFloor(centre, top, scale), scale
end

local function relayout()
    local stack = ensureStack()
    local centre, y, scale = stackLayout()
    local gap = NOTIF_GAP * scale

    for i = 1, #stack do
        local n = stack[i]
        if IsValid(n) then
            if n.Closing then continue end
            if n.Text then sizeNotification(n, scale) end
            local w = n.TargetWide or n:GetWide()
            local h = n.TargetTall or n:GetTall()
            local x = math.Clamp(centre - w / 2, 8, math.max(8, ScrW() - w - 8))
            if i == 1 then y = math.Clamp(y, 8, math.max(8, ScrH() - h - 8)) end
            if y + h > ScrH() - 8 and i > 1 and n.Close then
                n:Close()
                continue
            end
            n.TargetX = x
            n.TargetY = y
            n:MoveTo(x, y, 0.18, 0, 0.4)
            y = y + h + gap
        end
    end
end

local lastCentre, lastTop, lastScale, lastW, lastH

hook.Add("Think", "XeninUI.TopNotify.BannerFloor", function()
    local stack = _G[STACK]

    if not stack or #stack == 0 then
        lastCentre = nil
        return
    end

    local centre, top, scale = stackLayout()
    local w, h = ScrW(), ScrH()
    if centre == lastCentre and top == lastTop and scale == lastScale and w == lastW and h == lastH then return end

    lastCentre, lastTop, lastScale, lastW, lastH = centre, top, scale, w, h
    relayout()
end)

local function removeFromStack(panel)
    local stack = ensureStack()
    for i, n in ipairs(stack) do
        if n == panel then
            table.remove(stack, i)
            break
        end
    end
    relayout()
end

local function killOldest()
    local stack = ensureStack()
    if #stack <= MAX_NOTIFS then return end

    local victim = stack[#stack]
    if IsValid(victim) and victim.Close then
        victim:Close()
    end
end

local function show(text, time, accent, kind)
    text = tostring(text or "")
    if text == "" then return end

    local centre, top, scale = stackLayout()
    local notifType = typeFromKind(kind)
    accent = accentFromKind(kind, accent)
    local words = 0
    for _ in string.gmatch(text, "%S+") do words = words + 1 end
    time = math.Clamp(math.max(tonumber(time) or 3, 2 + words / 3, #text / 24), 1, 30)

    local panel = vgui.Create("DPanel")
    panel:SetDrawOnTop(true)
    panel:SetMouseInputEnabled(false)
    panel.Born = SysTime()
    panel.Lifetime = time
    panel.Text = text
    panel.Icon = icons[notifType] or icons[NOTIFY_GENERIC]
    panel.Accent = accent
    sizeNotification(panel, scale)

    panel:SetVisible(not MutinyHUD.Hidden("xenin.topnotify"))
    panel:SetPos(centre - panel:GetWide() / 2, top - 18 * scale)
    panel:SetAlpha(0)
    panel:AlphaTo(255, FADE_TIME, 0)

    local stack = ensureStack()
    table.insert(stack, 1, panel)

    panel.Paint = function(pnl, w, h)
        if not MutinyHUD.BeginOpacity("xenin.topnotify") then return end
        local accentCol = pnl.Accent
        local s = pnl.Scale or 1
        local radius = math.Round(8 * s)
        local progress = math.Clamp((SysTime() - pnl.Born) / time, 0, 1)
        local barW = math.max(0, w * (1 - progress))
        local barH = BAR_H * s

        clipRounded(radius, w, h, function()
            drawBlur(pnl, w, h, 3)

            surface.SetDrawColor(accentCol.r, accentCol.g, accentCol.b, 75)
            surface.SetMaterial(gradient)
            surface.DrawTexturedRectRotated(w * 0.5, h * 0.5, h, w, 90)

            surface.SetDrawColor(colors.bg)
            surface.DrawRect(0, 0, w, h)
            if barW > 0 then
                surface.SetDrawColor(accentCol)
                surface.DrawRect(0, h - barH, barW, barH)
            end
        end)

        local iconSize = 16 * s

        surface.SetDrawColor(accentCol)
        surface.SetMaterial(pnl.Icon)
        surface.DrawTexturedRect(14 * s, h / 2 - iconSize / 2, iconSize, iconSize)

        local textTop = (h - #pnl.TextLines * pnl.LineHeight) / 2
        for i, line in ipairs(pnl.TextLines) do
            shadowText(line, pnl.Font, 42 * s, textTop + (i - 0.5) * pnl.LineHeight, colors.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
        MutinyHUD.End()
    end

    panel.Close = function(self2)
        if self2.Closing then return end
        self2.Closing = true
        local x, y = self2:GetPos()
        self2:MoveTo(x, y - 14 * (self2.Scale or 1), 0.18, 0, 0.4)
        self2:AlphaTo(0, FADE_TIME, 0, function()
            removeFromStack(self2)
            if IsValid(self2) then self2:Remove() end
        end)
    end

    timer.Simple(time, function()
        if IsValid(panel) then panel:Close() end
    end)

    relayout()
    killOldest()
end

MutinyHUD.Bind("xenin.topnotify", function(x, y, w, h, scale, hidden)
    local stack = ensureStack()

    for i = 1, #stack do
        local n = stack[i]
        if IsValid(n) then
            n:SetVisible(not hidden)
        end
    end

    relayout()
end)

local function init()
    if not XeninUI then return end

    XeninUI.TopNotify = function(_, text, time, accent)
        if MutinyComp and MutinyComp.IsParticipant and MutinyComp.IsParticipant() then return end
        show(text, time, accent, "info")
    end

    XeninUI.PushNotify = function(_, text, kind, time, accent)
        if MutinyComp and MutinyComp.IsParticipant and MutinyComp.IsParticipant() then return end
        show(text, time, accent, kind)
    end

    XeninUI.TopNotifyVersion = 2026101701
    XeninUI.TopNotifyWrap = wrapText
end

if XeninUI then
    init()
else
    hook.Add("XeninUI.Loaded", "XeninUI.TopNotify.Init", init)
end

local function bridgeBricks()
    if not BRICKS_SERVER or not BRICKS_SERVER.Func then return end

    BRICKS_SERVER.Func.CreateTopNotification = function(text, time, accent)
        show(text, time, accent, "info")
    end
end

if BRICKS_SERVER and BRICKS_SERVER.Func then
    bridgeBricks()
else
    hook.Add("InitPostEntity", "XeninUI.TopNotify.BridgeBRS", bridgeBricks)
end

