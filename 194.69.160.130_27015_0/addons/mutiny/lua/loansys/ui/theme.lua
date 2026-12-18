-- oink.industries
-- lua source: addons/mutiny/lua/loansys/ui/theme.lua
LoanSys.UI = LoanSys.UI or {}

local UI = LoanSys.UI

local function registerFonts()
	if not XeninUI or not XeninUI.CreateFont then return end
	XeninUI:CreateFont("LoanSys.14", 14)
	XeninUI:CreateFont("LoanSys.16", 16)
	XeninUI:CreateFont("LoanSys.20", 20)
	XeninUI:CreateFont("LoanSys.28", 28)
	XeninUI:CreateFont("LoanSys.48", 48)
end

registerFonts()
hook.Add("XeninUI.Loaded", "LoanSys.UI.Fonts", registerFonts)

function UI.S(v)
	return math.Round(v * (ScrH() / 1080))
end

function UI.FrameSize()
	local w = math.Clamp(ScrW() * 0.68, UI.S(1100), UI.S(1380))
	local h = math.Clamp(ScrH() * 0.8, UI.S(660), UI.S(860))
	return math.Round(w), math.Round(h)
end

UI.Text = Color(220, 220, 220)
UI.Muted = Color(150, 150, 150)
UI.Dim = Color(105, 105, 105)
UI.Neutral = Color(150, 155, 165)
UI.DividerCol = Color(255, 255, 255, 14)
UI.Track = Color(255, 255, 255, 16)
UI.Page = Color(30, 30, 30)
UI.Panel = Color(41, 41, 41)
UI.Well = Color(30, 30, 30)
UI.Row = Color(49, 49, 49)
UI.RowSel = Color(56, 56, 56)
UI.Section = UI.Panel

function UI.Accent()
	return XeninUI.Theme.Accent
end

function UI.Navbar()
	return XeninUI.Theme.Navbar
end

function UI.Background()
	return XeninUI.Theme.Background
end

function UI.Green()
	return XeninUI.Theme.Green
end

function UI.Red()
	return XeninUI.Theme.Red
end

function UI.Money(v)
	return DarkRP.formatMoney(math.floor(tonumber(v) or 0))
end

function UI.Hover(pnl, on, speed)
	pnl.HoverAmt = pnl.HoverAmt or 0
	local rate = FrameTime() * (speed or 10)
	if on then
		pnl.HoverAmt = math.min(1, pnl.HoverAmt + rate)
	else
		pnl.HoverAmt = math.max(0, pnl.HoverAmt - rate)
	end
	return pnl.HoverAmt
end

function UI.LeftStripe(w, h, accent, hoverAmt)
	local r = UI.S(6)
	XeninUI:DrawRoundedBox(r, 0, 0, w, h, UI.Row)
	if hoverAmt and hoverAmt > 0.01 then
		XeninUI:DrawRoundedBox(r, 0, 0, w, h, ColorAlpha(color_white, 8 * hoverAmt))
	end
end

function UI.TopStripe(w, h, accent, hoverAmt)
	UI.LeftStripe(w, h, accent, hoverAmt)
end

function UI.DrawDivider(x, y, w)
	surface.SetDrawColor(UI.DividerCol)
	surface.DrawRect(x, y, w, 1)
end

function UI.Pill(x, y, text, color, height)
	height = height or UI.S(20)
	local padX = UI.S(10)
	surface.SetFont("LoanSys.14")
	local tw = surface.GetTextSize(text)
	local w = tw + padX * 2
	XeninUI:DrawRoundedBox(height / 2, x, y, w, height, ColorAlpha(color, 50))
	draw.SimpleText(text, "LoanSys.14", x + w / 2, y + height / 2, color, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	return w, height
end

function UI.PillWide(text)
	surface.SetFont("LoanSys.14")
	return surface.GetTextSize(text) + UI.S(10) * 2
end

function UI.Stat(x, y, kicker, value, valueColor, alignRight, maxWidth)
	local align = alignRight and TEXT_ALIGN_RIGHT or TEXT_ALIGN_LEFT
	local kickerTxt = string.upper(kicker)
	local valueTxt = tostring(value)
	if maxWidth and maxWidth > 0 then
		kickerTxt = UI.FitText(kickerTxt, "LoanSys.14", maxWidth)
		valueTxt = UI.FitText(valueTxt, "LoanSys.20", maxWidth)
	end
	draw.SimpleText(kickerTxt, "LoanSys.14", x, y, UI.Muted, align, TEXT_ALIGN_TOP)
	draw.SimpleText(valueTxt, "LoanSys.20", x, y + UI.S(18), valueColor or UI.Text, align, TEXT_ALIGN_TOP)
end

function UI.Progress(x, y, w, h, frac, color)
	XeninUI:DrawRoundedBox(h / 2, x, y, w, h, UI.Track)
	frac = math.Clamp(tonumber(frac) or 0, 0, 1)
	if frac > 0 then
		XeninUI:DrawRoundedBox(h / 2, x, y, math.max(h, w * frac), h, color or UI.Accent())
	end
end

function UI.FitText(text, font, maxWidth)
	text = utf8.force(tostring(text or ""))
	surface.SetFont(font)
	if surface.GetTextSize(text) <= maxWidth then return text end
	local count = utf8.len(text) or #text
	local trimmed = text
	while count > 1 and surface.GetTextSize(trimmed .. "...") > maxWidth do
		count = count - 1
		trimmed = utf8.sub(text, 1, count)
	end
	return trimmed .. "..."
end

function UI.RelativeTime(seconds)
	seconds = tonumber(seconds) or 0
	if seconds <= 0 then return "now" end
	local d = math.floor(seconds / 86400)
	local h = math.floor((seconds % 86400) / 3600)
	local m = math.floor((seconds % 3600) / 60)
	if d > 0 then return string.format("%dd %dh", d, h) end
	if h > 0 then return string.format("%dh %dm", h, m) end
	if m > 0 then return string.format("%dm", m) end
	return seconds .. "s"
end

function UI.DateText(ts)
	ts = tonumber(ts) or 0
	if ts == 0 then return "-" end
	return os.date("%b %d, %Y", ts)
end

function UI.TierColor(rgb)
	if not rgb then return UI.Neutral end
	return Color(rgb[1] or 200, rgb[2] or 200, rgb[3] or 200)
end

function UI.StatusAccent(status, strikes, seizure)
	if seizure then return UI.Red() end
	if status == "active" then
		if (tonumber(strikes) or 0) > 0 then return UI.Red() end
		return UI.Accent()
	end
	if status == "completed" then return UI.Green() end
	if status == "defaulted" then return UI.Red() end
	return UI.Neutral
end

function UI.PillForStatus(status, strikes)
	strikes = tonumber(strikes) or 0
	if status == "active" then
		if strikes > 0 then return strikes .. " MISSED", UI.Red() end
		return "CURRENT", UI.Accent()
	end
	if status == "completed" then return "REPAID", UI.Green() end
	if status == "defaulted" then return "DEFAULTED", UI.Red() end
	if status == "pending" then return "PENDING", UI.Neutral end
	return string.upper(tostring(status or "")), UI.Neutral
end

function UI.SectionLabel(parent, text, accent)
	local pnl = parent:Add("Panel")
	pnl:Dock(TOP)
	pnl:SetTall(UI.S(30))
	pnl:DockMargin(0, 0, 0, UI.S(8))
	pnl.Text = text
	pnl.Accent = accent
	pnl.Paint = function(s, w, h)
		draw.SimpleText(string.upper(s.Text), "LoanSys.14", 0, h / 2, UI.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end
	return pnl
end

function UI.PageHeader(parent, title, subtitle)
	local pnl = parent:Add("Panel")
	pnl.Title = title
	pnl.Subtitle = subtitle or ""
	pnl.Paint = function(s, w, h)
		draw.SimpleText(s.Title, "LoanSys.28", 0, UI.S(2), color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		if s.Subtitle ~= "" then
			draw.SimpleText(s.Subtitle, "LoanSys.14", 0, UI.S(34), UI.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		end
	end
	return pnl
end

function UI.Btn(parent, text, color, onClick)
	local btn = parent:Add("XeninUI.ButtonV2")
	btn:SetText(string.upper(text))
	btn:SetFont("LoanSys.16")
	btn:SetSolidColor(color)
	btn.DoClick = function()
		if onClick then onClick(btn) end
	end
	return btn
end

function UI.SmallBtn(parent, text, color, onClick)
	local btn = parent:Add("DButton")
	btn:SetText("")
	btn.Label = text
	btn.Color = color
	btn.Paint = function(s, w, h)
		XeninUI:DrawRoundedBox(h / 2, 0, 0, w, h, UI.Background())
		if not s:IsEnabled() then
			draw.SimpleText(s.Label, "LoanSys.14", w / 2, h / 2, UI.Dim, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			return
		end
		UI.Hover(s, s:IsHovered())
		if s.HoverAmt > 0.01 then
			XeninUI:DrawRoundedBox(h / 2, 0, 0, w, h, ColorAlpha(s.Color, 170 * s.HoverAmt))
		end
		draw.SimpleText(s.Label, "LoanSys.14", w / 2, h / 2, s.HoverAmt > 0.5 and color_white or s.Color, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	btn.DoClick = function(s)
		if onClick then onClick(s) end
	end
	return btn
end

function UI.Tab(parent, label)
	local btn = parent:Add("DButton")
	btn:SetText("")
	btn.Label = label
	btn.Selected = false
	btn.Paint = function(s, w, h)
		UI.Hover(s, s:IsHovered())
		if s.Selected then
			XeninUI:DrawRoundedBox(UI.S(6), 0, 0, w, h, UI.RowSel)
		else
			XeninUI:DrawRoundedBox(UI.S(6), 0, 0, w, h, UI.Row)
			if s.HoverAmt > 0.01 then
				XeninUI:DrawRoundedBox(UI.S(6), 0, 0, w, h, ColorAlpha(color_white, 8 * s.HoverAmt))
			end
		end
		draw.SimpleText(s.Label, "LoanSys.16", w / 2, h / 2, s.Selected and UI.Text or UI.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	return btn
end

function UI.Confirm(title, message, confirmText, callback)
	XeninUI:SimpleQuery(title, message, confirmText, callback, "Cancel")
end

function UI.PaintLoading(w, h)
	XeninUI:DrawLoadingCircle(w / 2, h / 2, UI.S(56))
end

function UI.PaintPanelState(pnl, w, h)
	if pnl.Loading then
		UI.PaintLoading(w, h)
		return true
	end
	if pnl.LoadFailed then
		draw.SimpleText("Failed to load - click to retry", "LoanSys.20", w / 2, h / 2, UI.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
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

function UI.LoanNumbers(l)
	local n = {}
	n.per = tonumber(l.per_payment) or 0
	n.count = tonumber(l.payment_count) or 0
	n.made = tonumber(l.payments_made) or 0
	n.owed = tonumber(l.payments_owed) or 0
	n.fees = tonumber(l.fees_accrued) or 0
	n.strikes = tonumber(l.strikes) or 0
	n.threshold = tonumber(l.threshold) or 0
	if n.threshold <= 0 then
		local cCount = tonumber(l.collateral_count) or 0
		local cStrikes = tonumber(l.collateral_strikes) or 0
		n.threshold = (cCount > 0 and cStrikes > 0) and cStrikes or 2
	end
	n.nextAmt = n.owed > 0 and (n.owed * n.per + n.fees) or n.per
	n.payoff = math.max(0, (n.count - n.made) * n.per + n.fees)
	return n
end

function UI.LoanRowBase(active, strikes)
	local h = active and UI.S(132) or UI.S(118)
	if active and (tonumber(strikes) or 0) > 0 then
		h = h + UI.S(20)
	end
	return h
end

function UI.NotesExtra(count)
	if (count or 0) <= 0 then return 0 end
	return UI.S(8) + count * UI.S(18)
end

function UI.OfferRowBase()
	return UI.S(118)
end

