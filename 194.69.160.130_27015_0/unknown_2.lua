-- oink.industries
-- lua source: mutiny/jblacklist.player
local MUI = MutinyUI
local S, F, Fit, Wrap, Hover = MUI.M, MUI.MenuFont, MUI.Fit, MUI.Wrap, MUI.Hover

local IsValid, ipairs, pairs, tostring, tonumber, isfunction, isstring, istable = IsValid, ipairs, pairs, tostring, tonumber, isfunction, isstring, istable
local math, string, table, draw, surface, net, os, util, timer, input, gui = math, string, table, draw, surface, net, os, util, timer, input, gui
local LEFT_A, RIGHT_A, CENTER_A, TOP_A, BOTTOM_A = TEXT_ALIGN_LEFT, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP, TEXT_ALIGN_BOTTOM

jBlacklist.VGui = jBlacklist.VGui or {}

local K = jBlacklist.Kit or {}
jBlacklist.Kit = K

local M = {}

local C = {
    Text = Color(220, 220, 220),
    Bright = Color(255, 255, 255),
    Second = Color(180, 180, 180),
    Muted = Color(150, 150, 150),
    Faint = Color(105, 105, 105),
    Holder = Color(120, 120, 120),
    Row = Color(49, 49, 49),
    Input = Color(26, 26, 28),
    Accent = Color(158, 53, 210),
    AccentHover = Color(172, 74, 224),
    Green = Color(46, 204, 113),
    Amber = Color(240, 180, 60),
    Red = Color(230, 58, 64),
}
K.C = C

K.Kinds = {
    primary = { C.Accent, C.AccentHover, C.Bright },
    secondary = MUI.Kinds.secondary,
    well = MUI.Kinds.well,
    danger = MUI.Kinds.danger,
    disabled = { Color(45, 45, 45), Color(45, 45, 45), Color(112, 112, 112) },
}

local BUTTON = { kinds = K.Kinds, menu = true, fit = true }

K.S, K.F, K.Fit, K.Wrap, K.Hover = S, F, Fit, Wrap, Hover

local SIZES = { 13, 14, 15, 16, 17, 18, 20, 22, 24, 26 }

function K.Fonts()
    for i = 1, #SIZES do F(SIZES[i]) end
end

hook.Add("OnScreenSizeChanged", "jBlacklist.Kit", function() K.Fonts() end)

local WASH = Color(255, 255, 255, 0)

function K.Wash(a)
    WASH.a = 9 * a
    return WASH
end

function K.Can(key)
    local lp = LocalPlayer()
    if not IsValid(lp) then return false end
    local ok, v = pcall(jBlacklist.Configuration.GetUsergroupConfigValue, lp, key)
    return ok and v or false
end

function K.Owner()
    local lp = LocalPlayer()
    return IsValid(lp) and lp:SteamID64() == jBlacklist.Owner
end

function K.Limit()
    local v = tonumber(K.Can("ISSUEMAXLENGTH"))
    if v and v > 0 then return math.floor(v * 60) end
end

K.Stack = K.Stack or {}

function K.Push(p)
    local st = K.Stack
    for i = #st, 1, -1 do
        if not IsValid(st[i]) then table.remove(st, i) end
    end
    st[#st + 1] = p
end

function K.Top()
    local st = K.Stack
    for i = #st, 1, -1 do
        local p = st[i]
        if IsValid(p) and p:IsVisible() then return p end
    end
end

function K.Esc(p)
    local esc = input.IsKeyDown(KEY_ESCAPE)
    local fire = esc and not p.EscHeld and K.Top() == p
    p.EscHeld = esc
    if fire and gui.IsGameUIVisible() then gui.HideGameUI() end
    return fire
end

function K.CloseAll()
    for _, p in ipairs(K.Stack) do
        if IsValid(p) then p:Remove() end
    end
    K.Stack = {}
end

local function paintTop(s, w, h)
    XeninUI:DrawRoundedBoxEx(S(6), 0, 0, w, h, XeninUI.Theme.Primary, true, true, false, false)
end

local function paintClose(btn, w, h)
    draw.RoundedBox(S(6), 0, 0, w, h, ColorAlpha(XeninUI.Theme.Red, btn.Alpha or 0))
    surface.SetDrawColor(btn.CloseButton)
    surface.SetMaterial(XeninUI.Materials.CloseButton)
    local inset = math.floor(h * 0.3)
    surface.DrawTexturedRect(inset, inset, w - inset * 2, h - inset * 2)
end

local WINDOW = {}

function WINDOW:Init()
    K.Fonts()
    self.title:SetFont(F(26))
    self.top.Paint = paintTop
    self.closeBtn.Paint = paintClose
    self.EscHeld = input.IsKeyDown(KEY_ESCAPE)
    self.JBLKit = true
    K.Push(self)
end

function WINDOW:PerformLayout(w, h)
    self.BaseClass.PerformLayout(self, w, h)
    local top = S(40)
    self.top:SetTall(top)
    self.closeBtn:SetWide(top)
    self.title:DockMargin(S(14), 0, 0, 0)
    if self.OnLayout then self:OnLayout(w, h) end
end

function WINDOW:Think()
    if K.Esc(self) then
        self:Remove()
        return
    end
    if self.JBLOwner ~= nil and not IsValid(self.JBLOwner) then
        self:Remove()
        return
    end
    if self.OnThink then self:OnThink() end
end

function WINDOW:OnKeyCodePressed(code)
    if (code == KEY_ENTER or code == KEY_PAD_ENTER) and self.OnEnter then
        self:OnEnter()
        return true
    end
end

function WINDOW:OnRemove()
    if self.OnClose then self:OnClose() end
end

vgui.Register("jBlacklist.Window", WINDOW, "XeninUI.Frame")

function K.Window(o)
    local f = vgui.Create("jBlacklist.Window")
    local w = math.min(o.w, ScrW() - S(24))
    local h = math.min(o.h, ScrH() - S(24))
    f:SetSize(w, h)
    f:SetTitle(o.title or "")
    f.MutinyKey = "jBlacklist." .. (o.key or "Window")
    if o.dialog then
        f.MutinyNoResize = true
        f.MutinyNoPiP = true
    end
    if o.min then f.MutinyMinSize = { math.min(o.min[1], w), math.min(o.min[2], h) } end
    f.JBLOwner = o.owner
    f:Center()
    f:MakePopup()
    f:SetAlpha(0)
    f:AlphaTo(255, 0.15, 0)
    return f
end

function K.Body(parent, l, t, r, b)
    local body = vgui.Create("Panel", parent)
    body:Dock(FILL)
    body:DockPadding(S(l or 16), S(t or 14), S(r or 16), S(b or 16))
    return body
end

local function paintCard(s, w, h)
    draw.RoundedBox(S(8), 0, 0, w, h, XeninUI.Theme.Navbar)
end

function K.Card(parent)
    local p = vgui.Create("Panel", parent)
    p.Paint = paintCard
    return p
end

local function paintHead(s, w, h)
    draw.SimpleText(s.Text, F(16), 0, h / 2, C.Text, LEFT_A, CENTER_A)
    local r, col = s.Right, nil
    if isfunction(r) then r, col = r(s) end
    if r and r ~= "" then draw.SimpleText(r, F(14), w, h / 2, col or C.Muted, RIGHT_A, CENTER_A) end
end

function K.Head(parent, text, right)
    local p = vgui.Create("Panel", parent)
    p:Dock(TOP)
    p:SetTall(S(26))
    p:DockMargin(0, 0, 0, S(8))
    p.Text, p.Right = text, right
    p.Paint = paintHead
    return p
end

function K.Text(parent, text, size, col)
    local p = vgui.Create("Panel", parent)
    p.Text, p.Size, p.Col = text or "", size or 16, col or C.Text
    p.Paint = function(s, w, h)
        if s.WrapW ~= w or s.WrapText ~= s.Text then
            s.WrapW, s.WrapText = w, s.Text
            s.Lines = Wrap(s.Text, F(s.Size), w)
        end
        local lh = S(s.Size + 6)
        local col = isfunction(s.Col) and s.Col() or s.Col
        for i, line in ipairs(s.Lines) do
            if i * lh > h + S(4) then break end
            draw.SimpleText(line, F(s.Size), 0, (i - 1) * lh, col, LEFT_A, TOP_A)
        end
    end
    return p
end

function K.Entry(parent, placeholder, max)
    local e = vgui.Create("XeninUI.TextEntry", parent)
    e:SetBackgroundColor(C.Input)
    e:SetRounded(S(6))
    e:SetPlaceholder(placeholder or "")
    e:SetTextColor(C.Text)
    e:SetPlaceholderColor(C.Holder)
    e:SetFont(F(15))
    e.textentry:DockMargin(S(12), S(6), S(12), S(6))
    if max then
        e.textentry.AllowInput = function(te) return #(te:GetText() or "") >= max end
    end
    return e
end

function K.OnType(e, fn)
    e.textentry.OnChange = function(te) fn(te:GetText() or "") end
end

function K.OnEnter(e, fn)
    e.textentry.OnEnter = function(te) fn(te:GetText() or "") end
end

function K.Button(parent, label, kind, onClick)
    return MUI.Button(parent, label, kind, onClick, BUTTON)
end

function K.Live(btn, fn)
    btn.Think = function(s)
        local label, kind = fn(s)
        if label and s.Label ~= label then s.Label = label end
        if kind and s.Kind ~= kind then s:SetKind(kind) end
    end
end

function K.Scroll(parent)
    return vgui.Create("XeninUI.ScrollPanel", parent)
end

function K.Avatar(parent, size, who)
    local av = vgui.Create("XeninUI.Avatar", parent)
    av:SetVertices(90)
    av:SetSize(size, size)
    av:SetMouseInputEnabled(false)
    K.SetAvatar(av, who, size)
    return av
end

function K.SetAvatar(av, who, size)
    local res = (size or av:GetWide()) > 48 and 184 or 64
    if isentity(who) and IsValid(who) then
        av:SetPlayer(who, res)
    elseif isstring(who) and #who == 17 then
        av:SetSteamID(who, res)
    end
end

function K.Toast(text, kind)
    if XeninUI.PushNotify then
        XeninUI:PushNotify(text, kind or "success", 3)
    else
        notification.AddLegacy(text, NOTIFY_GENERIC, 3)
    end
end

function K.Copy(text, what)
    SetClipboardText(tostring(text or ""))
    K.Toast((what or "Text") .. " copied")
    surface.PlaySound("garrysmod/ui_click.wav")
end

local function segment(x1, y1, x2, y2, t)
    local dx, dy = x2 - x1, y2 - y1
    local len = math.sqrt(dx * dx + dy * dy)
    if len <= 0 then return nil end
    local nx, ny = -dy / len * (t / 2), dx / len * (t / 2)
    return { { x = x1 - nx, y = y1 - ny }, { x = x2 - nx, y = y2 - ny }, { x = x2 + nx, y = y2 + ny }, { x = x1 + nx, y = y1 + ny } }
end

function K.Chevron(cx, cy, size, dir, col)
    surface.SetDrawColor(col.r, col.g, col.b, col.a or 255)
    draw.NoTexture()
    local hw, hh = size * 0.28, size * 0.5
    local t = math.max(2, math.Round(size * 0.18))
    local tip, back = cx + hw * dir, cx - hw * dir
    local a = segment(back, cy - hh, tip, cy, t)
    local b = segment(tip, cy, back, cy + hh, t)
    if dir < 0 then
        a = segment(tip, cy, back, cy - hh, t)
        b = segment(back, cy + hh, tip, cy, t)
    end
    if a then surface.DrawPoly(a) end
    if b then surface.DrawPoly(b) end
end

function K.Cross(cx, cy, size, col)
    surface.SetDrawColor(col.r, col.g, col.b, col.a or 255)
    draw.NoTexture()
    local h = size / 2
    local t = math.max(2, math.Round(size * 0.2))
    local a = segment(cx - h, cy - h, cx + h, cy + h, t)
    local b = segment(cx - h, cy + h, cx + h, cy - h, t)
    if a then surface.DrawPoly(a) end
    if b then surface.DrawPoly(b) end
end

function K.Lines(text, size, w)
    return math.max(1, #Wrap(text or "", F(size), w))
end

function K.Caret(cx, cy, size, col)
    surface.SetDrawColor(col.r, col.g, col.b, col.a or 255)
    draw.NoTexture()
    local hw, hh = size * 0.5, size * 0.26
    local t = math.max(2, math.Round(size * 0.18))
    local a = segment(cx - hw, cy - hh, cx, cy + hh, t)
    local b = segment(cx, cy + hh, cx + hw, cy - hh, t)
    if a then surface.DrawPoly(a) end
    if b then surface.DrawPoly(b) end
end

function K.Dots(cx, cy, size, col)
    local r = math.max(2, math.Round(size * 0.12))
    local gap = math.Round(size * 0.34)
    for i = -1, 1 do
        draw.RoundedBox(r, math.Round(cx + i * gap - r), math.Round(cy - r), r * 2, r * 2, col)
    end
end

function K.Spin(x, y, size)
    XeninUI:DrawLoadingCircle(x, y, size, C.Accent)
end

K.Names = K.Names or {}

function K.To64(sid)
    if not isstring(sid) or sid == "" or sid == "CONSOLE" then return nil end
    local s = util.SteamIDTo64(sid)
    if not s or s == "0" then return nil end
    return s
end

function K.SteamID(text)
    text = string.Trim(tostring(text or ""))
    local up = string.upper(text)
    if string.match(up, "^STEAM_%d:[01]:%d+$") then return up end
    if string.match(text, "^7656119%d+$") and #text == 17 then
        local sid = util.SteamIDFrom64(text)
        if sid and sid ~= "STEAM_0:0:0" then return sid end
    end
end

function K.Name(sid, cb)
    if sid == "CONSOLE" then return cb("Console") end
    if not isstring(sid) or sid == "" then return cb("Unknown player") end
    local ply = player.GetBySteamID(sid)
    if IsValid(ply) then
        K.Names[sid] = ply:Nick()
        return cb(K.Names[sid])
    end
    if K.Names[sid] then return cb(K.Names[sid]) end
    local id64 = K.To64(sid)
    if not id64 then return cb(sid) end
    steamworks.RequestPlayerInfo(id64, function(name)
        if isstring(name) and name ~= "" and name ~= "[unknown]" and name ~= "< blank >" then K.Names[sid] = name end
        cb(K.Names[sid] or sid)
    end)
end

local GROUPS = { TEAM = { "Jobs", "Job" }, TOOL = { "Tools", "Tool" }, DARKRP = { "DarkRP", "DarkRP" }, CINEMA = { "Cinema", "Cinema" } }

function K.TypeParts(t)
    t = tostring(t or "")
    local tag, rest = string.match(t, "^%[([^%]]+)%]%s*(.-)$")
    if tag and rest ~= "" then
        rest = string.gsub(rest, "_", " ")
        local g = GROUPS[string.upper(tag)]
        if g then return g[1], rest, g[2] end
        return tag, rest, tag
    end
    return "General", t, nil
end

function K.TypeLabel(t)
    local _, name, single = K.TypeParts(t)
    if single then return single .. ": " .. name end
    return name
end

function K.Describe(t)
    local reg = jBlacklist.RegistredBlacklists and jBlacklist.RegistredBlacklists[t]
    if not reg or not isfunction(reg.GetDescription) then return nil end
    local ok, d = pcall(reg.GetDescription)
    if ok and isstring(d) and d ~= "" then return d end
end

function K.Short(s)
    s = math.max(0, math.floor(s))
    local d = math.floor(s / 86400)
    local h = math.floor(s % 86400 / 3600)
    local m = math.floor(s % 3600 / 60)
    if d >= 365 then
        local y, rd = math.floor(d / 365), d % 365
        return rd > 0 and (y .. "y " .. rd .. "d") or (y .. "y")
    end
    if d > 0 then return h > 0 and (d .. "d " .. h .. "h") or (d .. "d") end
    if h > 0 then return m > 0 and (h .. "h " .. m .. "m") or (h .. "h") end
    if m > 0 then return m .. "m" end
    return s .. "s"
end

K.Units = {
    { "year", 31556926 }, { "month", 2629743 }, { "week", 604800 }, { "day", 86400 }, { "hour", 3600 }, { "minute", 60 }, { "second", 1 },
}

function K.Long(s)
    if s == -1 then return "Permanent" end
    s = math.max(0, math.floor(s))
    if s == 0 then return "0 minutes" end
    for _, u in ipairs(K.Units) do
        if s >= u[2] and s % u[2] == 0 then
            local n = s / u[2]
            return n .. " " .. u[1] .. (n == 1 and "" or "s")
        end
    end
    return K.Short(s)
end

function K.Date(t)
    return os.date("%d %b", tonumber(t) or 0)
end

function K.DateTime(t)
    return os.date("%d %b %Y, %H:%M", tonumber(t) or 0)
end

function K.Status(r)
    if r.time == -1 then return "Permanent", C.Amber end
    local left = r.time - os.time()
    if left <= 0 then return "Expired", C.Faint end
    return K.Short(left) .. " left", C.Green
end

function K.MakeRow(id, v)
    local sid64 = v.STEAMID64
    local sid = v.STEAMID
    if not sid then
        sid = (isstring(sid64) and #sid64 == 17) and util.SteamIDFrom64(sid64) or ""
    end
    if sid == "STEAM_0:0:0" then sid = "" end
    if not sid64 or sid64 == "" or sid64 == "0" then sid64 = K.To64(sid) end
    local r = {
        id = tonumber(id) or 0,
        sid = sid,
        sid64 = sid64,
        type = tostring(v.TYPE or ""),
        reason = tostring(v.REASON or ""),
        time = tonumber(v.TIME) or 0,
        date = tonumber(v.DATE) or 0,
        updated = tonumber(v.LASTUPDATE) or tonumber(v.DATE) or 0,
        admin = isstring(v.ADMIN) and v.ADMIN or "CONSOLE",
    }
    r.name = K.Names[sid] or (sid ~= "" and sid or "Unknown player")
    r.adminName = r.admin == "CONSOLE" and "Console" or (K.Names[r.admin] or r.admin)
    return r
end

function K.Resolve(r, done)
    K.Name(r.sid, function(n)
        r.name = n
        if done then done(r) end
    end)
    K.Name(r.admin, function(n)
        r.adminName = n
        if done then done(r) end
    end)
end

K.Outbox = K.Outbox or { order = {}, fns = {}, next = 0 }

function K.Flush()
    local ob = K.Outbox
    local wait = ob.next - RealTime()
    if wait > 0 then
        timer.Create("jBlacklist.Outbox", wait + 0.02, 1, K.Flush)
        return
    end
    local key = table.remove(ob.order, 1)
    if not key then return end
    local fn = ob.fns[key]
    ob.fns[key] = nil
    ob.next = RealTime() + 0.6
    if fn then
        local ok, err = pcall(fn)
        if not ok then ErrorNoHalt("[jBlacklist] " .. tostring(err) .. "\n") end
    end
    if #ob.order > 0 then timer.Create("jBlacklist.Outbox", 0.62, 1, K.Flush) end
end

function K.Send(key, fn)
    local ob = K.Outbox
    if not ob.fns[key] then ob.order[#ob.order + 1] = key end
    ob.fns[key] = fn
    K.Flush()
end

function K.Sync(list, cache, items, keyOf, make, update)
    local seen = {}
    for i, it in ipairs(items) do
        local k = keyOf(it)
        local p = cache[k]
        if not IsValid(p) then
            p = make(it)
            cache[k] = p
        elseif update then
            update(p, it)
        end
        p:SetZPos(i)
        seen[k] = true
    end
    for k, p in pairs(cache) do
        if not seen[k] then
            if IsValid(p) then p:Remove() end
            cache[k] = nil
        end
    end
    list:GetCanvas():InvalidateLayout()
end

local function rowFit(p, w)
    local r, o = p.Row, p.Opts
    local left = o.who and S(58) or S(16)
    local right = S(196) + (o.menu and S(38) or 0)
    local room = math.max(S(80), w - left - right)
    p.FitW = w
    p.Left = left
    p.L1 = Fit(o.who and r.name or K.TypeLabel(r.type), F(16), room)
    surface.SetFont(F(13))
    p.L2a = "#" .. r.id
    p.L2aW = surface.GetTextSize(p.L2a) + S(10)
    local rest = math.max(S(20), room - p.L2aW)
    local reason = r.reason ~= "" and r.reason or "No reason given"
    if o.who then
        p.L2b = Fit(K.TypeLabel(r.type), F(13), math.floor(rest * 0.45))
        surface.SetFont(F(13))
        p.L2bW = surface.GetTextSize(p.L2b) + S(10)
        p.L2c = Fit(reason, F(13), rest - p.L2bW)
    else
        p.L2b, p.L2bW = nil, 0
        p.L2c = Fit(reason, F(13), rest)
    end
    p.By = Fit("by " .. (r.adminName or r.admin) .. ", " .. K.Date(r.date), F(13), right - S(24))
end

local ROW = {}

function ROW:Init()
    self:SetText("")
    self:SetCursor("hand")
    self.StatusAt = -1
end

function ROW:Setup(r, opts)
    self.Opts = opts or {}
    if self.Opts.who then
        self.Avatar = K.Avatar(self, S(34), r.sid64)
    end
    if self.Opts.menu then
        local b = vgui.Create("DButton", self)
        b:SetText("")
        b:SetCursor("hand")
        b.Paint = function(s, w, h)
            local A = Hover(s, s:IsHovered(), 14)
            if A > 0.01 then draw.RoundedBox(S(6), 0, 0, w, h, K.Wash(A * 2)) end
            K.Dots(w / 2, h / 2, S(16), s:IsHovered() and C.Text or C.Muted)
        end
        b.DoClick = function()
            local x, y = b:LocalToScreen(0, b:GetTall())
            self.Opts.menu(self.Row, x, y)
        end
        self.Dots = b
    end
    self:SetRow(r)
end

function ROW:SetRow(r)
    local old = self.Row
    self.Row = r
    r.Panel = self
    self.Dirty = true
    self.StatusAt = -1
    if self.Avatar and (not old or old.sid64 ~= r.sid64) then K.SetAvatar(self.Avatar, r.sid64, S(34)) end
end

function ROW:PerformLayout(w, h)
    if self.Avatar then self.Avatar:SetPos(S(14), math.floor((h - S(34)) / 2)) end
    if self.Dots then
        self.Dots:SetSize(S(30), S(30))
        self.Dots:SetPos(w - S(30) - S(10), math.floor((h - S(30)) / 2))
    end
end

function ROW:Paint(w, h)
    local A = Hover(self, self:IsHovered() or self:IsChildHovered(), 12)
    draw.RoundedBox(S(6), 0, 0, w, h, C.Row)
    if self.FitW ~= w or self.Dirty then
        self.Dirty = nil
        rowFit(self, w)
    end
    local now = os.time()
    if self.StatusAt ~= now then
        self.StatusAt = now
        self.StatusText, self.StatusCol = K.Status(self.Row)
    end
    local x, top, bottom = self.Left, h / 2 - S(9), h / 2 + S(10)
    draw.SimpleText(self.L1, F(16), x, top, C.Text, LEFT_A, CENTER_A)
    draw.SimpleText(self.L2a, F(13), x, bottom, C.Faint, LEFT_A, CENTER_A)
    local x2 = x + self.L2aW
    if self.L2b then
        draw.SimpleText(self.L2b, F(13), x2, bottom, C.Second, LEFT_A, CENTER_A)
        x2 = x2 + self.L2bW
    end
    draw.SimpleText(self.L2c, F(13), x2, bottom, C.Muted, LEFT_A, CENTER_A)
    local rx = w - S(16) - (self.Opts.menu and S(40) or 0)
    draw.SimpleText(self.StatusText, F(15), rx, top, self.StatusCol, RIGHT_A, CENTER_A)
    draw.SimpleText(self.By, F(13), rx, bottom, C.Muted, RIGHT_A, CENTER_A)
    if A > 0.01 then draw.RoundedBox(S(6), 0, 0, w, h, K.Wash(A)) end
end

function ROW:DoClick()
    if self.Opts.open then self.Opts.open(self.Row) end
end

function ROW:DoRightClick()
    if self.Opts.menu then self.Opts.menu(self.Row, gui.MouseX(), gui.MouseY()) end
end

vgui.Register("jBlacklist.Row", ROW, "DButton")

function K.BlacklistRow(list, r, opts)
    local p = vgui.Create("jBlacklist.Row")
    list:Add(p)
    p:Dock(TOP)
    p:SetTall(S(58))
    p:DockMargin(0, 0, S(6), S(6))
    p:Setup(r, opts)
    return p
end

function K.Overlay(list, state, empty)
    list.PaintOver = function(s, w, h)
        if state.loading and (not state.rows or #state.rows == 0 or state.clear) then
            K.Spin(w / 2, h / 2 - S(10), S(34))
            draw.SimpleText("Loading", F(14), w / 2, h / 2 + S(22), C.Muted, CENTER_A, CENTER_A)
            return
        end
        if state.failed and (not state.rows or #state.rows == 0) then
            draw.SimpleText("Could not load", F(18), w / 2, h / 2 - S(10), C.Muted, CENTER_A, CENTER_A)
            draw.SimpleText("Switch page or reopen to try again", F(14), w / 2, h / 2 + S(14), C.Faint, CENTER_A, CENTER_A)
            return
        end
        local text = empty(s)
        if text then draw.SimpleText(text, F(18), w / 2, h / 2, C.Muted, CENTER_A, CENTER_A) end
    end
end

function K.Prompt(o)
    K.Fonts()
    local w = S(460)
    local lines = o.text and K.Lines(o.text, 15, w - S(60)) or 0
    local textH = lines * S(21)
    local cardH = S(12) + (o.text and (textH + S(10)) or 0) + S(40) + S(28) + S(4)
    local h = S(40) + S(14) + cardH + S(14) + S(40) + S(16)
    local f = K.Window({ title = o.title or "", w = w, h = h, key = "Prompt", dialog = true, owner = o.owner })
    local body = K.Body(f)
    local bar = vgui.Create("Panel", body)
    bar:Dock(BOTTOM)
    bar:SetTall(S(40))
    local card = K.Card(body)
    card:Dock(TOP)
    card:SetTall(cardH)
    card:DockPadding(S(14), S(12), S(14), S(4))
    if o.text then
        local text = K.Text(card, o.text, 15, C.Second)
        text:Dock(TOP)
        text:SetTall(textH)
        text:DockMargin(0, 0, 0, S(10))
    end
    local entry = K.Entry(card, o.placeholder or "", o.max)
    local err = vgui.Create("Panel", card)
    local function go()
        if not IsValid(f) then return end
        local t = string.Trim(entry:GetText() or "")
        local bad = o.validate and o.validate(t)
        if bad then
            err.Err = bad
            surface.PlaySound("buttons/button10.wav")
            return
        end
        f:Remove()
        o.onConfirm(t)
    end
    local cancel = K.Button(bar, "Cancel", "secondary", function() f:Remove() end)
    cancel:Dock(LEFT)
    cancel:SetWide(S(130))
    local yes = K.Button(bar, o.confirm or "Confirm", "primary", go)
    yes:Dock(FILL)
    yes:DockMargin(S(8), 0, 0, 0)
    entry:Dock(TOP)
    entry:SetTall(S(40))
    err:Dock(TOP)
    err:SetTall(S(28))
    err.Paint = function(s, w2, h2)
        if s.Err then
            draw.SimpleText(s.Err, F(14), 0, h2 / 2, C.Red, LEFT_A, CENTER_A)
        elseif o.hint then
            draw.SimpleText(o.hint, F(13), 0, h2 / 2, C.Faint, LEFT_A, CENTER_A)
        end
    end
    if o.numeric then entry.textentry:SetNumeric(true) end
    if o.value ~= nil then entry:SetText(tostring(o.value)) end
    K.OnEnter(entry, go)
    K.OnType(entry, function() err.Err = nil end)
    f.OnEnter = go
    timer.Simple(0, function()
        if IsValid(entry) then
            entry.textentry:RequestFocus()
            entry.textentry:SelectAllText(true)
        end
    end)
    return f
end

function K.Pager(parent, get, onPage)
    local p = vgui.Create("Panel", parent)
    p:SetWide(S(236))
    local function at()
        local cur, max = get()
        return cur or 1, math.max(1, max or 1)
    end
    local prev = K.Button(p, "", "secondary", function()
        local cur = at()
        if cur > 1 then onPage(cur - 1) end
    end)
    prev:Dock(LEFT)
    prev:SetWide(S(36))
    prev.PaintOver = function(s, w, h) K.Chevron(w / 2, h / 2, S(13), -1, s.TextCol or C.Text) end
    K.Live(prev, function()
        local cur = at()
        return nil, cur > 1 and "secondary" or "disabled"
    end)
    local nxt = K.Button(p, "", "secondary", function()
        local cur, max = at()
        if cur < max then onPage(cur + 1) end
    end)
    nxt:Dock(RIGHT)
    nxt:SetWide(S(36))
    nxt.PaintOver = function(s, w, h) K.Chevron(w / 2, h / 2, S(13), 1, s.TextCol or C.Text) end
    K.Live(nxt, function()
        local cur, max = at()
        return nil, cur < max and "secondary" or "disabled"
    end)
    local mid = K.Button(p, "", "well", function()
        local cur, max = at()
        if max <= 1 then return end
        K.Prompt({
            title = "Go to page",
            text = "Pages 1 to " .. max,
            placeholder = "Page number",
            value = cur,
            numeric = true,
            confirm = "Go",
            owner = parent,
            validate = function(t)
                local n = tonumber(t)
                if not n or n < 1 or n > max then return "Pick a page from 1 to " .. max end
            end,
            onConfirm = function(t) onPage(math.floor(tonumber(t))) end,
        })
    end)
    mid:Dock(FILL)
    mid:DockMargin(S(6), 0, S(6), 0)
    K.Live(mid, function()
        local cur, max = at()
        return "Page " .. cur .. " of " .. max, max > 1 and "well" or "disabled"
    end)
    return p
end

local function fact(parent, title, value, col)
    local p = vgui.Create("Panel", parent)
    p.Title, p.Value, p.Col = title, value, col
    p.Paint = function(s, w, h)
        draw.RoundedBox(S(6), 0, 0, w, h, C.Row)
        draw.SimpleText(s.Title, F(13), S(14), S(11), C.Muted, LEFT_A, TOP_A)
        local v = isfunction(s.Value) and s.Value() or s.Value
        if s.FitFor ~= v or s.FitW ~= w then
            s.FitFor, s.FitW = v, w
            s.Fitted = Fit(v, F(17), w - S(28))
        end
        local col = isfunction(s.Col) and s.Col() or s.Col
        draw.SimpleText(s.Fitted, F(17), S(14), S(30), col or C.Text, LEFT_A, TOP_A)
    end
    return p
end

local function block(parent, title, text)
    local p = vgui.Create("Panel", parent)
    p.Title, p.Body = title, text
    p.Paint = function(s, w, h)
        draw.RoundedBox(S(6), 0, 0, w, h, XeninUI.Theme.Navbar)
        draw.SimpleText(s.Title, F(13), S(14), S(11), C.Muted, LEFT_A, TOP_A)
        local body = isfunction(s.Body) and s.Body() or s.Body
        if s.WrapW ~= w or s.WrapFor ~= body then
            s.WrapW, s.WrapFor = w, body
            s.Lines = Wrap(body, F(15), w - S(28))
        end
        local lh = S(20)
        local max = math.max(1, math.floor((h - S(36)) / lh))
        for i, line in ipairs(s.Lines) do
            if i > max then break end
            if i == max and #s.Lines > max then line = Fit(line .. " ...", F(15), w - S(28)) end
            draw.SimpleText(line, F(15), S(14), S(32) + (i - 1) * lh, C.Text, LEFT_A, TOP_A)
        end
    end
    return p
end

local function grid(parent, cells, cols, cellH, gap)
    local g = vgui.Create("Panel", parent)
    local rows = math.ceil(#cells / cols)
    g:SetTall(rows * cellH + (rows - 1) * gap)
    for _, c in ipairs(cells) do c:SetParent(g) end
    g.PerformLayout = function(s, w, h)
        local cw = math.floor((w - gap * (cols - 1)) / cols)
        for i, c in ipairs(cells) do
            local col, row = (i - 1) % cols, math.floor((i - 1) / cols)
            c:SetPos(col * (cw + gap), row * (cellH + gap))
            c:SetSize(col == cols - 1 and (w - col * (cw + gap)) or cw, cellH)
        end
    end
    return g
end

local function person(parent, r)
    local p = vgui.Create("DButton", parent)
    p:SetText("")
    p:SetCursor("hand")
    p.Row = r
    local av = K.Avatar(p, S(48), r.sid64)
    p.PerformLayout = function(s, w, h)
        av:SetPos(S(14), math.floor((h - S(48)) / 2))
        s.FitName = Fit(s.Row.name, F(20), w - S(76) - S(110))
        s.FitId = Fit(s.Row.sid ~= "" and s.Row.sid or "No SteamID", F(13), w - S(76) - S(110))
    end
    p.Paint = function(s, w, h)
        local A = Hover(s, s:IsHovered(), 12)
        draw.RoundedBox(S(6), 0, 0, w, h, C.Row)
        if s.NameFor ~= s.Row.name then
            s.NameFor = s.Row.name
            s:InvalidateLayout()
        end
        draw.SimpleText(s.FitName or "", F(20), S(76), h / 2 - S(10), C.Text, LEFT_A, CENTER_A)
        draw.SimpleText(s.FitId or "", F(13), S(76), h / 2 + S(13), C.Faint, LEFT_A, CENTER_A)
        local online = s.Row.sid ~= "" and IsValid(player.GetBySteamID(s.Row.sid))
        draw.SimpleText(online and "Online" or "Offline", F(13), w - S(14), h / 2, online and C.Green or C.Faint, RIGHT_A, CENTER_A)
        if A > 0.01 then draw.RoundedBox(S(6), 0, 0, w, h, K.Wash(A)) end
    end
    p.DoClick = function(s)
        if s.Row.sid ~= "" then K.Copy(s.Row.sid, "SteamID") end
    end
    p:SetTooltip("Click to copy the SteamID")
    return p
end

local function fillDetails(f)
    local r = f.Row
    local body = f.Body
    body:Clear()
    local bar = vgui.Create("Panel", body)
    bar:Dock(BOTTOM)
    bar:SetTall(S(40))
    bar:DockMargin(0, S(12), 0, 0)
    local acts = f.Actions or {}
    for i = #acts, 1, -1 do
        local a = acts[i]
        if a.side == "right" then
            local b = K.Button(bar, a.label, a.kind or "secondary", function() a.fn(f.Row, f) end)
            if a.red then
                b.TextCol = C.Red
                b:SetTextColor(C.Red)
            end
            b:Dock(RIGHT)
            b:SetWide(S(a.wide or 120))
            b:DockMargin(S(8), 0, 0, 0)
        end
    end
    for _, a in ipairs(acts) do
        if a.side ~= "right" then
            local b = K.Button(bar, a.label, a.kind or "secondary", function() a.fn(f.Row, f) end)
            b:Dock(LEFT)
            b:SetWide(S(a.wide or 136))
            b:DockMargin(0, 0, S(8), 0)
        end
    end
    local who = person(body, r)
    who:Dock(TOP)
    who:SetTall(S(72))
    who:DockMargin(0, 0, 0, S(10))
    local cells = {
        fact(body, "Restriction", K.TypeLabel(r.type)),
        fact(body, "Status", function() return (K.Status(f.Row)) end, function() local _, c = K.Status(f.Row) return c end),
        fact(body, "Given", K.DateTime(r.date)),
        fact(body, "Ends", r.time == -1 and "Never" or K.DateTime(r.time)),
        fact(body, "Given by", function() return f.Row.adminName or f.Row.admin end),
        fact(body, "Last change", K.DateTime(r.updated)),
    }
    local g = grid(body, cells, 2, S(62), S(8))
    g:Dock(TOP)
    g:DockMargin(0, 0, 0, S(10))
    local desc = K.Describe(r.type)
    if desc then
        local d = block(body, "What it blocks", desc)
        d:Dock(TOP)
        d:SetTall(S(76))
        d:DockMargin(0, 0, 0, S(10))
    end
    local reason = block(body, "Reason", r.reason ~= "" and r.reason or "No reason given")
    reason:Dock(FILL)
end

function K.Details(r, opts)
    opts = opts or {}
    local f = K.DetailsFrame
    if not IsValid(f) then
        f = K.Window({ title = "Blacklist #" .. r.id, w = S(640), h = S(620), key = "Details", dialog = true, owner = opts.owner })
        f.Body = K.Body(f)
        K.DetailsFrame = f
    else
        f:SetTitle("Blacklist #" .. r.id)
        f:MoveToFront()
    end
    f.Row = r
    f.Actions = opts.actions
    fillDetails(f)
    K.Resolve(r)
    return f
end

function K.UpdateDetails(rows)
    local f = K.DetailsFrame
    if not IsValid(f) or not f.Row then return end
    for _, r in ipairs(rows) do
        if r.id == f.Row.id then
            if r.reason ~= f.Row.reason or r.time ~= f.Row.time or r.updated ~= f.Row.updated then
                f.Row = r
                fillDetails(f)
            end
            return
        end
    end
end

function K.DropDetails(id)
    local f = K.DetailsFrame
    if IsValid(f) and f.Row and f.Row.id == id then f:Remove() end
end

local OV = K.OV or {}
K.OV = OV

local function ovRequest(page)
    OV.loading, OV.failed, OV.started = true, false, RealTime()
    K.Send("personal", function()
        net.Start("jBlacklist_RequestPersonalBlacklists")
        net.WriteUInt(math.Clamp(math.floor(page), 1, 200), 8)
        net.SendToServer()
        OV.started = RealTime()
    end)
end

local function ovOpen(r)
    K.Details(r, {
        owner = OV.frame,
        actions = {
            { label = "Copy reason", fn = function(row) K.Copy(row.reason, "Reason") end },
        },
    })
end

local function ovFill()
    local f = OV.frame
    if not IsValid(f) then return end
    f.Cache = f.Cache or {}
    K.Sync(f.List, f.Cache, OV.rows, function(r) return r.id end, function(r)
        return K.BlacklistRow(f.List, r, { open = ovOpen })
    end, function(p, r) p:SetRow(r) end)
end

function K.OpenOverview()
    if IsValid(OV.frame) then OV.frame:Remove() end
    local w, h = MUI.MenuFrame(860, 620)
    local f = K.Window({ title = "Your blacklists", w = w, h = h, key = "Overview", min = { S(620), S(440) } })
    OV.frame = f
    OV.rows, OV.page, OV.max, OV.total, OV.common = {}, 1, 1, 0, ""
    local body = K.Body(f)
    local head = vgui.Create("Panel", body)
    head:Dock(TOP)
    head:SetTall(S(70))
    head:DockMargin(0, 0, 0, S(12))
    head.Paint = function(s, w2, h2)
        draw.RoundedBox(S(8), 0, 0, w2, h2, XeninUI.Theme.Navbar)
        local x = S(18)
        draw.SimpleText("Total", F(13), x, S(14), C.Muted, LEFT_A, TOP_A)
        draw.SimpleText(OV.loading and OV.total == 0 and "-" or tostring(OV.total), F(24), x, h2 - S(14), C.Text, LEFT_A, BOTTOM_A)
        x = x + S(130)
        draw.SimpleText("Most common", F(13), x, S(14), C.Muted, LEFT_A, TOP_A)
        local common = OV.common ~= "" and K.TypeLabel(OV.common) or "None"
        if s.CommonFor ~= common or s.CommonW ~= w2 then
            s.CommonFor, s.CommonW = common, w2
            s.Common = Fit(common, F(20), w2 - x - S(18))
        end
        draw.SimpleText(s.Common, F(20), x, h2 - S(15), C.Text, LEFT_A, BOTTOM_A)
    end
    local card = K.Card(body)
    card:Dock(FILL)
    card:DockPadding(S(12), S(12), S(6), S(12))
    local foot = vgui.Create("Panel", card)
    foot:Dock(BOTTOM)
    foot:SetTall(S(36))
    foot:DockMargin(0, S(10), S(6), 0)
    foot.Paint = function(s, w2, h2)
        draw.SimpleText("Newest first", F(14), S(4), h2 / 2, C.Muted, LEFT_A, CENTER_A)
    end
    local pager = K.Pager(foot, function() return OV.page, OV.max end, function(p)
        OV.clear = true
        ovRequest(p)
    end)
    pager:Dock(RIGHT)
    local list = K.Scroll(card)
    list:Dock(FILL)
    f.List = list
    K.Overlay(list, OV, function()
        if #OV.rows == 0 then return "You have no blacklists" end
    end)
    f.OnThink = function()
        if OV.loading and RealTime() - (OV.started or 0) > 8 then
            OV.loading, OV.failed = false, true
        end
    end
    f.OnClose = function(s)
        if OV.frame == s then OV.frame = nil end
    end
    ovRequest(1)
    return f
end

net.Receive("jBlacklist_SendPersonalBlacklists", function()
    local data = net.ReadTable()
    local page = net.ReadInt(8)
    local total = net.ReadUInt(15)
    local common = net.ReadString()
    if not IsValid(OV.frame) then return end
    OV.loading, OV.failed, OV.clear = false, false, false
    OV.page, OV.total, OV.common = math.max(1, page), total, common
    OV.max = math.max(1, math.ceil(total / 20))
    if total > 0 and table.Count(data) == 0 and OV.page > 1 then
        ovRequest(OV.max)
        return
    end
    local rows = {}
    local lp = LocalPlayer()
    for id, v in pairs(data) do
        local r = K.MakeRow(id, v)
        r.sid, r.sid64, r.name = lp:SteamID(), lp:SteamID64(), lp:Nick()
        rows[#rows + 1] = r
    end
    table.sort(rows, function(a, b) return a.id > b.id end)
    OV.rows = rows
    for _, r in ipairs(rows) do
        K.Name(r.admin, function(n)
            r.adminName = n
            if IsValid(r.Panel) then r.Panel.Dirty = true end
        end)
    end
    ovFill()
    K.UpdateDetails(rows)
end)

net.Receive("jBlacklist_DataChange", function()
    local targets = net.ReadTable()
    hook.Run("jBlacklist_DataChange", targets)
end)

net.Receive("jBlacklist_StopLoading", function()
    hook.Run("jBlacklist_StopLoading")
end)

hook.Add("jBlacklist_DataChange", "jBlacklist.Overview", function(targets)
    if not IsValid(OV.frame) or not istable(targets) then return end
    if not table.HasValue(targets, LocalPlayer():SteamID()) then return end
    timer.Create("jBlacklist.OverviewRefresh", 0.6, 1, function()
        if IsValid(OV.frame) then ovRequest(OV.page) end
    end)
end)

hook.Add("jBlacklist_StopLoading", "jBlacklist.Overview", function()
    if OV.loading then
        OV.loading = false
        OV.failed = #(OV.rows or {}) == 0
    end
end)

for _, name in ipairs({ "jBlacklist_Manage_Update", "jBlacklist_Overview_Update" }) do hook.Remove("jBlacklist_DataChange", name) end
for _, name in ipairs({ "jBlacklist_Manage_StopLoading", "jBlacklist_Overview_StopLoading", "jBlacklist_Details_StopLoading" }) do hook.Remove("jBlacklist_StopLoading", name) end

local function staff(fn, ...)
    local args, n = { ... }, select("#", ...)
    MutinyDelivery.Require("jblacklist.staff", function(mod)
        if istable(mod) and isfunction(mod[fn]) then mod[fn](unpack(args, 1, n)) end
    end)
end

local function denied()
    jBlacklist.Notify(JBLACKLIST_NOTIFYENUM_CHAT, jBlacklist.LoadedLanguage["INFO_NOTAUTHORIZED"])
end

function jBlacklist.VGui.OpenMenu(tab)
    if not K.Can("ACCESSADMINMENU") then return denied() end
    staff("OpenAdmin", tab)
end

function jBlacklist.VGui.OpenOverview()
    K.OpenOverview()
end

function jBlacklist.VGui.ConfigAddon(cfg)
    if not istable(cfg) then return end
    if not (K.Can("CANCONFIG") or K.Owner()) then return denied() end
    staff("OpenConfig", cfg)
end

function jBlacklist.VGui.OpenSetup()
    if not K.Owner() then return denied() end
    staff("OpenSetup")
end

function jBlacklist.VGui.BlacklistDetails(sid, id)
    staff("DetailsById", sid, id, false)
end

function jBlacklist.VGui.ModifyBlacklist(sid, id)
    staff("DetailsById", sid, id, true)
end

concommand.Add("jblacklist_openadmin", function() jBlacklist.VGui.OpenMenu() end)
concommand.Add("jblacklist_openoverview", function() jBlacklist.VGui.OpenOverview() end)
concommand.Add("jblacklist_setup", function() jBlacklist.VGui.OpenSetup() end)
concommand.Add("jblacklist_config", function()
    K.Send("config-open", function()
        net.Start("jBlacklist_OpenConfigurator")
        net.SendToServer()
    end)
end)

net.Receive("jBlacklist_OpenConfigurator", function()
    local cfg = { Config = net.ReadTable(), Usergroups = net.ReadTable() }
    jBlacklist.VGui.ConfigAddon(cfg)
end)

local legacy = jBlacklist.UI or {}
jBlacklist.UI = legacy

function legacy.Confirm(title, message, onYes, yesText, noText)
    K.Fonts()
    local lines = K.Lines(message or "", 15, S(460) - S(32))
    local f = K.Window({ title = title or "Confirm", w = S(460), h = S(40) + S(14) + lines * S(21) + S(18) + S(40) + S(16), key = "Confirm", dialog = true })
    local body = K.Body(f)
    local bar = vgui.Create("Panel", body)
    bar:Dock(BOTTOM)
    bar:SetTall(S(40))
    local function go()
        if not IsValid(f) then return end
        f:Remove()
        if onYes then onYes() end
    end
    local no = K.Button(bar, noText or "Cancel", "secondary", function() f:Remove() end)
    no:Dock(LEFT)
    no:SetWide(S(130))
    local yes = K.Button(bar, yesText or "Confirm", "primary", go)
    yes:Dock(FILL)
    yes:DockMargin(S(8), 0, 0, 0)
    local text = K.Text(body, message or "", 15, C.Second)
    text:Dock(FILL)
    f.OnEnter = go
    return f
end

function legacy.TextPrompt(opts)
    opts = opts or {}
    return K.Prompt({
        title = opts.title,
        text = opts.desc,
        value = opts.default,
        numeric = opts.numeric,
        confirm = opts.confirmText,
        onConfirm = function(t) if opts.onConfirm then opts.onConfirm(t) end end,
    })
end

for _, key in ipairs({ "AdminFrame", "Overview" }) do
    local old = jBlacklist.VGui[key]
    if IsValid(old) and not old.JBLKit then old:Remove() end
end

K.Fonts()

function M.Unload()
    K.CloseAll()
end

return M

