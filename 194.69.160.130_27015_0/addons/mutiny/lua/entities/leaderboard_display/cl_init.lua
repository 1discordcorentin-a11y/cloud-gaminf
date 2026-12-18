-- oink.industries
-- lua source: addons/mutiny/lua/entities/leaderboard_display/cl_init.lua
include("shared.lua")

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local PlyMeta = FindMetaTable("Player")
local EntGetPos = EntMeta.GetPos
local EntGetAngles = EntMeta.GetAngles
local EntIsValid = EntMeta.IsValid
local EntGetClass = EntMeta.GetClass
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer
local CurTime = CurTime
local FrameTime = FrameTime
local Lerp = Lerp
local ColorAlpha = ColorAlpha
local tostring = tostring
local math_sin = math.sin
local math_abs = math.abs
local math_cos = math.cos
local math_floor = math.floor
local math_max = math.max
local math_min = math.min
local math_pi = math.pi
local math_atan = math.atan
local math_sqrt = math.sqrt
local string_Comma = string.Comma
local string_format = string.format
local string_len = string.len
local string_sub = string.sub
local string_upper = string.upper
local string_Trim = string.Trim
local os_date = os.date
local draw_RoundedBox = draw.RoundedBox
local draw_SimpleText = draw.SimpleText
local draw_NoTexture = draw.NoTexture
local surface_SetDrawColor = surface.SetDrawColor
local surface_DrawRect = surface.DrawRect
local surface_DrawOutlinedRect = surface.DrawOutlinedRect
local surface_DrawPoly = surface.DrawPoly
local surface_SetFont = surface.SetFont
local surface_GetTextSize = surface.GetTextSize

local FONT_WORDMARK   = "JobCreator:46B"
local FONT_EYEBROW    = "JobCreator:26B"
local FONT_DATELINE   = "JobCreator:24"
local FONT_TITLE      = "JobCreator:84B"
local FONT_STANDFIRST = "JobCreator:28"
local FONT_COLHEAD    = "JobCreator:22B"
local FONT_RANK       = "JobCreator:40B"
local FONT_MEDAL      = "JobCreator:32B"
local FONT_NAME       = "JobCreator:38"
local FONT_NAME_B     = "JobCreator:38B"
local FONT_YOU        = "JobCreator:20B"
local FONT_VALUE      = "JobCreator:46B"
local FONT_DOLLAR     = "JobCreator:28"
local FONT_SUFFIX     = "JobCreator:26"
local FONT_VALUE_S    = "JobCreator:34B"
local FONT_DOLLAR_S   = "JobCreator:22"
local FONT_SUFFIX_S   = "JobCreator:22"
local FONT_INITIAL    = "JobCreator:30B"
local FONT_SELF_LABEL = "JobCreator:20B"
local FONT_SELF_RANK  = "JobCreator:32B"
local FONT_SELF_NAME  = "JobCreator:26"
local FONT_FOLIO      = "JobCreator:24B"
local FONT_KEYCAP     = "JobCreator:22B"
local FONT_CYCLE      = "JobCreator:22"

local COL_BASE        = Color(14, 16, 19)
local COL_SPINE       = Color(11, 12, 14)
local COL_ROW_EVEN    = Color(23, 26, 31)
local COL_ROW_ODD     = Color(27, 30, 36)
local COL_ROW_ONE     = Color(32, 31, 30)
local COL_HAIRLINE    = Color(48, 53, 61)
local COL_HAIRLINE_HI = Color(66, 72, 82)
local COL_TEXT_HI     = Color(236, 239, 244)
local COL_TEXT_MID    = Color(150, 156, 165)
local COL_TEXT_LOW    = Color(96, 103, 114)
local COL_SHADOW      = Color(0, 0, 0)
local COL_SHADOW60    = Color(0, 0, 0, 150)
local COL_AVATAR_BG   = Color(40, 44, 50)

local THEME = {
    [1] = { acc = Color(56, 190, 132), dim = Color(28, 96, 72),  standfirst = "Ranked by total wagered this month.", vlabel = "WAGERED" },
    [2] = { acc = Color(206, 167, 86), dim = Color(108, 86, 40), standfirst = "Most cases unboxed this month.",      vlabel = "CASES" },
    [3] = { acc = Color(70, 184, 194), dim = Color(26, 92, 98),  standfirst = "Challenges completed this month.",   vlabel = "COMPLETED" },
}

local METALS = {
    [1] = { light = Color(212, 178, 104), mid = Color(168, 134, 66),  dark = Color(104, 80, 34), sheen = Color(238, 214, 150), engrave = Color(74, 56, 22) },
    [2] = { light = Color(196, 200, 210), mid = Color(150, 154, 164), dark = Color(92, 96, 106), sheen = Color(228, 230, 238), engrave = Color(66, 70, 80) },
    [3] = { light = Color(176, 118, 78),  mid = Color(138, 90, 58),   dark = Color(86, 54, 34),  sheen = Color(204, 150, 108), engrave = Color(58, 36, 22) },
}

local function fadeCol(col, a)
    if a >= 0.999 then return col end
    return ColorAlpha(col, (col.a or 255) * a)
end

local function mulCol(col, baseA, a)
    return ColorAlpha(col, baseA * (a or 1))
end

local CIRCLE_SEGMENTS = 32
local UNIT_CIRCLE = {}
local CIRCLE_BUF = {}
do
    for i = 1, CIRCLE_SEGMENTS do
        local ang = ((i - 1) / CIRCLE_SEGMENTS) * math_pi * 2
        UNIT_CIRCLE[i] = {  x = math_cos(ang), y = math_sin(ang), u = 0, v = 0 }
        CIRCLE_BUF[i] = { x = 0, y = 0, u = 0, v = 0 }
    end
end

local function DrawCircle(cx, cy, r, col)
    for i = 1, CIRCLE_SEGMENTS do
        local u = UNIT_CIRCLE[i]
        local b = CIRCLE_BUF[i]
        b.x = cx + u.x * r
        b.y = cy + u.y * r
    end
    surface_SetDrawColor(col.r, col.g, col.b, col.a)
    draw_NoTexture()
    surface_DrawPoly(CIRCLE_BUF)
end

local render_ClearStencil = render.ClearStencil
local render_SetStencilEnable = render.SetStencilEnable
local render_SetStencilWriteMask = render.SetStencilWriteMask
local render_SetStencilTestMask = render.SetStencilTestMask
local render_SetStencilReferenceValue = render.SetStencilReferenceValue
local render_SetStencilCompareFunction = render.SetStencilCompareFunction
local render_SetStencilFailOperation = render.SetStencilFailOperation
local render_SetStencilZFailOperation = render.SetStencilZFailOperation
local render_SetStencilPassOperation = render.SetStencilPassOperation
local render_PushRenderTarget = render.PushRenderTarget
local render_PopRenderTarget = render.PopRenderTarget
local render_Clear = render.Clear
local cam_Start2D = cam.Start2D
local cam_End2D = cam.End2D

local AV_RT_SIZE = 128
local AV_MAX_REFRESHES = 60
local AV_REFRESH_INTERVAL = 0.5

local avatarRegistry = {}

local function GetAvatarInfo(steamid)
    if not steamid or steamid == "" then return nil end
    local info = avatarRegistry[steamid]
    if info then return info end

    local safeName = string.gsub(steamid, "[^%w]", "")
    local rtName = "LBX_AV_RT_" .. safeName
    local matName = "LBX_AV_MAT_" .. safeName
    local rt = GetRenderTarget(rtName, AV_RT_SIZE, AV_RT_SIZE)
    local mat = CreateMaterial(matName, "UnlitGeneric", {
        ["$basetexture"] = rtName,
        ["$translucent"] = 1,
        ["$vertexcolor"] = 1,
        ["$vertexalpha"] = 1,
        ["$nolod"] = 1,
    })

    local panel = vgui.Create("AvatarImage")
    panel:SetSize(AV_RT_SIZE, AV_RT_SIZE)
    panel:SetPos(-1000, -1000)
    panel:SetPaintedManually(true)
    panel:SetSteamID(steamid, 184)

    info = { mat = mat, panel = panel, rt = rt, lastRefresh = 0, refreshed = 0 }
    avatarRegistry[steamid] = info
    return info
end

local function RefreshAvatar(steamid)
    local info = avatarRegistry[steamid]
    if not info then return end
    if not IsValid(info.panel) then return end
    if info.refreshed >= AV_MAX_REFRESHES then return end

    local now = SysTime()
    if now - info.lastRefresh < AV_REFRESH_INTERVAL then return end
    info.lastRefresh = now
    info.refreshed = info.refreshed + 1

    render_PushRenderTarget(info.rt)
        render_Clear(0, 0, 0, 0, true, false)
        cam_Start2D()
            info.panel:PaintAt(0, 0)
        cam_End2D()
    render_PopRenderTarget()

    if info.refreshed >= AV_MAX_REFRESHES then
        info.panel:SetVisible(false)
    end
end

local function AvatarReady(steamid)
    local info = steamid and avatarRegistry[steamid]
    return info ~= nil and info.refreshed and info.refreshed > 0
end

local function DrawCircularAvatar(steamid, x, y, size)
    local info = steamid and avatarRegistry[steamid]
    if not info then return end

    render_ClearStencil()
    render_SetStencilEnable(true)
    render_SetStencilWriteMask(0xFF)
    render_SetStencilTestMask(0xFF)
    render_SetStencilReferenceValue(1)
    render_SetStencilCompareFunction(STENCIL_NEVER)
    render_SetStencilFailOperation(STENCIL_REPLACE)
    render_SetStencilZFailOperation(STENCIL_KEEP)
    render_SetStencilPassOperation(STENCIL_KEEP)

    local half = size * 0.5
    DrawCircle(x + half, y + half, half, COL_AVATAR_BG)

    render_SetStencilCompareFunction(STENCIL_EQUAL)
    render_SetStencilFailOperation(STENCIL_KEEP)
    render_SetStencilPassOperation(STENCIL_KEEP)

    surface.SetMaterial(info.mat)
    surface_SetDrawColor(255, 255, 255, 255)
    surface.DrawTexturedRect(x, y, size, size)

    render_SetStencilEnable(false)
end

local function DrawMedallion(cx, cy, rank, acc, a)
    local m = METALS[rank]
    DrawCircle(cx, cy + 3, 31, mulCol(COL_SHADOW, 140, a))
    DrawCircle(cx, cy, 30, mulCol(m.light, 255, a))
    DrawCircle(cx, cy, 28, mulCol(m.dark, 255, a))
    DrawCircle(cx, cy, 26, mulCol(m.mid, 255, a))
    DrawCircle(cx, cy + 6, 19, mulCol(m.dark, 110, a))
    DrawCircle(cx, cy - 7, 15, mulCol(m.light, 90, a))
    DrawCircle(cx - 9, cy - 10, 6, mulCol(m.sheen, 130, a))
    draw_SimpleText(rank, FONT_MEDAL, cx, cy + 2, mulCol(m.light, 200, a), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    draw_SimpleText(rank, FONT_MEDAL, cx, cy, mulCol(m.engrave, 255, a), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    if rank == 1 then
        DrawCircle(cx, cy + 13, 3, mulCol(acc, 255, a))
    end
end

local SelfStats = {}
local SelfRequested = {}

local function RequestSelfStats(boardType)
    local now = CurTime()
    if (SelfRequested[boardType] or 0) + 5 > now then return end
    SelfRequested[boardType] = now
    net.Start("LeaderboardRequestSelf")
        net.WriteUInt(boardType, 8)
    net.SendToServer()
end

function ENT:Draw() end

function ENT:Initialize()
    self.LeaderboardData = { [1] = {}, [2] = {}, [3] = {} }
    self.AnimatedValues = {}
    self.SelfAnim = 0
    self.Scale = 0
    self.BoardAlpha = 1
    self.DisplayedBoard = self:GetCurrentBoard()
    self.LastBoard = self.DisplayedBoard
    self.FooterAlpha = 0
    self.Acc = Color(56, 190, 132)
end

function ENT:ResolveBoardType()
    local serverBoard = self:GetCurrentBoard()
    if self.LocalBoardUntil and CurTime() < self.LocalBoardUntil and self.LocalBoardOverride then
        return self.LocalBoardOverride
    end
    self.LocalBoardOverride = nil
    self.LocalBoardUntil = nil
    return serverBoard
end

function ENT:RefreshVisibleAvatars()
    local lp = LocalPlayer()
    if IsValid(lp) then
        local sid = lp:SteamID64()
        if sid then
            GetAvatarInfo(sid)
            RefreshAvatar(sid)
        end
    end

    local boards = self.LeaderboardData
    if not boards then return end
    for b = 1, 3 do
        local data = boards[b]
        if data then
            for i = 1, #data do
                local sid = data[i].steamid
                if sid then
                    GetAvatarInfo(sid)
                    RefreshAvatar(sid)
                end
            end
        end
    end
end

function ENT:DrawTranslucent()
    local lp = LocalPlayer()
    if not IsValid(lp) then return end

    local entPos = EntGetPos(self)
    local distSqr = VecDistToSqr(EntGetPos(lp), entPos)
    if distSqr > 1000000 then return end

    self:RefreshVisibleAvatars()

    local ang = EntGetAngles(self)
    ang:RotateAroundAxis(ang:Up(), 90)
    ang:RotateAroundAxis(ang:Forward(), 90)

    self.Scale = Lerp(FrameTime() * 4, self.Scale, 1)

    local targetFooter = distSqr < 360000 and 1 or 0
    self.FooterAlpha = Lerp(FrameTime() * 5, self.FooterAlpha, targetFooter)

    local side = (EyePos() - entPos):Dot(ang:Up())

    if side >= 0 then
        local pos = entPos + ang:Up() * 1

        cam.Start3D2D(pos, ang, 0.1 * self.Scale)
            self:DrawBoard()
        cam.End3D2D()
    else
        ang:RotateAroundAxis(ang:Right(), 180)
        local pos = entPos - ang:Up() * 1

        cam.Start3D2D(pos, ang, 0.1 * self.Scale)
            self:DrawBoard()
        cam.End3D2D()
    end
end

function ENT:DrawBoard()
    local w, h = 2560, 1440
    local x0, y0 = -w * 0.5, -h * 0.5
    local ct = CurTime()
    local ft = FrameTime()

    local targetBoard = self:ResolveBoardType()

    if targetBoard ~= self.LastBoard then
        self.BoardAlpha = Lerp(ft * 7, self.BoardAlpha, 0)
        if self.BoardAlpha < 0.06 then
            self.DisplayedBoard = targetBoard
            self.LastBoard = targetBoard
        end
    else
        self.DisplayedBoard = targetBoard
        self.BoardAlpha = Lerp(ft * 7, self.BoardAlpha, 1)
    end

    local board = self.DisplayedBoard
    local cfg = self.BoardConfig[board] or self.BoardConfig[1]
    local theme = THEME[board] or THEME[1]
    local a = self.BoardAlpha

    local acc = self.Acc
    acc.r = Lerp(ft * 6, acc.r, theme.acc.r)
    acc.g = Lerp(ft * 6, acc.g, theme.acc.g)
    acc.b = Lerp(ft * 6, acc.b, theme.acc.b)
    acc.a = 255

    draw_RoundedBox(0, x0, y0, w, h, COL_BASE)
    surface_SetDrawColor(COL_SPINE.r, COL_SPINE.g, COL_SPINE.b, 255)
    surface_DrawRect(x0, y0, 96, h)
    surface_SetDrawColor(acc.r, acc.g, acc.b, 180)
    surface_DrawRect(x0 + 94, y0, 2, h)

    self:DrawHeader(x0, y0, w, board, cfg, theme, acc, a, ct)

    local lp = LocalPlayer()
    local lpSid = IsValid(lp) and lp:SteamID64() or nil
    local data = self.LeaderboardData[board] or {}
    local inTop = false
    if lpSid then
        for i = 1, #data do
            if data[i].steamid == lpSid then inTop = true break end
        end
    end

    for idx = 0, 9 do
        local top = y0 + 400 + idx * 89
        local rank = idx + 1
        local entry = data[rank]
        if entry then
            self:DrawEntry(x0, top, rank, entry, cfg, theme, acc, a, lpSid)
        else
            self:DrawEmptyRow(x0, top, rank, a)
        end
    end

    if lpSid and not inTop then
        self:DrawSelfLine(x0, y0, board, cfg, acc, lp)
    end

    self:DrawFooter(x0, y0, board, acc)
end

function ENT:DrawHeader(x0, y0, w, board, cfg, theme, acc, a, ct)
    local penX = x0 + 104
    local penY = y0 + 150
    surface_SetDrawColor(acc.r, acc.g, acc.b, 255)
    draw_NoTexture()
    surface_DrawPoly({
        {  x = penX, y = penY - 20, u = 0, v = 0 },
        {  x = penX + 22, y = penY, u = 0, v = 0 },
        {  x = penX, y = penY + 20, u = 0, v = 0 },
    })

    local wx = x0 + 138
    surface_SetFont(FONT_WORDMARK)
    for i = 1, 6 do
        local ch = string_sub("MUTINY", i, i)
        draw_SimpleText(ch, FONT_WORDMARK, wx, penY + 2, COL_SHADOW60, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw_SimpleText(ch, FONT_WORDMARK, wx, penY, COL_TEXT_HI, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        wx = wx + surface_GetTextSize(ch) + 10
    end

    draw_SimpleText(string_format("%02d \xC2\xB7 LEADERBOARD", board), FONT_EYEBROW, x0 + 150, y0 + 200, fadeCol(acc, a), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    draw_SimpleText(string_upper(os_date("Current month \xC2\xB7 %B %Y")), FONT_DATELINE, x0 + 2410, y0 + 200, COL_TEXT_LOW, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

    draw_SimpleText(cfg.title, FONT_TITLE, x0 + 150, y0 + 270, fadeCol(COL_TEXT_HI, a), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    surface_SetFont(FONT_TITLE)
    local tw = surface_GetTextSize(cfg.title)
    surface_SetDrawColor(acc.r, acc.g, acc.b, 255 * a)
    surface_DrawRect(x0 + 150 + tw + 14, y0 + 270 + 24, 14, 14)

    draw_SimpleText(theme.standfirst, FONT_STANDFIRST, x0 + 150, y0 + 330, fadeCol(COL_TEXT_MID, a), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

    draw_SimpleText("RANK", FONT_COLHEAD, x0 + 150, y0 + 378, COL_TEXT_LOW, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    draw_SimpleText("PLAYER", FONT_COLHEAD, x0 + 300, y0 + 378, COL_TEXT_LOW, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    draw_SimpleText(theme.vlabel, FONT_COLHEAD, x0 + 2410, y0 + 378, COL_TEXT_LOW, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

    local ruleY = y0 + 396
    surface_SetDrawColor(COL_HAIRLINE.r, COL_HAIRLINE.g, COL_HAIRLINE.b, 255)
    surface_DrawRect(x0 + 150, ruleY, 2260, 2)
    local timeLeft = math_max(0, self:GetNextRotation() - ct)
    local elapsed = 1 - math_min(1, math_max(0, timeLeft / 30))
    surface_SetDrawColor(acc.r, acc.g, acc.b, 255)
    surface_DrawRect(x0 + 150, ruleY, 2260 * elapsed, 2)
end

function ENT:DrawValue(rightX, cy, value, cfg, digitCol, a, small)
    value = math_floor(value)
    local digits = string_Comma(value)
    local vFont = small and FONT_VALUE_S or FONT_VALUE

    if cfg.useMoney then
        surface_SetFont(vFont)
        local cellW = select(1, surface_GetTextSize("0"))
        local x = rightX
        for i = #digits, 1, -1 do
            draw_SimpleText(string_sub(digits, i, i), vFont, x, cy, fadeCol(digitCol, a), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            x = x - cellW
        end
        draw_SimpleText("$", small and FONT_DOLLAR_S or FONT_DOLLAR, x - 4, cy, fadeCol(COL_TEXT_MID, a), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    else
        local suffix = string_upper(string_Trim(cfg.suffix or ""))
        local sFont = small and FONT_SUFFIX_S or FONT_SUFFIX
        local sufW = 0
        if suffix ~= "" then
            surface_SetFont(sFont)
            sufW = select(1, surface_GetTextSize(suffix))
            draw_SimpleText(suffix, sFont, rightX, cy + 1, fadeCol(COL_TEXT_LOW, a), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end
        surface_SetFont(vFont)
        local cellW = select(1, surface_GetTextSize("0"))
        local x = rightX - (suffix ~= "" and (sufW + 16) or 0)
        for i = #digits, 1, -1 do
            draw_SimpleText(string_sub(digits, i, i), vFont, x, cy, fadeCol(digitCol, a), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            x = x - cellW
        end
    end
end

function ENT:DrawEntry(x0, top, rank, data, cfg, theme, acc, a, lpSid)
    local bandX, bandW, bandH = x0 + 150, 2260, 85
    local cy = top + 42
    local isOne = rank == 1
    local isSelf = lpSid and data.steamid == lpSid

    local fill = (rank % 2 == 0) and COL_ROW_EVEN or COL_ROW_ODD
    if isOne then fill = COL_ROW_ONE end
    draw_RoundedBox(0, bandX, top, bandW, bandH, fadeCol(fill, a))

    local lineCol = isOne and COL_HAIRLINE_HI or COL_HAIRLINE
    surface_SetDrawColor(lineCol.r, lineCol.g, lineCol.b, 255 * a)
    surface_DrawRect(bandX, top + bandH, bandW, 1)

    local tickCol = isOne and acc or (rank <= 3 and theme.dim or COL_TEXT_LOW)
    surface_SetDrawColor(tickCol.r, tickCol.g, tickCol.b, 255 * a)
    surface_DrawRect(bandX, top, 4, bandH)

    if isSelf then
        surface_SetDrawColor(COL_TEXT_HI.r, COL_TEXT_HI.g, COL_TEXT_HI.b, 8 * a)
        surface_DrawRect(bandX, top, bandW, bandH)
        surface_SetDrawColor(COL_TEXT_MID.r, COL_TEXT_MID.g, COL_TEXT_MID.b, 230 * a)
        surface_DrawRect(x0 + 120, top + 8, 3, bandH - 16)
    end

    if rank <= 3 then
        DrawMedallion(x0 + 195, cy, rank, acc, a)
    else
        draw_SimpleText(rank, FONT_RANK, x0 + 240, cy, fadeCol(COL_TEXT_LOW, a), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end

    local acx = x0 + 328
    if AvatarReady(data.steamid) then
        DrawCircle(acx, cy, 29, fadeCol(COL_HAIRLINE, a))
        DrawCircularAvatar(data.steamid, x0 + 300, cy - 28, 56)
    else
        DrawCircle(acx, cy, 28, fadeCol(COL_AVATAR_BG, a))
        local initial = string_upper(string_sub(data.name or "?", 1, 1))
        draw_SimpleText(initial, FONT_INITIAL, acx, cy, fadeCol(COL_TEXT_MID, a), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    local nameText = data.name or "Unknown"
    if string_len(nameText) > 22 then nameText = string_sub(nameText, 1, 22) .. "\xE2\x80\xA6" end
    local nameFont = (rank <= 3) and FONT_NAME_B or FONT_NAME
    draw_SimpleText(nameText, nameFont, x0 + 374, cy, fadeCol(COL_TEXT_HI, a), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    if isSelf then
        surface_SetFont(nameFont)
        local nw = surface_GetTextSize(nameText)
        draw_SimpleText("YOU", FONT_YOU, x0 + 374 + nw + 16, cy, fadeCol(COL_TEXT_LOW, a), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    local steamid = data.steamid or ("_" .. rank)
    local animTbl = self.AnimatedValues
    local target = data.value or 0
    local current = animTbl[steamid]
    if current == nil then current = target end
    current = Lerp(FrameTime() * 6, current, target)
    animTbl[steamid] = current

    self:DrawValue(x0 + 2410, cy, current, cfg, isOne and acc or COL_TEXT_HI, a, false)
end

function ENT:DrawEmptyRow(x0, top, rank, a)
    local bandX, bandW, bandH = x0 + 150, 2260, 85
    local cy = top + 42
    draw_RoundedBox(0, bandX, top, bandW, bandH, fadeCol((rank % 2 == 0) and COL_ROW_EVEN or COL_ROW_ODD, a))
    surface_SetDrawColor(COL_HAIRLINE.r, COL_HAIRLINE.g, COL_HAIRLINE.b, 255 * a)
    surface_DrawRect(bandX, top + bandH, bandW, 1)
    surface_SetDrawColor(COL_TEXT_LOW.r, COL_TEXT_LOW.g, COL_TEXT_LOW.b, 110 * a)
    surface_DrawRect(bandX, top, 4, bandH)
    draw_SimpleText(rank, FONT_RANK, x0 + 240, cy, fadeCol(COL_HAIRLINE_HI, a), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    DrawCircle(x0 + 328, cy, 28, fadeCol(COL_AVATAR_BG, a))
    draw_SimpleText("\xE2\x80\x94", FONT_NAME, x0 + 374, cy, fadeCol(COL_TEXT_LOW, a), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
end

function ENT:DrawSelfLine(x0, y0, board, cfg, acc, lp)
    surface_SetDrawColor(COL_HAIRLINE.r, COL_HAIRLINE.g, COL_HAIRLINE.b, 255)
    surface_DrawRect(x0 + 150, y0 + 1290, 2260, 1)
    surface_SetDrawColor(COL_HAIRLINE_HI.r, COL_HAIRLINE_HI.g, COL_HAIRLINE_HI.b, 255)
    surface_DrawRect(x0 + 150, y0 + 1294, 2260, 1)

    local cy = y0 + 1316
    draw_SimpleText("YOUR STANDING", FONT_SELF_LABEL, x0 + 150, cy, COL_TEXT_LOW, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

    local stats = SelfStats[board]
    if not stats then RequestSelfStats(board) end

    local rankText = (stats and stats.rank and stats.rank > 0) and tostring(stats.rank) or "\xE2\x80\x94"
    draw_SimpleText(rankText, FONT_SELF_RANK, x0 + 470, cy, COL_TEXT_HI, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

    local name = IsValid(lp) and lp:Nick() or "You"
    if string_len(name) > 22 then name = string_sub(name, 1, 22) .. "\xE2\x80\xA6" end
    draw_SimpleText(name, FONT_SELF_NAME, x0 + 560, cy, COL_TEXT_MID, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

    if stats then
        local current = self.SelfAnim or 0
        current = Lerp(FrameTime() * 6, current, stats.value or 0)
        self.SelfAnim = current
        self:DrawValue(x0 + 2410, cy, current, cfg, COL_TEXT_HI, 1, true)
    else
        draw_SimpleText("\xE2\x80\x94", FONT_SELF_RANK, x0 + 2410, cy, COL_TEXT_LOW, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end
end

function ENT:DrawFooter(x0, y0, board, acc)
    surface_SetDrawColor(COL_HAIRLINE.r, COL_HAIRLINE.g, COL_HAIRLINE.b, 255)
    surface_DrawRect(x0 + 150, y0 + 1338, 2260, 1)

    local cy = y0 + 1376
    surface_SetFont(FONT_FOLIO)
    local cur = string_format("%02d", board)
    draw_SimpleText(cur, FONT_FOLIO, x0 + 150, cy, acc, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    local cw = surface_GetTextSize(cur)
    draw_SimpleText(" / 03", FONT_FOLIO, x0 + 150 + cw, cy, COL_TEXT_LOW, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

    local fa = self.FooterAlpha or 0
    if fa > 0.01 then
        local capW, capH = 34, 34
        surface_SetFont(FONT_CYCLE)
        local lw = surface_GetTextSize("Cycle")
        draw_SimpleText("Cycle", FONT_CYCLE, x0 + 2410, cy, ColorAlpha(COL_TEXT_LOW, 255 * fa), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        local capX = x0 + 2410 - lw - 14 - capW
        local capY = cy - capH * 0.5
        draw_RoundedBox(6, capX, capY, capW, capH, ColorAlpha(COL_HAIRLINE, 255 * fa))
        surface_SetDrawColor(COL_HAIRLINE_HI.r, COL_HAIRLINE_HI.g, COL_HAIRLINE_HI.b, 255 * fa)
        surface_DrawOutlinedRect(capX, capY, capW, capH, 1)
        surface_SetDrawColor(COL_HAIRLINE_HI.r, COL_HAIRLINE_HI.g, COL_HAIRLINE_HI.b, 160 * fa)
        surface_DrawRect(capX + 5, capY + 4, capW - 10, 1)
        draw_SimpleText("E", FONT_KEYCAP, capX + capW * 0.5, capY + capH * 0.5, ColorAlpha(COL_TEXT_HI, 255 * fa), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

net.Receive("LeaderboardUpdate", function()
    local ent = net.ReadEntity()
    if not IsValid(ent) then return end

    local boardType = net.ReadUInt(8)
    local len = net.ReadUInt(16)
    local compressed = net.ReadData(len)
    local json = compressed and util.Decompress(compressed)
    local data = json and util.JSONToTable(json) or {}

    if not ent.LeaderboardData then
        ent.LeaderboardData = { [1] = {}, [2] = {}, [3] = {} }
    end
    ent.LeaderboardData[boardType] = data

    local lp = LocalPlayer()
    if IsValid(lp) then
        local sid = lp:SteamID64()
        if sid then
            local inTop = false
            for i = 1, #data do
                if data[i].steamid == sid then
                    inTop = true
                    break
                end
            end
            if not inTop then RequestSelfStats(boardType) end
        end
    end
end)

net.Receive("LeaderboardSelfStats", function()
    local boardType = net.ReadUInt(8)
    local rank = net.ReadUInt(24)
    local value = net.ReadDouble()
    SelfStats[boardType] = { rank = rank, value = value, time = CurTime() }
end)

local FACE_HALF_DIAG = math_sqrt(128 * 128 + 72 * 72)

hook.Add("KeyPress", "LeaderboardDisplay_Cycle", function(ply, key)
    if ply ~= LocalPlayer() then return end
    if key ~= IN_USE then return end

    local eye = ply:EyePos()
    local aim = ply:GetAimVector()
    local best, bestDot

    for _, ent in ipairs(ents.FindByClass("leaderboard_display")) do
        if IsValid(ent) then
            local center = ent:LocalToWorld(ent:OBBCenter())
            local diff = center - eye
            local dist = diff:Length()
            if dist > 60 and dist < 1400 then
                local dir = diff:GetNormalized()
                local dot = aim:Dot(dir)
                if dot > 0 then
                    local cone = math_cos(math_atan(FACE_HALF_DIAG / dist) * 1.25)
                    if dot >= cone and (not bestDot or dot > bestDot) then
                        best, bestDot = ent, dot
                    end
                end
            end
        end
    end

    if not IsValid(best) then return end

    local center = best:LocalToWorld(best:OBBCenter())
    local tr = util.TraceLine({ start = eye, endpos = center, filter = ply, mask = MASK_SOLID_BRUSHONLY })
    if tr.Hit and tr.Fraction < 0.92 then return end

    local now = CurTime()
    local curBoard = (best.LocalBoardOverride and best.LocalBoardUntil and now < best.LocalBoardUntil) and best.LocalBoardOverride or best:GetCurrentBoard()
    best.LocalBoardOverride = (curBoard % 3) + 1
    best.LocalBoardUntil = now + 30
end)

