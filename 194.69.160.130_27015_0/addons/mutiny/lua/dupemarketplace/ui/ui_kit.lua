-- oink.industries
-- lua source: addons/mutiny/lua/dupemarketplace/ui/ui_kit.lua
DupeMarket.UI = DupeMarket.UI or {}
local UI = DupeMarket.UI

function UI.Scale(v)
	return math.Round(v * (ScrH() / 1080))
end

local function BuildFonts()
	XeninUI:CreateFont("DupeMarket.13", math.max(12, UI.Scale(13)))
	XeninUI:CreateFont("DupeMarket.14", math.max(13, UI.Scale(14)))
	XeninUI:CreateFont("DupeMarket.16", math.max(15, UI.Scale(16)))
	XeninUI:CreateFont("DupeMarket.20", math.max(18, UI.Scale(20)))
	XeninUI:CreateFont("DupeMarket.24", math.max(21, UI.Scale(24)))
	XeninUI:CreateFont("DupeMarket.28", math.max(24, UI.Scale(26)))
	XeninUI:CreateFont("DupeMarket.Ghost48", 48)
end

BuildFonts()

hook.Add("OnScreenSizeChanged", "DupeMarket.Fonts", BuildFonts)

function UI.FrameSize()
	local w = math.Clamp(ScrW() * 0.75, UI.Scale(1100), UI.Scale(1500))
	local h = math.Clamp(ScrH() * 0.85, UI.Scale(640), UI.Scale(900))
	return math.Round(w), math.Round(h)
end

UI.R = {
	Card  = UI.Scale(8),
	Small = UI.Scale(6),
	Pill  = UI.Scale(6),
}

UI.HoverAlpha = 8

function UI.Radius(r, h)
	if not r or r < 0 then return h / 2 end
	return r
end

UI.Colors = {
	Star          = Color(255, 200, 50),
	StarEmpty     = Color(70, 70, 70),
	Gold          = Color(255, 215, 0),
	Green         = Color(46, 204, 113),
	Red           = Color(230, 58, 64),
	RedDark       = Color(66, 36, 38),
	Muted         = Color(150, 150, 150),
	SubMuted      = Color(105, 105, 105),
	Text          = Color(255, 255, 255),
	TextPrimary   = Color(220, 220, 220),
	TextSecondary = Color(180, 180, 180),
	Divider       = Color(255, 255, 255, 14),
	SectionBox    = Color(41, 41, 41),
	Row           = Color(49, 49, 49),
	RowHover      = Color(56, 56, 56),
	Ink           = Color(21, 21, 21),
	GreenHover    = Color(60, 220, 128),
	Pending       = Color(230, 180, 60),
	Approved      = Color(46, 204, 113),
	Denied        = Color(230, 58, 64),
	Rent          = Color(230, 180, 60),
	Well          = XeninUI.Theme.Background,
	Stage         = Color(24, 24, 24),
	Disabled      = Color(30, 30, 30),
}

UI.KINDS = {
	confirm = { UI.Colors.Green, UI.Colors.GreenHover, UI.Colors.Ink },
	secondary = { UI.Colors.Row, UI.Colors.RowHover, UI.Colors.TextPrimary },
	danger = { Color(230, 58, 64), Color(240, 74, 80), UI.Colors.Ink },
	dangerText = { UI.Colors.Row, UI.Colors.RowHover, Color(240, 90, 90) },
	disabled = { UI.Colors.Disabled, UI.Colors.Disabled, UI.Colors.SubMuted },
	tab = { Color(0, 0, 0, 0), Color(255, 255, 255, 8), UI.Colors.Muted },
	tabOn = { UI.Colors.RowHover, UI.Colors.RowHover, UI.Colors.Text },
}

local dropdownLift = Color(255, 255, 255, 10)
local pendingShade = Color(0, 0, 0, 150)

function UI.Accent()
	return XeninUI.Theme.Accent
end

function UI.Card()
	return XeninUI.Theme.Navbar
end

function UI.Money(n)
	return DarkRP.formatMoney(n or 0)
end

function UI.Balance()
	local ply = LocalPlayer()
	return IsValid(ply) and (ply:getDarkRPVar("money") or 0) or 0
end

function UI.UpdateHover(pnl, active, speed)
	pnl.HoverAmt = pnl.HoverAmt or 0
	local rate = FrameTime() * (speed or 10)
	local on = active or pnl:IsHovered()
	if on then
		pnl.HoverAmt = math.min(1, pnl.HoverAmt + rate)
	else
		pnl.HoverAmt = math.max(0, pnl.HoverAmt - rate)
	end
	return pnl.HoverAmt
end

function UI.PaintCard(w, h, radius, hoverAmt)
	XeninUI:DrawRoundedBox(radius, 0, 0, w, h, XeninUI.Theme.Navbar)
	if hoverAmt and hoverAmt > 0.01 then
		XeninUI:DrawRoundedBox(radius, 0, 0, w, h, ColorAlpha(color_white, UI.HoverAlpha * hoverAmt))
	end
end

function UI.DrawDivider(x, y, w)
	surface.SetDrawColor(UI.Colors.Divider)
	surface.DrawRect(x, y, w, 1)
end

function UI.DrawKicker(x, y, kicker, color, alignRight)
	draw.SimpleText(string.upper(kicker), "DupeMarket.14", x, y, color or UI.Colors.Muted, alignRight and TEXT_ALIGN_RIGHT or TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
end

function UI.DrawKickerValue(x, y, kicker, value, valueFont, valueColor, alignRight)
	local align = alignRight and TEXT_ALIGN_RIGHT or TEXT_ALIGN_LEFT
	draw.SimpleText(string.upper(kicker), "DupeMarket.14", x, y, UI.Colors.Muted, align, TEXT_ALIGN_TOP)
	draw.SimpleText(value, valueFont or "DupeMarket.20", x, y + UI.Scale(18), valueColor or color_white, align, TEXT_ALIGN_TOP)
end

function UI.Meta(x, y, parts, font, color, gap)
	font = font or "DupeMarket.14"
	color = color or UI.Colors.Muted
	gap = gap or UI.Scale(14)
	surface.SetFont(font)
	local cx = x
	local total = 0
	for i = 1, #parts do
		local part = parts[i]
		if part ~= nil then
			local str = tostring(part)
			if str ~= "" then
				local tw = surface.GetTextSize(str)
				draw.SimpleText(str, font, cx, y, color, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
				surface.SetFont(font)
				cx = cx + tw + gap
				total = total + tw + gap
			end
		end
	end
	if total > 0 then
		total = total - gap
	end
	return total
end

function UI.MetaWide(parts, font, gap)
	font = font or "DupeMarket.14"
	gap = gap or UI.Scale(14)
	surface.SetFont(font)
	local total = 0
	for i = 1, #parts do
		local part = parts[i]
		if part ~= nil then
			local str = tostring(part)
			if str ~= "" then
				total = total + surface.GetTextSize(str) + gap
			end
		end
	end
	if total > 0 then
		total = total - gap
	end
	return total
end

function UI.DrawPill(x, y, text, font, color, padX, height)
	padX = padX or UI.Scale(10)
	height = height or UI.Scale(20)
	surface.SetFont(font)
	local tw = surface.GetTextSize(text)
	local w = tw + padX * 2
	XeninUI:DrawRoundedBox(height / 2, x, y, w, height, ColorAlpha(color, 40))
	draw.SimpleText(text, font, x + w / 2, y + height / 2, color, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	return w
end

function UI.DrawPillRight(x, y, text, font, color, padX, height)
	padX = padX or UI.Scale(10)
	surface.SetFont(font)
	local tw = surface.GetTextSize(text)
	return UI.DrawPill(x - tw - padX * 2, y, text, font, color, padX, height)
end

local starUnit = {}
for i = 0, 9 do
	local ang = math.rad(-90 + i * 36)
	local rad = (i % 2 == 0) and 1 or 0.42
	starUnit[i + 1] = {math.cos(ang) * rad, math.sin(ang) * rad}
end

local starTri = {{x = 0, y = 0}, {x = 0, y = 0}, {x = 0, y = 0}}

function UI.DrawStar(cx, cy, size, col)
	surface.SetDrawColor(col)
	draw.NoTexture()
	local r = size * 0.5
	starTri[1].x, starTri[1].y = cx, cy
	for i = 1, 10 do
		local a = starUnit[i]
		local b = starUnit[i % 10 + 1]
		starTri[2].x, starTri[2].y = cx + a[1] * r, cy + a[2] * r
		starTri[3].x, starTri[3].y = cx + b[1] * r, cy + b[2] * r
		surface.DrawPoly(starTri)
	end
end

function UI.StarsWide(size, count, gap)
	count = count or 5
	gap = gap or math.max(2, math.Round(size * 0.25))
	return count * size + (count - 1) * gap
end

function UI.DrawStars(x, y, size, rating, count, gap)
	count = count or 5
	gap = gap or math.max(2, math.Round(size * 0.25))
	local filled = math.Round(math.Clamp(tonumber(rating) or 0, 0, count))
	for i = 1, count do
		local cx = x + (i - 1) * (size + gap) + size * 0.5
		UI.DrawStar(cx, y + size * 0.5, size, i <= filled and UI.Colors.Star or UI.Colors.StarEmpty)
	end
	return UI.StarsWide(size, count, gap)
end

local chevTri = {{x = 0, y = 0}, {x = 0, y = 0}, {x = 0, y = 0}}

function UI.DrawChevron(x, y, w, h, dir, col)
	surface.SetDrawColor(col)
	draw.NoTexture()
	if dir == "left" then
		chevTri[1].x, chevTri[1].y = x + w, y
		chevTri[2].x, chevTri[2].y = x + w, y + h
		chevTri[3].x, chevTri[3].y = x, y + h * 0.5
	elseif dir == "up" then
		chevTri[1].x, chevTri[1].y = x, y + h
		chevTri[2].x, chevTri[2].y = x + w * 0.5, y
		chevTri[3].x, chevTri[3].y = x + w, y + h
	elseif dir == "down" then
		chevTri[1].x, chevTri[1].y = x, y
		chevTri[2].x, chevTri[2].y = x + w, y
		chevTri[3].x, chevTri[3].y = x + w * 0.5, y + h
	else
		chevTri[1].x, chevTri[1].y = x, y
		chevTri[2].x, chevTri[2].y = x + w, y + h * 0.5
		chevTri[3].x, chevTri[3].y = x, y + h
	end
	surface.DrawPoly(chevTri)
end

function UI.FitText(text, font, maxWidth)
	text = tostring(text or "")
	surface.SetFont(font)
	if surface.GetTextSize(text) <= maxWidth then return text end
	local truncated = text
	while #truncated > 1 and surface.GetTextSize(truncated .. "...") > maxWidth do
		truncated = string.sub(truncated, 1, -2)
	end
	return truncated .. "..."
end

function UI.Wrap(text, font, maxWidth)
	surface.SetFont(font)
	local lines = {}
	for _, para in ipairs(string.Explode("\n", tostring(text or ""))) do
		local cur = ""
		for _, word in ipairs(string.Explode(" ", para)) do
			local try = cur == "" and word or (cur .. " " .. word)
			if cur ~= "" and surface.GetTextSize(try) > maxWidth then
				lines[#lines + 1] = cur
				cur = word
			else
				cur = try
			end
		end
		lines[#lines + 1] = cur
	end
	return lines
end

function UI.DrawPlaceholder(entry, w, h, text, font, x, col)
	if entry:GetText() ~= "" then return end
	draw.SimpleText(text, font, x or UI.Scale(10), h / 2, col or UI.Colors.SubMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
end

function UI.DrawStatusPill(x, y, text, font, col, height)
	return UI.DrawPill(x, y, text, font, col, UI.Scale(8), height or UI.Scale(20))
end

function UI.SectionLabel(parent, text, accent)
	local pnl = parent:Add("Panel")
	pnl:Dock(TOP)
	pnl:SetTall(UI.Scale(30))
	pnl:DockMargin(0, 0, 0, UI.Scale(8))
	pnl.Text = text
	pnl.Accent = accent
	pnl.Paint = function(s, w, h)
		draw.SimpleText(string.upper(s.Text), "DupeMarket.14", UI.Scale(2), h / 2, UI.Colors.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		if s.RightText then
			local x = w - UI.Scale(2)
			for i = #s.RightText, 1, -1 do
				local part = s.RightText[i]
				local font = part.font or "DupeMarket.14"
				surface.SetFont(font)
				local tw = surface.GetTextSize(part.text)
				draw.SimpleText(part.text, font, x, h / 2, part.color or UI.Colors.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
				x = x - tw - UI.Scale(10)
			end
		end
	end
	return pnl
end

function UI.FormLabel(parent, text, accent)
	return UI.SectionLabel(parent, text, accent)
end

function UI.Button(parent, label, kind, onClick)
	local btn = parent:Add("DButton")
	btn:SetText("")
	btn.Label = label
	btn.Kind = kind or "secondary"

	btn.SetText = function(s, text) s.Label = text end
	btn.GetText = function(s) return s.Label end
	btn.SetFont = function(s, font) s.Font = font end
	btn.SetKind = function(s, k)
		s.Kind = k
		s:SetCursor(k == "disabled" and "arrow" or "hand")
	end
	btn.SetHoverColor = function() end
	btn.SetSolidColor = function() end
	btn.SetRoundness = function() end

	btn:SetKind(btn.Kind)

	btn.Paint = function(s, w, h)
		local def = UI.KINDS[s.Kind] or UI.KINDS.secondary
		local hover = s.Kind ~= "disabled" and UI.UpdateHover(s) or 0
		local r = math.min(UI.R.Small, math.floor(h / 2))
		if def[1].a > 0 then
			XeninUI:DrawRoundedBox(r, 0, 0, w, h, def[1])
		end
		if hover > 0.01 then
			XeninUI:DrawRoundedBox(r, 0, 0, w, h, ColorAlpha(def[2], (def[2].a or 255) * hover))
		end
		local font = s.Font or (h < UI.Scale(34) and "DupeMarket.14" or "DupeMarket.16")
		draw.SimpleText(UI.FitText(s.Label or "", font, w - UI.Scale(12)), font, w / 2, h / 2, def[3], TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		if s.Pending then
			XeninUI:DrawRoundedBox(r, 0, 0, w, h, pendingShade)
			XeninUI:DrawLoadingCircle(w / 2, h / 2, h * 0.7)
		end
	end

	btn.DoClick = function(s)
		if s.Kind == "disabled" or s.Pending then return end
		if onClick then onClick(s) end
	end

	return btn
end

local function KindFor(color)
	if color == UI.Colors.Green or color == XeninUI.Theme.Green then return "confirm" end
	if color == UI.Colors.Red or color == XeninUI.Theme.Red then return "dangerText" end
	if color == UI.Colors.Disabled then return "disabled" end
	return "secondary"
end

UI.KindFor = KindFor

function UI.SmallBtn(parent, text, color, onClick)
	local btn = UI.Button(parent, text, KindFor(color), onClick)
	btn.Color = color
	local paint = btn.Paint
	btn.Paint = function(s, w, h)
		if s.Color ~= s.PaintedColor then
			s.PaintedColor = s.Color
			s:SetKind(KindFor(s.Color))
		end
		paint(s, w, h)
	end
	return btn
end

function UI.SolidBtn(parent, text, color, onClick)
	local kind = KindFor(color)
	if color == XeninUI.Theme.Red then kind = "danger" end
	local btn = UI.Button(parent, text, kind, onClick)
	btn.Font = "DupeMarket.16"
	return btn
end

function UI.TextBox(parent, placeholder, opts)
	opts = opts or {}
	local box = parent:Add("XeninUI.TextEntry")
	box:SetBackgroundColor(opts.bg or XeninUI.Theme.Navbar)
	box:SetRounded(UI.R.Small)
	box:SetPlaceholder(placeholder or "")
	box:SetFont(opts.font or "DupeMarket.16")
	box.textentry:DockMargin(UI.Scale(12), UI.Scale(6), UI.Scale(12), UI.Scale(6))
	box.OnValueChange = function() end
	if opts.numeric then box.textentry:SetNumeric(true) end
	if opts.multiline then box:SetMultiLine(true) end
	return box
end

function UI.FixEntry(entry)
	if IsValid(entry) and not entry.OnValueChange then
		entry.OnValueChange = function() end
	end
	return entry
end

function UI.TopBar(parent, title)
	return UI.PageHeader(parent, title)
end

function UI.PageHeader(parent, title, subtitle)
	local bar = parent:Add("DPanel")
	bar:Dock(TOP)
	bar:SetTall(UI.Scale(70))
	bar:DockMargin(0, UI.Scale(6), 0, UI.Scale(12))
	bar:DockPadding(UI.Scale(16), 0, UI.Scale(16), 0)
	bar:SetPaintBackground(false)
	bar.Title = title
	bar.Subtitle = subtitle
	bar.Paint = function(s, w, h)
		XeninUI:DrawRoundedBox(UI.R.Card, 0, 0, w, h, XeninUI.Theme.Navbar)
		local pad = UI.Scale(16)
		if s.Subtitle then
			draw.SimpleText(s.Title, "DupeMarket.24", pad, UI.Scale(13), color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
			draw.SimpleText(s.Subtitle, "DupeMarket.14", pad, UI.Scale(44), UI.Colors.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		else
			draw.SimpleText(s.Title, "DupeMarket.24", pad, h / 2, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end
		if s.Stat then
			local x = w - pad - (s.StatOffset or 0)
			draw.SimpleText(string.upper(s.Stat[1]), "DupeMarket.14", x, UI.Scale(14), UI.Colors.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
			draw.SimpleText(s.Stat[2], "DupeMarket.24", x, UI.Scale(34), s.Stat[3] or color_white, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
		end
	end
	return bar
end

function UI.LoadToTool(id, own)
	if not id then return false end
	if (DupeMarket.NextToolLoad or 0) > CurTime() then return false end
	DupeMarket.NextToolLoad = CurTime() + 3

	if own then
		DupeMarket.LoadOwnToolDupe(id)
	else
		DupeMarket.LoadToolDupe(id)
	end

	if IsValid(DupeMarket.Frame) then
		DupeMarket.Frame:SetVisible(false)
	end

	local ply = LocalPlayer()
	if IsValid(ply) and not ply:HasWeapon("gmod_tool") then
		XeninUI:Notify("You are not carrying the tool gun, so there is nothing to paste with. Get the tool gun and load the dupe again.", NOTIFY_ERROR, 8, XeninUI.Theme.Red)
		return true
	end

	RunConsoleCommand("gmod_tool", "advdupe2")
	XeninUI:Notify("Loading into your dupe tool. Left click with the tool gun to paste, or press Q and find it under Marketplace Dupes", NOTIFY_GENERIC, 6, XeninUI.Theme.Green)
	return true
end

function UI.ClosePopup(pnl)
	if not IsValid(pnl) or pnl.Closing then return end
	pnl.Closing = true
	pnl:AlphaTo(0, 0.15, 0, function()
		if IsValid(pnl) then pnl:Remove() end
	end)
end

local CONFIRM = {}

function CONFIRM:Init()
	self:SetSize(ScrW(), ScrH())
	self:SetAlpha(0)
	self:AlphaTo(255, 0.15)
	self:MakePopup()
	self.Close = UI.ClosePopup
end

function CONFIRM:Setup(title, message, confirmText, callback, opts)
	opts = opts or {}
	local pad = UI.Scale(16)
	local w = UI.Scale(opts.width or 440)
	local inner = w - pad * 2 - UI.Scale(28)
	local heading = opts.heading
	local lines = message and message ~= "" and UI.Wrap(message, "DupeMarket.16", inner) or {}
	local rows = opts.rows or {}

	local cardH = UI.Scale(14)
	if heading then cardH = cardH + UI.Scale(30) end
	cardH = cardH + #lines * UI.Scale(21)
	if #rows > 0 then cardH = cardH + (#lines > 0 and UI.Scale(10) or 0) + UI.Scale(48) end
	cardH = cardH + UI.Scale(12)

	local noteH = opts.note and UI.Scale(32) or 0
	local h = 40 + UI.Scale(12) + cardH + noteH + UI.Scale(14) + UI.Scale(40) + UI.Scale(16)

	self:SetBackgroundWidth(w)
	self:SetBackgroundHeight(h)
	self:SetTitle(title or "Confirm")

	local body = self.background:Add("Panel")
	body:Dock(FILL)
	body:DockPadding(pad, UI.Scale(12), pad, UI.Scale(16))

	local card = body:Add("Panel")
	card:Dock(TOP)
	card:SetTall(cardH)
	card.Paint = function(s, cw, ch)
		XeninUI:DrawRoundedBox(UI.R.Small, 0, 0, cw, ch, XeninUI.Theme.Navbar)
		local x = UI.Scale(14)
		local y = UI.Scale(14)
		if heading then
			draw.SimpleText(UI.FitText(heading, "DupeMarket.20", cw - x * 2), "DupeMarket.20", cw / 2, y, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
			y = y + UI.Scale(30)
		end
		for _, ln in ipairs(lines) do
			draw.SimpleText(ln, "DupeMarket.16", x, y, UI.Colors.TextPrimary, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
			y = y + UI.Scale(21)
		end
		if #rows > 0 then
			if #lines > 0 then y = y + UI.Scale(10) end
			local colW = (cw - x * 2) / #rows
			for i, row in ipairs(rows) do
				local last = i == #rows and #rows > 1
				local rx = last and (cw - x) or (x + colW * (i - 1))
				local align = last and TEXT_ALIGN_RIGHT or TEXT_ALIGN_LEFT
				draw.SimpleText(string.upper(row[1]), "DupeMarket.14", rx, y, UI.Colors.Muted, align, TEXT_ALIGN_TOP)
				draw.SimpleText(row[2], "DupeMarket.20", rx, y + UI.Scale(20), row[3] or color_white, align, TEXT_ALIGN_TOP)
			end
		end
	end

	if opts.note then
		local note = body:Add("Panel")
		note:Dock(TOP)
		note:SetTall(noteH)
		note:DockMargin(0, UI.Scale(4), 0, 0)
		note.Paint = function(s, nw, nh)
			local n = opts.note
			draw.SimpleText(n[1], "DupeMarket.14", UI.Scale(2), nh / 2, UI.Colors.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			draw.SimpleText(isfunction(n[2]) and n[2]() or n[2], "DupeMarket.16", nw - UI.Scale(2), nh / 2, n[3] or UI.Colors.TextPrimary, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		end
	end

	local buttons = body:Add("Panel")
	buttons:Dock(BOTTOM)
	buttons:SetTall(UI.Scale(40))

	local cancel = UI.Button(buttons, opts.cancelText or "Cancel", "secondary", function()
		self:Close()
	end)
	cancel:Dock(LEFT)
	cancel:SetWide(UI.Scale(130))

	local confirm = UI.Button(buttons, confirmText or "Confirm", opts.danger and "danger" or "confirm", function(btn)
		if btn.Sent then return end
		btn.Sent = true
		if callback then callback() end
		self:Close()
	end)
	confirm:Dock(FILL)
	confirm:DockMargin(UI.Scale(8), 0, 0, 0)
	self.ConfirmButton = confirm
end

vgui.Register("DupeMarket.Confirm", CONFIRM, "XeninUI.Popup")

function UI.Confirm(title, message, confirmText, callback, opts)
	local popup = vgui.Create("DupeMarket.Confirm")
	popup:Setup(title, message, confirmText, callback, opts)
	return popup
end

function UI.PaintLoading(w, h, r)
	XeninUI:DrawLoadingCircle(w / 2, h / 2, r or UI.Scale(60))
end

function UI.DrawStateText(w, h, text, font)
	draw.SimpleText(text, font or "DupeMarket.20", w / 2, h / 2, UI.Colors.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

function UI.PaintPanelState(pnl, w, h)
	if pnl.Loading then
		UI.PaintLoading(w, h)
		return true
	end
	if pnl.LoadFailed then
		UI.DrawStateText(w, h, "Could not load, click to try again")
		return true
	end
	return false
end

function UI.BeginRequest(pnl, timerName, sendFn)
	pnl.Loading = true
	pnl.LoadFailed = false
	pnl.RequestTimer = timerName
	sendFn()
	timer.Create(timerName, 8, 2, function()
		if not IsValid(pnl) then
			timer.Remove(timerName)
			return
		end
		if timer.RepsLeft(timerName) > 0 then
			sendFn()
		else
			pnl.Loading = false
			pnl.LoadFailed = true
		end
	end)
end

function UI.EndRequest(pnl)
	if pnl.RequestTimer then
		timer.Remove(pnl.RequestTimer)
	end
	pnl.Loading = false
	pnl.LoadFailed = false
end

function UI.Dropdown(anchor, opts)
	opts = opts or {}
	if IsValid(UI.ActiveDropdown) then
		UI.ActiveDropdown:Remove()
	end
	local items = opts.items or {}
	local width = opts.width or math.max(anchor:GetWide(), UI.Scale(160))
	local rowH = UI.Scale(34)
	local maxListH = opts.maxH or UI.Scale(340)
	local pad = UI.Scale(6)
	local searchH = opts.search and UI.Scale(34) or 0

	local pnl = vgui.Create("Panel")
	UI.ActiveDropdown = pnl
	pnl.Paint = function(s, w, h)
		XeninUI:DrawRoundedBox(UI.R.Card, 0, 0, w, h, XeninUI.Theme.Navbar)
		XeninUI:DrawRoundedBox(UI.R.Card, 0, 0, w, h, dropdownLift)
	end

	local listH = math.min(math.max(#items, 1) * rowH, maxListH)
	local totalH = listH + pad * 2 + searchH + (opts.search and pad or 0)
	local ax, ay = anchor:LocalToScreen(0, anchor:GetTall() + 4)
	if ay + totalH > ScrH() then
		local ux, uy = anchor:LocalToScreen(0, 0)
		ax, ay = ux, uy - totalH - 4
	end
	if ax + width > ScrW() then
		ax = ScrW() - width - 4
	end
	if opts.alignRight then
		local rx = anchor:LocalToScreen(anchor:GetWide(), 0)
		ax = math.max(4, rx - width)
	end
	pnl:SetSize(width, totalH)
	pnl:SetPos(ax, ay)
	pnl:MakePopup()
	pnl:SetKeyboardInputEnabled(opts.search and true or false)

	local searchBox
	if opts.search then
		searchBox = UI.TextBox(pnl, opts.searchText or "Search", { bg = XeninUI.Theme.Background, font = "DupeMarket.14" })
		searchBox:Dock(TOP)
		searchBox:DockMargin(pad, pad, pad, 0)
		searchBox:SetTall(searchH)
	end

	local scroll = pnl:Add("XeninUI.Scrollpanel.Wyvern")
	scroll:Dock(FILL)
	scroll:DockMargin(pad, pad, pad, pad)

	local function Rebuild(filter)
		scroll:Clear()
		filter = string.lower(filter or "")
		local shown = 0
		for _, item in ipairs(items) do
			if filter == "" or string.find(string.lower(item.text or ""), filter, 1, true) then
				shown = shown + 1
				local row = scroll:Add("DButton")
				row:Dock(TOP)
				row:SetTall(rowH)
				row:DockMargin(0, 0, 0, 2)
				row:SetText("")
				row.Item = item
				row.Paint = function(s, w, h)
					UI.UpdateHover(s)
					if s.HoverAmt > 0.01 then
						XeninUI:DrawRoundedBox(UI.R.Small, 0, 0, w, h, ColorAlpha(color_white, UI.HoverAlpha * s.HoverAmt))
					end
					local col = s.Item.color or (s.HoverAmt > 0.5 and color_white or UI.Colors.TextSecondary)
					draw.SimpleText(UI.FitText(s.Item.text, "DupeMarket.16", w - UI.Scale(20)), "DupeMarket.16", UI.Scale(10), h / 2, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
				end
				row.DoClick = function(s)
					if s.Item.onSelect then s.Item.onSelect() end
					if IsValid(pnl) then pnl:Remove() end
				end
			end
		end
		if shown == 0 then
			local lbl = scroll:Add("DPanel")
			lbl:Dock(TOP)
			lbl:SetTall(rowH)
			lbl:SetPaintBackground(false)
			lbl.Paint = function(s, w, h)
				draw.SimpleText(opts.emptyText or "Nothing found", "DupeMarket.16", w / 2, h / 2, UI.Colors.SubMuted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			end
		end
	end

	if IsValid(searchBox) and IsValid(searchBox.textentry) then
		searchBox.textentry:SetUpdateOnType(true)
		searchBox.textentry.OnValueChange = function(_, text)
			Rebuild(text)
		end
	end

	Rebuild("")

	pnl.SetItems = function(s, newItems, newEmptyText)
		items = newItems or {}
		if newEmptyText then
			opts.emptyText = newEmptyText
		end
		Rebuild((IsValid(searchBox) and IsValid(searchBox.textentry)) and searchBox.textentry:GetValue() or "")
	end

	pnl.CanClose = false
	pnl.Think = function(s)
		if not IsValid(anchor) then
			s:Remove()
			return
		end
		if not input.IsMouseDown(MOUSE_LEFT) and not input.IsMouseDown(MOUSE_RIGHT) then
			s.CanClose = true
			return
		end
		if not s.CanClose then return end
		local mx, my = gui.MousePos()
		local x, y = s:LocalToScreen(0, 0)
		if mx < x or my < y or mx > x + s:GetWide() or my > y + s:GetTall() then
			s:Remove()
		end
	end

	return pnl
end

