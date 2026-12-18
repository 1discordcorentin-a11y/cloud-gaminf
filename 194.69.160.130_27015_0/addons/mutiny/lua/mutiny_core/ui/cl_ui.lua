-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_core/ui/cl_ui.lua
MutinyUI = MutinyUI or {}

local UI = MutinyUI

local ScrH = ScrH
local math_Round, math_Clamp, math_max, math_cos, math_sin, math_pi = math.Round, math.Clamp, math.max, math.cos, math.sin, math.pi
local string_sub, string_byte, string_gsub, string_Explode, string_TrimRight = string.sub, string.byte, string.gsub, string.Explode, string.TrimRight
local tostring, tonumber, ipairs = tostring, tonumber, ipairs
local surface, draw = surface, draw

local DARK = Color(21, 21, 21)

UI.Kinds = {
	confirm = { Color(46, 204, 113), Color(60, 220, 128), Color(21, 21, 21) },
	secondary = { Color(49, 49, 49), Color(56, 56, 56), Color(220, 220, 220) },
	well = { Color(32, 32, 32), Color(40, 40, 40), Color(220, 220, 220) },
	invite = { Color(32, 32, 32), Color(40, 40, 40), Color(46, 204, 113) },
	danger = { Color(230, 58, 64), Color(240, 74, 80), Color(21, 21, 21) },
	disabled = { Color(30, 30, 30), Color(30, 30, 30), Color(105, 105, 105) },
}

local BUTTON = { kinds = UI.Kinds }

function UI.S(v)
	return math_Round(v * (ScrH() / 1080))
end

local S = UI.S

local fontNames = {}
local fontsMade = {}

function UI.Font(n, max, min, bare)
	local size = math_Clamp(math_Round(n * (ScrH() / 1080)), min or 12, max or 100)
	local name = fontNames[size]
	if not name then
		name = "JobCreator:" .. size
		fontNames[size] = name
	end
	if not bare and not fontsMade[size] then
		fontsMade[size] = true
		XeninUI:CreateFont(name, size)
	end
	return name
end

local Font = UI.Font

function UI.Fit(text, font, maxWidth, trim)
	text = tostring(text or "")
	surface.SetFont(font)
	if surface.GetTextSize(text) <= maxWidth then return text end

	for n = #text - 1, 1, -1 do
		local cut = string_sub(text, 1, n)
		if trim then cut = string_TrimRight(cut) end
		cut = cut .. "..."
		if surface.GetTextSize(cut) <= maxWidth then return cut end
	end

	if trim then return "..." end
	return string_sub(text, 1, 1) .. "..."
end

function UI.Wrap(text, font, maxWidth)
	surface.SetFont(font)
	text = string_gsub(tostring(text or ""), "\n", " ")

	local lines, cur = {}, ""

	for _, word in ipairs(string_Explode(" ", text)) do
		local try = cur == "" and word or (cur .. " " .. word)

		if cur ~= "" and surface.GetTextSize(try) > maxWidth then
			lines[#lines + 1] = cur
			cur = word
		else
			cur = try
		end
	end

	if cur ~= "" then lines[#lines + 1] = cur end

	return lines
end

local numAdv = {}

local function CharEnd(text, i)
	local b = string_byte(text, i)
	if b < 128 then return i end
	local len = b >= 240 and 3 or b >= 224 and 2 or b >= 192 and 1 or 0
	local j = i
	for _ = 1, len do
		local c = string_byte(text, j + 1)
		if not c or c < 128 or c > 191 then break end
		j = j + 1
	end
	return j
end

local function Valid(text, i)
	local b = string_byte(text, i)
	return b < 128 or (b >= 194 and b <= 244)
end

function UI.Num(text, font, x, y, col, ax, ay)
	text = tostring(text)
	surface.SetFont(font)

	local adv = numAdv[font]
	if not adv then
		adv = surface.GetTextSize("0")
		numAdv[font] = adv
	end

	local total, n = 0, #text
	local i = 1
	while i <= n do
		local j = CharEnd(text, i)
		if Valid(text, i) then
			local b = string_byte(text, i)
			if b >= 48 and b <= 57 then
				total = total + adv
			else
				total = total + surface.GetTextSize(string_sub(text, i, j))
			end
		end
		i = j + 1
	end

	local sx = x
	if ax == TEXT_ALIGN_RIGHT then
		sx = x - total
	elseif ax == TEXT_ALIGN_CENTER then
		sx = x - total / 2
	end

	ay = ay or TEXT_ALIGN_TOP

	i = 1
	while i <= n do
		local j = CharEnd(text, i)
		if Valid(text, i) then
			local ch = string_sub(text, i, j)
			local b = string_byte(text, i)
			if b >= 48 and b <= 57 then
				draw.SimpleText(ch, font, sx + adv / 2, y, col, TEXT_ALIGN_CENTER, ay)
				sx = sx + adv
			else
				draw.SimpleText(ch, font, sx, y, col, TEXT_ALIGN_LEFT, ay)
				sx = sx + surface.GetTextSize(ch)
			end
		end
		i = j + 1
	end

	return total
end

local unitCircles = {}
local scratchVerts = {}

function UI.Ellipse(cx, cy, rx, ry, verts, col)
	local unit = unitCircles[verts]
	if not unit then
		unit = {}
		for i = 0, verts - 1 do
			local a = (i / verts) * math_pi * 2
			unit[i + 1] = { math_cos(a), math_sin(a) }
		end
		unitCircles[verts] = unit
	end

	local scratch = scratchVerts[verts]
	if not scratch then
		scratch = {}
		for i = 1, verts do scratch[i] = { x = 0, y = 0, u = 0, v = 0 } end
		scratchVerts[verts] = scratch
	end

	for i = 1, verts do
		local u = unit[i]
		local v = scratch[i]
		v.x = cx + u[1] * rx
		v.y = cy + u[2] * ry
	end

	draw.NoTexture()
	surface.SetDrawColor(col.r, col.g, col.b, col.a or 255)
	surface.DrawPoly(scratch)
end

function UI.Suppressed()
	if MutinyComp and MutinyComp.MatchActive then return true end
	if GANGTURF and GANGTURF.IsLocalPlayerInInstance and GANGTURF:IsLocalPlayerInInstance() then return true end
	return false
end

function UI.Ease(t)
	t = math_Clamp(t, 0, 1)
	return 1 - (1 - t) ^ 4
end

function UI.Hover(pnl, on, speed)
	pnl.HoverAmt = Lerp(FrameTime() * (speed or 12), pnl.HoverAmt or 0, on and 1 or 0)
	return pnl.HoverAmt
end

function UI.Over(pnl)
	local hovered = vgui.GetHoveredPanel()
	while IsValid(hovered) do
		if hovered == pnl then return true end
		hovered = hovered:GetParent()
	end
	return false
end

function UI.Press(pnl)
	local target = (pnl:IsHovered() and input.IsMouseDown(MOUSE_LEFT)) and 1 or 0
	pnl.PressAmt = target == 1 and 1 or Lerp(FrameTime() * 12, pnl.PressAmt or 0, 0)
	return math_Round(pnl.PressAmt)
end

local function SetKind(s, k)
	local opts = s.KindOpts
	local kinds = opts.kinds
	local def = kinds[k] or kinds[opts.fallback or "secondary"]
	s.Kind = k
	if s.EndAnimations then s:EndAnimations() end
	s:SetSolidColor(def[1])
	s:SetHoverColor(def[2])
	s:SetTextColor(def[3])
	s.TextCol = def[3]
	s:SetCursor(k == "disabled" and "arrow" or "hand")
end

local function PaintLabel(s, w, h)
	local menu = s.KindOpts.menu
	local scale, fontFn = S, Font
	if menu then scale, fontFn = UI.M, UI.MenuFont end
	local font = h < scale(34) and fontFn(14) or fontFn(16)
	local label = s.Label or ""
	if s.KindOpts.fit then label = UI.Fit(label, font, w - scale(12)) end
	draw.SimpleText(label, font, w / 2, h / 2, s.TextCol or color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

local function Click(s)
	if s.Kind == "disabled" then return end
	if s.MutinyClick then s.MutinyClick(s) end
end

function UI.Button(parent, label, kind, onClick, opts)
	opts = opts or BUTTON
	local btn = vgui.Create("XeninUI.ButtonV2", parent)
	btn:SetText("")
	btn.Label = label
	btn.KindOpts = opts
	btn.MutinyClick = onClick
	btn.SetKind = SetKind
	btn:SetKind(kind or opts.initial or "secondary")

	if btn.SetRoundness then
		btn:SetRoundness(opts.menu and UI.M(6) or S(6))
	end

	btn.PaintOver = PaintLabel
	btn.DoClick = Click

	return btn
end

function UI.PillWidth(text)
	surface.SetFont(Font(13))
	return surface.GetTextSize(text) + S(16)
end

function UI.Pill(x, y, text, col, filled, height, dark)
	height = height or S(20)
	local font = Font(13)
	local w = UI.PillWidth(text)

	if filled then
		draw.RoundedBox(height / 2, x, y, w, height, col)
		draw.SimpleText(text, font, x + w / 2, y + height / 2, dark or DARK, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	else
		draw.RoundedBox(height / 2, x, y, w, height, XeninUI.Theme.Background)
		draw.SimpleText(text, font, x + w / 2, y + height / 2, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	return w
end

function UI.Strike(text, font, x, y, col)
	surface.SetFont(font)
	local tw = surface.GetTextSize(text)

	draw.SimpleText(text, font, x, y, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	surface.SetDrawColor(col)
	surface.DrawRect(x - S(1), y, tw + S(2), math_max(1, S(1)))

	return tw
end

function UI.Number(value)
	local n = tonumber(value) or 0
	if n ~= n or n == math.huge or n == -math.huge then return 0 end

	return math_max(0, n)
end

local function HoldClick(s)
	if s.Repeated then
		s.Repeated = nil
		return
	end

	if s.Kind ~= "disabled" then s.HoldStep(s.HoldDir) end
end

local function HoldThink(s)
	if not s:IsDown() then
		s.HoldAt = nil
		s.Repeated = nil
		return
	end

	local now = RealTime()

	if not s.HoldAt then
		s.HoldAt = now + 0.35
	elseif now >= s.HoldAt then
		s.HoldAt = now + 0.05
		s.Repeated = true
		s.HoldStep(s.HoldDir)
	end
end

local function Hold(btn, step, dir)
	btn:SetDoubleClickingEnabled(false)
	btn.HoldStep = step
	btn.HoldDir = dir
	btn.DoClick = HoldClick
	btn.Think = HoldThink
end

function UI.Stepper(parent, step, paintValue, rightMargin, opts)
	local stepper = vgui.Create("Panel", parent)
	stepper:Dock(RIGHT)
	stepper:SetWide(S(132))
	stepper:DockMargin(0, S(12), S(rightMargin or 12), S(12))
	stepper.Paint = function(s, w, h)
		draw.RoundedBox(S(6), 0, 0, w, h, XeninUI.Theme.Background)
		paintValue(s, w, h)
	end

	stepper.OnMouseWheeled = function(s, delta)
		step(delta > 0 and 1 or -1)
		return true
	end

	local minus = UI.Button(stepper, "-", "secondary", nil, opts)
	minus:Dock(LEFT)
	minus:DockMargin(S(3), S(3), 0, S(3))
	minus:SetWide(S(32))
	Hold(minus, step, -1)

	local plus = UI.Button(stepper, "+", "secondary", nil, opts)
	plus:Dock(RIGHT)
	plus:DockMargin(0, S(3), S(3), S(3))
	plus:SetWide(S(32))
	Hold(plus, step, 1)

	return stepper, minus, plus
end

local function PaintSection(s, w, h)
	local font, col = Font(14), s.SectionCol
	draw.SimpleText(s.SectionLeft, font, S(2), h / 2, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	local right = s.SectionRight
	if right == nil then return end
	if type(right) == "function" then right = right(s) end
	draw.SimpleText(right, font, w - S(2), h / 2, col, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
end

function UI.Section(list, left, right, first, col)
	local pnl = vgui.Create("Panel")
	list:Add(pnl)
	pnl:Dock(TOP)
	pnl:SetTall(S(22))
	pnl:DockMargin(0, first and 0 or S(10), S(6), S(4))
	pnl.SectionLeft = left
	pnl.SectionRight = right
	pnl.SectionCol = col
	pnl.Paint = PaintSection
	return pnl
end
local ENTRY_BG = Color(28, 28, 30)
local ENTRY_TEXT = Color(230, 230, 230)

local function PaintFlat(s, w, h)
	s._h = Lerp(FrameTime() * 8, s._h, s:IsHovered() and 1 or 0)
	draw.RoundedBox(4, 0, 0, w, h, s.FlatColor)
	if s._h > 0 then draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(color_white, s._h * 28)) end
	draw.SimpleText(s.FlatText, s.FlatFont, w / 2, h / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

function UI.FlatButton(parent, text, color, font)
	local btn = parent:Add("DButton")
	btn:SetText("")
	btn:SetCursor("hand")
	btn._h = 0
	btn.FlatText = text
	btn.FlatColor = color
	btn.FlatFont = font
	btn.Paint = PaintFlat
	return btn
end

function UI.PaintEntry(p, w, h)
	draw.RoundedBox(4, 0, 0, w, h, ENTRY_BG)
	draw.RoundedBox(4, 0, h - 2, w, 2, XeninUI.Theme.Primary)
	p:DrawTextEntryText(ENTRY_TEXT, XeninUI.Theme.Primary, ENTRY_TEXT)
end
function UI.ZFont(id, size, font)
	zclib.AddFont(id, {
		font = font or "Nexa Bold",
		extended = true,
		size = ScreenScale(size),
		weight = ScreenScale(100),
		antialias = true,
	})
end

