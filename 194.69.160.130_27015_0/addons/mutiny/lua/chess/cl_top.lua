-- oink.industries
-- lua source: addons/mutiny/lua/chess/cl_top.lua

local IsValid = IsValid
local CurTime = CurTime

local function S(v) return math.Round(v * ScrH() / 1080) end
local function jf(n) return "JobCreator:" .. math.Clamp(math.Round(n * ScrH() / 1080), 12, 100) end

local Body, Muted, Faint = Color(220, 220, 220), Color(150, 150, 150), Color(105, 105, 105)
local Accent = Color(158, 53, 210)
local RankCol = {Color(255, 195, 0), Color(200, 200, 200), Color(205, 127, 50)}
local RowCol, RowMine = Color(49, 49, 49), Color(60, 60, 60)
local Titles = {Chess = "Chess", Draughts = "Draughts"}

local lastTable = {}
local lastRank = {}
local lastUpdate = {}

local Top10
local function SecondsToTime(t)
	if t >= 86400 then
		local n = math.floor(t / 86400) return n .. (n == 1 and " day" or " days")
	elseif t >= 3600 then
		local n = math.floor(t / 3600) return n .. (n == 1 and " hour" or " hours")
	elseif t >= 60 then
		local n = math.floor(t / 60) return n .. (n == 1 and " minute" or " minutes")
	end
	return t .. (t == 1 and " second" or " seconds")
end

local function Fill(typ, tbl, rank, updated)
	if not (IsValid(Top10) and IsValid(Top10.List)) then return end
	Top10.List:Clear()
	Top10.State = nil

	if not tbl then
		Top10.State = "limit"
		return
	end

	local me = LocalPlayer():SteamID()
	for i, data in ipairs(tbl) do
		local row = Top10.List:Add("Panel")
		row:Dock(TOP)
		row:SetTall(S(44))
		row:DockMargin(0, 0, 0, S(6))
		local mine = data.SteamID == me
		row.Paint = function(s, w, h)
			draw.RoundedBox(S(6), 0, 0, w, h, mine and RowMine or RowCol)
			local r = tonumber(data.Rank) or i
			draw.SimpleText("#" .. r, jf(17), S(14), h / 2, RankCol[r] or Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			draw.SimpleText(tostring(data.Username or ""), jf(16), S(64), h / 2, mine and color_white or Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			if mine then
				surface.SetFont(jf(16))
				local nw = surface.GetTextSize(tostring(data.Username or ""))
				draw.RoundedBox(S(9), S(64) + nw + S(10), h / 2 - S(9), S(40), S(18), Accent)
				draw.SimpleText("You", jf(12), S(64) + nw + S(30), h / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			end
			draw.SimpleText(tostring(data.Elo or ""), jf(17), w - S(14), h / 2, Body, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		end
	end

	local r, total = tostring(rank or ""):match("^(%d+) of (%d+)$")
	if r then
		Top10.RankText = "You are #" .. r .. " of " .. total
	elseif rank and rank ~= "" and rank ~= "N/A" then
		Top10.RankText = "You are #" .. tostring(rank)
	else
		Top10.RankText = "Play a game to get ranked"
	end
	Top10.Updated = updated
end

local function ChessTop10(typ)
	typ = Titles[typ] and typ or "Chess"

	if not IsValid(Top10) then
		Top10 = vgui.Create("XeninUI.Frame")
		Top10:SetSize(S(460), S(560) + 40)
		Top10:Center()
		Top10:SetTitle("Leaderboard")
		Top10:MakePopup()
		Top10:SetAlpha(0)
		Top10:AlphaTo(255, 0.18, 0)

		local body = Top10:Add("Panel")
		body:Dock(FILL)
		body:DockPadding(S(14), S(14), S(14), S(14))

		local tabs = body:Add("Panel")
		tabs:Dock(TOP)
		tabs:SetTall(S(32))
		Top10.Tabs = {}
		for i, t in ipairs({"Chess", "Draughts"}) do
			local b = tabs:Add("DButton")
			b:SetText("")
			b:Dock(LEFT)
			b:SetWide(S(110))
			b:DockMargin(0, 0, S(6), 0)
			b.Paint = function(s, w, h)
				local on = Top10.Type == t
				draw.RoundedBox(S(6), 0, 0, w, h, on and Accent or RowCol)
				if not on and s:IsHovered() then draw.RoundedBox(S(6), 0, 0, w, h, Color(255, 255, 255, 8)) end
				draw.SimpleText(t, jf(15), w / 2, h / 2, on and color_white or Body, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			end
			b.DoClick = function()
				if Top10.Type ~= t then ChessTop10(t) end
			end
		end

		local footer = body:Add("Panel")
		footer:Dock(BOTTOM)
		footer:SetTall(S(24))
		footer:DockMargin(0, S(10), 0, 0)
		footer.Paint = function(s, w, h)
			if not Top10.RankText then return end
			draw.SimpleText(Top10.RankText, jf(14), 0, h / 2, Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			if Top10.Updated then
				local t = math.floor(CurTime() - Top10.Updated)
				if t > 0 then draw.SimpleText("Updated " .. SecondsToTime(t) .. " ago", jf(13), w, h / 2, Faint, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER) end
			end
		end

		local card = body:Add("Panel")
		card:Dock(FILL)
		card:DockMargin(0, S(10), 0, 0)
		card:DockPadding(S(10), S(10), S(10), S(4))
		card.Paint = function(s, w, h)
			draw.RoundedBox(S(8), 0, 0, w, h, XeninUI.Theme.Navbar)
			if Top10.State == "loading" then
				XeninUI:DrawLoadingCircle(w / 2, h / 2 - S(10), S(24), Accent)
				draw.SimpleText("Loading", jf(15), w / 2, h / 2 + S(30), Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			elseif Top10.State == "limit" then
				draw.SimpleText("Try again in a minute", jf(16), w / 2, h / 2, Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			end
		end

		local scroll = card:Add("XeninUI.Scrollpanel.Wyvern")
		scroll:Dock(FILL)
		Top10.List = scroll:Add("DListLayout")
		Top10.List:Dock(TOP)
	end

	Top10.Type = typ
	Top10.RankText = nil
	Top10.Updated = nil

	if lastTable[typ] then
		Fill(typ, lastTable[typ], lastRank[typ], lastUpdate[typ])
	else
		Top10.List:Clear()
		Top10.State = "loading"
	end

	net.Start("Chess Top10")
		net.WriteString(typ)
	net.SendToServer()
end

local function DraughtsTop10()
	ChessTop10("Draughts")
end

concommand.Add("chess_top", function() ChessTop10() end)
concommand.Add("checkers_top", function() DraughtsTop10() end)

local ChatCommands = {
	["!chess"] = ChessTop10, ["!chesstop"] = ChessTop10, ["!topchess"] = ChessTop10,
	["/chess"] = ChessTop10, ["/chesstop"] = ChessTop10, ["/topchess"] = ChessTop10,

	["!draughts"] = DraughtsTop10, ["!draughtstop"] = DraughtsTop10, ["!topdraughts"] = DraughtsTop10,
	["/draughts"] = DraughtsTop10, ["/draughtstop"] = DraughtsTop10, ["/topdraughts"] = DraughtsTop10,

	["!checkers"] = DraughtsTop10, ["!checkerstop"] = DraughtsTop10, ["!topcheckers"] = DraughtsTop10,
	["/checkers"] = DraughtsTop10, ["/checkerstop"] = DraughtsTop10, ["/topcheckers"] = DraughtsTop10,
}

hook.Add("OnPlayerChat", "Chess Top10 PlayerChat", function(ply, str, tm, dead)
	if ChatCommands[str:lower()] then
		if ply == LocalPlayer() then
			ChatCommands[str:lower()]()
		end
		return true
	end
end)

hook.Remove("InitPostEntity", "ChessFontInitXenin")

net.Receive("Chess Top10", function()
	local typ = net.ReadString() or "Chess"
	local tbl = net.ReadTable()

	if (not tbl) or (#tbl == 0) then
		if IsValid(Top10) and Top10.Type == typ then
			Fill(typ, lastTable[typ], lastRank[typ], lastUpdate[typ])
		end
		return
	end

	local rank = net.ReadString() or "N/A"
	local updated = tonumber(net.ReadString())

	lastTable[typ] = tbl
	lastRank[typ] = rank
	lastUpdate[typ] = updated

	if IsValid(Top10) and Top10.Type == typ then
		Fill(typ, tbl, rank, updated)
	end
end)

