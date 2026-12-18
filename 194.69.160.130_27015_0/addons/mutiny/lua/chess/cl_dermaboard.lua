-- oink.industries
-- lua source: addons/mutiny/lua/chess/cl_dermaboard.lua

MutinyHUD = MutinyHUD or {}
MutinyHUD.ChessUI = MutinyHUD.ChessUI or {}
local ChessUI = MutinyHUD.ChessUI
local UI = ChessUI

for _, k in ipairs({"HUD", "Wager", "Promo", "Result"}) do
	if IsValid(UI[k]) then UI[k]:Remove() end
	UI[k] = nil
end
if IsValid(Chess_2DDermaPanel) then Chess_2DDermaPanel:Remove() end

local IsValid = IsValid
local CurTime = CurTime
local LocalPlayer = LocalPlayer

local CHESS_INACTIVE = 0
local CHESS_WHITEMOVE = 1
local CHESS_BLACKMOVE = 2
local CHESS_WHITEPROMO = 3
local CHESS_BLACKPROMO = 4

local CHESS_WCAP1, CHESS_WCAP2, CHESS_BCAP1, CHESS_BCAP2 = 10, 11, 12, 13

local PLAYER_NONE = 0
local PLAYER_WHITE = 1
local PLAYER_BLACK = 2

local CHESS_DRAW_50 = 0
local CHESS_DRAW_3 = 1

local START_TIME = 600

local NumToLetter = {"a", "b", "c", "d", "e", "f", "g", "h", ["a"] = 1, ["b"] = 2, ["c"] = 3, ["d"] = 4, ["e"] = 5, ["f"] = 6, ["g"] = 7, ["h"] = 8}
local PieceValue = {Pawn = 1, Knight = 3, Bishop = 3, Rook = 5, Queen = 9, Man = 1, King = 0}

local function S(v)
	return math.Round(v * ScrH() / 1080)
end

local function jf(n)
	return "JobCreator:" .. math.Clamp(math.Round(n * ScrH() / 1080), 12, 100)
end

UI.S = S
UI.Font = jf

UI.C = {
	Plate = Color(13, 13, 13, 220),
	Text = Color(235, 235, 235),
	Body = Color(220, 220, 220),
	Muted = Color(150, 150, 150),
	Faint = Color(105, 105, 105),
	Idle = Color(120, 120, 120),
	Accent = Color(158, 53, 210),
	Green = Color(46, 204, 113),
	Red = Color(230, 58, 64),
	Well = Color(255, 255, 255, 14),
	Key = Color(49, 49, 49),
	Row = Color(49, 49, 49),
	Light = Color(232, 205, 162),
	Dark = Color(150, 92, 54),
	CoordLight = Color(122, 74, 40, 230),
	CoordDark = Color(242, 222, 190, 230),
}
local C = UI.C

UI.Kinds = {
	confirm = {Color(46, 204, 113), Color(60, 220, 128), Color(21, 21, 21)},
	danger = {Color(230, 58, 64), Color(242, 78, 84), Color(255, 255, 255)},
	secondary = {Color(49, 49, 49), Color(58, 58, 58), Color(220, 220, 220)},
	accent = {Color(158, 53, 210), Color(172, 72, 222), Color(255, 255, 255)},
	disabled = {Color(30, 30, 30), Color(30, 30, 30), Color(105, 105, 105)},
}

UI.Marks = {
	Last = Color(235, 190, 50, 75),
	Selected = Color(158, 53, 210, 150),
	Target = Color(158, 53, 210, 90),
	HoverOwn = Color(255, 255, 255, 40),
	Dot = Color(158, 53, 210, 205),
	DotIdle = Color(158, 53, 210, 90),
	Check = Color(230, 58, 64, 160),
}
local M = UI.Marks

local ICON_PATH = "spawnicons/models/props_phx/games/chess/%s_%s.png"
local Icons = {}
for _, team in ipairs({"white", "black"}) do
	for _, cls in ipairs({"pawn", "rook", "knight", "bishop", "queen", "king", "dama"}) do
		Icons[team .. cls] = Material(string.format(ICON_PATH, team, cls), "smooth mips")
	end
end

function UI.PieceIcon(team, class, draughts)
	return Icons[(team == "White" and "white" or "black") .. (draughts and "dama" or string.lower(class or "pawn"))]
end

function UI.DrawPiece(team, class, draughts, x, y, s, alpha)
	local mat = UI.PieceIcon(team, class, draughts)
	if not mat then return end

	surface.SetMaterial(mat)
	surface.SetDrawColor(255, 255, 255, alpha or 255)
	if draughts and class == "King" then
		local off = math.Round(s * 0.13)
		surface.DrawTexturedRect(x, y + off, s, s)
		surface.DrawTexturedRect(x, y - off, s, s)
	else
		surface.DrawTexturedRect(x, y, s, s)
	end
end

function UI.Money(n, ps)
	n = math.floor(tonumber(n) or 0)
	if ps then return string.Comma(n) .. " points" end
	local str = DarkRP and DarkRP.formatMoney and DarkRP.formatMoney(n)
	return str or ("$" .. string.Comma(n))
end

function UI.Short(n)
	if n >= 1000000 then
		local v = n / 1000000
		return (v == math.floor(v) and tostring(v) or string.format("%.1f", v)) .. "M"
	elseif n >= 1000 then
		return math.floor(n / 1000) .. "K"
	end
	return tostring(n)
end

function UI.Clock(t)
	t = math.max(0, t or 0)
	if t < 10 then
		return string.format("0:%04.1f", math.floor(t * 10) / 10)
	end
	t = math.ceil(t)
	return string.format("%d:%02d", math.floor(t / 60), t % 60)
end

local fitCache, fitCount = {}, 0
function UI.Fit(text, font, maxWidth)
	text = tostring(text or "")
	maxWidth = math.floor(maxWidth or 0)
	local key = font .. "\1" .. maxWidth .. "\1" .. text
	local hit = fitCache[key]
	if hit then return hit end

	surface.SetFont(font)
	local out = text
	if surface.GetTextSize(text) > maxWidth then
		local n = #text
		while n > 1 do
			n = n - 1
			local b = string.byte(text, n + 1)
			if not b or b < 128 or b > 191 then
				out = string.sub(text, 1, n) .. "..."
				if surface.GetTextSize(out) <= maxWidth then break end
			end
		end
	end

	if fitCount >= 2048 then fitCache, fitCount = {}, 0 end
	fitCache[key] = out
	fitCount = fitCount + 1
	return out
end

local numAdv = {}
function UI.Num(text, font, x, y, col, ax, ay)
	surface.SetFont(font)
	local adv = numAdv[font]
	if not adv then
		adv = surface.GetTextSize("0")
		numAdv[font] = adv
	end

	local total = 0
	for i = 1, #text do
		local ch = string.sub(text, i, i)
		total = total + ((ch >= "0" and ch <= "9") and adv or surface.GetTextSize(ch))
	end

	local sx = x
	if ax == TEXT_ALIGN_RIGHT then sx = x - total elseif ax == TEXT_ALIGN_CENTER then sx = x - total / 2 end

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

local gradUp = Material("gui/gradient_up")
local washCol, trackCol, barCol = Color(0, 0, 0), Color(0, 0, 0), Color(0, 0, 0)
function UI.Plate(w, h, accent, frac, opts)
	opts = opts or {}
	local radius = S(8)
	local barH = math.max(2, S(opts.bar or 3))

	if opts.wash ~= false then
		washCol.r, washCol.g, washCol.b, washCol.a = accent.r, accent.g, accent.b, (opts.wash or 0.3) * 255
		surface.SetMaterial(gradUp)
		surface.SetDrawColor(washCol)
		surface.DrawTexturedRect(0, 0, w, h)
	end

	draw.RoundedBoxEx(radius, 0, 0, w, h, C.Plate, true, true, false, false)

	trackCol.r, trackCol.g, trackCol.b, trackCol.a = accent.r, accent.g, accent.b, 45
	draw.RoundedBox(0, 0, h - barH, w, barH, trackCol)

	frac = math.Clamp(frac or 1, 0, 1)
	if frac > 0 then
		local col = opts.barCol or accent
		barCol.r, barCol.g, barCol.b, barCol.a = col.r, col.g, col.b, col.a or 255
		draw.RoundedBox(0, 0, h - barH, math.Round(w * frac), barH, barCol)
	end
end

function UI.Button(parent, label, kind, onClick)
	local btn = vgui.Create("XeninUI.ButtonV2", parent)
	btn:SetText("")
	btn.Label = label
	btn.FontSize = 15

	btn.SetKind = function(s, k)
		if s.Kind == k then return end
		local def = UI.Kinds[k] or UI.Kinds.secondary
		s.Kind = k
		if s.EndAnimations then s:EndAnimations() end
		s:SetSolidColor(def[1])
		s:SetHoverColor(def[2])
		s:SetTextColor(def[3])
		s.TextCol = def[3]
		s:SetCursor(k == "disabled" and "arrow" or "hand")
	end

	btn:SetKind(kind or "secondary")
	btn:SetRoundness(S(6))

	btn.PaintOver = function(s, w, h)
		local text = s.Label
		if isfunction(text) then text = text() end
		local font = jf(s.FontSize)
		draw.SimpleText(UI.Fit(text, font, w - S(12)), font, w / 2, h / 2, s.TextCol or color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	btn.DoClick = function(s)
		if s.Kind == "disabled" then return end
		surface.PlaySound("ui/buttonclick.wav")
		if onClick then onClick(s) end
	end

	return btn
end

function UI.Seat(board)
	local lp = LocalPlayer()
	if lp == board:GetWhitePlayer() then return "White" end
	if lp == board:GetBlackPlayer() then return "Black" end
end

function UI.TurnTeam(board)
	local state = board:GetChessState()
	if state == CHESS_WHITEMOVE or state == CHESS_WHITEPROMO then return "White" end
	if state == CHESS_BLACKMOVE or state == CHESS_BLACKPROMO then return "Black" end
end

function UI.Player(board, team)
	if team == "White" then return board:GetWhitePlayer() end
	return board:GetBlackPlayer()
end

function UI.Time(board, team)
	if team == "White" then return board:GetWhiteTime() or START_TIME end
	return board:GetBlackTime() or START_TIME
end

function UI.Elo(board, ply)
	if not IsValid(ply) then return 0 end
	if board.IsDraughts then return ply:GetDraughtsElo() end
	return ply:GetChessElo()
end

function UI.Captured(board, team)
	local out, value = {}, 0
	local a, b = CHESS_WCAP1, CHESS_WCAP2
	if team == "Black" then a, b = CHESS_BCAP1, CHESS_BCAP2 end
	for _, slot in ipairs({a, b}) do
		local col = board.Pieces and board.Pieces[slot]
		if col then
			for i = 1, 8 do
				local sq = col[i]
				if sq and sq.Class then
					out[#out + 1] = sq
					value = value + (PieceValue[sq.Class] or 0)
				end
			end
		end
	end
	return out, value
end

function UI.Lead(board, team)
	local _, mine = UI.Captured(board, team)
	local _, theirs = UI.Captured(board, team == "White" and "Black" or "White")
	return mine - theirs
end

function UI.ClaimType(board)
	if not board:GetPlaying() then return end
	if board.GetRepetition and board:GetRepetition() then return CHESS_DRAW_3 end
	if board.GetMoveCount and board:GetMoveCount() >= 50 then return CHESS_DRAW_50 end
end

function UI.Status(board)
	local state = board:GetChessState()
	local seat = UI.Seat(board)
	local turn = UI.TurnTeam(board)
	local white, black = board:GetWhitePlayer(), board:GetBlackPlayer()

	if state == CHESS_INACTIVE or not board:GetPlaying() then
		if IsValid(white) and IsValid(black) then return "Starting", C.Muted, C.Idle end
		return "Waiting for an opponent", C.Muted, C.Idle
	end

	local offer = board:GetDrawOffer()
	if seat and offer ~= PLAYER_NONE then
		local mine = seat == "White" and PLAYER_WHITE or PLAYER_BLACK
		if offer ~= mine then
			local other = UI.Player(board, seat == "White" and "Black" or "White")
			return (IsValid(other) and other:Nick() or "Opponent") .. " offers a draw", C.Green, C.Green
		end
	end

	if board.IsInCheck and turn and not board.IsDraughts then
		if seat == turn then return "Check", C.Red, C.Red end
		return turn .. " is in check", C.Red, C.Red
	end

	if seat then
		if turn == seat then
			if state == CHESS_WHITEPROMO or state == CHESS_BLACKPROMO then
				if board.IsDraughts then return "Jump again", C.Text, C.Accent end
				return "Pick a piece", C.Text, C.Accent
			end
			if board.GetJumpMove and board:GetJumpMove() then return "Jump again", C.Text, C.Accent end
			return "Your move", C.Text, C.Accent
		end
		local other = UI.Player(board, turn)
		return "Waiting for " .. (IsValid(other) and other:Nick() or turn), C.Muted, C.Idle
	end

	return (turn or "White") .. " to move", C.Text, C.Accent
end

local function PlayerPlate(parent, board, getTeam)
	local pnl = parent:Add("Panel")
	pnl:SetMouseInputEnabled(false)
	pnl.Paint = function(s, w, h)
		if not IsValid(board) then return end
		local team = getTeam()
		local ply = UI.Player(board, team)
		local playing = board:GetPlaying()
		local turn = playing and UI.TurnTeam(board) == team
		local t = UI.Time(board, team)
		local low = turn and t < 30

		local accent = turn and (low and C.Red or C.Accent) or C.Idle
		UI.Plate(w, h, accent, playing and t / START_TIME or 0, {wash = turn and 0.3 or 0.12})

		local pad = S(9)
		local well = h - pad * 2 - S(3)
		draw.RoundedBox(S(6), pad, pad, well, well, C.Well)
		UI.DrawPiece(team, board.IsDraughts and "Man" or "King", board.IsDraughts, pad + S(2), pad + S(2), well - S(4), IsValid(ply) and 255 or 70)

		local clockFont = jf(26)
		local clockW = 0
		if playing then
			clockW = UI.Num(UI.Clock(t), clockFont, w - S(12), h / 2 - S(2), turn and (low and C.Red or C.Text) or C.Faint, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		end

		local nx = pad + well + S(10)
		local maxW = w - nx - clockW - S(22)
		local nameFont = jf(17)
		draw.SimpleText(UI.Fit(IsValid(ply) and ply:Nick() or "Empty seat", nameFont, maxW), nameFont, nx, h / 2 - S(10), IsValid(ply) and C.Text or C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

		local subFont = jf(13)
		local sub = IsValid(ply) and (UI.Elo(board, ply) .. " Elo") or team
		draw.SimpleText(sub, subFont, nx, h / 2 + S(9), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

		local lead = playing and UI.Lead(board, team) or 0
		if lead > 0 then
			surface.SetFont(subFont)
			local sw = surface.GetTextSize(sub)
			draw.SimpleText("+" .. lead, subFont, nx + sw + S(8), h / 2 + S(9), C.Green, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end
	end
	return pnl
end

local function KeyHint(parent, key, text)
	local pnl = parent:Add("Panel")
	pnl:SetMouseInputEnabled(false)
	pnl.Paint = function(s, w, h)
		local kf, tf = jf(13), jf(14)
		surface.SetFont(kf)
		local kw = surface.GetTextSize(key) + S(14)
		surface.SetFont(tf)
		local tw = surface.GetTextSize(text)
		local total = kw + S(8) + tw
		local x = math.Round((w - total) / 2)
		draw.RoundedBox(S(4), x, S(4), kw, h - S(8), C.Key)
		draw.SimpleText(key, kf, x + kw / 2, h / 2, C.Body, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		draw.SimpleText(text, tf, x + kw + S(8), h / 2, C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end
	return pnl
end

local function SendResign()
	net.Start("Chess ClientResign")
	net.SendToServer()
end

function UI.OpenHUD(board, spectating)
	if IsValid(UI.HUD) then UI.HUD:Remove() end
	UI.LoadAssets()

	local p = vgui.Create("Panel")
	UI.HUD = p
	p.Board = board
	p.Spectating = spectating

	local function myTeam()
		return UI.Seat(board) or (p.Spectating and "White") or "White"
	end
	local function otherTeam()
		return myTeam() == "White" and "Black" or "White"
	end

	p.Opp = PlayerPlate(p, board, otherTeam)

	p.Status = p:Add("Panel")
	p.Status:SetMouseInputEnabled(false)
	p.Status.Paint = function(s, w, h)
		if not IsValid(board) then return end
		local text, col, accent = UI.Status(board)
		UI.Plate(w, h, accent, 1, {wash = 0.2})
		local font = jf(16)
		draw.SimpleText(UI.Fit(text, font, w - S(24)), font, S(12), h / 2 - S(1), col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end

	p.Me = PlayerPlate(p, board, myTeam)

	p.Claim = UI.Button(p, function()
		return UI.ClaimType(board) == CHESS_DRAW_3 and "Claim draw (repetition)" or "Claim draw (50 moves)"
	end, "accent", function()
		local typ = UI.ClaimType(board)
		if not typ then return end
		net.Start("Chess ClientCallDraw")
			net.WriteUInt(typ, 2)
		net.SendToServer()
	end)

	p.Row1 = p:Add("Panel")
	p.Draw = UI.Button(p.Row1, "Offer draw", "secondary", function(s)
		if s.Kind ~= "secondary" and s.Kind ~= "confirm" then return end
		net.Start("Chess DrawOffer")
		net.SendToServer()
	end)
	p.Draw.Think = function(s)
		if not IsValid(board) then return end
		local seat = UI.Seat(board)
		local offer = board:GetDrawOffer()
		local mine = seat == "White" and PLAYER_WHITE or PLAYER_BLACK
		if offer == mine then
			s:SetKind("disabled")
			s.Label = "Draw offered"
		elseif offer ~= PLAYER_NONE then
			s:SetKind("confirm")
			s.Label = "Accept draw"
		else
			s:SetKind("secondary")
			s.Label = "Offer draw"
		end
	end

	p.Resign = UI.Button(p.Row1, "Resign", "secondary", function(s)
		if not board:GetPlaying() then
			SendResign()
			return
		end
		if s.ArmedUntil and s.ArmedUntil > CurTime() then
			s.ArmedUntil = nil
			SendResign()
			return
		end
		s.ArmedUntil = CurTime() + 3
	end)
	p.Resign.Think = function(s)
		if not IsValid(board) then return end
		if not board:GetPlaying() then
			s:SetKind("secondary")
			s.Label = "Leave table"
			return
		end
		if s.ArmedUntil and s.ArmedUntil > CurTime() then
			s:SetKind("danger")
			s.Label = "Confirm resign"
		else
			s.ArmedUntil = nil
			s:SetKind("secondary")
			s.Label = "Resign"
		end
	end

	p.JoinWhite = UI.Button(p.Row1, "Play as White", "accent", function()
		net.Start("Chess RequestSeat")
			net.WriteEntity(board)
			net.WriteBool(true)
		net.SendToServer()
	end)
	p.JoinBlack = UI.Button(p.Row1, "Play as Black", "accent", function()
		net.Start("Chess RequestSeat")
			net.WriteEntity(board)
			net.WriteBool(false)
		net.SendToServer()
	end)

	p.Row2 = p:Add("Panel")
	p.Board2D = UI.Button(p.Row2, "2D board", "secondary", function()
		if IsValid(Chess_2DDermaPanel) then
			Chess_2DDermaPanel:Remove()
		else
			Chess_Open2DBoard(board)
		end
	end)
	p.Board2D.FontSize = 14
	p.Flip = UI.Button(p.Row2, "Flip view", "secondary", function()
		board.FlipView = not board.FlipView
	end)
	p.Flip.FontSize = 14
	p.Coords = UI.Button(p.Row2, "Coordinates", "secondary", function()
		RunConsoleCommand("chess_gridletters", cvars.Bool("chess_gridletters") and "0" or "1")
	end)
	p.Coords.FontSize = 14
	p.Coords.Think = function(s)
		s:SetKind(cvars.Bool("chess_gridletters") and "accent" or "secondary")
	end
	p.StopSpec = UI.Button(p.Row2, "Stop watching", "secondary", function()
		if board.EndSpectating then board:EndSpectating() end
		p:Remove()
	end)
	p.StopSpec.FontSize = 14

	p.Hint = KeyHint(p, "Alt", "Look around")
	p.SpecHint = KeyHint(p, "Drag", "Rotate the camera")

	p.Signature = ""
	p.Think = function(s)
		if not IsValid(board) then s:Remove() return end
		if s.Spectating and not board.SpectatingTable then s:Remove() return end

		local seated = UI.Seat(board) ~= nil
		local spec = not seated
		local sig = (spec and "s" or "p") .. (board:GetPlaying() and "1" or "0") .. (UI.ClaimType(board) and "c" or "") ..
			(spec and ((IsValid(board:GetWhitePlayer()) and "w" or "") .. (IsValid(board:GetBlackPlayer()) and "b" or "")) or "")
		if sig ~= s.Signature then
			s.Signature = sig
			s:InvalidateLayout(true)
		end
	end

	p.PerformLayout = function(s)
		if not IsValid(board) then return end
		local w = S(300)
		local gap = S(6)
		local seated = UI.Seat(board) ~= nil
		local playing = board:GetPlaying()
		local y = 0

		local function place(pnl, h, show)
			pnl:SetVisible(show ~= false)
			if show == false then return end
			pnl:SetPos(0, y)
			pnl:SetSize(w, h)
			y = y + h + gap
		end

		place(s.Opp, S(58))
		place(s.Status, S(40))
		place(s.Me, S(58))
		y = y + S(2)

		local claim = seated and UI.ClaimType(board) ~= nil
		place(s.Claim, S(34), claim)

		local half = math.floor((w - gap) / 2)
		if seated then
			s.JoinWhite:SetVisible(false)
			s.JoinBlack:SetVisible(false)
			s.Draw:SetVisible(playing)
			s.Resign:SetVisible(true)
			if playing then
				s.Draw:SetPos(0, 0) s.Draw:SetSize(half, S(34))
				s.Resign:SetPos(half + gap, 0) s.Resign:SetSize(w - half - gap, S(34))
			else
				s.Resign:SetPos(0, 0) s.Resign:SetSize(w, S(34))
			end
			place(s.Row1, S(34))
		else
			s.Draw:SetVisible(false)
			s.Resign:SetVisible(false)
			local freeW = not IsValid(board:GetWhitePlayer())
			local freeB = not IsValid(board:GetBlackPlayer())
			s.JoinWhite:SetVisible(freeW)
			s.JoinBlack:SetVisible(freeB)
			if freeW and freeB then
				s.JoinWhite:SetPos(0, 0) s.JoinWhite:SetSize(half, S(34))
				s.JoinBlack:SetPos(half + gap, 0) s.JoinBlack:SetSize(w - half - gap, S(34))
			elseif freeW then
				s.JoinWhite:SetPos(0, 0) s.JoinWhite:SetSize(w, S(34))
			elseif freeB then
				s.JoinBlack:SetPos(0, 0) s.JoinBlack:SetSize(w, S(34))
			end
			place(s.Row1, S(34), freeW or freeB)
		end

		if seated then
			s.StopSpec:SetVisible(false)
			s.Board2D:SetVisible(true) s.Flip:SetVisible(true) s.Coords:SetVisible(true)
			local third = math.floor((w - gap * 2) / 3)
			s.Board2D:SetPos(0, 0) s.Board2D:SetSize(third, S(30))
			s.Flip:SetPos(third + gap, 0) s.Flip:SetSize(third, S(30))
			s.Coords:SetPos((third + gap) * 2, 0) s.Coords:SetSize(w - (third + gap) * 2, S(30))
		else
			s.Flip:SetVisible(false) s.Coords:SetVisible(false)
			s.Board2D:SetVisible(true) s.StopSpec:SetVisible(true)
			s.Board2D:SetPos(0, 0) s.Board2D:SetSize(half, S(30))
			s.StopSpec:SetPos(half + gap, 0) s.StopSpec:SetSize(w - half - gap, S(30))
		end
		place(s.Row2, S(30))

		place(s.Hint, S(28), seated)
		place(s.SpecHint, S(28), not seated)

		local h = y - gap
		s:SetSize(w, h)
		s:SetPos(ScrW() - w - S(28), math.max(S(190), math.Round(ScrH() * 0.5 - h / 2)))
	end

	p:InvalidateLayout(true)
	p:SetVisible(not IsValid(Chess_2DDermaPanel))
	return p
end

local PromoClasses = {"Queen", "Rook", "Bishop", "Knight"}
function UI.OpenPromotion(board, file)
	if IsValid(UI.Promo) then UI.Promo:Remove() end
	local board2D = Chess_2DDermaPanel
	if IsValid(board2D) and board2D.Board == board then
		board2D.Promo = file
		return
	end

	local frame = vgui.Create("XeninUI.Frame")
	UI.Promo = frame
	frame.File = file
	frame:SetTitle("Promote pawn")
	frame:ShowCloseButton(false)
	frame:SetSize(S(4 * 96 + 3 * 8 + 28), S(150) + 40)
	frame:Center()
	frame:MakePopup()
	frame:SetAlpha(0)
	frame:AlphaTo(255, 0.15, 0)

	local team = IsValid(board) and UI.Seat(board) or "White"
	local function pick(cls)
		net.Start("Chess PromotionSelection")
			net.WriteString(cls)
			net.WriteInt(file, 5)
		net.SendToServer()
		frame:Remove()
	end

	local row = frame:Add("Panel")
	row:Dock(FILL)
	row:DockPadding(S(14), S(14), S(14), S(14))
	for i, cls in ipairs(PromoClasses) do
		local tile = row:Add("DButton")
		tile:SetText("")
		tile:Dock(LEFT)
		tile:SetWide(S(96))
		tile:DockMargin(0, 0, i < #PromoClasses and S(8) or 0, 0)
		tile.Paint = function(s, w, h)
			draw.RoundedBox(S(8), 0, 0, w, h, XeninUI.Theme.Navbar)
			s.HoverAmt = Lerp(math.min(1, FrameTime() * 14), s.HoverAmt or 0, s:IsHovered() and 1 or 0)
			if s.HoverAmt > 0.01 then draw.RoundedBox(S(8), 0, 0, w, h, ColorAlpha(color_white, 10 * s.HoverAmt)) end
			local is = S(64)
			UI.DrawPiece(team, cls, false, math.Round((w - is) / 2), S(8), is)
			draw.SimpleText(cls, jf(15), w / 2, h - S(20), C.Body, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			draw.SimpleText(tostring(i), jf(13), S(9), S(7), C.Faint, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		end
		tile.DoClick = function()
			surface.PlaySound("ui/buttonclick.wav")
			pick(cls)
		end
	end

	frame.OnKeyCodePressed = function(s, key)
		local i = key - KEY_1 + 1
		if PromoClasses[i] then pick(PromoClasses[i]) end
	end
	frame.Think = function(s)
		if not IsValid(board) then s:Remove() return end
		local state = board:GetChessState()
		if state ~= CHESS_WHITEPROMO and state ~= CHESS_BLACKPROMO then s:Remove() end
	end

	return frame
end

local ResultCopy = {
	[1] = {win = "Checkmated %s", loss = "Checkmated by %s"},
	[2] = {draw = "Stalemate"},
	[3] = {draw = "Not enough pieces to mate"},
	[4] = {win = "%s ran out of time", loss = "You ran out of time"},
	[5] = {win = "%s resigned", loss = "You resigned"},
	[6] = {win = "%s left the game", loss = "You left the game"},
	[7] = {draw = "Agreed with %s"},
	[8] = {draw = "50 moves without a capture"},
	[9] = {draw = "Same position three times"},
	[10] = {win = "%s has no moves left", loss = "You have no moves left"},
	[11] = {win = "Took every piece from %s", loss = "%s took all your pieces"},
}

function UI.ResultText(outcome, reason, opp)
	local title = (outcome == 1 and "You won") or (outcome == 0 and "You lost") or (outcome == 2 and "Draw") or "Game cancelled"
	local key = (outcome == 1 and "win") or (outcome == 0 and "loss") or (outcome == 2 and "draw") or "void"
	local copy = ResultCopy[reason]
	local sub = copy and copy[key]
	if not sub then sub = outcome == 3 and "No result" or ("Against " .. (opp ~= "" and opp or "your opponent")) end
	return title, string.format(sub, opp ~= "" and opp or "your opponent")
end

function UI.ShowResult(data)
	if IsValid(UI.Result) then UI.Result:Remove() end

	local p = vgui.Create("Panel")
	UI.Result = p
	p:SetMouseInputEnabled(false)
	p:SetSize(S(560), S(112))
	p:SetPos(math.Round((ScrW() - p:GetWide()) / 2), S(96))
	p:SetAlpha(0)
	p:AlphaTo(255, 0.25, 0)
	p.Start = CurTime()
	p.Life = 8

	local title, sub = UI.ResultText(data.outcome, data.reason, data.opp or "")
	local accent = (data.outcome == 1 and C.Green) or (data.outcome == 0 and C.Red) or C.Accent
	local delta = (data.after or 0) - (data.before or 0)
	local team = data.team or "White"

	p.Paint = function(s, w, h)
		local frac = 1 - math.Clamp((CurTime() - s.Start) / s.Life, 0, 1)
		UI.Plate(w, h, accent, frac, {bar = 4})

		local pad = S(16)
		local well = h - pad * 2 - S(4)
		draw.RoundedBox(S(8), pad, pad, well, well, C.Well)
		UI.DrawPiece(team, data.draughts and "Man" or "King", data.draughts, pad + S(4), pad + S(4), well - S(8))

		local x = pad + well + S(16)
		draw.SimpleText(title, jf(30), x, h / 2 - S(14), accent, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		draw.SimpleText(UI.Fit(sub, jf(16), w - x - S(170)), jf(16), x, h / 2 + S(16), C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

		local rx = w - pad
		if data.outcome ~= 3 then
			local dcol = delta > 0 and C.Green or (delta < 0 and C.Red or C.Muted)
			draw.SimpleText((delta > 0 and "+" or "") .. delta .. " Elo", jf(22), rx, S(26), dcol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
			local line = data.after .. " Elo" .. ((data.rank or 0) > 0 and ("   Rank #" .. data.rank) or "")
			draw.SimpleText(line, jf(13), rx, S(50), C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		end
	end

	p.Think = function(s)
		if s.Fading then return end
		if CurTime() - s.Start >= s.Life then
			s.Fading = true
			s:AlphaTo(0, 0.4, 0, function() if IsValid(s) then s:Remove() end end)
		end
	end

	if data.outcome == 1 then surface.PlaySound("ui/achievement_earned.wav") end
	return p
end

function UI.PaintTableLabel(cx, by, title, line, sub, pot)
	local tf, lf, sf = "JobCreator:30", "JobCreator:26", "JobCreator:20"
	surface.SetFont(lf)
	local lw = surface.GetTextSize(line)
	surface.SetFont(sf)
	local sw = surface.GetTextSize(sub)
	local w = math.max(360, lw + 48, sw + 48)
	local h = 124
	local x, y = math.Round(cx - w / 2), by - h
	draw.RoundedBoxEx(10, x, y, w, h, C.Plate, true, true, false, false)
	draw.RoundedBox(0, x, y + h - 4, w, 4, C.Accent)
	draw.SimpleText(title, tf, x + 24, y + 26, C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	if pot then draw.SimpleText(pot, lf, x + w - 24, y + 26, C.Green, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER) end
	draw.SimpleText(line, lf, x + 24, y + 62, C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	draw.SimpleText(sub, sf, x + 24, y + 94, C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	return w, h
end

local triCache = {}
local function Corners(x, y, w, h, t)
	local key = x .. ":" .. y .. ":" .. w .. ":" .. h .. ":" .. t
	local c = triCache[key]
	if c then return c end
	c = {
		{{x = x, y = y}, {x = x + t, y = y}, {x = x, y = y + t}},
		{{x = x + w, y = y}, {x = x + w, y = y + t}, {x = x + w - t, y = y}},
		{{x = x + w, y = y + h}, {x = x + w - t, y = y + h}, {x = x + w, y = y + h - t}},
		{{x = x, y = y + h}, {x = x, y = y + h - t}, {x = x + t, y = y + h}},
	}
	triCache[key] = c
	return c
end

local function IsCapture(board, v, let, num)
	if board.IsDraughts then return istable(v) end
	if v == "ENPASSANT" then return true end
	local sq = board.Pieces[let] and board.Pieces[let][num]
	return sq and sq.Class ~= nil
end

function UI.DrawSquares(board, sw, sh, o)
	o = o or {}
	local flip = o.flip
	local pieces = board.Pieces or {}
	local sel = board.Selected
	local hov = o.hover or board.Highlight
	local moves = board.Moves
	local last = board.LastMove
	local check = board.CheckSquare
	local active = o.active ~= false
	local coordFont = o.font or jf(14)
	local seat = o.seat
	local dotR = math.Round(math.min(sw, sh) * 0.17)
	local tri = math.Round(math.min(sw, sh) * 0.27)

	for i = 0, 7 do
		local let = NumToLetter[i + 1]
		local col = pieces[let]
		for n = 0, 7 do
			local num = 8 - n
			local di, dn = i, n
			if flip then di, dn = 7 - i, 7 - n end
			local x, y = di * sw, dn * sh
			local light = (i + n) % 2 == 0

			if o.base then
				surface.SetDrawColor(light and C.Light or C.Dark)
				surface.DrawRect(x, y, sw, sh)
			end

			if last and ((last.From[1] == let and last.From[2] == num) or (last.To[1] == let and last.To[2] == num)) then
				surface.SetDrawColor(M.Last)
				surface.DrawRect(x, y, sw, sh)
			end

			if check and check[1] == let and check[2] == num then
				surface.SetDrawColor(M.Check)
				surface.DrawRect(x, y, sw, sh)
			end

			local isSel = sel and sel[1] == i and sel[2] == n
			if isSel then
				surface.SetDrawColor(M.Selected)
				surface.DrawRect(x, y, sw, sh)
			end

			local mv = moves and moves[let] and moves[let][num]
			local isHov = hov and hov[1] == i and hov[2] == n
			if isHov and not isSel then
				local sq = col and col[num]
				if mv then
					surface.SetDrawColor(M.Target)
					surface.DrawRect(x, y, sw, sh)
				elseif sq and sq.Team and seat and sq.Team == seat then
					surface.SetDrawColor(M.HoverOwn)
					surface.DrawRect(x, y, sw, sh)
				end
			end

			if o.pieces then
				local sq = col and col[num]
				if sq and sq.Team and sq.Class then
					local s = math.Round(math.min(sw, sh) * 0.94)
					UI.DrawPiece(sq.Team, sq.Class, board.IsDraughts, math.Round(x + (sw - s) / 2), math.Round(y + (sh - s) / 2), s)
				end
			end

			if mv then
				local mcol = active and M.Dot or M.DotIdle
				if IsCapture(board, mv, let, num) then
					surface.SetDrawColor(mcol)
					draw.NoTexture()
					for _, poly in ipairs(Corners(x, y, sw, sh, tri)) do surface.DrawPoly(poly) end
				else
					draw.RoundedBox(dotR, math.Round(x + sw / 2 - dotR), math.Round(y + sh / 2 - dotR), dotR * 2, dotR * 2, mcol)
				end
			end

			if o.coords then
				local tcol = light and C.CoordLight or C.CoordDark
				if dn == 7 then
					draw.SimpleText(let, coordFont, x + sw - math.Round(sw * 0.07), y + sh - math.Round(sh * 0.04), tcol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_BOTTOM)
				end
				if di == 0 then
					draw.SimpleText(tostring(num), coordFont, x + math.Round(sw * 0.07), y + math.Round(sh * 0.04), tcol, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
				end
			end
		end
	end
end

local CDN = "https://cdn.mty.gg/chess/"
local ASSET_DIR = "mtychess1"
local ANIM = 0.12
local PieceLetter = {Pawn = "p", Knight = "n", Bishop = "b", Rook = "r", Queen = "q", King = "k"}
local SanLetter = {King = "K", Queen = "Q", Rook = "R", Bishop = "B", Knight = "N"}
local ImageIds = {"wp", "wn", "wb", "wr", "wq", "wk", "bp", "bn", "bb", "br", "bq", "bk", "hint", "ring"}
local SoundIds = {"move-self", "move-opponent", "capture", "castle", "move-check", "promote", "game-start", "game-end", "illegal", "tenseconds", "notify"}
local SoundPri = {["move-self"] = 1, ["move-opponent"] = 1, capture = 2, castle = 3, promote = 4, ["move-check"] = 5}

UI.Neo = UI.Neo or {}
UI.Snd = UI.Snd or {}
UI.Channels = UI.Channels or {}
UI.Fonts = UI.Fonts or {}

local CC = {
	Light = Color(238, 238, 210),
	Dark = Color(118, 150, 86),
	Mark = Color(255, 255, 51, 127),
	Check = Color(235, 97, 80, 204),
	Hint = Color(0, 0, 0, 36),
	Drop = Color(255, 255, 255, 166),
	Bg = Color(49, 46, 43),
	Panel = Color(38, 37, 34),
	Row = Color(42, 41, 38),
	Current = Color(72, 70, 67),
	Text = Color(255, 255, 255),
	Body = Color(222, 221, 219),
	Muted = Color(152, 151, 149),
	ClockOn = Color(255, 255, 255),
	ClockOnText = Color(38, 37, 34),
	ClockOff = Color(38, 36, 33),
	ClockOffText = Color(130, 129, 126),
	ClockLow = Color(222, 62, 52),
	Promo = Color(255, 255, 255),
	PromoHover = Color(222, 222, 222),
	Shade = Color(0, 0, 0, 110),
}
UI.CC = CC

local CCKinds = {
	green = {Color(129, 182, 76), Color(149, 201, 92), Color(69, 116, 61), Color(255, 255, 255)},
	gray = {Color(60, 58, 55), Color(74, 72, 68), Color(41, 39, 37), Color(222, 221, 219)},
	red = {Color(202, 52, 49), Color(222, 70, 66), Color(136, 30, 28), Color(255, 255, 255)},
	off = {Color(48, 46, 43), Color(48, 46, 43), Color(36, 34, 32), Color(110, 108, 105)},
}

local function isPng(b)
	return isstring(b) and string.sub(b, 1, 8) == "\137PNG\r\n\26\n"
end

local function isMp3(b)
	return isstring(b) and #b > 64 and (string.sub(b, 1, 3) == "ID3" or string.byte(b, 1) == 255)
end

local function loadImage(id)
	local path = ASSET_DIR .. "/" .. id .. ".png"
	if isPng(file.Read(path, "DATA")) then
		UI.Neo[id] = Material("../data/" .. path, "smooth mips")
		return
	end
	http.Fetch(CDN .. id .. ".png", function(body)
		if not isPng(body) then return end
		file.Write(path, body)
		UI.Neo[id] = Material("../data/" .. path, "smooth mips")
	end)
end

local function loadSound(id)
	local path = ASSET_DIR .. "/" .. id .. ".mp3"
	if isMp3(file.Read(path, "DATA")) then
		UI.Snd[id] = "data/" .. path
		return
	end
	http.Fetch(CDN .. id .. ".mp3", function(body)
		if not isMp3(body) then return end
		file.Write(path, body)
		if file.Exists(path, "DATA") then UI.Snd[id] = "data/" .. path end
	end)
end

function UI.LoadAssets()
	if UI.AssetsRequested then return end
	UI.AssetsRequested = true
	file.CreateDir(ASSET_DIR)
	for _, id in ipairs(ImageIds) do
		if not UI.Neo[id] then loadImage(id) end
	end
	for _, id in ipairs(SoundIds) do
		if not UI.Snd[id] then loadSound(id) end
	end
end

function UI.PlaySound(id)
	local function play(ch)
		if not IsValid(ch) then return end
		UI.Channels[id] = ch
		ch:SetVolume(0.8)
		ch:Play()
	end
	local path = UI.Snd[id]
	if path then
		sound.PlayFile(path, "noplay", play)
	else
		sound.PlayURL(CDN .. id .. ".mp3", "noplay", play)
	end
end

function UI.CoordFont(size)
	local name = "MtyChessCoord" .. size
	if not UI.Fonts[name] then
		surface.CreateFont(name, {font = "Roboto", size = size, weight = 700, antialias = true})
		UI.Fonts[name] = true
	end
	return name
end

function UI.DrawNeo(team, class, draughts, x, y, s, alpha)
	local mat = not draughts and UI.Neo[(team == "White" and "w" or "b") .. (PieceLetter[class] or "p")]
	if not mat then
		local inset = math.Round(s * 0.03)
		UI.DrawPiece(team, class, draughts, x + inset, y + inset, s - inset * 2, alpha)
		return
	end
	surface.SetMaterial(mat)
	surface.SetDrawColor(255, 255, 255, alpha or 255)
	surface.DrawTexturedRect(x, y, s, s)
end

local function QueueSound(board, id)
	local f = Chess_2DDermaPanel
	if not (IsValid(f) and f.Board == board) then return end
	if f.PendingSound and (SoundPri[f.PendingSound] or 0) >= (SoundPri[id] or 0) then return end
	f.PendingSound = id
end

function UI.OnUpdate(board, old, m1, m2)
	if not m1.To then
		board.MoveList = {}
		board.Anim2D = {}
		return
	end
	board.MoveList = board.MoveList or {}
	board.Anim2D = board.Anim2D or {}
	local list = board.MoveList
	local to = m1.To
	if not isstring(to[1]) then return end
	local sq = board.Pieces[to[1]] and board.Pieces[to[1]][to[2]]
	if not (sq and sq.Team and sq.Class) then return end
	local check = board.IsInCheck and not board.IsDraughts
	local key = to[1] .. to[2]

	if not m1.From then
		local last = list[#list]
		if last and last.to == key and not board.IsDraughts then
			last.san = last.base .. "=" .. (SanLetter[sq.Class] or "Q") .. (check and "+" or "")
		end
		QueueSound(board, check and "move-check" or "promote")
		return
	end

	local from = m1.From
	if not isstring(from[1]) then return end
	local fromKey = from[1] .. from[2]
	local prev = old and old[from[1]] and old[from[1]][from[2]]
	local target = old and old[to[1]] and old[to[1]][to[2]]
	local cls = prev and prev.Class or sq.Class
	local capture = (target and target.Class ~= nil) or (m2 and m2.To and isnumber(m2.To[1])) or false
	local fl, tl = NumToLetter[from[1]], NumToLetter[to[1]]
	local castle = not board.IsDraughts and cls == "King" and math.abs(tl - fl) == 2
	local last = list[#list]
	local entry = {team = sq.Team, to = key, t = RealTime(), cls = cls, capture = capture}

	if board.IsDraughts then
		if capture and last and last.team == sq.Team and last.capture and last.to == fromKey then
			last.san = last.san .. "x" .. key
			last.base = last.san
			last.to = key
			entry = nil
		else
			entry.san = fromKey .. (capture and "x" or "-") .. key
		end
	elseif castle then
		if last and last.team == sq.Team and last.cls == "Rook" and RealTime() - last.t < 0.5 then table.remove(list) end
		entry.san = tl > fl and "O-O" or "O-O-O"
	elseif cls == "Pawn" then
		entry.san = (capture and (from[1] .. "x") or "") .. key
	else
		entry.fig = cls
		entry.san = (SanLetter[cls] or "") .. (capture and "x" or "") .. key
	end
	if entry then
		entry.base = entry.san
		if check then entry.san = entry.san .. "+" end
		list[#list + 1] = entry
	end

	local f = Chess_2DDermaPanel
	local drop = IsValid(f) and f.Board == board and f.Drop
	if drop and drop.from == fromKey and drop.to == key then
		f.Drop = nil
	else
		board.Anim2D[key] = {from = {from[1], from[2]}, t = RealTime()}
	end

	local seat = UI.Seat(board)
	local snd = (seat and sq.Team == seat) and "move-self" or "move-opponent"
	if capture then snd = "capture" end
	if castle then snd = "castle" end
	if check then snd = "move-check" end
	if cls == "Pawn" and not board.IsDraughts and (to[2] == 8 or to[2] == 1) and not check then return end
	QueueSound(board, snd)
end

local function Disp(let, num, flip)
	local i, n = (NumToLetter[let] or 1) - 1, 8 - num
	if flip then return 7 - i, 7 - n end
	return i, n
end

local function PromoCells(flip, seat, file)
	local i, n = file - 1, seat == "White" and 0 or 7
	if flip then i, n = 7 - i, 7 - n end
	local dir = n == 0 and 1 or -1
	local out = {}
	for k, cls in ipairs(PromoClasses) do
		out[k] = {i = i, n = n + (k - 1) * dir, cls = cls}
	end
	return out
end

local function CaptureOrder(a, b)
	local va, vb = PieceValue[a.Class] or 0, PieceValue[b.Class] or 0
	if va ~= vb then return va < vb end
	return (a.Class or "") < (b.Class or "")
end

local function Draw2D(frame, board, sq)
	local flip = frame.Flip
	local pieces = board.Pieces or {}
	local sel = board.Selected
	local moves = board.Moves
	local last = board.LastMove
	local check = not board.IsDraughts and board.CheckSquare
	local font = frame.CoordFont
	local now = RealTime()
	local anims = board.Anim2D or {}
	local drag, drop = frame.Drag, frame.Drop
	if drop and now - drop.t > 1.2 then
		frame.Drop = nil
		drop = nil
	end

	for i = 0, 7 do
		local let = NumToLetter[i + 1]
		for n = 0, 7 do
			local num = 8 - n
			local di, dn = i, n
			if flip then di, dn = 7 - i, 7 - n end
			local x, y = di * sq, dn * sq
			local light = (i + n) % 2 == 0
			surface.SetDrawColor(light and CC.Light or CC.Dark)
			surface.DrawRect(x, y, sq, sq)
			if last and ((last.From[1] == let and last.From[2] == num) or (last.To[1] == let and last.To[2] == num)) then
				surface.SetDrawColor(CC.Mark)
				surface.DrawRect(x, y, sq, sq)
			end
			if sel and sel[1] == i and sel[2] == n then
				surface.SetDrawColor(CC.Mark)
				surface.DrawRect(x, y, sq, sq)
			end
			if check and check[1] == let and check[2] == num then
				surface.SetDrawColor(CC.Check)
				surface.DrawRect(x, y, sq, sq)
			end
			local tcol = light and CC.Dark or CC.Light
			if dn == 7 then
				draw.SimpleText(let, font, x + sq - math.Round(sq * 0.06), y + sq - math.Round(sq * 0.02), tcol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_BOTTOM)
			end
			if di == 0 then
				draw.SimpleText(tostring(num), font, x + math.Round(sq * 0.05), y + math.Round(sq * 0.02), tcol, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
			end
		end
	end

	local dragKey = drag and (NumToLetter[drag.i + 1] .. (8 - drag.n))
	local moving = {}
	for let, column in pairs(pieces) do
		if isstring(let) and istable(column) then
			for num, p in pairs(column) do
				if isnumber(num) and p.Team and p.Class then
					local key = let .. num
					if key ~= dragKey and not (drop and (key == drop.from or key == drop.to)) then
						local di, dn = Disp(let, num, flip)
						local x, y = di * sq, dn * sq
						local a = anims[key]
						if a then
							local f = (now - a.t) / ANIM
							if f >= 1 then
								anims[key] = nil
							else
								f = f * f * (3 - 2 * f)
								local fi, fn = Disp(a.from[1], a.from[2], flip)
								moving[#moving + 1] = {p, Lerp(f, fi * sq, x), Lerp(f, fn * sq, y)}
								x = nil
							end
						end
						if x then UI.DrawNeo(p.Team, p.Class, board.IsDraughts, x, y, sq) end
					end
				end
			end
		end
	end

	if moves then
		local hint, ring = UI.Neo.hint, UI.Neo.ring
		local dot = math.Round(sq * 0.33)
		for let, column in pairs(moves) do
			if isstring(let) and istable(column) then
				for num, v in pairs(column) do
					if v and isnumber(num) then
						local di, dn = Disp(let, num, flip)
						local x, y = di * sq, dn * sq
						if IsCapture(board, v, let, num) then
							if ring then
								surface.SetMaterial(ring)
								surface.SetDrawColor(CC.Hint)
								surface.DrawTexturedRect(x, y, sq, sq)
							else
								surface.SetDrawColor(CC.Hint)
								draw.NoTexture()
								for _, poly in ipairs(Corners(x, y, sq, sq, math.Round(sq * 0.27))) do surface.DrawPoly(poly) end
							end
						elseif hint then
							surface.SetMaterial(hint)
							surface.SetDrawColor(CC.Hint)
							surface.DrawTexturedRect(x + math.Round((sq - dot) / 2), y + math.Round((sq - dot) / 2), dot, dot)
						else
							draw.RoundedBox(math.floor(dot / 2), x + math.Round((sq - dot) / 2), y + math.Round((sq - dot) / 2), dot, dot, CC.Hint)
						end
					end
				end
			end
		end
	end

	for _, m in ipairs(moving) do
		UI.DrawNeo(m[1].Team, m[1].Class, board.IsDraughts, m[2], m[3], sq)
	end

	if drop then
		local di, dn = Disp(drop.toLet, drop.toNum, flip)
		UI.DrawNeo(drop.team, drop.cls, board.IsDraughts, di * sq, dn * sq, sq)
	end

	if drag then
		local cx, cy = frame.CursorX or 0, frame.CursorY or 0
		local hi, hn = math.floor(cx / sq), math.floor(cy / sq)
		if hi >= 0 and hi <= 7 and hn >= 0 and hn <= 7 then
			local bw = math.max(2, math.Round(sq * 0.05))
			local x, y = hi * sq, hn * sq
			surface.SetDrawColor(CC.Drop)
			surface.DrawRect(x, y, sq, bw)
			surface.DrawRect(x, y + sq - bw, sq, bw)
			surface.DrawRect(x, y + bw, bw, sq - bw * 2)
			surface.DrawRect(x + sq - bw, y + bw, bw, sq - bw * 2)
		end
		local p = board:GetTableGrid(pieces, drag.i, drag.n)
		if p and p.Team and p.Class then
			UI.DrawNeo(p.Team, p.Class, board.IsDraughts, cx - sq / 2, cy - sq / 2, sq)
		end
	end

	local seat = UI.Seat(board)
	if frame.Promo and seat then
		surface.SetDrawColor(CC.Shade)
		surface.DrawRect(0, 0, sq * 8, sq * 8)
		local cells = PromoCells(flip, seat, frame.Promo)
		local top = math.min(cells[1].n, cells[#cells].n)
		draw.RoundedBox(math.max(2, math.Round(sq * 0.04)), cells[1].i * sq, top * sq, sq, sq * #cells, CC.Promo)
		local mx, my = frame.CursorX or -1, frame.CursorY or -1
		for _, c in ipairs(cells) do
			local x, y = c.i * sq, c.n * sq
			if frame.CursorIn and mx >= x and mx < x + sq and my >= y and my < y + sq then
				surface.SetDrawColor(CC.PromoHover)
				surface.DrawRect(x, y, sq, sq)
			end
			UI.DrawNeo(seat, c.cls, false, x, y, sq)
		end
	end
end

local function CCButton(parent, label, kind, onClick)
	local b = parent:Add("DButton")
	b:SetText("")
	b.Label = label
	b.FontSize = 15
	b.SetKind = function(s, k)
		if s.Kind == k then return end
		s.Kind = k
		s:SetCursor(k == "off" and "arrow" or "hand")
	end
	b:SetKind(kind or "gray")
	b.Paint = function(s, w, h)
		local k = CCKinds[s.Kind] or CCKinds.gray
		local edge = math.max(2, S(3))
		local r = S(6)
		local live = s.Kind ~= "off"
		local down = live and s:IsDown()
		local face = (live and s:IsHovered()) and k[2] or k[1]
		local oy = 0
		if down then
			oy = edge
			draw.RoundedBox(r, 0, edge, w, h - edge, face)
		else
			draw.RoundedBox(r, 0, 0, w, h, k[3])
			draw.RoundedBox(r, 0, 0, w, h - edge, face)
		end
		local text = s.Label
		if isfunction(text) then text = text() end
		local font = jf(s.FontSize)
		draw.SimpleText(UI.Fit(text, font, w - S(12)), font, w / 2, (h - edge) / 2 + oy, k[4], TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	b.DoClick = function(s)
		if s.Kind == "off" then return end
		if onClick then onClick(s) end
	end
	return b
end

local function PlayerBar(parent, board, getTeam)
	local bar = parent:Add("Panel")
	local av = bar:Add("AvatarImage")
	av:SetVisible(false)
	av:SetMouseInputEnabled(false)
	bar.PerformLayout = function(s, w, h)
		local as = h - S(10)
		av:SetPos(0, S(5))
		av:SetSize(as, as)
	end
	bar.Paint = function(s, w, h)
		if not IsValid(board) then return end
		local team = getTeam()
		local ply = UI.Player(board, team)
		if s.Ply ~= ply then
			s.Ply = ply
			av:SetVisible(IsValid(ply))
			if IsValid(ply) then av:SetPlayer(ply, 64) end
		end

		local top, as = S(5), h - S(10)
		if not IsValid(ply) then
			draw.RoundedBox(S(3), 0, top, as, as, CC.Panel)
			UI.DrawNeo(team, board.IsDraughts and "Man" or "Pawn", board.IsDraughts, 0, top, as, 120)
		end

		local playing = board:GetPlaying()
		local turn = playing and UI.TurnTeam(board) == team
		local t = UI.Time(board, team)
		local bg, fg = CC.ClockOff, CC.ClockOffText
		if turn then
			if t < 20 then bg, fg = CC.ClockLow, CC.Text else bg, fg = CC.ClockOn, CC.ClockOnText end
		end
		local cw = S(124)
		local cx = w - cw
		draw.RoundedBox(S(4), cx, top, cw, as, bg)
		UI.Num(UI.Clock(t), jf(26), cx + cw - S(14), top + as / 2, fg, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

		local nx = as + S(10)
		local nameFont, eloFont = jf(16), jf(14)
		local elo = IsValid(ply) and ("(" .. UI.Elo(board, ply) .. ")") or ""
		surface.SetFont(eloFont)
		local ew = surface.GetTextSize(elo)
		local name = UI.Fit(IsValid(ply) and ply:Nick() or "Empty seat", nameFont, cx - nx - ew - S(20))
		local ny = top + math.Round(as * 0.27)
		draw.SimpleText(name, nameFont, nx, ny, IsValid(ply) and CC.Text or CC.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		if elo ~= "" then
			surface.SetFont(nameFont)
			draw.SimpleText(elo, eloFont, nx + surface.GetTextSize(name) + S(6), ny, CC.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end

		local list = UI.Captured(board, team)
		table.sort(list, CaptureOrder)
		local is = math.Round(as * 0.5)
		local x, y = nx - S(2), top + as - is
		local prev
		for _, p in ipairs(list) do
			if prev and prev ~= p.Class then x = x + math.Round(is * 0.35) end
			UI.DrawNeo(p.Team, p.Class, board.IsDraughts, x, y, is)
			x = x + math.Round(is * 0.5)
			prev = p.Class
		end
		local lead = UI.Lead(board, team)
		if lead > 0 then
			draw.SimpleText("+" .. lead, jf(13), x + (#list > 0 and math.Round(is * 0.6) or 0), y + is / 2, CC.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end
	end
	return bar
end

local function MoveList(parent, board)
	local pnl = parent:Add("Panel")
	pnl:SetMouseInputEnabled(false)
	pnl.Paint = function(s, w, h)
		if not IsValid(board) then return end
		local moves = board.MoveList or {}
		local font = jf(15)
		if #moves == 0 then
			draw.SimpleText("No moves yet", font, w / 2, S(24), CC.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			return
		end

		local first = board.IsDraughts and "Black" or "White"
		local rows = {}
		for _, m in ipairs(moves) do
			local r = rows[#rows]
			if m.team == first or not r or r[2] then
				r = {}
				rows[#rows + 1] = r
			end
			if m.team == first then r[1] = m else r[2] = m end
		end

		local rh = S(30)
		local fit = math.max(1, math.floor(h / rh))
		local start = math.max(1, #rows - fit + 1)
		local latest = moves[#moves]
		local colW = math.floor((w - S(56)) / 2)
		surface.SetFont(font)
		for k = start, #rows do
			local y = (k - start) * rh
			if k % 2 == 0 then
				surface.SetDrawColor(CC.Row)
				surface.DrawRect(0, y, w, rh)
			end
			draw.SimpleText(k .. ".", font, S(14), y + rh / 2, CC.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			for c = 1, 2 do
				local m = rows[k][c]
				if m then
					local x = S(56) + (c - 1) * colW
					local fig = m.fig and UI.Neo["w" .. PieceLetter[m.fig]]
					local text = fig and string.sub(m.san, 2) or m.san
					local is = fig and S(18) or 0
					surface.SetFont(font)
					local tw = surface.GetTextSize(text) + is
					if m == latest then
						draw.RoundedBox(S(3), x - S(6), y + S(4), tw + S(12), rh - S(8), CC.Current)
					end
					if fig then
						surface.SetMaterial(fig)
						surface.SetDrawColor(255, 255, 255)
						surface.DrawTexturedRect(x, y + math.Round((rh - is) / 2), is, is)
					end
					draw.SimpleText(text, font, x + is, y + rh / 2, m == latest and CC.Text or CC.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
				end
			end
		end
	end
	return pnl
end

function Chess_Open2DBoard(board)
	if not IsValid(board) then return end
	if IsValid(Chess_2DDermaPanel) then Chess_2DDermaPanel:Remove() end
	UI.LoadAssets()

	local sq = math.Clamp(math.floor((ScrH() * 0.66) / 8), 40, 100)
	local boardPx = sq * 8
	local pad = S(16)
	local barH = math.max(40, S(54))
	local side = S(300)

	local frame = vgui.Create("XeninUI.Frame")
	Chess_2DDermaPanel = frame
	if IsValid(UI.HUD) then UI.HUD:SetVisible(false) end
	frame.Board = board
	frame.CoordFont = UI.CoordFont(math.max(10, math.Round(sq * 0.17)))
	frame:SetTitle(board.IsDraughts and "Draughts" or "Chess")
	frame:SetSize(pad * 3 + boardPx + side, 40 + pad * 2 + barH * 2 + boardPx)
	frame:Center()
	frame:MakePopup()
	frame:SetKeyboardInputEnabled(false)
	frame:SetAlpha(0)
	frame:AlphaTo(255, 0.18, 0)
	frame.Flip = UI.Seat(board) == "Black"
	if IsValid(UI.Promo) then
		frame.Promo = UI.Promo.File
		UI.Promo:Remove()
	end

	local body = frame:Add("Panel")
	body:SetPos(0, 40)
	body:SetSize(frame:GetWide(), frame:GetTall() - 40)
	body.Paint = function(s, w, h)
		draw.RoundedBoxEx(6, 0, 0, w, h, CC.Bg, false, false, true, true)
	end

	local function teams()
		local me = UI.Seat(board) or "White"
		local other = me == "White" and "Black" or "White"
		if frame.Flip == (me == "White") then me, other = other, me end
		return me, other
	end

	local topBar = PlayerBar(body, board, function()
		local _, other = teams()
		return other
	end)
	topBar:SetPos(pad, pad)
	topBar:SetSize(boardPx, barH)

	local canvas = body:Add("Panel")
	canvas:SetPos(pad, pad + barH)
	canvas:SetSize(boardPx, boardPx)
	canvas:SetCursor("hand")

	local bottomBar = PlayerBar(body, board, function()
		return (teams())
	end)
	bottomBar:SetPos(pad, pad + barH + boardPx)
	bottomBar:SetSize(boardPx, barH)

	local function cursorSquare()
		local cx, cy = canvas:CursorPos()
		if cx < 0 or cy < 0 or cx >= boardPx or cy >= boardPx then return -1, -1 end
		local i, n = math.floor(cx / sq), math.floor(cy / sq)
		if frame.Flip then i, n = 7 - i, 7 - n end
		return i, n
	end

	canvas.Paint = function(s, w, h)
		if not IsValid(board) then return end
		local cx, cy = s:CursorPos()
		frame.CursorX, frame.CursorY = cx, cy
		frame.CursorIn = cx >= 0 and cy >= 0 and cx < w and cy < h
		Draw2D(frame, board, sq)
	end

	local function pickPromo()
		local seat = UI.Seat(board)
		if not seat then return end
		local cx, cy = canvas:CursorPos()
		local di, dn = math.floor(cx / sq), math.floor(cy / sq)
		for _, c in ipairs(PromoCells(frame.Flip, seat, frame.Promo)) do
			if c.i == di and c.n == dn then
				net.Start("Chess PromotionSelection")
					net.WriteString(c.cls)
					net.WriteInt(frame.Promo, 5)
				net.SendToServer()
				frame.Promo = nil
				return
			end
		end
	end

	canvas.OnMousePressed = function(s, code)
		if not IsValid(board) then return end
		if code == MOUSE_RIGHT then
			frame.Drag = nil
			board:ResetHighlights()
			return
		end
		if code ~= MOUSE_LEFT then return end
		if frame.Promo then pickPromo() return end
		local i, n = cursorSquare()
		if i < 0 then return end
		local sel = board.Selected
		local wasSel = sel and sel[1] == i and sel[2] == n
		if not wasSel then board:ClickSquare(i, n) end
		sel = board.Selected
		if sel and sel[1] == i and sel[2] == n then
			frame.Drag = {i = i, n = n, wasSel = wasSel}
			s:MouseCapture(true)
		end
	end

	canvas.OnMouseReleased = function(s, code)
		if code ~= MOUSE_LEFT then return end
		local d = frame.Drag
		frame.Drag = nil
		s:MouseCapture(false)
		if not (d and IsValid(board)) then return end
		local i, n = cursorSquare()
		if i == d.i and n == d.n then
			if d.wasSel then board:ResetHighlights() end
			return
		end
		if i >= 0 and board:GetTableGrid(board.Moves, i, n) then
			local seat = UI.Seat(board)
			local p = board:GetTableGrid(board.Pieces, d.i, d.n)
			if p and p.Team and seat and UI.TurnTeam(board) == seat then
				local toLet = NumToLetter[i + 1]
				frame.Drop = {from = NumToLetter[d.i + 1] .. (8 - d.n), to = toLet .. (8 - n), toLet = toLet, toNum = 8 - n, team = p.Team, cls = p.Class, t = RealTime()}
			end
			board:ClickSquare(i, n)
		else
			if i >= 0 then UI.PlaySound("illegal") end
			board:ResetHighlights()
		end
	end

	local sidePnl = body:Add("Panel")
	sidePnl:SetPos(pad * 2 + boardPx, pad)
	sidePnl:SetSize(side, barH * 2 + boardPx)
	sidePnl.Paint = function(s, w, h)
		draw.RoundedBox(S(6), 0, 0, w, h, CC.Panel)
	end

	local header = sidePnl:Add("Panel")
	header:Dock(TOP)
	header:SetTall(S(52))
	header:SetMouseInputEnabled(false)
	header.Paint = function(s, w, h)
		if not IsValid(board) then return end
		local text, col = UI.Status(board)
		draw.SimpleText(UI.Fit(text, jf(18), w - S(24)), jf(18), w / 2, h / 2, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		surface.SetDrawColor(CC.Bg)
		surface.DrawRect(0, h - 1, w, 1)
	end

	local seated = UI.Seat(board) ~= nil
	local buttons = sidePnl:Add("Panel")
	buttons:Dock(BOTTOM)
	buttons:DockMargin(S(10), S(8), S(10), S(10))
	buttons:SetTall(seated and (S(40) * 2 + S(8)) or S(40))

	local moveList = MoveList(sidePnl, board)
	moveList:Dock(FILL)
	moveList:DockMargin(0, S(4), 0, 0)

	local drawBtn = CCButton(buttons, "Offer draw", "gray", function(s)
		if s.Claim then
			local typ = UI.ClaimType(board)
			if not typ then return end
			net.Start("Chess ClientCallDraw")
				net.WriteUInt(typ, 2)
			net.SendToServer()
			return
		end
		net.Start("Chess DrawOffer")
		net.SendToServer()
	end)
	drawBtn.Think = function(s)
		if not IsValid(board) then return end
		local seat = UI.Seat(board)
		local offer = board:GetDrawOffer()
		s.Claim = nil
		if not (seat and board:GetPlaying()) then
			s:SetKind("off") s.Label = "Offer draw"
		elseif offer == (seat == "White" and PLAYER_WHITE or PLAYER_BLACK) then
			s:SetKind("off") s.Label = "Draw offered"
		elseif offer ~= PLAYER_NONE then
			s:SetKind("green") s.Label = "Accept draw"
		elseif UI.ClaimType(board) then
			s:SetKind("green") s.Label = "Claim draw" s.Claim = true
		else
			s:SetKind("gray") s.Label = "Offer draw"
		end
	end

	local resignBtn = CCButton(buttons, "Resign", "gray", function(s)
		if not board:GetPlaying() then SendResign() return end
		if s.ArmedUntil and s.ArmedUntil > CurTime() then
			s.ArmedUntil = nil
			SendResign()
			return
		end
		s.ArmedUntil = CurTime() + 3
	end)
	resignBtn.Think = function(s)
		if not IsValid(board) then return end
		if not UI.Seat(board) then s:SetKind("off") s.Label = "Resign" return end
		if not board:GetPlaying() then s:SetKind("gray") s.Label = "Leave table" return end
		if s.ArmedUntil and s.ArmedUntil > CurTime() then
			s:SetKind("red") s.Label = "Confirm resign"
		else
			s.ArmedUntil = nil
			s:SetKind("gray") s.Label = "Resign"
		end
	end

	local flipBtn = CCButton(buttons, "Flip board", "gray", function()
		frame.Flip = not frame.Flip
	end)
	local viewBtn = CCButton(buttons, "3D view", "gray", function()
		frame:Remove()
	end)
	if not seated then
		drawBtn:SetVisible(false)
		resignBtn:SetVisible(false)
	end

	buttons.PerformLayout = function(s, w, h)
		local gap = S(8)
		local half = math.floor((w - gap) / 2)
		local bh = S(40)
		local y = 0
		if seated then
			drawBtn:SetPos(0, 0) drawBtn:SetSize(half, bh)
			resignBtn:SetPos(half + gap, 0) resignBtn:SetSize(w - half - gap, bh)
			y = bh + gap
		end
		flipBtn:SetPos(0, y) flipBtn:SetSize(half, bh)
		viewBtn:SetPos(half + gap, y) viewBtn:SetSize(w - half - gap, bh)
	end

	frame.Think = function(s)
		if not IsValid(board) then s:Remove() return end

		local playing = board:GetPlaying()
		if s.WasPlaying ~= nil and playing ~= s.WasPlaying then UI.PlaySound(playing and "game-start" or "game-end") end
		s.WasPlaying = playing

		local lp = LocalPlayer()
		if not (lp:GetNWBool("IsInChess", false) or board.SpectatingTable) then s:Remove() return end

		local seat = UI.Seat(board)
		if seat and playing and UI.TurnTeam(board) == seat then
			local t = UI.Time(board, seat)
			if t <= 10 and (s.LastClock or 99) > 10 then UI.PlaySound("tenseconds") end
			s.LastClock = t
		end

		local offer = board:GetDrawOffer()
		if s.LastOffer ~= nil and offer ~= s.LastOffer and offer ~= PLAYER_NONE then UI.PlaySound("notify") end
		s.LastOffer = offer

		if s.PendingSound then
			UI.PlaySound(s.PendingSound)
			s.PendingSound = nil
		end

		if s.Promo then
			local state = board:GetChessState()
			if state ~= CHESS_WHITEPROMO and state ~= CHESS_BLACKPROMO then s.Promo = nil end
		end

		if s.Drag and not input.IsMouseDown(MOUSE_LEFT) then
			s.Drag = nil
			canvas:MouseCapture(false)
		end
	end

	frame.OnRemove = function(s)
		if IsValid(UI.HUD) and (not IsValid(Chess_2DDermaPanel) or Chess_2DDermaPanel == s) then UI.HUD:SetVisible(true) end
		local file = s.Promo
		if not file then return end
		timer.Simple(0, function()
			if IsValid(board) and UI.Seat(board) then UI.OpenPromotion(board, file) end
		end)
	end

	return frame
end

