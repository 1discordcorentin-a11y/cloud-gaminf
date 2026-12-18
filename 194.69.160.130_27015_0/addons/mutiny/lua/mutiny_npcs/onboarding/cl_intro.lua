-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_npcs/onboarding/cl_intro.lua
MutinyIntro = MutinyIntro or {}
MutinyIntro.EyeFov = MutinyIntro.EyeFov or 90

local SHOTS = {
	{ pos = Vector(5000, -1999, 114), ang = Angle(13.8, 180, 0), move = Vector(0, 240, 0), pan = 3, time = 8 },
	{ pos = Vector(1000, -500, 114), ang = Angle(13.8, 270, 0), move = Vector(-240, 0, 0), pan = 3, time = 8 },
	{ pos = Vector(-1222, -1977, 114), ang = Angle(13.8, 135, 0), move = Vector(-169, -169, 0), pan = -3, time = 8 },
	{ pos = Vector(3177, 1377, 4), ang = Angle(8.3, 225, 0), move = Vector(-169, 169, 0), pan = 3, time = 8 },
	{ pos = Vector(4639, 1190, 114), ang = Angle(13.8, 90, 0), move = Vector(240, 0, 0), pan = 3, time = 8 },
	{ pos = Vector(477, 3222, 114), ang = Angle(13.8, 135, 0), move = Vector(-169, -169, 0), pan = -3, time = 8 },
}

local FOV = 66
local FOV_PUSH = 3
local FADE_IN = 1.2
local UI_DELAY = 0.45
local STAGGER = 0.1
local SPAWN_HOLD = 0.75
local BLACKOUT = 0.7
local HOLD = 0.35
local SKY = 2.4
local SKY_FADE = 0.5
local SKY_START = 12000
local SKY_SPIN = 40
local SKY_POW = 1.6
local DROP = 0.5
local DROP_FOV = 100
local PUNCH = 18
local SETTLE = 0.4
local LOGO_ID = "mutiny_logo"

local NAME = "MUTINY"
local LABEL = "Play"
local WORD = "Spawning"
local BOLD, MEDIUM = "Montserrat Bold", "Montserrat Medium"
local CELL = 1.379
local ASCENT = 1109 / 1379
local MAX_FONT = 255
local NAME_EM = 9 * 0.67 / 0.7
local LABEL_EM = 2.15 * 0.731 / 0.7
local WORD_EM = 2.2 * 0.723 / 0.7
local NAME_LSB = 0.083
local NAME_INK = 4.105
local NAME_SPAN = 37.476
local NAME_COL = 37.7
local LETTERS = string.Explode("", NAME)
local PLAY_TRI = { 0.22, 0.1, 0.9, 0.5, 0.22, 0.9 }

local INK_R, INK_G, INK_B = 245, 243, 239
local BG_R, BG_G, BG_B = 158, 53, 210
local HOVER_R, HOVER_G, HOVER_B = 182, 85, 234

local gradUp = Material("gui/gradient_up")
local gradDown = Material("gui/gradient_down")

local Ease = MutinyUI.Ease
local exp, max, min, floor = math.exp, math.max, math.min, math.floor

local function Bezier(x1, y1, x2, y2)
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

local OUT, IN = Bezier(0.2, 0.8, 0.2, 1), Bezier(0.45, 0, 0.85, 0.55)

local function Span(t, at, dur)
	local v = (t - at) / dur
	return v < 0 and 0 or v > 1 and 1 or v
end

local function Round(v)
	return floor(v + 0.5)
end

local function Approach(cur, target, dt, tau)
	return cur + (target - cur) * (1 - exp(-dt / tau))
end

local fonts = {}

local function Font(face, em, blur)
	local size = min(MAX_FONT, Round(em * CELL))
	local name = "MutinyIntro." .. face .. "." .. size .. "." .. blur
	if not fonts[name] then
		surface.CreateFont(name, { font = face, size = size, weight = face == BOLD and 700 or 500, blursize = blur, extended = true })
		fonts[name] = true
	end
	return name, size
end

local fill = Color(255, 255, 255, 255)

local function Smooth(t)
	t = math.Clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

local function Open(s)
	local sweep = util.TraceLine({ start = s.pos, endpos = s.pos + s.move, mask = MASK_SOLID })
	if not sweep or sweep.StartSolid then return false end

	local near = 0
	for hy = -2, 2 do
		for vy = -1, 1 do
			local a = Angle(s.ang.p + vy * 14, s.ang.y + hy * 14, 0)
			local tr = util.TraceLine({ start = s.pos, endpos = s.pos + a:Forward() * 160, mask = MASK_SOLID })
			if tr and tr.Hit then near = near + 1 end
		end
	end

	return near < 3
end

local PANEL = {}

function PANEL:Init()
	self.Phase = "intro"
	self.Start = RealTime()
	self.UIAt = self.Start + UI_DELAY
	self.Target, self.Shown, self.Hover, self.Press, self.PIn = 0, 0, 0, 0, 0
	self.View = { x = 0, y = 0, drawviewmodel = false, drawmonitors = false, drawhud = false, dopostprocess = false }
	self.SkyView = { x = 0, y = 0, drawviewmodel = false, drawmonitors = false, drawhud = false, dopostprocess = false, znear = 4, zfar = 24576, ortho = { left = 0, right = 0, top = 0, bottom = 0 } }
	self.Tri = { { x = 0, y = 0, u = 0, v = 0 }, { x = 0, y = 0, u = 0, v = 0 }, { x = 0, y = 0, u = 0, v = 0 } }
	self.PressMatrix = Matrix()
	self.PressMove = Vector(0, 0, 0)
	self.PressScale = Vector(1, 1, 1)

	self.Shots = {}
	for i = 1, #SHOTS do
		if Open(SHOTS[i]) then
			self.Shots[#self.Shots + 1] = SHOTS[i]
		end
	end
	if #self.Shots == 0 then
		self.Shots = SHOTS
	end

	self.Loop = 0
	for i = 1, #self.Shots do
		self.Loop = self.Loop + self.Shots[i].time
	end

	self:SetSize(ScrW(), ScrH())
	self:SetZPos(32767)
	self:MakePopup()

	self.Button = vgui.Create("DButton", self)
	self.Button:SetText("")
	self.Button:SetCursor("hand")
	self.Button:SetKeyboardInputEnabled(false)
	self.Button:SetVisible(false)
	self.Button.Paint = function() end
	self.Button.DoClick = function()
		self:Play()
	end

	self:InvalidateLayout(true)

	MutinyHUD.Icon(LOGO_ID)
	input.SetCursorPos(ScrW() * 0.5, ScrH() * 0.5)
end

function PANEL:Shot(elapsed)
	local t = elapsed % self.Loop
	for i = 1, #self.Shots do
		local s = self.Shots[i]
		if t < s.time then
			local f = t / s.time
			return s.pos + s.move * f, Angle(s.ang.p, s.ang.y + s.pan * f, 0), FOV - FOV_PUSH * f
		end
		t = t - s.time
	end
	local s = self.Shots[1]
	return s.pos, s.ang, FOV
end

function PANEL:PerformLayout(w, h)
	local u = h / 100
	self.U = u

	local nameFont, nameSize = Font(BOLD, NAME_EM * u, 0)
	local labelFont, labelSize = Font(BOLD, LABEL_EM * u, 0)
	local wordFont, wordSize = Font(MEDIUM, WORD_EM * u, 0)
	self.NameFont, self.LabelFont, self.WordFont = nameFont, labelFont, wordFont
	self.NameShadow = Font(BOLD, NAME_EM * u, max(1, Round(1.32 * u)))
	self.WordShadow = Font(MEDIUM, WORD_EM * u, max(1, Round(0.59 * u)))

	local nameEm = nameSize / CELL
	local track = max(0, (NAME_SPAN * u - NAME_INK * nameEm) / (#LETTERS - 1))
	local offsets = self.NameOffsets or {}
	self.NameOffsets = offsets
	surface.SetFont(nameFont)
	local pen = 0
	for i = 1, #LETTERS do
		offsets[i] = pen
		pen = pen + surface.GetTextSize(LETTERS[i]) + track
	end
	surface.SetFont(labelFont)
	local labelW = surface.GetTextSize(LABEL)

	local inset = 0.27 * u - NAME_LSB * nameEm
	local colW = NAME_COL * u
	local icon, gap = 2.1 * u, 1.05 * u
	local content = icon + gap + labelW
	local bw, bh = Round(max(16 * u, content + 5.7 * u)), Round(6.4 * u)
	local groupW = 24 * u + max(colW, bw)
	local cy = h * 0.48
	local gx = (w - groupW) * 0.5

	self.LogoSize = Round(20 * u)
	self.LogoCX, self.LogoCY = gx + 10 * u, cy
	self.ColX = Round(gx + 24 * u)
	self.ColW = Round(colW)
	self.NameX = self.ColX + inset
	self.NameY = Round(cy - 1.52 * u - Round(nameSize * ASCENT))
	self.NameDrop = Round(0.3 * u)

	self.SlotY = Round(cy + 2.5 * u)
	self.BtnW, self.BtnH, self.BtnR = bw, bh, Round(1.6 * u)
	local cx = 2.6 * u + (bw - 5.7 * u - content) * 0.5
	self.IconX, self.IconY, self.IconS = cx + icon * 12 / 124, (bh - icon) * 0.5 + icon * 12 / 124, icon * 100 / 124
	self.LabelX = Round(cx + icon + gap)
	self.LabelY = Round(4.03 * u - Round(labelSize * ASCENT))

	self.BarY = Round(self.SlotY + 1.25 * u)
	self.BarH = max(3, Round(0.55 * u))
	self.WordY = Round(self.BarY + self.BarH + 3.147 * u - Round(wordSize * ASCENT))
	self.WordDrop = max(1, Round(0.15 * u))

	if IsValid(self.Button) then
		self.Button:SetPos(self.ColX, self.SlotY)
		self.Button:SetSize(bw, bh)
	end
end

function PANEL:Spawned(now)
	local ply = LocalPlayer()
	if not IsValid(ply) or not ply:Alive() or ply:GetObserverMode() ~= OBS_MODE_NONE then
		self.SettledAt = nil
		return false
	end

	local pos = ply:GetPos()
	if not self.LastPos or pos:DistToSqr(self.LastPos) > 64 then
		self.LastPos = pos
		self.SettledAt = now
		return false
	end

	return now - self.SettledAt >= SPAWN_HOLD
end

function PANEL:Title(now)
	local dt = self.TitleAt and now - self.TitleAt or 0
	dt = dt < 0 and 0 or dt > 0.1 and 0.1 or dt
	self.TitleAt = now

	local t = now - self.UIAt
	local ready = self.ReadyAt ~= nil and now >= self.ReadyAt
	local readyT = self.ReadyAt and self.ReadyAt - self.UIAt

	if not self.Slot and t >= 0.22 then
		if ready then
			self.Slot, self.SlotAt = "play", max(0.22, readyT)
		elseif t >= 0.6 then
			self.Slot, self.SlotAt = "meter", 0.6
		end
	end

	if self.Slot == "meter" then
		if ready and not self.SwapT then self.SwapT = max(readyT + 0.32, self.SlotAt + 0.6) end
		local target = ready and 1 or 0.86 * (1 - exp(-max(0, t - self.SlotAt) / 1.4))
		if target > self.Target then self.Target = target end
		self.Shown = Approach(self.Shown, self.Target, dt, ready and 0.08 or 0.2)
	end

	local p = 0
	if self.Slot == "play" then
		p = OUT(Span(t, self.SlotAt, 0.44))
	elseif self.SwapT then
		p = OUT(Span(t, self.SwapT + 0.1, 0.36))
	end
	self.PIn = self.OutT and 0 or p

	local button = self.Button
	local live = self.Phase == "intro" and self.PIn > 0.6
	if button:IsVisible() ~= live then button:SetVisible(live) end
	self.Hover = Approach(self.Hover, live and button:IsHovered() and 1 or 0, dt, 0.05)
	self.Press = Approach(self.Press, live and button:IsDown() and 1 or 0, dt, 0.035)
end

function PANEL:Think()
	if self.Phase == "intro" and not IsValid(self.Button) then
		self:Remove()
		return
	end

	if not self.U then
		self:InvalidateLayout(true)
		if not self.U then return end
	end

	if self:GetWide() ~= ScrW() or self:GetTall() ~= ScrH() then
		self:SetSize(ScrW(), ScrH())
	end

	local now = RealTime()
	local phase = self.Phase

	if phase == "intro" then
		self:MoveToFront()
		if not self.ReadyAt and self:Spawned(now) then
			self.ReadyAt = max(now, self.UIAt + STAGGER * 2)
		end
		self:Title(now)
	elseif phase == "blackout" then
		self:MoveToFront()
		self:Title(now)
		if now - self.PlayAt >= BLACKOUT + HOLD then
			self:Sky()
		end
	elseif phase == "sky" then
		if now - self.SkyAt >= SKY then
			self.Phase = "drop"
			self.DropAt = now
		end
	elseif phase == "drop" then
		if now - self.DropAt >= DROP then
			self.Phase = "settle"
			self.SettleAt = now
		end
	elseif phase == "settle" then
		if now - self.SettleAt >= SETTLE then
			self:Remove()
		end
	end
end

function PANEL:OnKeyCodePressed(code)
	if code == KEY_ENTER or code == KEY_PAD_ENTER or code == KEY_SPACE then self:Play() end
end

local function Text(text, font, x, y, r, g, b, a)
	surface.SetFont(font)
	surface.SetTextColor(r, g, b, a)
	surface.SetTextPos(x, y)
	surface.DrawText(text)
end

local function Letters(offsets, font, x, y, r, g, b, a)
	surface.SetFont(font)
	surface.SetTextColor(r, g, b, a)
	for i = 1, #LETTERS do
		surface.SetTextPos(Round(x + offsets[i]), y)
		surface.DrawText(LETTERS[i])
	end
end

function PANEL:DrawLogo(u, t, hLogo, now)
	local a = OUT(Span(t, 0.04, 0.36)) * (1 - hLogo)
	if a <= 0.002 then return end

	local mat = MutinyHUD.Icon(LOGO_ID)
	if not mat then return end
	self.LogoAt = self.LogoAt or now
	a = min(a, OUT(Span(now - self.LogoAt, 0, 0.36)))

	local size = Round(self.LogoSize * (0.92 + 0.08 * OUT(Span(t, 0, 0.56))) * (1 - 0.035 * hLogo))
	local cx, cy = self.LogoCX - 1.2 * u * hLogo, self.LogoCY
	local x, y = Round(cx - size * 0.5), Round(cy - size * 0.5)

	fill.r, fill.g, fill.b, fill.a = 0, 0, 0, 20 * a
	for i = 1, 3 do
		local s = Round(size + i * 1.2 * u)
		draw.RoundedBox(s * 0.5, Round(cx - s * 0.5), Round(cy - s * 0.5 + 1.4 * u + 0.3 * i * u), s, s, fill)
	end

	surface.SetMaterial(mat)
	surface.SetDrawColor(255, 255, 255, 255 * a)
	surface.DrawTexturedRect(x, y, size, size)
end

function PANEL:DrawMeter(u, t, hOut)
	local mIn = OUT(Span(t, self.SlotAt, 0.44))
	local mOut = self.SwapT and Span(t, self.SwapT, 0.18) or 0
	local a = mIn * (1 - mOut) * (1 - hOut)
	if a <= 0.002 then return end

	local x = Round(self.ColX + (1 - mIn) * 1.8 * u - hOut * 1.4 * u)
	local y, bw, bh = self.BarY, self.ColW, self.BarH
	local r = floor(bh * 0.5)

	fill.r, fill.g, fill.b, fill.a = 255, 255, 255, 46 * a
	draw.RoundedBox(r, x, y, bw, bh, fill)

	local fw = Round(self.Shown * bw)
	if fw >= bh then
		fill.r, fill.g, fill.b, fill.a = HOVER_R, HOVER_G, HOVER_B, 255 * a
		draw.RoundedBox(r, x, y, fw, bh, fill)
	elseif fw >= 1 then
		surface.SetDrawColor(HOVER_R, HOVER_G, HOVER_B, 255 * a)
		surface.DrawRect(x, y + 1, fw, bh - 2)
	end

	Text(WORD, self.WordShadow, x, self.WordY + self.WordDrop, 0, 0, 0, 115 * a)
	Text(WORD, self.WordFont, x, self.WordY, INK_R, INK_G, INK_B, 209 * a)
end

function PANEL:DrawPlay(u, t, hOut)
	local a, dx, dy = 0, 0, 0
	if self.Slot == "play" then
		local e = OUT(Span(t, self.SlotAt, 0.44))
		a, dx = e, (1 - e) * 1.8 * u
	elseif self.SwapT then
		local e = OUT(Span(t, self.SwapT + 0.1, 0.36))
		a, dy = e, (1 - e) * 0.8 * u
	end
	a = a * (1 - hOut)
	if a <= 0.002 then return end

	local x, y = Round(self.ColX + dx - hOut * 1.4 * u), Round(self.SlotY + dy)
	local w, h = self.BtnW, self.BtnH
	local press = self.Press
	local scaled = press > 0.002
	if scaled then
		local m, v, s = self.PressMatrix, self.PressMove, self.PressScale
		local k = 1 - 0.03 * press
		m:Identity()
		v.x, v.y = x + w * 0.5, y + h * 0.5
		m:Translate(v)
		s.x, s.y = k, k
		m:Scale(s)
		v.x, v.y = -v.x, -v.y
		m:Translate(v)
		cam.PushModelMatrix(m, true)
	end

	local hv = self.Hover
	fill.r, fill.g, fill.b, fill.a = BG_R + (HOVER_R - BG_R) * hv, BG_G + (HOVER_G - BG_G) * hv, BG_B + (HOVER_B - BG_B) * hv, 255 * a
	draw.RoundedBox(self.BtnR, x, y, w, h, fill)

	local ix, iy, is = x + self.IconX, y + self.IconY, self.IconS
	local UI = UnifiedGambling and UnifiedGambling.UI
	if UI and UI.DrawGameIcon then
		fill.r, fill.g, fill.b, fill.a = 255, 255, 255, 255 * a
		UI.DrawGameIcon("hub_play", Round(ix), Round(iy), Round(is), nil, fill)
	else
		local tri = self.Tri
		for i = 1, 3 do
			tri[i].x, tri[i].y = ix + PLAY_TRI[i * 2 - 1] * is, iy + PLAY_TRI[i * 2] * is
		end
		draw.NoTexture()
		surface.SetDrawColor(255, 255, 255, 255 * a)
		surface.DrawPoly(tri)
	end

	Text(LABEL, self.LabelFont, x + self.LabelX, y + self.LabelY, 255, 255, 255, 255 * a)

	if scaled then cam.PopModelMatrix() end
end

function PANEL:DrawTitle(now)
	local t = now - self.UIAt
	if t <= 0 then return end

	local u = self.U
	local out = self.OutT and t - self.OutT or -1
	local hOut = out >= 0 and IN(Span(out, 0.04, 0.24)) or 0
	local hLogo = out >= 0 and IN(Span(out, 0.08, 0.28)) or 0

	self:DrawLogo(u, t, hLogo, now)

	local nIn = OUT(Span(t, 0.16, 0.44))
	local na = nIn * (1 - hOut)
	if na > 0.002 then
		local x = self.NameX + (1 - nIn) * 1.8 * u - hOut * 1.4 * u
		Letters(self.NameOffsets, self.NameShadow, x, self.NameY + self.NameDrop, 0, 0, 0, 77 * na)
		Letters(self.NameOffsets, self.NameFont, x, self.NameY, INK_R, INK_G, INK_B, 255 * na)
	end

	if self.Slot == "meter" then self:DrawMeter(u, t, hOut) end
	self:DrawPlay(u, t, hOut)
end

function PANEL:Scene(pos, ang, fov, w, h)
	local view = self.View
	view.origin, view.angles, view.fov, view.w, view.h = pos, ang, fov, w, h

	local clip = DisableClipping(true)
	local ok = pcall(render.RenderView, view)
	DisableClipping(clip)

	if not ok then
		surface.SetDrawColor(0, 0, 0, 255)
		surface.DrawRect(0, 0, w, h)
	end
end

function PANEL:Ortho(cx, cy, half, yaw, w, h)
	local view = self.SkyView
	local halfTall = half * h / w
	view.origin = Vector(cx, cy, self.Top + 8)
	view.angles = Angle(90, yaw, 0)
	view.w, view.h = w, h
	view.ortho.left, view.ortho.right, view.ortho.top, view.ortho.bottom = -half, half, -halfTall, halfTall

	surface.SetDrawColor(14, 16, 20, 255)
	surface.DrawRect(0, 0, w, h)

	MutinyIntro.Rendering = true
	local clip = DisableClipping(true)
	pcall(render.RenderView, view)
	DisableClipping(clip)
	MutinyIntro.Rendering = false
end

function PANEL:Black(w, h, amount)
	if amount <= 0 then return end
	surface.SetDrawColor(0, 0, 0, 255 * min(amount, 1))
	surface.DrawRect(0, 0, w, h)
end

function PANEL:Cover(now)
	local phase = self.Phase
	if phase == "intro" then return 1 - Ease((now - self.Start) / FADE_IN) end
	if phase == "blackout" then return (now - self.PlayAt) / BLACKOUT end
	if phase == "sky" then return 1 - Ease((now - self.SkyAt) / SKY_FADE) end
	return 0
end

function PANEL:Paint(w, h)
	local now = RealTime()
	local phase = self.Phase

	if phase == "settle" then return end

	local ply = LocalPlayer()

	if phase == "sky" then
		local pos, yaw = ply:GetPos(), ply:EyeAngles().y
		local f = math.Clamp((now - self.SkyAt) / SKY, 0, 1) ^ SKY_POW
		local half = SKY_START * (self.SkyEnd / SKY_START) ^ f
		self:Ortho(pos.x, pos.y, half, yaw + SKY_SPIN * (1 - f), w, h)
		self:Black(w, h, self:Cover(now))
		return
	end

	if phase == "drop" then
		local eye, eyeAng = ply:EyePos(), ply:EyeAngles()
		local t = math.Clamp((now - self.DropAt) / DROP, 0, 1)
		local f = t * t * t
		local z = self.Top + (eye.z - self.Top) * f
		local g = Smooth((f - 0.55) / 0.45)
		self.NearEye = z - eye.z < 48
		self:Scene(Vector(eye.x, eye.y, z), Angle(89 + math.NormalizeAngle(eyeAng.p - 89) * g, eyeAng.y, 0), Lerp(f, DROP_FOV, MutinyIntro.EyeFov + PUNCH), w, h)
		return
	end

	local elapsed = now - self.Start
	local pos, ang, fov = self:Shot(elapsed)
	self:Scene(pos, ang, fov, w, h)

	surface.SetDrawColor(0, 0, 0, 70)
	surface.DrawRect(0, 0, w, h)
	surface.SetDrawColor(0, 0, 0, 120)
	surface.SetMaterial(gradDown)
	surface.DrawTexturedRect(0, 0, w, h * 0.3)
	surface.SetDrawColor(0, 0, 0, 190)
	surface.SetMaterial(gradUp)
	surface.DrawTexturedRect(0, h * 0.55, w, h * 0.45)

	if self.U then self:DrawTitle(now) end

	self:Black(w, h, self:Cover(now))
end

function PANEL:Play()
	if self.Phase ~= "intro" or not self.ReadyAt or self.PIn <= 0.6 then return end
	local now = RealTime()
	self.Phase = "blackout"
	self.PlayAt = now
	self.OutT = now - self.UIAt
	self.Button:SetVisible(false)
	surface.PlaySound("ui/buttonclickrelease.wav")
end

function PANEL:Sky()
	local ply = LocalPlayer()
	local eye = ply:EyePos()
	local up = util.TraceLine({ start = eye, endpos = eye + Vector(0, 0, 400), mask = MASK_SOLID_BRUSHONLY })

	self.Top = up.HitPos.z - 16
	self.SkyEnd = (self.Top - ply:GetPos().z) * math.tan(math.rad(DROP_FOV * 0.5))
	self.SkyAt = RealTime()
	self.Phase = "sky"
	self.Button:Remove()
	self:SetMouseInputEnabled(false)
	self:SetKeyboardInputEnabled(false)
end

local SetHooks

function PANEL:OnRemove()
	if MutinyIntro.Panel == self then SetHooks(false) end
end

vgui.Register("MutinyIntro", PANEL, "EditablePanel")

local function Phase()
	local panel = MutinyIntro.Panel
	return IsValid(panel) and panel.Phase or nil
end

local HOOKS = {
	HUDShouldDraw = function(name)
		if name == "CHudGMod" then return end

		local phase = Phase()
		if phase and phase ~= "settle" then return false end
	end,

	CreateMove = function(cmd)
		if Phase() then
			cmd:ClearButtons()
			cmd:ClearMovement()
		end
	end,

	CalcView = function(ply, pos, ang, fov)
		local phase = Phase()
		if not phase then return end

		if phase == "settle" then
			return { origin = pos, angles = ang, fov = fov + PUNCH * (1 - Ease((RealTime() - MutinyIntro.Panel.SettleAt) / SETTLE)) }
		end

		MutinyIntro.EyeFov = fov
		return { origin = pos, angles = Angle(89, ang.y, 0), fov = 10 }
	end,

	ShouldDrawLocalPlayer = function()
		local phase = Phase()
		if phase == "sky" or (phase == "drop" and not MutinyIntro.Panel.NearEye) then return true end
	end,

	SetupWorldFog = function()
		if MutinyIntro.Rendering then return true end
	end,

	SetupSkyboxFog = function()
		if MutinyIntro.Rendering then return true end
	end,

	PreDrawSkyBox = function()
		if MutinyIntro.Rendering then return true end
	end,
}

SetHooks = function(on)
	for event, fn in pairs(HOOKS) do
		if on then hook.Add(event, "MutinyIntro", fn) else hook.Remove(event, "MutinyIntro") end
	end
end

function MutinyIntro.Start()
	if IsValid(MutinyIntro.Panel) then
		MutinyIntro.Panel:Remove()
	end
	MutinyIntro.Panel = vgui.Create("MutinyIntro")
	SetHooks(true)
end

hook.Add("InitPostEntity", "MutinyIntro", MutinyIntro.Start)

concommand.Add("mutiny_intro", MutinyIntro.Start)

if IsValid(MutinyIntro.Panel) then
	MutinyIntro.Panel:Remove()
end

