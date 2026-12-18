-- oink.industries
-- lua source: mutiny/casino.launch
local UG = UnifiedGambling
local UI = UG.UI
local Launch = {}
UI.Launch = Launch

local IsValid, istable, isstring, isnumber, isfunction, pairs, ipairs, tostring = IsValid, istable, isstring, isnumber, isfunction, pairs, ipairs, tostring
local floor, min, max, exp = math.floor, math.min, math.max, math.exp
local RealTime, FrameNumber, SysTime = RealTime, FrameNumber, SysTime
local surface, draw = surface, draw

local CAP, CAP_TOTAL, FLY = 20, 120, 0.64
local ICONS = "casino-cabinets/launch/icons-6cf805af0ceb"
local ICON_UV = {alert = {0.002, 0.008, 0.248, 0.992}, retry = {0.252, 0.008, 0.498, 0.992}, crown = {0.502, 0.008, 0.748, 0.992}, lock = {0.752, 0.008, 0.998, 0.992}}
local FAILED = "This game failed to load."
local LOCKS = {mvp = true, disabled = true, currency = true, unknown = true}
local BANDS = {connect = {0, 0.14, 0.9}, load = {0.14, 0.84, 0}, prepare = {0.84, 0.97, 1.3}}
local ORDER = {connect = 0, load = 1, prepare = 2}
local WORDS = {connect = "Connecting", load = "Loading", prepare = "Preparing"}
local BUTTONS = {
    primary = {bg = Color(158, 53, 210), hover = Color(182, 85, 234), ink = {255, 255, 255}, hoverInk = {255, 255, 255}},
    quiet = {bg = nil, hover = Color(255, 255, 255, 13), ink = {171, 168, 163}, hoverInk = {245, 243, 239}},
    mvp = {bg = Color(211, 162, 255), hover = Color(223, 184, 255), ink = {27, 7, 48}, hoverInk = {27, 7, 48}},
    cash = {bg = Color(51, 231, 154), hover = Color(92, 240, 176), ink = {5, 23, 13}, hoverInk = {5, 23, 13}},
}
local CORNERS = {{1, 0, -90}, {1, 1, 0}, {0, 1, 90}, {0, 0, 180}}
local SHADOW, TRACK, SCRIM, GOLD = Color(0, 0, 0, 20), Color(255, 255, 255, 38), Color(8, 8, 8, 140), Color(255, 215, 0)
local INK_LOCK = Color(32, 25, 0)

local function bezier(x1, y1, x2, y2)
    local ax, bx, cx = 1 - 3 * x2 + 3 * x1, 3 * x2 - 6 * x1, 3 * x1
    local ay, by, cy = 1 - 3 * y2 + 3 * y1, 3 * y2 - 6 * y1, 3 * y1
    return function(x)
        if x <= 0 then return 0 end
        if x >= 1 then return 1 end
        local t = x
        for _ = 1, 8 do
            local s = (3 * ax * t + 2 * bx) * t + cx
            if s == 0 then break end
            t = t - (((ax * t + bx) * t + cx) * t - x) / s
        end
        return ((ay * t + by) * t + cy) * t
    end
end

local OUT, IN, SOFT = bezier(0.2, 0.8, 0.2, 1), bezier(0.45, 0, 0.85, 0.55), bezier(0.33, 0, 0.25, 1)
Launch.OUT, Launch.IN, Launch.SOFT = OUT, IN, SOFT

local function clamp(v)
    return v < 0 and 0 or v > 1 and 1 or v
end

local function span(t, at, dur)
    return clamp((t - at) / dur)
end

local Pending = {}
Launch.Pending = Pending

local iconMat, iconRetry = nil, 0
local function icons()
    if iconMat then return iconMat end
    if iconRetry > RealTime() then return end
    iconRetry = RealTime() + 0.5
    local mat = MutinyHUD and MutinyHUD.Icon and MutinyHUD.Icon(ICONS) or nil
    if mat and not mat:IsError() then iconMat = mat end
    return iconMat
end

local backMats, backRetry = {}, {}
local function backdrop(s)
    local load = s.load
    if not load then return end
    local mat = backMats[load.sheet]
    if mat then return mat end
    if (backRetry[load.sheet] or 0) > RealTime() then return end
    backRetry[load.sheet] = RealTime() + 0.5
    mat = MutinyHUD and MutinyHUD.Icon and MutinyHUD.Icon(load.sheet) or nil
    if mat and mat:IsError() then mat = nil end
    backMats[load.sheet] = mat
    return mat
end

local function loadOf(game)
    local load = game and game.load
    if not istable(load) or not isstring(load.sheet) or not istable(load.uv) then return end
    local uv = load.uv
    local u0, v0, u1, v1 = tonumber(uv[1]), tonumber(uv[2]), tonumber(uv[3]), tonumber(uv[4])
    if not (u0 and v0 and u1 and v1) or u1 <= u0 or v1 <= v0 then return end
    return {sheet = load.sheet, u0 = u0, v0 = v0, u1 = u1, v1 = v1}
end

local function prefetch(rows)
    for _, row in ipairs(rows or {}) do
        local load = loadOf(row)
        if load then
            backdrop({load = load})
            break
        end
    end
    icons()
end
hook.Add("UnifiedGambling.CatalogUpdated", "UnifiedGambling.LaunchSheets", prefetch)
if UG.Config and istable(UG.Config.Games) and #UG.Config.Games > 0 then prefetch(UG.Config.Games) end

local function setWord(s, text)
    local cur = s.words[s.wi]
    if cur.text == text then return end
    local lag = cur.text ~= "" and 0.12 or 0
    if cur.text ~= "" then cur.out = s.t end
    s.wi = 3 - s.wi
    local nx = s.words[s.wi]
    nx.text, nx.at, nx.out = text, s.t + lag, -1
end

function Launch.Begin(id, opts)
    opts = opts or {}
    local game = UI.FindGame(id)
    local c = game and game.color or UI.Highlight
    local s = {
        id = id, name = game and game.name or "", r = c.r, g = c.g, b = c.b, fill = Color(c.r, c.g, c.b), load = loadOf(game),
        t = 0, stage = "connect", stageAt = 0, real = 0, realAt = 0, gap = 0.06, target = 0, shown = 0, progressAt = 0,
        readyAt = -1, handAt = -1, done = false, ended = false, mode = nil, modeAt = -1, msgOutAt = -1, meterBackAt = -1, lockAt = -1, unlockAt = -1,
        words = {{text = "", at = -1, out = -1}, {text = "", at = -1, out = -1}}, wi = 1,
        from = opts.from, landed = opts.from == nil, remote = opts.remote, manual = opts.manual,
        back = opts.back or "Back to lobby", onRetry = opts.retry, onBack = opts.backTo,
    }
    local old = Pending[id]
    if old and old ~= s and not old.html and old.readyAt < 0 then Launch.End(old) end
    Pending[id] = s
    backdrop(s)
    icons()
    UI.CoverMaterial(id)
    return s
end

function Launch.Claim(id, html)
    local s = Pending[id]
    if s and not s.ended and s.readyAt < 0 and (s.html == nil or s.html == html) then
        s.html = html
        return s
    end
end

function Launch.End(s)
    if not s or s.ended then return end
    s.ended = true
    if Pending[s.id] == s then Pending[s.id] = nil end
    local o = s.overlay
    if IsValid(o) then o:Remove() end
end

function Launch.Alive(s)
    return s ~= nil and not s.ended and not s.done
end

local function emit(s, kind, a, b)
    local fn = s.remote
    if isfunction(fn) then fn(kind, a, b) end
end

function Launch.Stage(s, key, frac)
    if not s or s.ended or s.mode or s.handAt >= 0 or s.readyAt >= 0 or not BANDS[key] then return end
    local changed = false
    if ORDER[key] > ORDER[s.stage] then
        s.stage, s.stageAt, s.progressAt = key, s.t, s.t
        if key == "load" then s.real, s.realAt = 0, s.t end
        if s.t >= 0.24 then setWord(s, WORDS[key]) end
        changed = true
    end
    if key == "load" and s.stage == "load" and isnumber(frac) and frac == frac and frac > s.real then
        s.gap = min(0.08, max(0.01, frac - s.real))
        s.real = min(1, frac)
        s.realAt, s.progressAt = s.t, s.t
        changed = true
    end
    if changed then emit(s, "stage", s.stage, s.stage == "load" and s.real or -1) end
end

function Launch.Ready(s)
    if not s or s.ended or s.mode or s.readyAt >= 0 then return end
    s.readyAt = s.t
    if Pending[s.id] == s then Pending[s.id] = nil end
    emit(s, "ready")
end

local function message(s, kind, text, why, act)
    local msg = s.msg or {}
    msg.kind, msg.text, msg.why, msg.act = kind, text, why, act
    s.msg = msg
    s.msgDirty = true
end

function Launch.Fail(s, why)
    if not s or s.ended or s.readyAt >= 0 or s.handAt >= 0 or s.mode == "fail" then return end
    s.mode, s.modeAt, s.msgOutAt = "fail", s.t, -1
    message(s, "fail", FAILED, isstring(why) and why ~= "" and why or nil, nil)
    emit(s, "fail", isstring(why) and why or nil)
end

function Launch.Lock(s, reason, text)
    if not s or s.ended or s.handAt >= 0 then return end
    s.mode, s.modeAt, s.msgOutAt, s.lockAt, s.unlockAt = "lock", s.t, -1, s.t, -1
    local act = reason == "mvp" and "mvp" or reason == "currency" and "cash" or nil
    message(s, "lock", isstring(text) and text ~= "" and text or "This game is not available right now.", nil, act)
end

function Launch.Locked(reason)
    return LOCKS[reason] == true
end

function Launch.Retry(s)
    if not s or s.ended or not s.mode then return end
    if s.mode == "lock" then s.unlockAt = s.t end
    s.mode, s.msgOutAt, s.meterBackAt = nil, s.t, s.t + 0.08
    s.stage, s.stageAt, s.real, s.realAt, s.target, s.shown, s.readyAt, s.progressAt = "connect", s.t, 0, s.t, 0, 0, -1, s.t
    s.html, s.pull, s.readyFrame = nil, nil, nil
    for _, w in ipairs(s.words) do w.text, w.at, w.out = "", -1, -1 end
    setWord(s, WORDS.connect)
    s.words[s.wi].at = s.meterBackAt
    Pending[s.id] = s
end

local function busy(s)
    if IsValid(s.html) and s.html:IsLoading() then return true end
    local C = MutinyDelivery and MutinyDelivery.client
    return C ~= nil and (next(C.rx) ~= nil or next(C.wait) ~= nil)
end

function Launch.Activity(s)
    if s and not s.ended and not s.mode and s.readyAt < 0 then s.progressAt = s.t end
end

function Launch.Bind(s, panel)
    if not s or s.ended or not IsValid(panel) then return end
    s.panel = panel
    local html = IsValid(panel.dhtml) and panel.dhtml or IsValid(panel.web) and panel.web or nil
    local host = html and html.MutinyLoadingHostV2
    if istable(host) and host.launch and host.token and not host.session then
        host.gameId, host.session, s.html = s.id, s, html
        if Pending[s.id] == s then Pending[s.id] = nil end
        Launch.Activity(s)
        if host.prepared and host.display == false then Launch.Ready(s) end
    end
    if panel.LaunchState then
        s.pull = panel
    elseif not IsValid(panel.dhtml) and not IsValid(panel.web) then
        Launch.Stage(s, "prepare")
        s.readyFrame = FrameNumber() + 1
    end
end

local function poll(s)
    local panel = s.pull
    if not IsValid(panel) then s.pull = nil return end
    local stage, p = panel:LaunchState()
    if stage == "ready" then
        s.pull = nil
        Launch.Ready(s)
    elseif stage == "fail" then
        s.pull = nil
        Launch.Fail(s, isstring(p) and p or nil)
    elseif BANDS[stage] then
        Launch.Stage(s, stage, p)
    end
end

local function progress(s, dt)
    local band = BANDS[s.stage]
    local f
    if s.stage == "load" then
        f = s.real + s.gap * 0.7 * (1 - exp(-(s.t - s.realAt) / 0.9))
    else
        f = 0.9 * (1 - exp(-(s.t - s.stageAt) / band[3]))
    end
    local target = band[1] + (band[2] - band[1]) * clamp(f)
    if s.readyAt >= 0 then target = 1 end
    if target > s.target then s.target = target end
    local k = 1 - exp(-dt / (s.readyAt >= 0 and 0.08 or 0.2))
    s.shown = s.shown + (s.target - s.shown) * k
end

local layoutMessage

function Launch.Tick(s)
    if not s or s.ended then return end
    local frame = FrameNumber()
    if s.frame == frame then return end
    s.frame = frame
    local now = RealTime()
    local dt = s.last and now - s.last or 0
    s.last = now
    if dt < 0 then dt = 0 elseif dt > 0.1 then dt = 0.1 end
    s.t = s.t + dt
    local t = s.t
    if t >= 0.24 and s.words[1].at < 0 and s.words[2].at < 0 then setWord(s, WORDS[s.stage]) end
    if s.pull then poll(s) end
    if s.readyFrame and frame >= s.readyFrame then
        s.readyFrame = nil
        Launch.Ready(s)
    end
    progress(s, dt)
    if not s.mode and s.readyAt < 0 then
        if busy(s) then s.progressAt = t end
        if t - s.progressAt > CAP or t > CAP_TOTAL then Launch.Fail(s) end
    end
    if not s.landed and t >= FLY then s.landed = true end
    if s.msgDirty and s.L and s.L.w then layoutMessage(s) end
    if s.msgOutAt >= 0 and t - s.msgOutAt >= 0.18 then s.msg, s.msgOutAt, s.hover = nil, -1, nil end
    if s.remote then return end
    if s.readyAt >= 0 and s.handAt < 0 and not s.mode and t >= (s.from and FLY + 0.1 or 0.5) then
        s.handAt = t
        if isfunction(s.onHandoff) then s.onHandoff(s) end
    end
    if s.handAt >= 0 and t - s.handAt >= 0.56 and not s.done then
        s.done = true
        if Pending[s.id] == s then Pending[s.id] = nil end
    end
end

local function fitText(text, font, width)
    return UI.FitText(text, font, width)
end

local function wrapName(name, font, width)
    surface.SetFont(font)
    if surface.GetTextSize(name) <= width then return {name} end
    local words, first = string.Explode(" ", name), ""
    local i = 1
    while i <= #words do
        local probe = first == "" and words[i] or first .. " " .. words[i]
        if surface.GetTextSize(probe) > width then break end
        first, i = probe, i + 1
    end
    if first == "" then return {fitText(name, font, width)} end
    local rest = table.concat(words, " ", i)
    if rest == "" then return {first} end
    return {first, fitText(rest, font, width)}
end

local function textHeight(font)
    surface.SetFont(font)
    local _, h = surface.GetTextSize("Ag")
    return h
end

layoutMessage = function(s)
    local L, msg = s.L, s.msg
    s.msgDirty = false
    if not L or not msg then return end
    local u = L.u
    local M = L.msg or {}
    L.msg = M
    local top = L.barY
    M.rowH = max(2.5 * u, 2.925 * u)
    M.iconS = floor(2.5 * u + 0.5)
    M.iconX, M.iconY = L.colX, floor(top + (M.rowH - M.iconS) / 2 + 0.5)
    M.textX = floor(L.colX + 3.6 * u + 0.5)
    M.text = fitText(msg.text, L.alertFont, L.colW - 3.6 * u)
    M.textY = floor(top + M.rowH / 2 - L.alertTH / 2 + 0.5)
    local y = top + M.rowH
    if msg.why then
        M.why = fitText(msg.why, L.whyFont, L.colW - 3.6 * u)
        M.whyY = floor(y + 0.5 * u + 1.215 * u - L.whyTH / 2 + 0.5)
        y = y + 0.5 * u + 2.43 * u
    else
        M.why = nil
    end
    local btns = M.btns or {}
    M.btns = btns
    for i = #btns, 1, -1 do btns[i] = nil end
    local function add(kind, action, label, icon)
        btns[#btns + 1] = {kind = kind, action = action, label = label, icon = icon}
    end
    if msg.kind == "fail" then add("primary", "retry", "Retry", "retry") end
    if msg.kind == "lock" and msg.act == "mvp" then add("mvp", "act", "Get MVP+", "crown") end
    if msg.kind == "lock" and msg.act == "cash" then add("cash", "act", "Switch to Cash", nil) end
    add("quiet", "back", s.back, nil)
    local bh, pad, is, ig, sp = floor(6.4 * u + 0.5), 2.6 * u, floor(1.9 * u + 0.5), 0.9 * u, 0.9 * u
    local by = floor(y + 2.6 * u + 0.5)
    local x = L.colX
    surface.SetFont(L.btnFont)
    for _, b in ipairs(btns) do
        local tw = surface.GetTextSize(b.label)
        local inner = tw + (b.icon and is + ig or 0)
        b.w, b.h, b.x, b.y = floor(inner + pad * 2 + 0.5), bh, floor(x + 0.5), by
        b.ix, b.iy, b.is = floor(b.x + pad + 0.5), floor(by + (bh - is) / 2 + 0.5), is
        b.tx, b.ty = floor(b.x + pad + (b.icon and is + ig or 0) + 0.5), floor(by + bh / 2 - L.btnTH / 2 + 0.5)
        b.r = floor(1.6 * u + 0.5)
        x = x + b.w + sp
    end
    M.items = msg.why and 3 or 2
end

function Launch.Layout(s, w, h, panel)
    if not s then return end
    local L = s.L or {}
    s.L = L
    L.w, L.h = w, h
    local u = min(h / 100, w / 103)
    L.u = u
    local cw, ch = floor(31.5 * u + 0.5), floor(42 * u + 0.5)
    local gap, colW = 5.5 * u, 58 * u
    local gx = floor((w - (cw + gap + colW)) / 2 + 0.5)
    L.cx, L.cy, L.cw, L.ch = gx, floor((h - ch) / 2 + 0.5), cw, ch
    L.radius = max(2, floor(1.9 * u + 0.5))
    L.colX, L.colW = floor(gx + cw + gap + 0.5), colW
    L.nameFont, L.wordFont = UI.LoadFont(6 * u), UI.LoadFont(2.2 * u)
    L.alertFont, L.whyFont, L.btnFont = UI.LoadFont(2.25 * u), UI.LoadFont(1.8 * u), UI.LoadFont(1.95 * u)
    L.nameTH, L.wordTH, L.alertTH, L.whyTH, L.btnTH = textHeight(L.nameFont), textHeight(L.wordFont), textHeight(L.alertFont), textHeight(L.whyFont), textHeight(L.btnFont)
    L.lines = wrapName(s.name, L.nameFont, colW)
    L.lineH = 6.36 * u
    local nameH = #L.lines * L.lineH
    L.barH = max(3, floor(0.55 * u + 0.5))
    local colH = nameH + 3.3 * u + L.barH + 1.7 * u + 3 * u
    local colY = (h - colH) / 2
    L.nameY = colY
    L.barY = floor(colY + nameH + 3.3 * u + 0.5)
    L.wordY = L.barY + L.barH + 1.7 * u + 1.5 * u - L.wordTH / 2
    L.badge, L.lockS = 7.6 * u, 3.4 * u
    local poly, base = L.poly or {}, L.base or {}
    L.poly, L.base = poly, base
    local r = L.radius
    local n = 0
    for _, corner in ipairs(CORNERS) do
        local ox, oy = corner[1] == 1 and cw - r or r, corner[2] == 1 and ch - r or r
        for step = 0, 4 do
            local a = math.rad(corner[3] + step * 22.5)
            n = n + 1
            local px, py = ox + math.cos(a) * r, oy + math.sin(a) * r
            base[n * 2 - 1], base[n * 2] = px / cw, py / ch
            local v = poly[n] or {}
            v.x, v.y, v.u, v.v = 0, 0, 0, 0
            poly[n] = v
        end
    end
    L.points = n
    L.art = nil
    if s.from and IsValid(panel) then
        local fx, fy = panel:ScreenToLocal(s.from.x, s.from.y)
        L.fx, L.fy, L.fw, L.fh = fx, fy, s.from.w, s.from.h
    end
    if s.msg then layoutMessage(s) end
end

local function coverArt(s, L)
    local mat, art = UI.CoverMaterial(s.id)
    if not mat or not art then return end
    if L.art ~= art then
        L.art = art
        local du, dv = art[4] - art[2], art[5] - art[3]
        for i = 1, L.points do
            local v = L.poly[i]
            v.u, v.v = art[2] + du * L.base[i * 2 - 1], art[3] + dv * L.base[i * 2]
        end
    end
    return mat
end

local function drawCover(s, L, x, y, w, h, alpha)
    local mat = coverArt(s, L)
    if mat then
        local poly, base = L.poly, L.base
        for i = 1, L.points do
            local v = poly[i]
            v.x, v.y = x + base[i * 2 - 1] * w, y + base[i * 2] * h
        end
        surface.SetMaterial(mat)
        surface.SetDrawColor(255, 255, 255, 255 * alpha)
        surface.DrawPoly(poly)
        draw.NoTexture()
        return
    end
    draw.RoundedBox(L.radius * w / L.cw, x, y, w, h, s.fill)
end

local function drawIcon(name, x, y, size, r, g, b, a, fallback)
    local mat = icons()
    if not mat then
        if name == "lock" and fallback then UI.DrawGameIcon("hub_lock", x, y, size, nil, fallback) end
        return
    end
    local uv = ICON_UV[name]
    surface.SetMaterial(mat)
    surface.SetDrawColor(r, g, b, a)
    surface.DrawTexturedRectUV(x, y, size, size, uv[1], uv[2], uv[3], uv[4])
    draw.NoTexture()
end

local function drawText(text, font, x, y, r, g, b, a)
    surface.SetFont(font)
    surface.SetTextColor(r, g, b, a)
    surface.SetTextPos(x, y)
    surface.DrawText(text)
end

local function drawBackdrop(s, w, h, scale)
    surface.SetDrawColor(18, 18, 18, 255)
    surface.DrawRect(0, 0, w, h)
    local load = s.load
    local mat = load and backdrop(s)
    if mat then
        local aspect = w / h
        local fu, fv = 1, 1
        if aspect > 16 / 9 then fv = (16 / 9) / aspect else fu = aspect / (16 / 9) end
        local hu, hv = (load.u1 - load.u0) * 0.5 * fu / scale, (load.v1 - load.v0) * 0.5 * fv / scale
        local cu, cv = (load.u0 + load.u1) * 0.5, (load.v0 + load.v1) * 0.5
        surface.SetMaterial(mat)
        surface.SetDrawColor(255, 255, 255, 255)
        surface.DrawTexturedRectUV(0, 0, w, h, cu - hu, cv - hv, cu + hu, cv + hv)
        draw.NoTexture()
    else
        surface.SetDrawColor(s.r * 0.22, s.g * 0.22, s.b * 0.22, 255)
        surface.DrawRect(0, 0, w, h)
    end
    surface.SetDrawColor(12, 12, 12, 128)
    surface.DrawRect(0, 0, w, h)
end

local function drawBar(s, L, x)
    local y, bw, bh = L.barY, floor(L.colW + 0.5), L.barH
    local r = floor(bh / 2)
    draw.RoundedBox(r, x, y, bw, bh, TRACK)
    local fw = s.shown * bw
    if fw <= 0.01 then return end
    local whole = floor(fw)
    if whole >= bw then
        draw.RoundedBox(r, x, y, bw, bh, s.fill)
        return
    end
    if whole >= 1 then
        if whole >= bh then
            draw.RoundedBoxEx(r, x, y, whole, bh, s.fill, true, false, true, false)
        else
            surface.SetDrawColor(s.r, s.g, s.b, 255)
            surface.DrawRect(x, y + 1, whole, bh - 2)
        end
    end
    local frac = fw - whole
    if frac > 0.01 then
        surface.SetDrawColor(s.r, s.g, s.b, 255 * frac)
        surface.DrawRect(x + whole, y, 1, bh)
    end
end

function Launch.Paint(s, w, h, panel)
    if not s or s.ended then return end
    local L = s.L
    if not L or L.w ~= w or L.h ~= h then
        Launch.Layout(s, w, h, panel)
        L = s.L
    end
    local t, u = s.t, L.u
    local hd = s.handAt >= 0 and t - s.handAt or -1
    local hOut = hd >= 0 and IN(span(hd, 0.06, 0.24)) or 0
    local hCov = hd >= 0 and IN(span(hd, 0.08, 0.26)) or 0
    local hBack = hd >= 0 and SOFT(span(hd, 0.12, 0.42)) or 0
    local base = surface.GetAlphaMultiplier()
    local root = base * OUT(span(t, 0, 0.24))

    local back = root * (1 - hBack)
    if back > 0.002 then
        surface.SetAlphaMultiplier(back)
        drawBackdrop(s, w, h, (1.07 - 0.07 * SOFT(span(t, 0, 2.8))) * (1 + 0.035 * hBack))
    end

    local cOp, cs
    if s.from then
        cOp, cs = s.landed and 1 or 0, 1
    else
        cOp, cs = OUT(span(t, 0.04, 0.36)), 0.92 + 0.08 * OUT(span(t, 0, 0.56))
    end
    cOp = cOp * (1 - hCov)
    cs = cs * (1 - 0.035 * hCov)
    local lockIn = s.lockAt >= 0 and OUT(span(t, s.lockAt, 0.32)) or 0
    local lb = s.lockAt >= 0 and OUT(span(t, s.lockAt + 0.08, 0.42)) or 0
    if s.unlockAt >= 0 then
        lockIn = lockIn * (1 - span(t, s.unlockAt, 0.24))
        lb = lb * (1 - span(t, s.unlockAt, 0.2))
    end
    if cOp > 0.002 then
        local cw, ch = L.cw * cs, L.ch * cs
        local x, y = L.cx - 1.2 * u * hCov + (L.cw - cw) / 2, L.cy + (L.ch - ch) / 2
        surface.SetAlphaMultiplier(root * cOp)
        for i = 1, 3 do
            draw.RoundedBox(L.radius + i * u, x - i * 0.6 * u, y + 1.4 * u - i * 0.3 * u, cw + i * 1.2 * u, ch + i * 1.2 * u, SHADOW)
        end
        drawCover(s, L, x, y, cw, ch, 1)
        if lockIn > 0.002 then
            surface.SetAlphaMultiplier(root * cOp * lockIn)
            draw.RoundedBox(L.radius * cs, x, y, cw, ch, SCRIM)
        end
        if lb > 0.002 then
            local d = L.badge * cs * (0.7 + 0.3 * lb)
            local bx, by = x + cw / 2 - d / 2, y + ch / 2 - d / 2
            surface.SetAlphaMultiplier(root * cOp * lb)
            draw.RoundedBox(d / 2, bx, by, d, d, GOLD)
            local is = L.lockS * cs * (0.7 + 0.3 * lb)
            drawIcon("lock", bx + (d - is) / 2, by + (d - is) / 2, is, 32, 25, 0, 255, INK_LOCK)
        end
    end

    local nIn = OUT(span(t, 0.16, 0.44))
    local na = root * nIn * (1 - hOut)
    if na > 0.002 then
        local nx = floor(L.colX + (1 - nIn) * 1.8 * u - hOut * 1.4 * u + 0.5)
        surface.SetAlphaMultiplier(na)
        for i, line in ipairs(L.lines) do
            local ly = floor(L.nameY + (i - 0.5) * L.lineH - L.nameTH / 2 + 0.5)
            drawText(line, L.nameFont, nx, ly, 245, 243, 239, 255)
            if lockIn > 0.002 then drawText(line, L.nameFont, nx, ly, 255, 215, 0, 255 * lockIn) end
        end
    end

    local mIn = OUT(span(t, 0.22, 0.44))
    local mode = 1
    if s.mode then
        mode = 1 - span(t, s.modeAt, 0.18)
    elseif s.meterBackAt >= 0 then
        mode = OUT(span(t, s.meterBackAt, 0.32))
    end
    local ma = root * mIn * mode * (1 - hOut)
    if ma > 0.002 then
        local mx = floor(L.colX + (1 - mIn) * 1.8 * u - hOut * 1.4 * u + 0.5)
        surface.SetAlphaMultiplier(ma)
        drawBar(s, L, mx)
        for i = 1, 2 do
            local wd = s.words[i]
            if wd.at >= 0 and wd.text ~= "" then
                local ein = OUT(span(t, wd.at, 0.28))
                local a, y = ein, (1 - ein) * 0.7 * u
                if wd.out >= 0 then
                    local eo = IN(span(t, wd.out, 0.2))
                    a, y = a * (1 - eo), y - eo * 0.7 * u
                end
                if a > 0.002 then drawText(wd.text, L.wordFont, mx, floor(L.wordY + y + 0.5), 245, 243, 239, 179 * a) end
            end
        end
    end

    local M = L.msg
    if s.msg and M and M.btns and not s.msgDirty then
        local out = s.msgOutAt >= 0 and IN(span(t, s.msgOutAt, 0.18)) or 0
        local mr = root * (1 - out)
        if mr > 0.002 then
            local gold = s.msg.kind == "lock"
            local e = OUT(span(t, s.modeAt + 0.1, 0.36))
            local dy = floor((1 - e) * 0.8 * u + 0.5)
            surface.SetAlphaMultiplier(mr * e)
            if gold then drawIcon("lock", M.iconX, M.iconY + dy, M.iconS, 255, 215, 0, 255, GOLD) else drawIcon("alert", M.iconX, M.iconY + dy, M.iconS, 255, 93, 85, 255) end
            drawText(M.text, L.alertFont, M.textX, M.textY + dy, 245, 243, 239, 255)
            local j = 1
            if M.why then
                e = OUT(span(t, s.modeAt + 0.15, 0.36))
                surface.SetAlphaMultiplier(mr * e)
                drawText(M.why, L.whyFont, M.textX, M.whyY + floor((1 - e) * 0.8 * u + 0.5), 171, 168, 163, 255)
                j = 2
            end
            e = OUT(span(t, s.modeAt + 0.1 + j * 0.05, 0.36))
            dy = floor((1 - e) * 0.8 * u + 0.5)
            surface.SetAlphaMultiplier(mr * e)
            for i, b in ipairs(M.btns) do
                local c = BUTTONS[b.kind]
                local hov = s.hover == i
                local bg = hov and c.hover or c.bg
                if bg then draw.RoundedBox(b.r, b.x, b.y + dy, b.w, b.h, bg) end
                local ink = hov and c.hoverInk or c.ink
                if b.icon then drawIcon(b.icon, b.ix, b.iy + dy, b.is, ink[1], ink[2], ink[3], 255) end
                drawText(b.label, L.btnFont, b.tx, b.ty + dy, ink[1], ink[2], ink[3], 255)
            end
        end
    end

    if s.from and not s.landed and L.fx then
        local e = OUT(span(t, 0, FLY))
        local x, y = L.fx + (L.cx - L.fx) * e, L.fy + (L.cy - L.fy) * e
        local gw, gh = L.fw + (L.cw - L.fw) * e, L.fh + (L.ch - L.fh) * e
        surface.SetAlphaMultiplier(base)
        local clip = panel and DisableClipping(true)
        drawCover(s, L, x, y, gw, gh, 1)
        if panel then DisableClipping(clip) end
    end
    surface.SetAlphaMultiplier(base)
end

function Launch.Hover(s, x, y)
    if not s or not s.msg or s.msgOutAt >= 0 or not s.L or not s.L.msg or not s.L.msg.btns then
        if s then s.hover = nil end
        return nil
    end
    for i, b in ipairs(s.L.msg.btns) do
        if x >= b.x and y >= b.y and x < b.x + b.w and y < b.y + b.h then
            s.hover = i
            return b.action
        end
    end
    s.hover = nil
end

local function backDefault()
    local frame = UG.Frame
    if not IsValid(frame) then return end
    if frame.ShowLobby then
        frame:ShowLobby()
    elseif frame.Navigate then
        frame:Navigate("lobby")
    end
end

function Launch.Action(s, action)
    if not s or s.ended or not s.mode or s.msgOutAt >= 0 or s.t - s.modeAt < 0.15 then return end
    if action == "retry" then
        Launch.Retry(s)
        if isfunction(s.onRetry) then s.onRetry(s) end
    elseif action == "act" then
        local act = s.msg and s.msg.act
        if act == "mvp" then
            local ply = LocalPlayer()
            if IsValid(ply) then ply:ConCommand("say !store") end
        elseif act == "cash" then
            local W = UG.Wallet
            if W and W.SetMode then W.SetMode("cash") end
            Launch.Retry(s)
            if isfunction(s.onRetry) then s.onRetry(s) end
        end
    elseif action == "back" then
        if isfunction(s.onBack) then s.onBack(s) else backDefault() end
    end
end

function Launch.Press(s, x, y)
    local action = Launch.Hover(s, x, y)
    if action then Launch.Action(s, action) end
end

function Launch.Cover(s, owner)
    if not s or s.ended or s.remote or s.manual or not IsValid(owner) then return end
    local o = s.overlay
    if IsValid(o) then
        if o:GetParent() ~= owner then
            o:SetParent(owner)
            o:SetMouseInputEnabled(s.handAt < 0)
        end
    else
        o = vgui.Create("UnifiedGambling.Launch", owner)
        o.Session = s
        s.overlay = o
    end
    o:SetZPos(32767)
    o:MoveToFront()
    o:SetPos(0, 0)
    o:SetSize(owner:GetSize())
    o:InvalidateLayout()
    return o
end

function Launch.FromHovered(root)
    local p = vgui.GetHoveredPanel()
    if not IsValid(p) or not IsValid(root) then return end
    for _ = 1, 3 do
        if not IsValid(p) then return end
        local w, h = p:GetSize()
        if w >= 60 and h >= 60 then break end
        p = p:GetParent()
    end
    if not IsValid(p) then return end
    local inside, cur = false, p
    while IsValid(cur) do
        if cur == root then inside = true break end
        cur = cur:GetParent()
    end
    local w, h = p:GetSize()
    if not inside or w < 60 or h < 60 or w / h < 0.5 or w / h > 1.25 then return end
    local x, y = p:LocalToScreen(0, 0)
    return {x = x, y = y, w = w, h = h}
end

local OVERLAY = {}

function OVERLAY:Init()
    self:SetMouseInputEnabled(true)
    self:SetKeyboardInputEnabled(false)
    self:SetZPos(32767)
end

function OVERLAY:Think()
    if self.Paint ~= OVERLAY.Paint then self.Paint = nil end
    local s = self.Session
    if not s or s.ended or s.done then
        self:Remove()
        return
    end
    local parent = self:GetParent()
    if IsValid(parent) then
        local w, h = parent:GetSize()
        if self:GetWide() ~= w or self:GetTall() ~= h then self:SetSize(w, h) end
    end
    Launch.Tick(s)
    if s.done then
        self:Remove()
        return
    end
    local action = Launch.Hover(s, self:CursorPos())
    local cursor = action and "hand" or "arrow"
    if self.Cursor ~= cursor then
        self.Cursor = cursor
        self:SetCursor(cursor)
    end
    local input = s.handAt < 0
    if self:IsMouseInputEnabled() ~= input then self:SetMouseInputEnabled(input) end
end

function OVERLAY:PerformLayout(w, h)
    if self.Session then Launch.Layout(self.Session, w, h, self) end
end

function OVERLAY:Paint(w, h)
    Launch.Paint(self.Session, w, h, self)
end

function OVERLAY:OnMousePressed(code)
    if code == MOUSE_LEFT and self.Session then Launch.Press(self.Session, self:CursorPos()) end
end

function OVERLAY:OnRemove()
    local s = self.Session
    if s and s.overlay == self and not s.done then s.overlay = nil end
end

vgui.Register("UnifiedGambling.Launch", OVERLAY, "Panel")

local LOADER = {}

function LOADER:SetData(data)
    self.GameId = data.gameId
    local frame = UG.Frame
    local s = self.Session or Launch.Begin(self.GameId, {from = Launch.FromHovered(frame)})
    self.Session = s
    s.onRetry = function() self:Restart() end
    Launch.Cover(s, self)
    self:Load()
end

function LOADER:Load()
    if self.Loading or not self.GameId then return end
    self.Loading = true
    local s = self.Session
    UG.Games.Create(self.GameId, self:GetParent(), function(panel, _, reason, message)
        if not IsValid(self) then
            if IsValid(panel) then panel:Remove() end
            return
        end
        self.Loading = false
        if not panel then
            if Launch.Locked(reason) then Launch.Lock(s, reason, message) else Launch.Fail(s, reason == "busy" and message or nil) end
            return
        end
        if s.mode == "fail" then Launch.Retry(s) end
        self:HandOff(panel)
    end)
end

function LOADER:Restart()
    if IsValid(self) and not self.Loading then self:Load() end
end

local function entryOf(frame, instance)
    local sidebar = IsValid(frame) and frame.Sidebar
    for _, entry in pairs(IsValid(sidebar) and sidebar.Panels or {}) do
        if entry.instance == instance then return entry end
    end
end

local function restart(s, frame, entry)
    if not IsValid(frame) or not entry or not IsValid(frame.Sidebar) then return end
    local old = entry.instance
    local loader = frame.Sidebar:GetBody():Add("UnifiedGambling.GameLoader")
    loader:Dock(FILL)
    loader.Data = entry.data
    loader.GameId = entry.data.gameId
    loader.Session = s
    s.onRetry = function() loader:Restart() end
    entry.instance = loader
    loader:SetVisible(not IsValid(old) or old:IsVisible())
    Launch.Cover(s, loader)
    if IsValid(old) then old:Remove() end
    loader:Load()
end

function LOADER:HandOff(panel)
    local frame = UG.Frame
    local entry = entryOf(frame, self)
    if not entry then
        panel:Remove()
        return
    end
    local s = self.Session
    panel:Dock(FILL)
    panel.Data = self.Data
    panel.MutinyLoadingGameId = self.GameId
    entry.instance = panel
    local visible = self:IsVisible()
    panel:SetVisible(visible)
    Launch.Cover(s, panel)
    s.onRetry = function() restart(s, frame, entry) end
    Launch.Bind(s, panel)
    self:Remove()
    if not visible then return end
    if panel.OnSwitchedTo then panel:OnSwitchedTo(panel.Data) end
    if frame.MutinyShrunk and panel.OnShrunk then panel:OnShrunk() end
end

function LOADER:OnSwitchedTo()
    local s = self.Session
    if s and s.mode and not self.Loading then
        Launch.Retry(s)
        self:Load()
    end
end

function LOADER:Paint()
end

vgui.Register("UnifiedGambling.GameLoader", LOADER, "DPanel")

local RELAY = [==[(function(w,d,T){if(w.__mtyLaunch&&w.__mtyLaunch.t===T)return;if(w.__mtyLaunch&&w.__mtyLaunch.timer)clearInterval(w.__mtyLaunch.timer);var R=w.__mtyLaunch={t:T},boot=null,seen=false,told=false,sent="",gone=0,done=false,start=Date.now(),alive=0;
function gm(k,a,b){try{var g=w.MutinyLaunchGM;if(g&&g[k])g[k](T,a,b)}catch(e){}}
function vis(b){if(!b||!b.parentNode||!d.documentElement.contains(b))return false;var s=w.getComputedStyle(b);return s.display!=="none"&&s.visibility!=="hidden"&&Number(s.opacity)>0}
function read(b){var v=b._mutinyLoadingDisplayV2,st=null;try{st=v&&v.getState?v.getState():null}catch(e){}var stage=st&&st.stage,p=-1,err=st?!!st.error:/mt-load-error/.test(b.className);if(st&&st.total>0&&st.downloaded!==null&&st.downloaded!==undefined)p=st.downloaded/st.total;else{var f=b.querySelector(".mt-load-fill"),bar=b.querySelector(".mt-load-bar");if(f&&bar&&!/indeterminate|error/.test(bar.className)){var x=parseFloat(f.style.width);if(x>=0&&x<=100)p=x/100}}if(!stage){var t=(b.querySelector(".mt-load-detail")||{}).textContent||"";stage=/scene/i.test(t)?"scene":"files"}return{s:stage==="scene"?"prepare":"load",p:p,e:err}}
function finish(fn){done=true;clearInterval(R.timer);var n=0,raf=w.requestAnimationFrame||function(f){return setTimeout(f,16)};(function f(){if(++n>2)return fn();raf(f)})()}
function tick(){if(done)return;if(!boot||!boot.parentNode){var b=d.querySelector(".mt-loading");if(b)boot=b}
if(!seen){if(boot&&vis(boot)){seen=true;gm("seen",1)}else if(!told&&Date.now()-start>1500){told=true;gm("seen",0)}}
if(!boot)return;var r=read(boot);if(r.e){done=true;clearInterval(R.timer);gm("fail");return}
var k=r.s+":"+(r.p<0?-1:Math.round(r.p*1000));if(k!==sent){sent=k;gm("stage",r.s,r.p)}
if(seen&&!vis(boot)){if(++gone>=2)finish(function(){gm("ready")})}else{gone=0;if(vis(boot)&&Date.now()-alive>=2000){alive=Date.now();gm("alive")}}}
w.MutinyLoadingHostToken=T;try{if(w.MutinyLoadingNotifyHost)w.MutinyLoadingNotifyHost(T)}catch(e){}
R.timer=setInterval(tick,100);tick()})(window,document,"__TOKEN__");]==]

local Host = {Version = 3}

local function gameIdOf(owner)
    if not IsValid(owner) then return end
    local game, data = owner.Game, owner.Data
    return owner.MutinyLoadingGameId
        or (istable(game) and isstring(game.id) and game.id)
        or (istable(data) and isstring(data.gameId) and data.gameId)
        or UI.LoadingGameId(owner)
end

local function hostSession(state)
    local s = state.session
    if Launch.Alive(s) and s.readyAt < 0 and s.html == state.html then return s end
    state.gameId = state.gameId or gameIdOf(state.owner)
    if not state.gameId then
        state.session = nil
        return
    end
    s = Launch.Claim(state.gameId, state.html)
    if not s then
        s = Launch.Begin(state.gameId, {})
        s.html = state.html
    end
    state.session = s
    if not s.onRetry then
        local owner, html = state.owner, state.html
        s.onRetry = function()
            if not IsValid(owner) or not IsValid(html) then return end
            if owner.Navigate then
                owner:Navigate()
            elseif owner.Reload then
                owner:Reload()
            elseif owner.StartDocument then
                owner:StartDocument()
            elseif state.url then
                html:OpenURL(state.url)
            end
        end
    end
    Launch.Cover(s, state.owner)
    state.cover = s.overlay
    return s
end

local function bind(state, html)
    local generation = state.generation
    local function live(token)
        return IsValid(html) and state.generation == generation and isstring(token) and token == state.token
    end
    local function validSize(n)
        return isnumber(n) and n > 1 and n <= 16384 and n == floor(n)
    end
    html:AddFunction("MutinyLoadingGM", "prepared", function(url, token, width, height)
        if not live(token) or not isstring(url) or not validSize(width) or not validSize(height) then return end
        html:Call("if(window.MutinyLoadingHostReleased)window.MutinyLoadingHostReleased(" .. string.format("%q", url) .. "," .. string.format("%q", token) .. "," .. width .. "," .. height .. ");")
        state.prepared = true
        if state.custom then return end
        if state.display == false then Launch.Ready(state.session) end
    end)
    html:AddFunction("MutinyLoadingGM", "visible", function(_, token)
        if live(token) and not state.custom then Launch.Ready(state.session) end
    end)
    html:AddFunction("MutinyLaunchGM", "seen", function(token, flag)
        if not live(token) or state.custom then return end
        state.display = flag == 1
        if not state.display and state.prepared then Launch.Ready(state.session) end
    end)
    html:AddFunction("MutinyLaunchGM", "stage", function(token, stage, p)
        if not live(token) or state.custom then return end
        if stage == "prepare" then Launch.Stage(state.session, "prepare") elseif stage == "load" then Launch.Stage(state.session, "load", isnumber(p) and p >= 0 and p or nil) end
    end)
    html:AddFunction("MutinyLaunchGM", "ready", function(token)
        if live(token) and not state.custom then Launch.Ready(state.session) end
    end)
    html:AddFunction("MutinyLaunchGM", "fail", function(token)
        if live(token) and not state.custom then Launch.Fail(state.session) end
    end)
    html:AddFunction("MutinyLaunchGM", "alive", function(token)
        if live(token) then Launch.Activity(state.session) end
    end)
end

local function events(state, html)
    if html.OnBeginLoadingDocument ~= state.beginWrapper then state.beginOwner = html.OnBeginLoadingDocument end
    if html.OnDocumentReady ~= state.readyWrapper then state.readyOwner = html.OnDocumentReady end
    local priorBegin, priorReady = state.beginOwner, state.readyOwner
    state.beginWrapper = function(panel, ...)
        if priorBegin then priorBegin(panel, ...) end
        Launch.Activity(state.session)
        bind(state, html)
    end
    state.readyWrapper = function(panel, ...)
        if priorReady then priorReady(panel, ...) end
        if UG.Audio then UG.Audio.Push(panel) end
        bind(state, html)
        if state.token then
            Launch.Stage(state.session, "load")
            panel:Call((RELAY:gsub("__TOKEN__", function() return state.token end)))
        end
    end
    html.OnBeginLoadingDocument, html.OnDocumentReady = state.beginWrapper, state.readyWrapper
end

function Host.Attach(owner, html)
    if not IsValid(owner) or not IsValid(html) then return end
    if UG.Audio then UG.Audio.Attach(owner, html) end
    local state = html.MutinyLoadingHostV2
    if istable(state) then return state end
    state = {launch = true, owner = owner, html = html, gameId = gameIdOf(owner), generation = 0}
    html.MutinyLoadingHostV2 = state
    local openOwner = html.OpenURL
    html.OpenURL = function(panel, url, ...)
        local audio = UG.Audio
        if audio and audio.PrepareURL then url = audio.PrepareURL(url) or url end
        state.generation = state.generation + 1
        state.url = url
        state.token = tostring(state.generation) .. ":" .. tostring(SysTime())
        state.display, state.prepared = nil, nil
        Launch.Activity(hostSession(state))
        events(state, html)
        bind(state, html)
        return openOwner(panel, url, ...)
    end
    events(state, html)
    bind(state, html)
    return state
end

local function sessionOf(html, gameId)
    local state = IsValid(html) and html.MutinyLoadingHostV2
    local s = istable(state) and state.launch and state.session
    if s then return s end
    return gameId and Pending[gameId] or nil
end

function Host.Stage(html, key, frac)
    Launch.Stage(sessionOf(html), key, frac)
end

function Host.Ready(html)
    Launch.Ready(sessionOf(html))
end

function Host.Fail(html, why, gameId)
    Launch.Fail(sessionOf(html, gameId), why)
end

Launch.Host = Host
MutinyWebLoadingHost = Host

return Launch

