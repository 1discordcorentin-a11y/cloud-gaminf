-- oink.industries
-- lua source: addons/mutiny/lua/xenin_f4/ui/dashboard/stats_general.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local StatTitleColor = Color(215, 215, 215)
local CASES_SHADE = Color(0, 0, 0, 225)

local S = MutinyUI.M

local PANEL = {}

F4Menu:CreateFont("F4Menu.Dashboard.Stats.Circle.Title", 18)
F4Menu:CreateFont("F4Menu.Dashboard.Stats.Circle", 24)
F4Menu:CreateFont("F4Menu.Dashboard.Stats.Player.Title", 24)
F4Menu:CreateFont("F4Menu.Dashboard.Stats.Player", 20)
F4Menu:CreateFont("F4Menu.Dashboard.Stats.Vault.Label", 14)
F4Menu:CreateFont("F4Menu.Dashboard.Stats.Vault.Value", 22)

for size = 12, 24, 2 do
	F4Menu:CreateFont("F4Menu.Dashboard.Stats.Fit." .. size, size)
end

local function fitStatText(text, maxSize, width)
	text = tostring(text or "")
	width = math.max(1, width)
	local font
	for size = maxSize, 12, -2 do
		font = "F4Menu.Dashboard.Stats.Fit." .. size
		surface.SetFont(font)
		if surface.GetTextSize(text) <= width then return text, font end
	end
	while text != "" and surface.GetTextSize(text .. "...") > width do
		text = utf8.sub(text, 1, -2)
	end
	return text .. "...", font
end

local function isShown(pnl)
	while IsValid(pnl) do
		if (!pnl:IsVisible()) then return false end
		pnl = pnl:GetParent()
	end
	return true
end

local function formatVaultMoney(n)
	n = tonumber(n) or 0
	if n >= 1e9 then return string.format("$%.2fB", n / 1e9) end
	if n >= 1e6 then return string.format("$%.2fM", n / 1e6) end
	if n >= 1e3 then return string.format("$%.1fK", n / 1e3) end
	return "$" .. string.Comma(math.floor(n))
end

PANEL.Graphs = {
	["Online"] = function(self)
		self:CreateStat(F4Menu:GetPhrase("dashboard.tabs.general.online.title"), XeninUI.Theme.Blue, function(pnl)
			if (!pnl.Frac) then
				pnl.CalculateFrac = function()
					pnl.Frac = player.GetCount() / game.MaxPlayers()
				end
				pnl:CalculateFrac()

				pnl:AddTimer("F4Menu.Dashboard.Online.Title", 1, 0, function()
					pnl:CalculateFrac()
				end)
			end

			return pnl.Frac
		end, function(pnl)
			if (!pnl.Value) then
				pnl.CalculateValue = function()
					pnl.Value = F4Menu:GetPhrase("dashboard.tabs.general.online.data", {
						online = player.GetCount(),
						max = game.MaxPlayers()
					})
				end
				pnl:CalculateValue()

				pnl:AddTimer("F4Menu.Dashboard.Online.Value", 1, 0, function()
					pnl:CalculateValue()
				end)
			end

			return pnl.Value
		end)
	end,
	["Jobs"] = function(self)
		self:CreateStat(F4Menu:GetPhrase("dashboard.tabs.general.jobDistribution.title"), nil, nil)
	end,
	["Most Cases Today"] = function(self)
		self:AddMostCasesToday()
	end,
	["Unique Players"] = function(self)
		self:CreateStat("Unique Players Today", XeninUI.Theme.Purple, function(pnl)
			return 1
		end, function(pnl)
			if (!pnl.Value) then
				pnl.CalculateValue = function()
					pnl.Value = tostring(F4Menu.UniquePlayersToday or 0)
				end
				pnl:CalculateValue()

				pnl:AddTimer("F4Menu.Dashboard.UniquePlayers", 60, 0, function()
					F4Menu.Network:sendRequestDailyStats()
					pnl:CalculateValue()
				end)
			end

			return pnl.Value
		end)
	end,
	["Vaults"] = function(self)
		self:AddVaults()
	end
}

function PANEL:Init()
	self.Holder = self:Add("Panel")

	self.Stats = {}

	F4Menu.Network:sendRequestDailyStats()

	for i, v in ipairs(F4Menu.Config.DashboardGeneralInfoOrder) do
		if (v == "Money" or v == "Richest Player") then continue end
		if (!isfunction(self.Graphs[v])) then continue end

		self.StatZPos = i
		self.Graphs[v](self)
	end

	self:AddHook("F4Menu.DailyStats", "F4Menu.Dashboard.Stats", function(self, data)
		if (!self.MostCasesPlayer) then return end

		F4Menu.MostCasesToday = data.mostCases
		self:AddMostCasesToday()
	end)
end

function PANEL:CreateStat(stat, color, func, value)
	color = color or XeninUI.Theme.Red
	local colorAlpha = ColorAlpha(color, 100)
	func = func or function()
		return 1 end
	value = value or function()
		return ""end

	local panel = self.Holder:Add("DPanel")
	panel:Dock(LEFT)
	panel:SetZPos(self.StatZPos or 0)
	panel.CalculatePolygons = function(pnl, w, h)
		pnl.InnerR = h / 2 - S(30)
		pnl.OuterR = h / 2 - S(10)
	end
	panel.Paint = function(pnl, w, h)
		local frac = func(pnl)

		if (pnl.IsJobs == nil) then
			pnl.IsJobs = stat == F4Menu:GetPhrase("dashboard.tabs.general.jobDistribution.title")
		end

		if (pnl.IsJobs) then
			if (!pnl.Jobs) then
				pnl.CalculateJobs = function()
					if (pnl.Jobs and !isShown(pnl)) then return end
					local jobs = {}
					local counts = {}
					local players = player.GetAll()
					local playerCount = #players
					for i = 1, playerCount do
						local t = players[i]:Team()
						counts[t] = (counts[t] or 0) + 1
					end
					local ang = 0
					for i, v in ipairs(RPExtraTeams or {}) do
						local amt = counts[v.team] or 0

						if (amt > 0) then
							local col = team.GetColor(v.team)
							local angles = (amt / playerCount) * 360
							table.insert(jobs, {
								col = col,
								colAlpha = ColorAlpha(col, 100),
								ang = ang,
								angles = angles
							})
							ang = ang + angles
						end
					end
					pnl.Jobs = jobs
				end
				pnl:CalculateJobs()

				pnl:AddTimer("F4Menu.Dashboard.Jobs", 1, 0, function()
					pnl:CalculateJobs()
				end)
			end
		end

		local cx, cy = w / 2, h / 2
		local outer, inner = pnl.OuterR, pnl.InnerR
		local ring = outer - inner
		MutinyUI.DrawRing(cx, cy, outer, ring, XeninUI.Theme.Primary)

		if (pnl.IsJobs) then
			for i, v in ipairs(pnl.Jobs) do
				MutinyUI.DrawArc(cx, cy, inner + 1, inner + 1, v.ang, v.angles, v.colAlpha)
				MutinyUI.DrawArc(cx, cy, outer, ring, v.ang, v.angles, v.col)
			end
		else
			MutinyUI.DrawArc(cx, cy, inner + 1, inner + 1, 0, frac * 360, colorAlpha)
			MutinyUI.DrawArc(cx, cy, outer, ring, 0, frac * 360, color)
		end

		local val = value(pnl)
		if (pnl.FitTitleW != w) then
			pnl.FitTitleW = w
			pnl.FitTitle, pnl.FitTitleFont = fitStatText(stat, 18, w - S(16))
		end
		XeninUI:DrawShadowText(pnl.FitTitle, pnl.FitTitleFont, w / 2, h / 2, StatTitleColor, TEXT_ALIGN_CENTER, val == "" and TEXT_ALIGN_CENTER or TEXT_ALIGN_BOTTOM, S(1), 150)
		if (val != "") then
			if (pnl.FitValueSrc != val or pnl.FitValueW != w) then
				pnl.FitValueSrc, pnl.FitValueW = val, w
				pnl.FitValue, pnl.FitValueFont = fitStatText(val, 24, w - S(16))
			end
			XeninUI:DrawShadowText(pnl.FitValue, pnl.FitValueFont, w / 2, h / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP, S(1), 150)
		end
	end
	panel.PerformLayout = function(pnl, w, h)
		pnl:CalculatePolygons(w, h)
	end

	table.insert(self.Stats, panel)
end

function PANEL:AddVaults()
	local bankColor = XeninUI.Theme.Green
	local pdColor = XeninUI.Theme.Blue
	local bankColorAlpha = ColorAlpha(bankColor, 100)
	local pdColorAlpha = ColorAlpha(pdColor, 100)

	local panel = self.Holder:Add("DPanel")
	panel:Dock(LEFT)
	panel:SetZPos(self.StatZPos or 0)
	panel.CalculatePolygons = function(pnl, w, h)
		pnl.InnerR = h / 2 - S(30)
		pnl.OuterR = h / 2 - S(10)
	end
	panel.Paint = function(pnl, w, h)
		if (!pnl.VaultData) then
			pnl.CalculateVaultData = function()
				local bank = (UnifiedVault and UnifiedVault.GetBank and UnifiedVault.GetBank()) or 0
				local pd = (UnifiedVault and UnifiedVault.GetPD and UnifiedVault.GetPD()) or 0
				local threshold = (UnifiedVault and UnifiedVault.PAYOUT_THRESHOLD) or 100000000
				pnl.VaultData = {
					bankFrac = math.Clamp(bank / threshold, 0, 1),
					pdFrac = math.Clamp(pd / threshold, 0, 1),
					bankStr = formatVaultMoney(bank),
					pdStr = formatVaultMoney(pd)
				}
			end
			pnl:CalculateVaultData()

			pnl:AddTimer("F4Menu.Dashboard.Vaults", 1, 0, function()
				pnl:CalculateVaultData()
			end)
		end

		local data = pnl.VaultData
		local bankFrac = data.bankFrac
		local pdFrac = data.pdFrac

		local cx, cy = w / 2, h / 2
		local outer, inner = pnl.OuterR, pnl.InnerR
		local ring = outer - inner
		MutinyUI.DrawRing(cx, cy, outer, ring, XeninUI.Theme.Primary)

		MutinyUI.DrawArc(cx, cy, inner + 1, inner + 1, 270, bankFrac * 180, bankColorAlpha)
		MutinyUI.DrawArc(cx, cy, outer, ring, 270, bankFrac * 180, bankColor)

		MutinyUI.DrawArc(cx, cy, inner + 1, inner + 1, 90, pdFrac * 180, pdColorAlpha)
		MutinyUI.DrawArc(cx, cy, outer, ring, 90, pdFrac * 180, pdColor)

		XeninUI:DrawShadowText("Vaults", "F4Menu.Dashboard.Stats.Circle.Title", w / 2, h / 2 - S(46), StatTitleColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, S(1), 150)

		XeninUI:DrawShadowText("BANK", "F4Menu.Dashboard.Stats.Vault.Label", w / 2, h / 2 - S(20), bankColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, S(1), 150)
		XeninUI:DrawShadowText(data.bankStr, "F4Menu.Dashboard.Stats.Vault.Value", w / 2, h / 2 - S(2), color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, S(1), 150)

		XeninUI:DrawShadowText("PD", "F4Menu.Dashboard.Stats.Vault.Label", w / 2, h / 2 + S(22), pdColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, S(1), 150)
		XeninUI:DrawShadowText(data.pdStr, "F4Menu.Dashboard.Stats.Vault.Value", w / 2, h / 2 + S(40), color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, S(1), 150)
	end
	panel.PerformLayout = function(pnl, w, h)
		pnl:CalculatePolygons(w, h)
	end

	table.insert(self.Stats, panel)
end

function PANEL:AddMostCasesToday()
	if (self.MostCasesZPos == nil) then
		self.MostCasesZPos = self.StatZPos or 0
	end

	if self.MostCasesPlayer then
		for i, v in pairs(self.Stats) do
			if (v == self.MostCasesPlayer) then
				table.remove(self.Stats, i)
			end
		end

		self.MostCasesPlayer:Remove()
	end

	local tbl = F4Menu.MostCasesToday or {name = "Nobody", cases = 0}
	local name = tbl.name
	local cases = tbl.cases

	local panel = self.Holder:Add("Panel")
	panel:Dock(LEFT)
	panel:SetZPos(self.MostCasesZPos)
	panel.Avatar = panel:Add("XeninUI.Avatar")
	if (tbl.steamid and tbl.steamid != "") then
		panel.Avatar.avatar:SetSteamID(tbl.steamid, S(128))
	else
		panel.Avatar:SetMouseInputEnabled(false)
	end
	panel.Avatar:SetVertices(90)
	panel.Avatar.CalculateCases = function(pnl)
		return tbl.cases or 0
	end
	panel.Avatar.avatar.CalculatePolygons = function() end
	F4Menu:RoundAvatar(panel.Avatar, F4Menu.Config.Colors.Background)
	panel.Avatar.PaintOver = function(pnl, w, h)
		MutinyUI.DrawCircle(w / 2, h / 2, math.min(w, h) / 2 + 0.5, CASES_SHADE)

		local title, titleFont = fitStatText("Most Cases Today", 24, w - S(12))
		local playerName, playerFont = fitStatText(name, 20, w - S(12))
		local count, countFont = fitStatText(tostring(cases) .. " cases", 20, w - S(12))
		XeninUI:DrawShadowText(title, titleFont, w / 2, h / 2 - S(8), Color(160, 160, 160), TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM, S(2), 255)
		XeninUI:DrawShadowText(playerName, playerFont, w / 2, h / 2 - S(8), color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP, S(2), 255)
		XeninUI:DrawShadowText(count, countFont, w / 2, h / 2 + S(16), XeninUI.Theme.Green, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP, S(2), 255)
	end
	panel.PerformLayout = function(pnl, w, h)
		local size = math.max(1, math.min(w, h) - S(20))

		pnl.Avatar:SetPos((w - size) / 2, (h - size) / 2)
		pnl.Avatar:SetSize(size, size)
		pnl.Avatar.avatar:CalculatePolygons(size, size)
	end

	self.MostCasesPlayer = panel

	table.insert(self.Stats, panel)

	self:InvalidateLayout()
end

function PANEL:PerformLayout(w, h)
	local width = w / math.max(4, #self.Stats)
	self.Holder:SetSize(width * #self.Stats, math.min(h, width))
	self.Holder:Center()

	for i, v in ipairs(self.Stats) do
		v:SetWide(width)
	end
end

hook.Add("F4Menu.DailyStats", "F4Menu.UpdateStats", function(data)
	F4Menu.MostCasesToday = data.mostCases
	F4Menu.UniquePlayersToday = data.uniquePlayers
end)

vgui.Register("F4Menu.Dashboard.Stats.General", PANEL)

if (IsValid(F4Menu.Frame) and !F4Menu.Frame:IsVisible()) then
	F4Menu.Frame:Remove()
	local prewarm = hook.GetTable().InitPostEntity
	prewarm = prewarm and prewarm["F4Menu.Prewarm"]
	if (prewarm) then prewarm() end
end
