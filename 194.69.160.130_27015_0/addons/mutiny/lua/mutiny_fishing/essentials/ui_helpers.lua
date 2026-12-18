-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_fishing/essentials/ui_helpers.lua
local ScrH = ScrH

function FISHING.Scale(v)
	return math.Round(v * (ScrH() / 1080))
end

local S = FISHING.Scale

local fontCache = {}

function FISHING.Font(size)
	local px = math.Clamp(math.Round(size * (ScrH() / 1080)), 12, 100)
	if not fontCache[px] then
		fontCache[px] = true
		if XeninUI and XeninUI.CreateFont then
			XeninUI:CreateFont("JobCreator:" .. px, px)
		end
	end
	return "JobCreator:" .. px
end

local jf = FISHING.Font

function FISHING.FrameSize()
	local w = math.Clamp(ScrW() * 0.7, S(960), S(1220))
	local h = math.Clamp(ScrH() * 0.84, S(620), S(800))
	return math.Round(w), math.Round(h)
end

FISHING.Colors = {
	Text     = Color(255, 255, 255),
	Body     = Color(220, 220, 220),
	Second   = Color(180, 180, 180),
	Muted    = Color(150, 150, 150),
	Faint    = Color(105, 105, 105),
	Accent   = Color(158, 53, 210),
	AccentUp = Color(172, 74, 222),
	AccentEnd = Color(109, 77, 213),
	Green    = Color(46, 204, 113),
	GreenUp  = Color(60, 220, 128),
	Money    = Color(100, 255, 100),
	Red      = Color(230, 58, 64),
	RedRest  = Color(78, 48, 52),
	Gold     = Color(255, 215, 0),
	GoldUp   = Color(255, 228, 64),
	Silver   = Color(192, 192, 192),
	Bronze   = Color(205, 127, 50),
	Row      = Color(49, 49, 49),
	RowSel   = Color(56, 56, 56),
	Stage    = Color(24, 24, 24),
	Tip      = Color(13, 13, 13, 235),
	Locked   = Color(30, 30, 30)
}

local C = FISHING.Colors

function FISHING.Accent()
	return C.Accent
end

local rarityKeyOrder = {"common", "uncommon", "rare", "epic", "legendary", "mythic"}

function FISHING.RarityOrder()
	return rarityKeyOrder
end

function FISHING.RarityRank(rarity)
	for i, k in ipairs(rarityKeyOrder) do
		if k == rarity then return i end
	end
	return 99
end

function FISHING.RarityColor(rarity)
	local data = FISHING.Rarities[rarity]
	return data and data.color or C.Muted
end

function FISHING.Hover(pnl, on, speed)
	pnl.HoverAmt = Lerp(FrameTime() * (speed or 12), pnl.HoverAmt or 0, on and 1 or 0)
	return pnl.HoverAmt
end

function FISHING.UpdateHover(pnl, active, speed)
	return FISHING.Hover(pnl, active or pnl:IsHovered(), speed)
end

function FISHING.Press(pnl)
	local target = (pnl:IsHovered() and input.IsMouseDown(MOUSE_LEFT)) and 1 or 0
	pnl.PressAmt = target == 1 and 1 or Lerp(FrameTime() * 12, pnl.PressAmt or 0, 0)
	return math.Round(pnl.PressAmt)
end

function FISHING.FitText(text, font, maxWidth)
	text = tostring(text or "")
	surface.SetFont(font)
	if surface.GetTextSize(text) <= maxWidth then return text end
	local truncated = text
	while #truncated > 1 and surface.GetTextSize(truncated .. "...") > maxWidth do
		truncated = string.sub(truncated, 1, -2)
	end
	return truncated .. "..."
end

local numAdv = {}

function FISHING.Num(text, font, x, y, col, ax, ay)
	text = tostring(text)
	surface.SetFont(font)
	local adv = numAdv[font]
	if not adv then
		adv = surface.GetTextSize("0")
		numAdv[font] = adv
	end
	local total = 0
	for i = 1, #text do
		local ch = string.sub(text, i, i)
		if ch >= "0" and ch <= "9" then
			total = total + adv
		else
			total = total + surface.GetTextSize(ch)
		end
	end
	local sx = x
	if ax == TEXT_ALIGN_RIGHT then
		sx = x - total
	elseif ax == TEXT_ALIGN_CENTER then
		sx = x - total / 2
	end
	ay = ay or TEXT_ALIGN_TOP
	for i = 1, #text do
		local ch = string.sub(text, i, i)
		if ch >= "0" and ch <= "9" then
			draw.SimpleText(ch, font, sx + adv / 2, y, col, TEXT_ALIGN_CENTER, ay)
			sx = sx + adv
		else
			draw.SimpleText(ch, font, sx, y, col, TEXT_ALIGN_LEFT, ay)
			sx = sx + surface.GetTextSize(ch)
		end
	end
	return total
end

function FISHING.PaintPanel(w, h)
	draw.RoundedBox(S(8), 0, 0, w, h, XeninUI.Theme.Navbar)
end

function FISHING.PaintWell(x, y, w, h, hoverAmt, tint, tintAlpha)
	draw.RoundedBox(S(6), x, y, w, h, XeninUI.Theme.Background)
	if tint then
		draw.RoundedBox(S(6), x, y, w, h, ColorAlpha(tint, tintAlpha or 22))
	end
	if hoverAmt and hoverAmt > 0.01 then
		draw.RoundedBox(S(6), x, y, w, h, ColorAlpha(color_white, 10 * hoverAmt))
	end
end

function FISHING.PaintCard(w, h, hoverAmt, selected)
	draw.RoundedBox(S(8), 0, 0, w, h, selected and C.RowSel or XeninUI.Theme.Navbar)
	if hoverAmt and hoverAmt > 0.01 then
		draw.RoundedBox(S(8), 0, 0, w, h, ColorAlpha(color_white, 8 * hoverAmt))
	end
end

function FISHING.LayoutStageModel(panel, x, y, w, h)
	local inset = S(4)
	local ph = h - inset * 2
	local pw = math.floor(ph * 4 / 3)
	if pw > w - inset * 2 then
		pw = w - inset * 2
		ph = math.floor(pw * 3 / 4)
	end

	panel:SetSize(pw, ph)
	panel:SetPos(x + math.floor((w - pw) / 2), y + math.floor((h - ph) / 2))
end

function FISHING.PaintStage(x, y, w, h, tint, tintAlpha)
	draw.RoundedBox(S(6), x, y, w, h, C.Stage)
	if tint then
		draw.RoundedBox(S(6), x, y, w, h, ColorAlpha(tint, tintAlpha or 22))
	end
end

function FISHING.Kicker(x, y, text, col, alignRight)
	draw.SimpleText(string.upper(tostring(text or "")), jf(14), x, y, col or C.Muted, alignRight and TEXT_ALIGN_RIGHT or TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
end

function FISHING.Bar(pnl, key, x, y, w, h, frac, col)
	pnl.BarFrac = pnl.BarFrac or {}
	frac = math.Clamp(frac or 0, 0, 1)
	local cur = pnl.BarFrac[key]
	if cur == nil then
		cur = frac
	else
		cur = Lerp(FrameTime() * 8, cur, frac)
	end
	pnl.BarFrac[key] = cur
	XeninUI:DrawRoundedBox(h / 2, x, y, w, h, ColorAlpha(col, 35))
	if cur > 0.001 then
		XeninUI:DrawRoundedBox(h / 2, x, y, math.max(h, math.floor(w * cur)), h, col)
	end
	return cur
end

function FISHING.Pill(x, y, text, col, filled, height, padX)
	height = height or S(20)
	padX = padX or S(9)
	local font = jf(14)
	surface.SetFont(font)
	local tw = surface.GetTextSize(text)
	local w = tw + padX * 2
	draw.RoundedBox(height / 2, x, y, w, height, filled and col or ColorAlpha(col, 45))
	draw.SimpleText(text, font, x + w / 2, y + height / 2, filled and color_white or col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	return w
end

function FISHING.PillRight(x, y, text, col, filled, height, padX)
	local font = jf(14)
	surface.SetFont(font)
	local tw = surface.GetTextSize(text)
	local w = tw + (padX or S(9)) * 2
	FISHING.Pill(x - w, y, text, col, filled, height, padX)
	return w
end

local starCache = {}
local starTri = {{x = 0, y = 0, u = 0, v = 0}, {x = 0, y = 0, u = 0, v = 0}, {x = 0, y = 0, u = 0, v = 0}}

function FISHING.DrawStar(cx, cy, radius, col)
	local key = math.floor(radius * 4)
	local pts = starCache[key]
	if not pts then
		pts = {}
		for i = 0, 9 do
			local ang = math.rad(-90 + i * 36)
			local r = (i % 2 == 0) and radius or radius * 0.42
			pts[i + 1] = {x = math.cos(ang) * r, y = math.sin(ang) * r}
		end
		starCache[key] = pts
	end

	draw.NoTexture()
	surface.SetDrawColor(col)

	starTri[1].x = cx
	starTri[1].y = cy

	for i = 1, 10 do
		local a = pts[i]
		local b = pts[i % 10 + 1]
		starTri[2].x = cx + a.x
		starTri[2].y = cy + a.y
		starTri[3].x = cx + b.x
		starTri[3].y = cy + b.y
		surface.DrawPoly(starTri)
	end
end

function FISHING.Section(parent, text, rightFn)
	local pnl = parent:Add("Panel")
	pnl:Dock(TOP)
	pnl:SetTall(S(24))
	pnl:DockMargin(0, S(4), 0, S(6))
	pnl.Text = text
	pnl.RightFn = rightFn
	pnl.Paint = function(s, w, h)
		local label = s.Text
		if isfunction(label) then label = label() end
		draw.SimpleText(string.upper(tostring(label or "")), jf(14), S(2), h / 2, C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		if not s.RightFn then return end
		local parts = s.RightFn()
		if not parts then return end
		local x = w - S(2)
		for i = #parts, 1, -1 do
			local part = parts[i]
			local font = part.font or jf(14)
			surface.SetFont(font)
			local tw = surface.GetTextSize(part.text)
			draw.SimpleText(part.text, font, x, h / 2, part.color or C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
			x = x - tw - S(12)
		end
	end
	return pnl
end

local KINDS = {
	primary     = {C.Accent, C.AccentUp, Color(255, 255, 255)},
	confirm     = {C.Green, C.GreenUp, Color(21, 21, 21)},
	secondary   = {C.Row, C.RowSel, C.Body},
	destructive = {C.RedRest, C.Red, Color(255, 255, 255)},
	gold        = {C.Gold, C.GoldUp, Color(21, 21, 21)},
	disabled    = {C.Locked, C.Locked, C.Faint}
}

function FISHING.Button(parent, label, kind, onClick, w, h)
	local btn = parent:Add("XeninUI.ButtonV2")
	btn:SetText("")
	btn.KitLabel = label
	btn.SetKind = function(s, k)
		local def = KINDS[k] or KINDS.secondary
		s.KitKind = k
		if s.EndAnimations then s:EndAnimations() end
		s:SetSolidColor(def[1])
		if s.SetHoverColor then s:SetHoverColor(def[2]) end
		s:SetTextColor(def[3])
		s.KitTextCol = def[3]
		s:SetMouseInputEnabled(k ~= "disabled")
		s:SetCursor(k == "disabled" and "arrow" or "hand")
	end
	btn.SetLabel = function(s, text)
		s.KitLabel = text
	end
	btn:SetKind(kind or "secondary")
	if w then btn:SetSize(w, h or S(32)) end
	if btn.SetRoundness then btn:SetRoundness(S(6)) end
	btn.PaintOver = function(s, bw, bh)
		local font = bh < S(30) and jf(14) or jf(16)
		draw.SimpleText(FISHING.FitText(s.KitLabel or "", font, bw - S(12)), font, bw / 2, bh / 2, s.KitTextCol or color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	btn.DoClick = function(s)
		if s.KitKind == "disabled" then return end
		if (s.NextUse or 0) > CurTime() then return end
		s.NextUse = CurTime() + 0.25
		if onClick then onClick(s) end
	end
	return btn
end

function FISHING.Row(parent, tall, opts)
	opts = opts or {}
	local row = parent:Add("DButton")
	row:SetText("")
	row:SetTall(tall)
	row:Dock(TOP)
	row:DockMargin(0, 0, 0, opts.gap or S(4))
	row.Paint = function(s, w, h)
		local sel = opts.selectedFn and opts.selectedFn(s) or false
		local dis = opts.disabledFn and opts.disabledFn(s) or false
		local P = (dis or not opts.onClick) and 0 or FISHING.Press(s)
		local A = FISHING.Hover(s, s:IsHovered() and not dis and opts.onClick ~= nil, 12)
		draw.RoundedBox(S(6), 0, P, w, h - P, sel and C.RowSel or C.Row)
		if s.PaintContent then s.PaintContent(s, w, h, P, sel, dis) end
		if not sel and A > 0.01 then
			draw.RoundedBox(S(6), 0, P, w, h - P, ColorAlpha(color_white, 8 * A))
		end
	end
	row.Think = function(s)
		local dis = opts.disabledFn and opts.disabledFn(s) or false
		s:SetCursor((dis or not opts.onClick) and "arrow" or "hand")
	end
	row.DoClick = function(s)
		if opts.disabledFn and opts.disabledFn(s) then return end
		if opts.onClick then opts.onClick(s) end
	end
	return row
end

function FISHING.Column(parent)
	local scroll = parent:Add("XeninUI.ScrollPanel")
	scroll:Dock(FILL)

	local container = scroll:Add("Panel")
	container:Dock(TOP)
	container.Paint = nil
	container.PerformLayout = function(pnl)
		local tall = 0
		for _, child in ipairs(pnl:GetChildren()) do
			if child:IsVisible() then
				local _, t, _, b = child:GetDockMargin()
				tall = tall + child:GetTall() + t + b
			end
		end
		if pnl:GetTall() ~= tall then pnl:SetTall(tall) end
	end

	return scroll, container
end

function FISHING.GridLayout(grid, opts)
	local minW = opts.minW
	local cardH = opts.cardH
	local gap = opts.gap or S(12)
	grid.PerformLayout = function(s, w, h)
		local children = s:GetChildren()
		if #children == 0 then
			if s:GetTall() ~= 0 then s:SetTall(0) end
			return
		end
		local cols = math.max(1, math.floor((w + gap) / (minW + gap)))
		local cardW = math.floor((w - (cols - 1) * gap) / cols)
		for i, child in ipairs(children) do
			local col = (i - 1) % cols
			local row = math.floor((i - 1) / cols)
			child:SetPos(col * (cardW + gap), row * (cardH + gap))
			child:SetSize(cardW, cardH)
		end
		local rows = math.ceil(#children / cols)
		local tall = rows * cardH + (rows - 1) * gap
		if s:GetTall() ~= tall then s:SetTall(tall) end
	end
	grid:InvalidateLayout(true)
end

function FISHING.Confirm(title, message, confirmText, callback)
	local popW = math.max(420, S(440))
	local pad = S(20)
	local font = jf(16)
	local maxW = popW - pad * 2

	surface.SetFont(font)
	local lines, line = {}, ""
	for word in string.gmatch(tostring(message or ""), "%S+") do
		local try = line == "" and word or (line .. " " .. word)
		if line ~= "" and surface.GetTextSize(try) > maxW then
			lines[#lines + 1] = line
			line = word
		else
			line = try
		end
	end
	if line ~= "" then lines[#lines + 1] = line end

	local _, lh = surface.GetTextSize("Ag")
	local btnH = S(38)
	local top = 40
	local bodyH = pad + math.max(1, #lines) * lh + pad + btnH + pad

	local popup = vgui.Create("XeninUI.Popup")
	popup:SetSize(ScrW(), ScrH())
	popup:SetBackgroundWidth(popW)
	popup:SetBackgroundHeight(top + bodyH)
	popup:SetTitle(title or "")
	popup:SetAlpha(0)
	popup:AlphaTo(255, 0.15, 0)
	popup:MakePopup()
	if IsValid(popup.background) then popup.background.MtyHwWebOptOut = true end

	local closing = false
	local function Close()
		if closing or not IsValid(popup) then return end
		closing = true
		popup:AlphaTo(0, 0.12, 0, function()
			if IsValid(popup) then popup:Remove() end
		end)
	end

	if IsValid(popup.background) and IsValid(popup.background.closeBtn) then
		popup.background.closeBtn.DoClick = Close
	end

	local body = vgui.Create("Panel", popup.background)
	body:SetPos(0, top)
	body:SetSize(popW, bodyH)
	body.Paint = function(s, w, h)
		for i, text in ipairs(lines) do
			draw.SimpleText(text, font, w / 2, pad + (i - 1) * lh, C.Body, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
		end
	end

	local gap = S(10)
	local bw = math.floor((popW - pad * 2 - gap) / 2)
	local by = bodyH - pad - btnH

	local cancel = FISHING.Button(body, "Cancel", "secondary", Close, bw, btnH)
	cancel:SetPos(pad, by)

	local accept = FISHING.Button(body, confirmText or "Confirm", "confirm", function()
		Close()
		if callback then callback() end
	end, bw, btnH)
	accept:SetPos(pad + bw + gap, by)
end

function FISHING.SetupModelPanel(panel, model, options)
	options = options or {}
	panel:SetModel(model)
	panel:SetMouseInputEnabled(false)
	local fov = options.fov or 35
	panel:SetFOV(fov)
	panel.FramedW, panel.FramedH, panel.RotAngle, panel.ModelCenter = nil, nil, nil, nil

	panel:SetAmbientLight(Color(70, 70, 70))
	panel:SetDirectionalLight(BOX_TOP, Color(215, 215, 215))
	panel:SetDirectionalLight(BOX_FRONT, Color(170, 170, 170))
	panel:SetDirectionalLight(BOX_RIGHT, Color(90, 90, 90))
	panel:SetDirectionalLight(BOX_LEFT, Color(40, 40, 40))

	local function FrameModel(s)
		local ent = s.Entity
		if not IsValid(ent) then return end
		local w, h = s:GetSize()
		if w < 4 or h < 4 then return end
		if s.FramedW == w and s.FramedH == h then return end
		s.FramedW, s.FramedH = w, h

		local mn, mx = ent:GetModelBounds()
		local rn, rx = ent:GetRenderBounds()
		local modelLen = mn and mx and (mx - mn):Length() or 0
		local renderLen = rn and rx and (rx - rn):Length() or 0
		if renderLen >= 1 and (modelLen < 1 or renderLen < modelLen) then
			mn, mx = rn, rx
		end
		if not mn or not mx or (mx - mn):Length() < 1 then
			s.FramedW = nil
			return
		end

		local center = (mn + mx) * 0.5
		local hx = math.max((mx.x - mn.x) * 0.5, 0.5)
		local hy = math.max((mx.y - mn.y) * 0.5, 0.5)
		local hz = math.max((mx.z - mn.z) * 0.5, 0.5)
		local radius = math.sqrt(hx * hx + hy * hy)
		local height = hz * 2

		s.ModelCenter = Vector(center.x, center.y, 0)

		if s.RotAngle == nil then
			s.RotAngle = options.startAngle or (hy < hx and 90 or 0)
		end

		local camDir = options.camDir
		if not camDir then
			camDir = hz < math.min(hx, hy) * 0.35 and Vector(1, 0.3, 0.6) or Vector(1, 0.3, 0.22)
		end
		camDir = camDir:GetNormalized()

		local sinP = math.abs(camDir.z)
		local cosP = math.sqrt(math.max(0.0001, 1 - sinP * sinP))

		local t = math.tan(math.rad(fov) * 0.5)
		local tanH = math.min(t, 0.75 * t * w / h)
		local tanV = math.min(t * h / w, 0.75 * t)
		local fit = options.fit or 0.9

		local dist = radius * 1.2 + 4
		local eyeLift = hz

		for _ = 1, 90 do
			local above = height - eyeLift
			local sideDepth = dist - sinP * above
			local nearTopDepth = dist - cosP * radius - sinP * above
			local nearBaseDepth = dist - cosP * radius + sinP * eyeLift

			local fits = sideDepth > cosP * radius + 1 and nearTopDepth > 1 and nearBaseDepth > 1
			if fits then
				local side = radius / math.sqrt(sideDepth * sideDepth - cosP * cosP * radius * radius)
				local nearTop = (cosP * above - sinP * radius) / (nearTopDepth * tanV)
				local farTop = (cosP * above + sinP * radius) / ((dist + cosP * radius - sinP * above) * tanV)
				local nearBase = (cosP * eyeLift + sinP * radius) / (nearBaseDepth * tanV)

				fits = side <= tanH * fit and math.max(nearTop, farTop) <= fit and nearBase <= fit
			end

			if fits then break end
			dist = dist * 1.05
		end

		local lookAt = Vector(0, 0, mn.z + eyeLift)
		s:SetCamPos(lookAt + camDir * dist)
		s:SetLookAt(lookAt)
		s.FarZ = math.max(4096, dist + radius + 64)
	end

	local function Place(s, ent, yaw)
		ent:SetAngles(Angle(0, yaw, 0))

		local center = s.ModelCenter
		if center then
			local offset = Vector(center.x, center.y, 0)
			offset:Rotate(Angle(0, yaw, 0))
			ent:SetPos(-offset)
		end
	end

	if options.rotate == "hover" then
		local speed = options.rotSpeed or 30
		panel.LayoutEntity = function(s, ent)
			if not IsValid(ent) then return end
			FrameModel(s)
			local host = options.hoverHost or s:GetParent()
			if IsValid(host) and (host.HoverAmt or 0) > 0.05 then
				s.RotAngle = (s.RotAngle or 0) + FrameTime() * speed * host.HoverAmt
			end
			Place(s, ent, s.RotAngle or 0)
		end
	elseif options.rotate ~= false then
		local rotSpeed = options.rotSpeed or 30
		panel.LayoutEntity = function(s, ent)
			if not IsValid(ent) then return end
			FrameModel(s)
			Place(s, ent, CurTime() * rotSpeed)
		end
	else
		panel.LayoutEntity = function(s, ent)
			if not IsValid(ent) then return end
			FrameModel(s)
			Place(s, ent, s.RotAngle or 0)
		end
	end

	if not panel.FishingDepthPatched then
		panel.FishingDepthPatched = true
		local basePre = panel.PreDrawModel
		panel.PreDrawModel = function(s, ent)
			render.ClearDepth()
			if basePre then return basePre(s, ent) end
			return true
		end
	end

	if FISHING.HalloweenV2 and FISHING.HalloweenV2.AttachPanel then
		FISHING.HalloweenV2.AttachPanel(panel, model, options.sequence)
	end

	return panel
end

function FISHING.LazyModelPanel(panel, model, options, onReady)
	panel:SetMouseInputEnabled(false)
	panel.FishingLazy = {model, options, onReady}
	return panel
end

local function ResolveLazy(p)
	local lazy = p.FishingLazy
	if not lazy then return end
	p.FishingLazy = nil
	FISHING.SetupModelPanel(p, lazy[1], lazy[2])
	if lazy[3] then lazy[3](p) end
end

function FISHING.ViewportGate(host, scroll, panels)
	host.GateNext = RealTime() + 0.12
	local previous = host.Think
	host.Think = function(s)
		if previous then previous(s) end
		local now = RealTime()
		if now < s.GateNext then return end
		s.GateNext = now + 0.1
		if not IsValid(scroll) then return end
		local _, sy = scroll:LocalToScreen(0, 0)
		local sh = scroll:GetTall()
		local _, hy = s:LocalToScreen(0, 0)
		local visible = hy + s:GetTall() > sy - S(120) and hy < sy + sh + S(120)
		if s.GateVisible == visible then return end
		s.GateVisible = visible
		for _, p in ipairs(panels) do
			if IsValid(p) then
				if visible then ResolveLazy(p) end
				p:SetVisible(visible)
			end
		end
	end
end

FISHING.LevelPalette = {
	[1]  = Color(125, 180, 230),
	[2]  = Color(110, 170, 230),
	[3]  = Color(95, 160, 230),
	[4]  = Color(75, 175, 215),
	[5]  = Color(60, 195, 200),
	[6]  = Color(60, 210, 180),
	[7]  = Color(55, 220, 165),
	[8]  = Color(70, 220, 145),
	[9]  = Color(95, 220, 125),
	[10] = Color(125, 220, 110),
	[11] = Color(155, 220, 95),
	[12] = Color(185, 220, 85),
	[13] = Color(215, 215, 80),
	[14] = Color(235, 200, 75),
	[15] = Color(245, 180, 70),
	[16] = Color(250, 160, 70),
	[17] = Color(250, 140, 75),
	[18] = Color(245, 115, 80),
	[19] = Color(240, 90, 95),
	[20] = Color(235, 80, 120),
	[21] = Color(230, 75, 150),
	[22] = Color(225, 80, 180),
	[23] = Color(215, 90, 210),
	[24] = Color(195, 100, 230),
	[25] = Color(170, 110, 240),
	[26] = Color(145, 120, 245),
	[27] = Color(120, 130, 245),
	[28] = Color(95, 145, 240),
	[29] = Color(75, 175, 235),
	[30] = Color(255, 215, 0)
}

function FISHING.LevelColor(lv)
	if not lv then return Color(155, 165, 180) end
	local maxLv = (FISHING.Levels and #FISHING.Levels) or 30
	lv = math.Clamp(lv, 1, maxLv)
	return FISHING.LevelPalette[lv] or Color(155, 165, 180)
end

FISHING.BaitPalette = {
	[1]  = Color(110, 165, 215),
	[2]  = Color(225, 145, 60),
	[3]  = Color(255, 200, 50),
	[5]  = Color(255, 105, 135),
	[8]  = Color(160, 95, 235),
	[12] = Color(75, 180, 245),
	[16] = Color(240, 85, 70),
	[20] = Color(225, 195, 100),
	[24] = Color(60, 220, 235),
	[28] = Color(230, 95, 220)
}

function FISHING.BaitTierColor(lv)
	return FISHING.BaitPalette[lv or 1] or Color(155, 165, 180)
end

function FISHING.Short(n)
	n = tonumber(n) or 0
	if n >= 1e9 then return string.format("%.2f", n / 1e9) .. "B" end
	if n >= 1e6 then return string.format("%.2f", n / 1e6) .. "M" end
	if n >= 1e3 then return string.format("%.1f", n / 1e3) .. "k" end
	return string.Comma(math.floor(n))
end

function FISHING.ShortMoney(n)
	return "$" .. FISHING.Short(n)
end

function FISHING.Money(n)
	return DarkRP and DarkRP.formatMoney and DarkRP.formatMoney(n) or ("$" .. string.Comma(math.floor(tonumber(n) or 0)))
end

FISHING.StatsRev = FISHING.StatsRev or 0

local summaryRev, summaryCache

function FISHING.InventorySummary()
	if summaryCache and summaryRev == FISHING.StatsRev then return summaryCache end

	local stats = FISHING.GetPlayerStats()
	local selectedBait = stats.selectedBait or "basic"
	local level = stats.level or FISHING.Levels[1]

	local stacks = {}
	local rarityCounts = {}
	local rarityValues = {}
	local totalFish = 0
	local totalValue = 0
	local sellableFish = 0
	local sellableValue = 0

	for _, key in ipairs(rarityKeyOrder) do
		stacks[key] = {}
		rarityCounts[key] = 0
		rarityValues[key] = 0
	end

	if stats.fishInventory then
		for fishName, weights in pairs(stats.fishInventory) do
			if type(weights) == "table" and #weights > 0 then
				local info = FISHING.FishIndex[fishName]
				if info and stacks[info.rarity] then
					local fishData = {name = fishName, rarity = info.rarity}
					local favsLeft = {}
					local srcFavs = stats.favourites and stats.favourites[fishName]
					if type(srcFavs) == "table" then
						for _, w in ipairs(srcFavs) do favsLeft[#favsLeft + 1] = w end
					end

					local entry = {
						name = fishName,
						rarity = info.rarity,
						model = info.model,
						count = #weights,
						best = 0,
						value = 0,
						weights = {}
					}
					for _, weight in ipairs(weights) do
						local reward = FISHING:CalculateReward(fishData, selectedBait, weight, level)
						entry.value = entry.value + reward
						if weight > entry.best then entry.best = weight end

						local fav = false
						for i, fw in ipairs(favsLeft) do
							if math.abs(fw - weight) < 0.005 then
								fav = true
								table.remove(favsLeft, i)
								break
							end
						end

						if fav then
							entry.favCount = (entry.favCount or 0) + 1
						else
							sellableFish = sellableFish + 1
							sellableValue = sellableValue + reward
						end

						table.insert(entry.weights, {weight = weight, value = reward, fav = fav})
					end
					table.sort(entry.weights, function(a, b) return a.weight > b.weight end)

					table.insert(stacks[info.rarity], entry)
					rarityCounts[info.rarity] = rarityCounts[info.rarity] + entry.count
					rarityValues[info.rarity] = rarityValues[info.rarity] + entry.value
					totalFish = totalFish + entry.count
					totalValue = totalValue + entry.value
				end
			end
		end
	end

	for _, key in ipairs(rarityKeyOrder) do
		table.sort(stacks[key], function(a, b)
			if a.value == b.value then return a.name < b.name end
			return a.value > b.value
		end)
	end

	summaryCache = {
		stacks = stacks,
		rarityCounts = rarityCounts,
		rarityValues = rarityValues,
		totalFish = totalFish,
		totalValue = totalValue,
		sellableFish = sellableFish,
		sellableValue = sellableValue
	}
	summaryRev = FISHING.StatsRev
	return summaryCache
end

