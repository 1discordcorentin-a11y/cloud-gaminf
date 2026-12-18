-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_fishing/ui/leaderboard.lua
local PlyMeta = FindMetaTable("Player")
local PlySteamID64 = PlyMeta.SteamID64

local LEADERBOARD = {}
local activeLeaderboards = {}
local cachedData
local lastRequest = 0

local C = FISHING.Colors
local S = FISHING.Scale
local jf = FISHING.Font

local ROW_H = 64

local function RequestLeaderboard()
	if CurTime() - lastRequest < 5 then return end
	lastRequest = CurTime()
	net.Start("Fishing:RequestLeaderboard")
	net.SendToServer()
end

local function MedalColor(rank)
	if rank == 1 then return C.Gold end
	if rank == 2 then return C.Silver end
	if rank == 3 then return C.Bronze end
	return nil
end

local function BuildRow(parent, rank, entry, isPinned)
	local rowH = S(ROW_H)
	local localID = PlySteamID64(LocalPlayer())
	local isLocal = entry.steamID == localID

	local row = FISHING.Row(parent, rowH, {
		selectedFn = function() return isPinned or isLocal end
	})
	row:DockMargin(0, 0, 0, S(6))

	local avatar = row:Add("XeninUI.Avatar")
	avatar:SetVertices(90)
	avatar:SetMouseInputEnabled(false)
	if IsValid(avatar.avatar) then
		avatar.avatar:SetMouseInputEnabled(false)
		local ply = player.GetBySteamID64(entry.steamID or "")
		if IsValid(ply) then
			avatar:SetPlayer(ply, 64)
		else
			avatar.avatar:SetSteamID(entry.steamID or "", 64)
		end
	end

	row.PerformLayout = function(pnl, w, h)
		local av = S(38)
		avatar:SetSize(av, av)
		avatar:SetPos(S(56), (h - av) / 2)
	end

	local medal = MedalColor(rank)
	local levelData = FISHING.Levels[entry.level or 1]

	row.PaintContent = function(pnl, w, h)
		local rankX = S(38)
		FISHING.Num(tostring(rank), jf(20), rankX, h / 2, medal or C.Second, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

		local cellGap = S(14)
		local xpW = S(96)
		local earnedW = S(120)
		local heavyW = S(92)
		local caughtW = S(76)
		local xpX = w - S(16)
		local earnedX = xpX - xpW - cellGap
		local heavyX = earnedX - earnedW - cellGap
		local caughtX = heavyX - heavyW - cellGap

		local labelY = h / 2 - S(17)
		local valueY = h / 2 + S(1)

		FISHING.Kicker(xpX, labelY, "XP", C.Muted, true)
		FISHING.Num(FISHING.FitText(FISHING.Short(entry.xp or 0), jf(20), xpW), jf(20), xpX, valueY, C.Accent, TEXT_ALIGN_RIGHT)

		FISHING.Kicker(earnedX, labelY, "Earned", C.Muted, true)
		FISHING.Num(FISHING.FitText(FISHING.ShortMoney(entry.totalEarned or 0), jf(20), earnedW), jf(20), earnedX, valueY, C.Money, TEXT_ALIGN_RIGHT)

		FISHING.Kicker(heavyX, labelY, "Heaviest", C.Muted, true)
		FISHING.Num(FISHING.FitText(string.format("%.1f lb", entry.heaviestCatch or 0), jf(20), heavyW), jf(20), heavyX, valueY, C.Body, TEXT_ALIGN_RIGHT)

		FISHING.Kicker(caughtX, labelY, "Caught", C.Muted, true)
		FISHING.Num(FISHING.FitText(string.Comma(entry.totalCaught or 0), jf(20), caughtW), jf(20), caughtX, valueY, C.Body, TEXT_ALIGN_RIGHT)

		local nameX = S(56) + S(38) + S(12)
		local nameMax = math.max(S(60), caughtX - caughtW - nameX - S(16))

		local youW = 0
		if isLocal then
			surface.SetFont(jf(14))
			youW = surface.GetTextSize("you") + S(24)
		end

		local fittedName = FISHING.FitText(entry.name or "Unknown", jf(20), math.max(S(60), nameMax - youW))
		draw.SimpleText(fittedName, jf(20), nameX, h / 2 - S(1), C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
		if isLocal then
			surface.SetFont(jf(20))
			local nw = surface.GetTextSize(fittedName)
			FISHING.Pill(nameX + nw + S(8), h / 2 - S(19), "YOU", C.Accent, true, S(18), S(7))
		end

		local lvStr = "Level " .. (entry.level or 1)
		draw.SimpleText(lvStr, jf(14), nameX, h / 2 + S(2), FISHING.LevelColor(entry.level or 1), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		if levelData and levelData.title then
			surface.SetFont(jf(14))
			local lw = surface.GetTextSize(lvStr)
			local titleMax = nameMax - lw - S(12)
			if titleMax > S(30) then
				draw.SimpleText(FISHING.FitText(levelData.title, jf(14), titleMax), jf(14), nameX + lw + S(12), h / 2 + S(2), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
			end
		end
	end

	return row
end

function LEADERBOARD:Init()
	table.insert(activeLeaderboards, self)

	self.loading = true
	self.data = {}

	local header = self:Add("Panel")
	header:Dock(TOP)
	header:SetTall(S(76))
	header:DockMargin(0, 0, 0, S(12))
	header.Paint = function(pnl, w, h)
		FISHING.PaintPanel(w, h)
		local pad = S(16)
		draw.SimpleText("Leaderboard", jf(28), pad, S(12), C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		draw.SimpleText("Ranked by lifetime fishing XP", jf(14), pad, S(46), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

		if self.loading then
			draw.SimpleText("Loading", jf(14), w - pad, h / 2, C.Faint, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		elseif self.data and #self.data > 0 then
			FISHING.Num(#self.data .. " ranked", jf(14), w - pad, h / 2, C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		end
	end

	self.pinned = self:Add("Panel")
	self.pinned:Dock(TOP)
	self.pinned:SetTall(0)
	self.pinned.Paint = nil

	self.scroll, self.container = FISHING.Column(self)

	if cachedData then
		self:LoadLeaderboard(cachedData)
	else
		for i = 1, 6 do
			local skeleton = self.container:Add("Panel")
			skeleton:Dock(TOP)
			skeleton:SetTall(S(ROW_H))
			skeleton:DockMargin(0, 0, 0, S(6))
			skeleton.Paint = function(pnl, w, h)
				draw.RoundedBox(S(6), 0, 0, w, h, C.Row)
				local bh = S(10)
				FISHING.PaintWell(S(56), h / 2 - bh - S(4), math.floor(w * 0.26), bh)
				FISHING.PaintWell(S(56), h / 2 + S(4), math.floor(w * 0.16), bh)
				FISHING.PaintWell(w - S(16) - math.floor(w * 0.14), h / 2 - bh / 2, math.floor(w * 0.14), bh)
			end
		end
	end

	RequestLeaderboard()
end

function LEADERBOARD:OnSwitchedTo()
	RequestLeaderboard()
end

function LEADERBOARD:LoadLeaderboard(data)
	self.loading = false
	self.data = data
	if not IsValid(self.container) then return end
	self.container:Clear()
	self.pinned:Clear()

	local localID = PlySteamID64(LocalPlayer())
	local localRank, localEntry
	for i, entry in ipairs(data or {}) do
		if entry.steamID == localID then
			localRank = i
			localEntry = entry
			break
		end
	end

	local labelH = S(26)

	if localEntry then
		self.pinned:SetTall(S(ROW_H) + S(6) + labelH)
		BuildRow(self.pinned, localRank, localEntry, true)
	else
		local hasCaught = (FISHING.GetPlayerStats().totalCaught or 0) > 0
		local label = hasCaught and ("Outside the top " .. #(data or {})) or "Unranked"
		local hint = hasCaught and "Keep catching to climb the board" or "Catch fish to place on the board"
		self.pinned:SetTall(S(44) + S(6) + labelH)
		local unranked = self.pinned:Add("Panel")
		unranked:Dock(TOP)
		unranked:SetTall(S(44))
		unranked:DockMargin(0, 0, 0, S(6))
		unranked.Paint = function(pnl, w, h)
			draw.RoundedBox(S(6), 0, 0, w, h, C.Row)
			draw.SimpleText(label, jf(16), S(16), h / 2, C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			draw.SimpleText(hint, jf(14), w - S(16), h / 2, C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		end
	end

	local sep = self.pinned:Add("Panel")
	sep:Dock(TOP)
	sep:SetTall(labelH)
	sep.Paint = function(pnl, w, h)
		draw.SimpleText("TOP " .. #(data or {}) .. " ANGLERS", jf(14), S(2), h / 2 + S(2), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end

	if not data or #data == 0 then
		local placeholder = self.container:Add("Panel")
		placeholder:Dock(TOP)
		placeholder:SetTall(S(260))
		placeholder.Paint = function(pnl, w, h)
			FISHING.PaintPanel(w, h)
			draw.SimpleText("Nobody has placed yet", jf(20), w / 2, h / 2 - S(12), C.Body, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			draw.SimpleText("Land your first fish and the board is yours", jf(14), w / 2, h / 2 + S(12), C.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
		return
	end

	for i, entry in ipairs(data) do
		BuildRow(self.container, i, entry, false)
	end
end

function LEADERBOARD:OnRemove()
	for i, panel in ipairs(activeLeaderboards) do
		if panel == self then
			table.remove(activeLeaderboards, i)
			break
		end
	end
end

net.Receive("Fishing:ReceiveLeaderboard", function()
	local data = net.ReadTable()
	cachedData = data
	for i = #activeLeaderboards, 1, -1 do
		local panel = activeLeaderboards[i]
		if IsValid(panel) then
			panel:LoadLeaderboard(data)
		else
			table.remove(activeLeaderboards, i)
		end
	end
end)

vgui.Register("FishingLeaderboard", LEADERBOARD, "Panel")

