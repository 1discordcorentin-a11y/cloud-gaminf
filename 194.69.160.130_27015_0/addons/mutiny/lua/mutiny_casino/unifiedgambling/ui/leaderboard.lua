-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_casino/unifiedgambling/ui/leaderboard.lua
local hoverColor = Color(255, 255, 255, 0)
local UI = UnifiedGambling.UI
local floor = math.floor

local LBX_BASE = {title = 24, name = 18, sub = 13, value = 20, big = 24, step = 28}
local LBX_FONTS = {}

local function LBX_Fonts(k)
    k = k or 1
    local key = floor(k * 100 + 0.5)
    local set = LBX_FONTS[key]
    if set then return set end
    set = {}
    for id, size in pairs(LBX_BASE) do
        local name = key == 100 and "UnifiedGambling.LB." .. id:sub(1, 1):upper() .. id:sub(2) or "UnifiedGambling.LB." .. key .. "." .. id
        XeninUI:CreateFont(name, math.max(10, floor(size * k + 0.5)))
        set[id] = name
    end
    LBX_FONTS[key] = set
    return set
end

LBX_Fonts(1)
hook.Add("OnScreenSizeChanged", "UnifiedGambling.LB.Fonts", function()
    for key in pairs(LBX_FONTS) do
        if key ~= 100 then LBX_FONTS[key] = nil end
    end
end)

local LBX_TEXT = Color(225, 225, 225)
local LBX_MUTED = Color(150, 150, 150)
local LBX_SUB = Color(105, 105, 105)
local LBX_ONLINE = Color(46, 204, 113)
local LBX_MEDALS = {Color(240, 190, 60), Color(190, 196, 206), Color(205, 127, 50)}
local LBX_ORDER = {2, 1, 3}
local LBX_DROP = {0, 22, 34}
local LBX_STEP = {46, 34, 24}
local LBX_AVATAR = {84, 68, 68}

local function LBX_Disc(cx, cy, r, col)
    local kit = UnifiedGambling and UnifiedGambling.Table
    if kit and kit.Dot then
        kit.Dot(cx, cy, r, col)
        return
    end
    draw.RoundedBox(r, cx - r, cy - r, r * 2, r * 2, col)
end

local function LBX_Ring(cx, cy, r, thick, col)
    local kit = UnifiedGambling and UnifiedGambling.Table
    if kit and kit.Ring then
        kit.Ring(cx, cy, r, thick, col, 48)
    end
end

local function LBX_Hover(pnl)
    local rate = FrameTime() * 8
    pnl.HoverAmt = pnl:IsHovered() and math.min(1, pnl.HoverAmt + rate) or math.max(0, pnl.HoverAmt - rate)
end

local function LBX_Fit(pnl, text, font, maxW)
    if pnl.FitSrc ~= text or pnl.FitW ~= maxW then
        pnl.FitSrc, pnl.FitW = text, maxW
        surface.SetFont(font)
        local name = text
        while #name > 3 and surface.GetTextSize(name) > maxW do
            name = string.sub(name, 1, #name - 1)
        end
        pnl.FitName = name
    end
    return pnl.FitName
end

local function LBX_Avatar(parent, sid, size)
    local holder = parent:Add("Panel")
    holder:SetSize(size, size)
    holder:SetMouseInputEnabled(false)

    local avatar = holder:Add("XeninUI.Avatar")
    avatar:Dock(FILL)
    avatar:SetVertices(90)
    if sid and sid ~= "" and avatar.avatar then
        avatar.avatar:SetSteamID(sid, size > 64 and 184 or 64)
    end

    return holder
end

local function LBX_Resolve(row)
    if row.name or not row.sid or row.sid == "" then return end

    row.name = "Loading..."
    steamworks.RequestPlayerInfo(row.sid, function(name)
        row.name = name
    end)
end

local function LBX_Online(row)
    if row.onlineAt and row.onlineAt > RealTime() then return row.online end

    row.onlineAt = RealTime() + 5
    row.online = row.sid and row.sid ~= "" and IsValid(player.GetBySteamID64(row.sid)) or false
    return row.online
end

local function LBX_YourRank(rows)
    if rows.you then return rows.you.rank, rows.you end
    local ply = LocalPlayer()
    local sid = IsValid(ply) and ply:SteamID64() or nil
    if not sid then return nil end

    for i, row in ipairs(rows) do
        if row.sid == sid then return i, row end
    end
end

local function LBX_Podium(scroll, rows, unit)
    local k = rows.k or 1
    local fonts = LBX_Fonts(k)
    local function s(v) return floor(v * k + 0.5) end
    local podium = scroll:Add("Panel")
    podium:Dock(TOP)
    podium:DockMargin(0, 0, s(8), s(10))
    podium:SetTall(s(258))

    local cards = {}
    for slot, rank in ipairs(LBX_ORDER) do
        local row = rows[rank]
        if row then
            LBX_Resolve(row)

            local size = s(LBX_AVATAR[rank])
            local top = s(rank == 1 and 36 or 22)
            local medal = LBX_MEDALS[rank]
            local step = s(LBX_STEP[rank])

            local card = podium:Add("Panel")
            card.Slot = slot
            card.Rank = rank
            card.HoverAmt = 0
            card.Think = LBX_Hover
            card.Avatar = LBX_Avatar(card, row.sid, size)
            if rank == 1 then XeninUI:DownloadIcon(card, "mty_lb_crown") end

            card.PerformLayout = function(pnl, w, h)
                pnl.Avatar:SetPos(floor(w / 2 - size / 2), top)
            end

            card.Paint = function(pnl, w, h)
                XeninUI:DrawRoundedBox(s(8), 0, 0, w, h, XeninUI.Theme.Navbar)
                if pnl.HoverAmt > 0.01 then
                    hoverColor.a = 8 * pnl.HoverAmt XeninUI:DrawRoundedBox(s(8), 0, 0, w, h, hoverColor)
                end

                XeninUI:DrawRoundedBoxEx(s(8), 0, h - step, w, step, XeninUI.Theme.Primary, false, false, true, true)
                draw.SimpleText(rank, fonts.step, w / 2, h - step / 2, medal, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

                if rank == 1 then
                    XeninUI:DrawIcon(w / 2 - s(13), s(6), s(26), s(26), pnl, medal)
                end

                local y = top + size + s(24)
                draw.SimpleText(LBX_Fit(pnl, row.name or "Unknown", fonts.name, w - s(32)), fonts.name, w / 2, y, LBX_TEXT, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                draw.SimpleText(row.text, rank == 1 and fonts.big or fonts.value, w / 2, y + s(27), row.col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                draw.SimpleText(unit, fonts.sub, w / 2, y + s(49), LBX_MUTED, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end

            card.PaintOver = function(pnl, w, h)
                local cx, cy = w / 2, top + size / 2
                LBX_Ring(cx, cy, size / 2 + s(4), 3.4 * k, medal)

                if LBX_Online(row) then
                    local ox, oy = cx + size * 0.36, cy - size * 0.36
                    LBX_Disc(ox, oy, s(8), XeninUI.Theme.Navbar)
                    LBX_Disc(ox, oy, s(5), LBX_ONLINE)
                end
            end

            cards[#cards + 1] = card
        end
    end

    podium.PerformLayout = function(pnl, w, h)
        local gap = s(10)
        local cw = floor((w - gap * 2) / 3)
        for _, card in ipairs(cards) do
            local drop = s(LBX_DROP[card.Rank])
            card:SetPos((card.Slot - 1) * (cw + gap), drop)
            card:SetSize(cw, h - drop)
        end
    end
    return podium
end

local function LBX_ValueW(rows, fonts)
    if rows.valueFont == fonts.value then return rows.valueW end
    local widest = 0
    surface.SetFont(fonts.value)
    for _, r in ipairs(rows) do widest = math.max(widest, surface.GetTextSize(r.text)) end
    surface.SetFont(fonts.sub)
    for _, r in ipairs(rows) do
        if r.delta then widest = math.max(widest, surface.GetTextSize(r.delta)) end
    end
    rows.valueFont, rows.valueW = fonts.value, widest
    return widest
end

local function LBX_Row(scroll, rows, rank)
    local row = rows[rank]
    LBX_Resolve(row)
    local k = rows.k or 1
    local fonts = LBX_Fonts(k)
    local function s(v) return floor(v * k + 0.5) end

    local above = rows[rank - 1]
    local delta
    if row.num and above and above.num and rows.format and above.num > row.num then
        delta = rows.format(above.num - row.num) .. " behind #" .. (rank - 1)
    end
    row.delta = delta
    rows.valueFont = nil

    local isSelf = IsValid(LocalPlayer()) and row.sid == LocalPlayer():SteamID64()

    local pnl = scroll:Add("Panel")
    pnl:Dock(TOP)
    pnl:DockMargin(0, 0, s(8), s(6))
    pnl:SetTall(s(58))
    pnl.HoverAmt = 0
    pnl.Think = LBX_Hover

    pnl.Paint = function(p, w, h)
        XeninUI:DrawRoundedBox(s(6), 0, 0, w, h, XeninUI.Theme.Navbar)
        if p.HoverAmt > 0.01 then
            hoverColor.a = 8 * p.HoverAmt XeninUI:DrawRoundedBox(s(6), 0, 0, w, h, hoverColor)
        end

        draw.SimpleText(rank, fonts.name, s(34), h / 2, isSelf and LBX_TEXT or LBX_MUTED, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        surface.SetFont(fonts.value)
        local vw = surface.GetTextSize(row.text)
        if delta then
            draw.SimpleText(row.text, fonts.value, w - s(20), h / 2 - s(9), row.col, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            draw.SimpleText(delta, fonts.sub, w - s(20), h / 2 + s(12), LBX_SUB, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            surface.SetFont(fonts.sub)
            vw = math.max(vw, surface.GetTextSize(delta))
        else
            draw.SimpleText(row.text, fonts.value, w - s(20), h / 2, row.col, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end

        local room = w - s(116) - vw - s(40)
        local stats = row.stats
        if stats then
            local colW = s(128)
            local x = w - s(20) - LBX_ValueW(rows, fonts) - s(36)
            if x - #stats * colW - s(116) >= s(220) then
                for i = #stats, 1, -1 do
                    local stat = stats[i]
                    draw.SimpleText(stat[2], fonts.name, x, h / 2 - s(9), LBX_MUTED, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
                    draw.SimpleText(stat[1], fonts.sub, x, h / 2 + s(12), LBX_SUB, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
                    x = x - colW
                end
                room = x - s(116) - s(12)
            end
        end
        local name = LBX_Fit(p, row.name or "Unknown", fonts.name, room)
        local sub = isSelf and "You" or row.sub
        if sub then
            draw.SimpleText(name, fonts.name, s(116), h / 2 - s(9), LBX_TEXT, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText(UI.FitText(sub, fonts.sub, room), fonts.sub, s(116), h / 2 + s(12), LBX_MUTED, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        else
            draw.SimpleText(name, fonts.name, s(116), h / 2, LBX_TEXT, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    end

    pnl.PaintOver = function(p, w, h)
        if LBX_Online(row) then
            LBX_Disc(s(98), s(42), s(7), XeninUI.Theme.Navbar)
            LBX_Disc(s(98), s(42), 4.5 * k, LBX_ONLINE)
        end
    end

    local avatar = LBX_Avatar(pnl, row.sid, s(38))
    avatar.PerformLayout = function(a)
        a:SetPos(s(64), s(10))
    end
    return pnl
end

local function LBX_Build(scroll, rows, unit)
    LBX_Podium(scroll, rows, unit)
    for rank = 4, #rows do
        LBX_Row(scroll, rows, rank)
    end
end

local function LBX_PaintHeader(w, h, title, hint, rows, iconPanel)
    local k = rows and rows.k or 1
    local fonts = LBX_Fonts(k)
    local function s(v) return floor(v * k + 0.5) end
    XeninUI:DrawRoundedBox(s(6), 0, 0, w, h, XeninUI.Theme.Navbar)

    local x = s(16)
    if iconPanel then
        XeninUI:DrawRoundedBox(s(6), s(14), h / 2 - s(20), s(40), s(40), XeninUI.Theme.Background)
        XeninUI:DrawIcon(s(23), h / 2 - s(11), s(22), s(22), iconPanel, LBX_TEXT)
        x = s(66)
    end

    draw.SimpleText(title, fonts.title, x, h / 2 - s(11), LBX_TEXT, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    draw.SimpleText(hint, fonts.sub, x, h / 2 + s(14), LBX_MUTED, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

    local rank, row = nil, nil
    if rows then rank, row = LBX_YourRank(rows) end

    draw.SimpleText("YOUR RANK", fonts.sub, w - s(16), h / 2 - s(13), LBX_MUTED, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    if rank then
        draw.SimpleText("#" .. rank .. "   " .. row.text, fonts.value, w - s(16), h / 2 + s(10), LBX_TEXT, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    else
        draw.SimpleText(rows and rows.outside or "Not on the board", fonts.value, w - s(16), h / 2 + s(10), LBX_SUB, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end
end

UI.Leaderboard = {Podium = LBX_Podium, Row = LBX_Row, Build = LBX_Build, PaintHeader = LBX_PaintHeader, YourRank = LBX_YourRank, Resolve = LBX_Resolve, Online = LBX_Online, Avatar = LBX_Avatar, Fonts = LBX_Fonts}

