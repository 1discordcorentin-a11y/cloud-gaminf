-- oink.industries
-- lua source: addons/mutiny/lua/chifumas/core/agenda.lua
if CHIFUMAS_LOADED then return end

local LocalPlayer = LocalPlayer

chifumas.Agenda = false

local agenda_none = chifumas.GetLanguage("agenda_none") or "No agenda"
local laws_none = chifumas.GetLanguage("laws_none") or "No laws"

local hasPlayerLoaded = IsValid(LocalPlayer())

local WIDTH = 360
local AGENDA_H = 142

local gradient = Material("gui/gradient_up")
local plateCol = Color(13, 13, 13, 220)
local shadowCol = Color(0, 0, 0, 200)
local whiteCol = Color(255, 255, 255)
local bodyCol = Color(205, 205, 205)
local mutedCol = Color(150, 150, 150)
local faintCol = Color(105, 105, 105)
local moneyCol = Color(46, 204, 113)

local agendaAccent = Color(88, 209, 187)
local govAccent = Color(46, 204, 113)
local lawsAccent = Color(241, 196, 15)

local function Font(size, ss)
	return "JobCreator:" .. math.Clamp(math.Round(size * ss), 1, 100)
end

local function Text(str, font, x, y, col, ax, ay, offset)
	str = tostring(str)
	surface.SetFont(font)
	local dx, dy = 0, 0
	if ax == TEXT_ALIGN_CENTER or ax == TEXT_ALIGN_RIGHT or ay == TEXT_ALIGN_CENTER or ay == TEXT_ALIGN_BOTTOM then
		local tw, th = surface.GetTextSize(str)
		if ax == TEXT_ALIGN_CENTER then dx = tw / 2 elseif ax == TEXT_ALIGN_RIGHT then dx = tw end
		if ay == TEXT_ALIGN_CENTER then dy = th / 2 elseif ay == TEXT_ALIGN_BOTTOM then dy = th end
	end
	surface.SetTextPos(math.ceil(x + offset - dx), math.ceil(y + offset - dy))
	surface.SetTextColor(shadowCol.r, shadowCol.g, shadowCol.b, shadowCol.a)
	surface.DrawText(str)
	surface.SetTextPos(math.ceil(x - dx), math.ceil(y - dy))
	if col then
		surface.SetTextColor(col.r, col.g, col.b, col.a)
	else
		surface.SetTextColor(255, 255, 255, 255)
	end
	surface.DrawText(str)
end

local function Card(x, y, w, h, accent, ss)
	MutinyHUD.Blur(x, y, w, h, 1)

	surface.SetDrawColor(accent.r, accent.g, accent.b, 255 * 0.3)
	surface.SetMaterial(gradient)
	surface.DrawTexturedRectUV(math.Round(x), math.Round(y), math.Round(w), math.Round(h), 0, 0.004, 1, 0.996)

	draw.RoundedBoxEx(8 * ss, x, y, w, h, plateCol, true, true, false, false)

	if MutinyHUD.SeasonPattern then
		MutinyHUD.SeasonPattern(x, y, w, h)
	end

	draw.RoundedBox(0, x, y + h - 2 * ss, w, 2 * ss, accent)
end

local function Lines(value, font, width)
	value = string.gsub(value, "//", "\n")
	value = string.gsub(value, "\\n", "\n")
	return string.Explode("\n", DarkRP.textWrap(value, font, width))
end

local function LineHeight(font)
	surface.SetFont(font)
	local _, h = surface.GetTextSize("Ag")
	return h
end

local function SortVotes()
	if not chifumas.SortVotes then return end

	chifumas.SortVotes()
end

hook.Add("addLaw", "Chifumas_UpdateLawsOnAddLaw", function(num, law)
	if hasPlayerLoaded then
		chat.AddText("{blue MUTINY Laws |} Law #" .. num .. " has been added: {green " .. law .. "} - Press Tab to view the current laws.")
	end
end)

hook.Add("removeLaw", "Chifumas_UpdateLawsOnRemoveLaw", function(num, law)
	if hasPlayerLoaded and law then
		chat.AddText("{blue MUTINY Laws |} Law {red #" .. num .. "}:" .. "{red " .. law .. "} " .. "has been removed. Press Tab to view the current laws.")
	end
end)

hook.Remove("resetLaws", "Chifumas_UpdateLawsOnResetLaws")
hook.Remove("DarkRPVarChanged", "Chifumas_Agenda")
hook.Remove("InitPostEntity", "ChifumasAgendaCache")

hook.Add("InitPostEntity", "Chifumas_UpdateLaws", function()
	hasPlayerLoaded = true
end)

local agendaRaw, agendaFont, agendaLines, agendaLineH

local function AgendaLayout(raw, ss)
	local font = Font(16, ss)
	if raw == agendaRaw and font == agendaFont then return agendaLines, agendaLineH, font end

	local width = (WIDTH - 24) * ss
	local lineH = LineHeight(font)
	local maxLines = math.max(1, math.floor(((AGENDA_H - 52) * ss) / lineH))
	local lines = Lines(raw, font, width)

	if #lines > maxLines then
		local last = string.gsub(lines[maxLines], "[%s%.,;:]+$", "")
		surface.SetFont(font)
		local dots = surface.GetTextSize("...")
		lines[maxLines] = MutinyHUD.TrimTo(last, font, width - dots)
		if string.sub(lines[maxLines], -3) ~= "..." then
			lines[maxLines] = lines[maxLines] .. "..."
		end
		for i = #lines, maxLines + 1, -1 do lines[i] = nil end
	end

	agendaRaw, agendaFont, agendaLines, agendaLineH = raw, font, lines, lineH
	return lines, lineH, font
end

local lawsKey, lawsRows, lawsBodyH

local function LawsLayout(laws, ss)
	local font = Font(16, ss)
	local key = table.concat(laws, "\1") .. "|" .. font
	if key == lawsKey then return lawsRows, lawsBodyH, font end

	local lineH = LineHeight(font)
	local gap = math.Round(5 * ss)
	local rows, total = {}, 0

	surface.SetFont(font)
	local numW = surface.GetTextSize(#laws .. ".") + math.Round(8 * ss)
	local width = (WIDTH - 24) * ss - numW

	if #laws == 0 then
		rows[1] = { lines = { laws_none }, y = 0 }
		total = lineH
		numW = 0
	end

	for i, law in ipairs(laws) do
		local lines = Lines(tostring(law), font, width)
		rows[#rows + 1] = { num = i .. ".", lines = lines, y = total }
		total = total + #lines * lineH + gap
	end

	if #laws > 0 then total = total - gap end

	rows.numW = numW
	rows.lineH = lineH

	lawsKey, lawsRows, lawsBodyH = key, rows, total
	return rows, total, font
end

local gwDetail = {
	minigame = function() return "Mini-game in progress" end,
	delivery = function() return GovWork.DeliveryPhase == 1 and "Pick up the food tray" or "Take the tray to the jail" end,
	patrol = function() return "Checkpoint " .. (GovWork.PatrolProgress or 0) .. " of " .. (GovWork.PatrolTotal or 0) end,
}

local function DrawGovWork(lp, x, y, ss)
	local state = GovWork.ClientState or "idle"
	local info = GovWork.ClientTask and GovWork.TaskInfo and GovWork.TaskInfo[GovWork.ClientTask]
	local accent = govAccent

	local status, statusCol = "Waiting for your next task", mutedCol
	local detail, distance

	if info and state ~= "idle" then
		status, statusCol = info.name, whiteCol
		detail = gwDetail[state] and gwDetail[state]()

		if (state == "walking" or state == "patrol" or state == "delivery") and GovWork.ClientTarget then
			distance = math.ceil(lp:GetPos():Distance(GovWork.ClientTarget) / 52.5) .. "m"
		end
	end

	local w = WIDTH * ss
	local h = (detail and 108 or 88) * ss
	local pad = 12 * ss
	local big = math.Round(2 * ss)
	local small = math.max(1, math.Round(1 * ss))

	Card(x, y, w, h, accent, ss)

	Text("Government Work", Font(17, ss), x + pad, y + 10 * ss, accent, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP, big)
	Text("!stopwork to turn off", Font(14, ss), x + w - pad, y + 20 * ss, faintCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER, small)

	local right = x + w - pad

	if distance then
		Text(distance, Font(16, ss), right, y + 46 * ss, whiteCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER, small)
		surface.SetFont(Font(16, ss))
		right = right - surface.GetTextSize(distance) - 12 * ss
	end

	Text(MutinyHUD.TrimTo(status, Font(16, ss), right - x - pad), Font(16, ss), x + pad, y + 46 * ss, statusCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER, small)

	if detail then
		Text(detail, Font(15, ss), x + pad, y + 66 * ss, mutedCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER, small)
	end

	local tasks = GovWork.SessionTasks or 0
	local moneyY = y + h - 20 * ss

	Text(DarkRP.formatMoney(GovWork.SessionEarnings or 0), Font(16, ss), x + pad, moneyY, moneyCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER, small)
	Text(tasks .. (tasks == 1 and " task done" or " tasks done"), Font(15, ss), x + w - pad, moneyY, mutedCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER, small)
end

hook.Add("HUDPaint", "Chifumas_Agenda", function()
	local lp = LocalPlayer()
	if not IsValid(lp) or not lp.getAgendaTable then return end

	local ss = ScrH() / 1080
	local agenda = lp:getAgendaTable()
	local x = 20 * ss
	local nextY = 20 * ss

	if agenda then
		local raw = lp:getDarkRPVar("agenda")
		if not raw or raw == "" then raw = agenda_none end

		local lines, lineH, font = AgendaLayout(raw, ss)
		local h = math.min(AGENDA_H * ss, 38 * ss + #lines * lineH + 14 * ss)

		if MutinyHUD.Begin("chifumas.agenda") then
			local pad = 12 * ss
			local small = math.max(1, math.Round(1 * ss))

			Card(x, nextY, WIDTH * ss, h, agendaAccent, ss)
			Text(MutinyHUD.TrimTo(agenda.Title or "Agenda", Font(17, ss), (WIDTH - 24) * ss), Font(17, ss), x + pad, nextY + 10 * ss, agendaAccent, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP, math.Round(2 * ss))

			local ty = nextY + 38 * ss
			for i, line in ipairs(lines) do
				Text(line, font, x + pad, ty + (i - 1) * lineH, bodyCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP, small)
			end

			MutinyHUD.End()
		end

		nextY = nextY + h + 8 * ss

		if not chifumas.Agenda then
			chifumas.Agenda = true
			SortVotes()
		end
	elseif chifumas.Agenda then
		chifumas.Agenda = false
		SortVotes()
	end

	if GovWork and GovWork.IsGovernment and GovWork.IsGovernment(lp) and GovWork.WorkEnabled ~= false and MutinyHUD.Begin("chifumas.govwork") then
		DrawGovWork(lp, x, nextY, ss)
		MutinyHUD.End()
	end

	if not input.IsKeyDown(KEY_TAB) or not DarkRP.getLaws then
		if chifumas.Laws then
			chifumas.Laws = false
			SortVotes()
		end

		return
	end

	if MutinyHUD.Begin("chifumas.laws") then
		local laws = DarkRP.getLaws() or {}
		local rows, bodyH, font = LawsLayout(laws, ss)
		local w = WIDTH * ss
		local lx = ScrW() - (WIDTH + 20) * ss
		local ly = 20 * ss
		local pad = 12 * ss
		local h = 38 * ss + bodyH + 14 * ss
		local small = math.max(1, math.Round(1 * ss))

		Card(lx, ly, w, h, lawsAccent, ss)
		Text("Laws", Font(17, ss), lx + pad, ly + 10 * ss, lawsAccent, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP, math.Round(2 * ss))

		if #laws > 0 then
			Text(#laws == 1 and "1 law" or (#laws .. " laws"), Font(14, ss), lx + w - pad, ly + 20 * ss, faintCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER, small)
		end

		local top = ly + 38 * ss
		for _, row in ipairs(rows) do
			if row.num then
				Text(row.num, font, lx + pad, top + row.y, mutedCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP, small)
			end

			for i, line in ipairs(row.lines) do
				Text(line, font, lx + pad + rows.numW, top + row.y + (i - 1) * rows.lineH, row.num and bodyCol or mutedCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP, small)
			end
		end

		MutinyHUD.End()
	end

	if not chifumas.Laws then
		chifumas.Laws = true
		SortVotes()
	end
end)

