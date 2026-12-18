-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_world/mayorvoting/cl_voting.lua
VOTING = VOTING or {}

local T = VOTING.Theme

local MENU = {
	Text = Color(220, 220, 220),
	Muted = Color(150, 150, 150),
	Faint = Color(105, 105, 105),
	Gold = Color(255, 200, 50),
	Green = Color(46, 204, 113),
	Red = Color(230, 58, 64),
}

local HUD = {
	Text = Color(235, 235, 235),
	Muted = Color(160, 160, 160),
	Dim = Color(110, 110, 110),
	Card = Color(255, 255, 255, 10),
	Well = Color(0, 0, 0, 120),
	Track = Color(255, 255, 255, 16),
	Win = Color(255, 205, 90, 28),
	Pick = Color(46, 204, 113, 24),
	Lost = Color(13, 13, 13, 170),
}

local KINDS = {
	confirm = { Color(46, 204, 113), Color(60, 220, 128), Color(21, 21, 21) },
	danger = { Color(49, 49, 49), Color(56, 56, 56), Color(230, 58, 64) },
	disabled = { Color(30, 30, 30), Color(30, 30, 30), Color(105, 105, 105) },
}

local function ss() return ScrH() / 1080 end
local sc = MutinyUI.S
local Font = MutinyUI.Font

local function easeOutQuart(t) return 1 - (1 - t) ^ 4 end
local function easeOutBack(t)
	local c1 = 1.70158
	local c3 = c1 + 1
	return 1 + c3 * (t - 1) ^ 3 + c1 * (t - 1) ^ 2
end

local function text(str, font, x, y, col, ax, ay)
	draw.SimpleText(str, font, math.Round(x), math.Round(y), col, ax, ay)
end

local function hover(pnl, speed)
	pnl.HoverAmt = pnl.HoverAmt or 0
	local rate = FrameTime() * (speed or 10)
	if pnl:IsHovered() then
		pnl.HoverAmt = math.min(1, pnl.HoverAmt + rate)
	else
		pnl.HoverAmt = math.max(0, pnl.HoverAmt - rate)
	end
	return pnl.HoverAmt
end

local fit = MutinyUI.Fit

local function clock(t)
	t = math.max(0, t)
	return string.format("%01d:%02d", math.floor(t / 60), math.floor(t % 60))
end

local function money(n)
	if DarkRP and DarkRP.formatMoney then return DarkRP.formatMoney(n or 0) end
	return "$" .. tostring(n or 0)
end

local suppressed = MutinyUI.Suppressed

local function restY(w, h)
	local y = sc(50)
	if MutinyHUD.Hidden("events.banner") then return y end

	local bx, by, scale = MutinyHUD.Origin("events.banner")
	local bottom = by

	for _, banner in ipairs(MutinyHUD.Banners) do
		if IsValid(banner) and banner:IsVisible() and banner:GetAlpha() > 0 then
			bottom = bottom + (banner:GetTall() + sc(6)) * scale
		end
	end

	if bottom == by then return y end

	local px = (ScrW() - w) / 2
	local overlaps = bx < px + w and bx + sc(560) * scale > px and by < y + h and bottom > y
	if not overlaps then return y end
	if bottom + h > ScrH() then return y end

	return math.Round(bottom)
end

local FRAME_FOV = 36

local function framePlayerModel(mdl, model)
	mdl:SetModel(model or "models/player/kleiner.mdl")
	mdl:SetMouseInputEnabled(false)
	mdl:SetFOV(FRAME_FOV)

	function mdl:LayoutEntity(ent)
		if not IsValid(ent) then return end

		local w, h = self:GetSize()
		if w > 4 and h > 4 and (self.FramedW ~= w or self.FramedH ~= h) then
			local mn, mx = ent:GetModelBounds()
			if not mn or not mx or (mx - mn):Length() < 1 then
				mn, mx = ent:GetRenderBounds()
			end

			if mn and mx and (mx - mn):Length() >= 1 then
				self.FramedW, self.FramedH = w, h

				local tall = math.max(mx.z - mn.z, 16)
				local look = Vector(0, 0, mx.z - tall * (self.FrameLook or 0.11))

				local halfH = math.rad(FRAME_FOV) * 0.5
				local halfV = math.atan(math.tan(halfH) * (h / w))
				local dist = (tall * (self.FrameTall or 0.22)) / math.max(math.tan(halfV), 0.01)

				self:SetLookAt(look)
				self:SetCamPos(look + Vector(dist, 0, 0))
			end
		end

		local amp = self.SwayAmp or 7
		local spd = self.SwaySpeed or 0.5
		ent:SetAngles(Angle(0, math.sin(SysTime() * spd + (self.SwayPhase or 0)) * amp, 0))
	end
end

VOTING.Vote = VOTING.Vote or {}
local V = VOTING.Vote

local function setClicker(on)
	if on then
		if not V.CursorOn then
			V.CursorOn = true
			gui.EnableScreenClicker(true)
		end
	elseif V.CursorOn then
		V.CursorOn = false
		gui.EnableScreenClicker(false)
	end
end

local CW, CH = 158, 60
local CW_MAX = 240
local GAP = 8
local PAD = 12
local HEAD_H = 38
local FOOT_H = 16
local MIN_W = 520

function VOTING.CloseCinematic()
	if IsValid(V.Cine) then V.Cine:Remove() end
	V.Cine = nil
end

function VOTING.CloseVoteScreen()
	VOTING.CloseCinematic()

	if IsValid(V.Panel) then V.Panel:Remove() end

	V.Panel = nil
	V.Cards = nil
	V.Open = false
	setClicker(false)
end

function VOTING.DismissVoteScreen()
	setClicker(false)
	if IsValid(V.Panel) and not V.Panel.ClosingAt then
		V.Panel.CloseAlpha = V.Panel:GetAlpha()
		V.Panel.ClosingAt = SysTime()
	end
end

function VOTING.PlayCinematic(race, card)
	VOTING.CloseCinematic()
	if suppressed() then return end
	if not IsValid(card) or not IsValid(V.Panel) then return end

	if VOTING.Settings.MenuSounds then
		surface.PlaySound(VOTING.Settings.ResultSound)
	end
end

local function cardTag(s, race, live, leader)
	if s.Winner then return "Elected", T.Gold end
	if s.Picked then return "Your vote", T.Green end
	if not s.Alive then return "Left", T.Red end
	if V.Results then return "Defeated", HUD.Dim end
	if live and V.CursorOn and s.HoverAmt > 0.5 then return "Vote", HUD.Text end
	if leader then return "Leading", race.accent end
	if V.TotalVotes > 0 then return math.Round(s.Share * 100) .. "%", HUD.Muted end
end

local function buildCard(parent, index, cand, race)
	local card = parent:Add("DButton")
	card:SetText("")
	card.Index = index
	card.Name = cand.name
	card.Votes = 0
	card.VotesShown = 0
	card.Ply = cand.ply
	card.Alive = IsValid(cand.ply)
	card.Share = 0
	card.HoverAmt = 0
	card.LostAmt = 0
	card.LostCol = Color(HUD.Lost.r, HUD.Lost.g, HUD.Lost.b, 0)
	card.WinCol = Color(HUD.Win.r, HUD.Win.g, HUD.Win.b, 0)

	XeninUI:DownloadIcon(card, "mty_lb_crown")

	if card.Alive then
		card.Model = card:Add("DModelPanel")
		card.Model.FrameLook = 0.12
		card.Model.FrameTall = 0.16
		framePlayerModel(card.Model, cand.ply:GetModel())
		card.Model.SwayPhase = index
	end

	card.Think = function(s)
		hover(s, 10)

		local live = s.Alive and not V.Voted and not V.Results
		s:SetCursor(live and "hand" or "arrow")

		if s.Winner and not s.WinAt then s.WinAt = SysTime() end
		if s.WinAt then
			local t = math.Clamp((SysTime() - s.WinAt) / 0.45, 0, 1)
			s:SetPos(s.BaseX, math.Round(s.BaseY - sc(4) * easeOutBack(t)))
			s.WinCol.a = HUD.Win.a * t
		end

		local lost = (V.Results and not s.Winner) or not s.Alive
		s.LostAmt = math.Approach(s.LostAmt, lost and 1 or 0, FrameTime() * 3)
		s.LostCol.a = HUD.Lost.a * s.LostAmt

		if IsValid(s.Model) then
			local pa = IsValid(V.Panel) and V.Panel:GetAlpha() / 255 or 1
			s.Model:SetAlpha(255 * pa)
		end
	end

	card.Paint = function(s, w, h)
		s.Alive = IsValid(s.Ply)

		local live = s.Alive and not V.Voted and not V.Results
		local hv = live and V.CursorOn and s.HoverAmt or 0
		local r = sc(6)
		local leader = not V.Results and V.Leader == s.Index and V.TotalVotes > 0

		s.VotesShown = Lerp(FrameTime() * 6, s.VotesShown, s.Votes)
		s.Share = Lerp(FrameTime() * 8, s.Share, V.TotalVotes > 0 and (s.Votes / V.TotalVotes) or 0)

		draw.RoundedBox(r, 0, 0, w, h, HUD.Card)
		if s.Winner then
			draw.RoundedBox(r, 0, 0, w, h, s.WinCol)
		elseif s.Picked then
			draw.RoundedBox(r, 0, 0, w, h, HUD.Pick)
		elseif hv > 0.01 then
			draw.RoundedBox(r, 0, 0, w, h, ColorAlpha(color_white, 12 * hv))
		end

		draw.RoundedBoxEx(r, 0, 0, h, h, HUD.Well, true, false, true, false)

		local tx = h + sc(10)
		local inner = w - tx - sc(8)
		local inkCol = s.Alive and HUD.Text or HUD.Dim
		text(fit(s.Name, Font(15, 100, 6, true), inner), Font(15, 100, 6, true), tx, sc(16), inkCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

		local votes = tostring(math.Round(s.VotesShown))
		text(votes, Font(20, 100, 6, true), tx, sc(38), inkCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

		local tag, tagCol = cardTag(s, race, live, leader)
		if tag then
			surface.SetFont(Font(20, 100, 6, true))
			local vw = surface.GetTextSize(votes)
			surface.SetFont(Font(12, 100, 6, true))
			if vw + sc(8) + surface.GetTextSize(tag) <= inner then
				text(tag, Font(12, 100, 6, true), w - sc(8), sc(39), tagCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
			end
		end

		local by, bh = h - sc(9), sc(3)
		draw.RoundedBox(0, tx, by, inner, bh, HUD.Track)
		if s.Share > 0.004 then
			draw.RoundedBox(0, tx, by, math.max(bh, inner * s.Share), bh, s.Winner and T.Gold or race.accent)
		end
	end

	card.PaintOver = function(s, w, h)
		if s.LostAmt > 0.01 then
			draw.RoundedBox(sc(6), 0, 0, w, h, s.LostCol)
		end

		if s.WinAt then
			local size = sc(18) * easeOutBack(math.Clamp((SysTime() - s.WinAt - 0.15) / 0.4, 0, 1))
			if size > 1 then
				XeninUI:DrawIcon(sc(13) - size / 2, sc(13) - size / 2, size, size, s, T.Gold)
			end
		end
	end

	card.PerformLayout = function(s, w, h)
		if IsValid(s.Model) then
			s.Model:SetPos(0, 0)
			s.Model:SetSize(h, h)
		end
	end

	card.DoClick = function(s)
		if V.Voted or V.Results or not s.Alive then
			surface.PlaySound(VOTING.Settings.DenySound)
			return
		end

		net.Start("Voting_Vote")
			net.WriteUInt(s.Index, 4)
		net.SendToServer()

		V.Voted = true
		s.Picked = true
		surface.PlaySound(VOTING.Settings.CastSound)
		setClicker(false)
	end

	return card
end

local function headline(race)
	if not V.Results then
		if V.Voted then return race.title, "Vote cast, waiting for the count" end
		if V.CursorOn then return race.title, "Pick a candidate" end
		return race.title, "Press F3 to pick a candidate"
	end

	for _, c in ipairs(V.Cards or {}) do
		if c.Winner then return c.Name .. " is the new " .. race.label, race.resultsTitle end
	end

	return race.resultsTitle, "Nobody was elected"
end

function VOTING.OpenVoteScreen(race, endTime, candidates)
	VOTING.CloseVoteScreen()

	if suppressed() then return end

	V.Open = true
	V.Race = race
	V.EndTime = endTime
	V.Window = math.max(1, endTime - CurTime())
	V.Voted = false
	V.Results = false
	V.NoWinner = false
	V.TotalVotes = 0
	V.TotalShown = 0
	V.Leader = 0

	local n = math.max(1, #candidates)
	local w = math.max(sc(MIN_W), n * sc(CW) + (n - 1) * sc(GAP) + sc(PAD) * 2)
	local h = sc(HEAD_H + CH + FOOT_H)
	local cw = math.min(sc(CW_MAX), math.floor((w - sc(PAD) * 2 - (n - 1) * sc(GAP)) / n))
	local rowW = n * cw + (n - 1) * sc(GAP)

	local panel = vgui.Create("DPanel")
	panel:SetSize(w, h)
	panel:SetZPos(20000)
	panel:SetPaintBackground(false)
	panel.BaseX = math.Round((ScrW() - w) / 2)
	panel.BaseY = restY(w, h)
	panel:SetPos(panel.BaseX, panel.BaseY)
	panel:SetAlpha(0)
	panel.OpenedAt = SysTime()
	panel.Accent = Color(race.accent.r, race.accent.g, race.accent.b)
	panel.HideAmt = 0
	V.Panel = panel

	local hide = panel:Add("DButton")
	hide:SetText("")
	surface.SetFont(Font(12, 100, 6, true))
	hide:SetSize(surface.GetTextSize("Hide") + sc(20), sc(22))
	hide:SetPos(w - sc(PAD) - hide:GetWide(), math.Round((sc(HEAD_H) - hide:GetTall()) / 2))
	hide:SetVisible(false)
	hide.Paint = function(s, bw, bh)
		local hv = hover(s)
		draw.RoundedBox(sc(6), 0, 0, bw, bh, ColorAlpha(color_white, 12 + 14 * hv))
		text("Hide", Font(12, 100, 6, true), bw / 2, bh / 2, hv > 0.4 and HUD.Text or HUD.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	hide.DoClick = VOTING.DismissVoteScreen

	panel.Think = function(s)
		if s.ClosingAt then
			local t = math.Clamp((SysTime() - s.ClosingAt) / 0.25, 0, 1)
			s:SetAlpha((s.CloseAlpha or 255) * (1 - t))
			if t >= 1 then s:Remove() end
			return
		end

		s.BaseY = Lerp(math.min(1, FrameTime() * 10), s.BaseY, restY(w, h))

		local t = math.Clamp((SysTime() - s.OpenedAt) / 0.2, 0, 1)
		s:SetAlpha(255 * t)
		s:SetPos(s.BaseX, math.Round(s.BaseY - sc(8) * (1 - easeOutQuart(t))))

		s.HideAmt = math.Approach(s.HideAmt, V.CursorOn and 1 or 0, FrameTime() * 8)
		hide:SetVisible(s.HideAmt > 0.01)
		hide:SetAlpha(255 * s.HideAmt)

		if CurTime() > V.EndTime + 30 then
			VOTING.DismissVoteScreen()
		end
	end

	panel.OnRemove = function(s)
		if V.Panel == s then
			V.Panel = nil
			V.Cards = nil
			V.Open = false
			setClicker(false)
		end
	end

	panel.Paint = function(s, pw, ph)
		local left = math.max(0, V.EndTime - CurTime())
		local urgent = not V.Results and left <= 5

		local best, bi = 0, 0
		for _, c in ipairs(V.Cards or {}) do
			if c.Votes > best then best, bi = c.Votes, c.Index end
		end
		V.Leader = best > 0 and bi or 0

		local want = race.accent
		if V.Results then
			want = V.NoWinner and HUD.Dim or T.Gold
		elseif urgent then
			want = T.Red
		end

		local a = s.Accent
		local k = math.min(1, FrameTime() * 8)
		a.r, a.g, a.b = Lerp(k, a.r, want.r), Lerp(k, a.g, want.g), Lerp(k, a.b, want.b)

		MutinyHUD.EventPlate(s, pw, ph, a, { ss = ss(), frac = V.Results and 1 or math.Clamp(left / V.Window, 0, 1) })

		local pad = sc(PAD)
		local right = pw - pad - (hide:GetWide() + sc(10)) * s.HideAmt
		local midY = sc(HEAD_H) / 2

		V.TotalShown = Lerp(FrameTime() * 6, V.TotalShown or 0, V.TotalVotes)
		local total = math.Round(V.TotalShown)

		local main, sub
		if V.Results then
			main = total .. (total == 1 and " vote" or " votes")
		else
			main = clock(left)
			sub = total == 0 and "No votes yet" or (total .. (total == 1 and " vote in" or " votes in"))
		end

		surface.SetFont(Font(18, 100, 6, true))
		local block = surface.GetTextSize(main)
		text(main, Font(18, 100, 6, true), right, midY, urgent and T.Red or color_white, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

		if sub then
			text(sub, Font(13, 100, 6, true), right - block - sc(10), midY + sc(1), HUD.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
			surface.SetFont(Font(13, 100, 6, true))
			block = block + sc(10) + surface.GetTextSize(sub)
		end

		local title, status = headline(race)
		local leftMax = right - pad - block - sc(16)
		title = fit(title, Font(18, 100, 6, true), leftMax)
		text(title, Font(18, 100, 6, true), pad, midY, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

		surface.SetFont(Font(18, 100, 6, true))
		local tw = surface.GetTextSize(title)
		local room = leftMax - tw - sc(10)
		if room > sc(40) then
			text(fit(status, Font(13, 100, 6, true), room), Font(13, 100, 6, true), pad + tw + sc(10), midY + sc(1), HUD.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end
	end

	V.Cards = {}
	for i, cand in ipairs(candidates) do
		local card = buildCard(panel, i, cand, race)
		card:SetSize(cw, sc(CH))
		card.BaseX = math.Round((w - rowW) / 2) + (i - 1) * (cw + sc(GAP))
		card.BaseY = sc(HEAD_H)
		card:SetPos(card.BaseX, card.BaseY)
		V.Cards[i] = card
	end

	if VOTING.Settings.MenuSounds then
		surface.PlaySound(VOTING.Settings.OpenSound)
	end
end

net.Receive("Voting_Start", function()
	local race = VOTING.RaceByIndex(net.ReadUInt(4))
	local endTime = net.ReadFloat()
	local count = net.ReadUInt(4)

	local candidates = {}
	for i = 1, count do
		candidates[i] = {ply = net.ReadEntity(), name = net.ReadString()}
	end

	if race then VOTING.OpenVoteScreen(race, endTime, candidates) end
end)

net.Receive("Voting_Cast", function()
	local index = net.ReadUInt(4)
	local votes = net.ReadUInt(8)
	local voter = net.ReadString()

	if not V.Open then return end

	local card = V.Cards and V.Cards[index]
	if not card then return end

	V.TotalVotes = V.TotalVotes + (votes - card.Votes)
	card.Votes = votes
end)

local function declare(card)
	V.Results = true
	V.Voted = true
	setClicker(false)

	if IsValid(card) then
		card.Winner = true
		VOTING.PlayCinematic(V.Race, card)
	else
		V.NoWinner = true
		if VOTING.Settings.MenuSounds then surface.PlaySound(VOTING.Settings.ResultSound) end
	end

	local pnl = V.Panel
	timer.Simple(VOTING.Settings.CloseTimeAfterVoteEnds, function()
		if IsValid(pnl) and V.Panel == pnl then VOTING.DismissVoteScreen() end
	end)
end

net.Receive("Voting_End", function()
	local result = net.ReadUInt(2)
	local index = net.ReadUInt(4)

	if not V.Open then return end

	declare(result == VOTING.RESULT_WINNER and V.Cards and V.Cards[index] or nil)
end)

hook.Add("PlayerBindPress", "VOTING_VoteCursor", function(_, bind, pressed)
	if not pressed then return end
	if not string.find(bind, "gm_showspare1", 1, true) then return end
	if not IsValid(V.Panel) or V.Panel.ClosingAt then return end

	setClicker(not V.CursorOn)
	return true
end)

net.Receive("Voting_Chat", function()
	local race = VOTING.RaceByIndex(net.ReadUInt(4))
	local msg = net.ReadString()
	if not race then return end

	chat.AddText(race.accent, "MUTINY Elections ", T.Chat, "| ", Color(255, 255, 255), msg)
end)

local function kicker(parent, label, top)
	local pnl = parent:Add("Panel")
	pnl:Dock(TOP)
	pnl:SetTall(sc(18))
	pnl:DockMargin(sc(2), top or 0, 0, sc(6))
	pnl.Paint = function(s, w, h)
		text(string.upper(label), Font(12, 100, 6, true), 0, h / 2, MENU.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end
	return pnl
end

local function menuCard(parent, tall)
	local card = parent:Add("Panel")
	card:Dock(TOP)
	card:SetTall(sc(tall))
	card:DockPadding(sc(14), sc(12), sc(14), sc(12))
	card.Paint = function(s, w, h)
		XeninUI:DrawRoundedBox(sc(6), 0, 0, w, h, XeninUI.Theme.Navbar)
	end
	return card
end

local function menuButton(parent, label, kind, onClick)
	local def = KINDS[kind]

	local btn = parent:Add("XeninUI.ButtonV2")
	btn:SetText("")
	btn:SetRoundness(sc(6))
	btn:SetSolidColor(def[1])
	btn:SetHoverColor(def[2])
	btn:SetTextColor(def[3])
	btn:SetCursor(kind == "disabled" and "arrow" or "hand")
	btn:Dock(BOTTOM)
	btn:SetTall(sc(36))

	btn.PaintOver = function(s, w, h)
		text(label, Font(16, 100, 6, true), w / 2, h / 2, def[3], TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	btn.DoClick = function(s)
		if kind == "disabled" then
			surface.PlaySound(VOTING.Settings.DenySound)
			return
		end
		surface.PlaySound("UI/buttonclick.wav")
		onClick(s)
	end

	return btn
end

local function statusCard(parent, race, data)
	local card = menuCard(parent, 62)
	card:DockMargin(0, 0, 0, sc(12))
	card.Paint = function(s, w, h)
		XeninUI:DrawRoundedBox(sc(6), 0, 0, w, h, XeninUI.Theme.Navbar)

		local pad = sc(14)
		text(string.upper(race.label), Font(12, 100, 6, true), pad, sc(18), MENU.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

		if data.hasHolder then
			text(fit(data.holderName, Font(17, 100, 6, true), w - pad * 2 - sc(96)), Font(17, 100, 6, true), pad, sc(40), MENU.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			text(clock(data.holderTime), Font(17, 100, 6, true), w - pad, sc(40), MENU.Text, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
			text("IN OFFICE", Font(12, 100, 6, true), w - pad, sc(18), MENU.Green, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		else
			text("The seat is open", Font(17, 100, 6, true), pad, sc(40), MENU.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end
	end
	return card
end

local function electionStateText(race, data)
	local ballot = " (" .. data.candidates .. "/" .. VOTING.MaximumCandidates .. " on the ballot)"

	if data.phase == VOTING.PHASE_VOTING then
		return "Voting is open right now, " .. clock(data.phaseLeft) .. " left.", MENU.Gold
	elseif data.phase == VOTING.PHASE_COUNTDOWN then
		return "Voting opens in " .. clock(data.phaseLeft) .. "." .. ballot, MENU.Gold
	elseif data.cooldown > 0 then
		return "Next election opens in " .. clock(data.cooldown) .. ".", MENU.Muted
	elseif data.entered then
		local need = VOTING.MinimumCandidates - data.candidates
		if need > 0 then
			if (data.autoStart or 0) > 0 then
				return "On the ballot. Voting starts in " .. clock(data.autoStart) .. ".", MENU.Green
			end
			return "You are on the ballot. Waiting on " .. need .. " more candidate" .. (need == 1 and "" or "s") .. ".", MENU.Green
		end
		return "You are on the ballot.", MENU.Green
	elseif data.candidates > 0 then
		if (data.autoStart or 0) > 0 then
			return data.candidates .. " signed up. Voting starts in " .. clock(data.autoStart) .. ".", MENU.Text
		end
		return data.candidates .. "/" .. VOTING.MaximumCandidates .. " candidates have signed up.", MENU.Text
	end

	return "Nobody has signed up yet. Be the first.", MENU.Text
end

function VOTING.OpenNPCMenu(race, data)
	if IsValid(VOTING.NPCMenu) then VOTING.NPCMenu:Remove() end

	local frame = vgui.Create("XeninUI.Frame")
	frame:SetTitle(race.venue)
	frame:MakePopup()
	frame:SetAlpha(0)
	frame:AlphaTo(255, 0.18, 0)
	VOTING.NPCMenu = frame

	local content = frame:Add("Panel")
	content:Dock(FILL)
	content:DockMargin(sc(12), sc(10), sc(12), sc(12))

	statusCard(content, race, data)
	kicker(content, "Election")

	local stateText, stateCol = electionStateText(race, data)

	local detail = "Entry fee " .. money(race.cost)
	if not data.canEnter and data.reason ~= "" then
		detail = data.reason
	elseif data.entered then
		detail = "Your entry fee is paid."
	end

	local election = menuCard(content, 116)
	election.Paint = function(s, w, h)
		XeninUI:DrawRoundedBox(sc(6), 0, 0, w, h, XeninUI.Theme.Navbar)

		local pad = sc(14)
		text(fit(stateText, Font(15, 100, 6, true), w - pad * 2), Font(15, 100, 6, true), pad, sc(22), stateCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		text(fit(detail, Font(13, 100, 6, true), w - pad * 2), Font(13, 100, 6, true), pad, sc(44), MENU.Faint, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end

	menuButton(election, "Stand for " .. race.label, data.canEnter and "confirm" or "disabled", function()
		net.Start("Voting_Enter")
			net.WriteUInt(race.index, 4)
		net.SendToServer()
		frame:Remove()
	end)

	local tall = 10 + 62 + 12 + 18 + 6 + 116 + 12

	if data.hasCoup then
		kicker(content, "Coup d'Etat", sc(14))

		local coupOK = data.hasHolder and data.canCoup and not data.coupActive

		local coupText = "Put a bounty on the Mayor's head."
		if data.coupActive then
			coupText = "A coup is already running."
		elseif not data.hasHolder then
			coupText = "There is no Mayor to overthrow."
		elseif not data.canCoup then
			coupText = data.coupReason
		end

		local coup = menuCard(content, 94)
		coup.Paint = function(s, w, h)
			XeninUI:DrawRoundedBox(sc(6), 0, 0, w, h, XeninUI.Theme.Navbar)
			text(fit(coupText, Font(15, 100, 6, true), w - sc(28)), Font(15, 100, 6, true), sc(14), sc(22), coupOK and MENU.Text or MENU.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end

		menuButton(coup, "Start a coup", coupOK and "danger" or "disabled", function()
			frame:Remove()
			if MAYORCOUP and MAYORCOUP.OpenBountySelector then MAYORCOUP.OpenBountySelector() end
		end)

		tall = tall + 14 + 18 + 6 + 94
	end

	frame:SetSize(sc(380), 40 + sc(tall))
	frame:Center()
end

net.Receive("Voting_NPC", function()
	local race = VOTING.RaceByIndex(net.ReadUInt(4))

	local data = {}
	data.hasHolder = net.ReadBool()
	data.holderName = net.ReadString()
	data.holderTime = net.ReadFloat()
	data.candidates = net.ReadUInt(4)
	data.entered = net.ReadBool()
	data.phase = net.ReadUInt(2)
	data.phaseLeft = net.ReadUInt(16)
	data.cooldown = net.ReadUInt(16)
	data.canEnter = net.ReadBool()
	data.reason = net.ReadString()
	data.hasCoup = net.ReadBool()

	if data.hasCoup then
		data.canCoup = net.ReadBool()
		data.coupReason = net.ReadString()
		data.coupActive = net.ReadBool()
	end

	data.autoStart = net.ReadUInt(16) or 0

	if race then VOTING.OpenNPCMenu(race, data) end
end)

hook.Add("InitPostEntity", "VOTING_SetupClientTeam", function()
	timer.Simple(2, function()
		for _, race in ipairs(VOTING.Races) do
			for _, v in pairs(RPExtraTeams or {}) do
				if string.lower(v.name) == string.lower(race.teamName) then
					v.vote = false
					break
				end
			end
		end
	end)
end)

