-- oink.industries
-- lua source: addons/mutiny/lua/xenin_f4/ui/dashboard/staff.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local SysTime = SysTime
local pairs = pairs
local ipairs = ipairs

local rowColor = Color(50, 50, 50)
local nameColor = Color(231, 231, 235)
local defaultRankColor = Color(182, 182, 182)
local titleColor = Color(212, 212, 212)

local S = MutinyUI.M

local PANEL = {}

local function fitStaffText(text, font, width)
	if width <= 0 then return "" end
	text = utf8.force(tostring(text or ""))
	surface.SetFont(font)
	if surface.GetTextSize(text) <= width then return text end
	if surface.GetTextSize("...") > width then return "" end
	while text != "" and surface.GetTextSize(text .. "...") > width do
		text = utf8.sub(text, 1, -2)
	end
	return text .. "..."
end

function PANEL:Init()
	self.Scroll = self:Add("XeninUI.Scrollpanel.Wyvern")
	self.Scroll:Dock(FILL)
	self.Scroll:DockMargin(0, S(40), 0, 0)
	self.Scroll.VBar:SetWide(S(8))

	self.Players = {}

	self:AddTimer("F4Menu.Dashboard.Staff", 10, 0, function()
		self:Build()
	end)

	self:Build()
end

function PANEL:Build()
	local tbl = {}
	for i, v in ipairs(player.GetAll()) do
		local group = v:GetUserGroup()
		local usergroup = F4Menu.Config.Staff[group]
		if (!usergroup) then continue end

		table.insert(tbl, {
			ply = v,
			group = group,
			usergroup = usergroup
		})
	end

	table.sort(tbl, function(a, b)
		return a.usergroup.sortOrder < b.usergroup.sortOrder end)

	local sig = {}
	for i, v in ipairs(tbl) do
		sig[i] = v.ply:UserID() .. "\2" .. v.group .. "\2" .. v.ply:Nick()
	end
	sig = table.concat(sig, "\1")

	if (sig == self.BuildSignature) then return end
	self.BuildSignature = sig

	for i, v in ipairs(self.Players) do
		v:Remove()
		self.Players[i] = nil
	end

	self.BuildQueue = tbl
	self.BuildIndex = 1
end

function PANEL:Think()
	local queue = self.BuildQueue
	if (!queue) then return end

	for n = 1, 2 do
		local v = queue[self.BuildIndex]
		if (!v) then
			self.BuildQueue = nil
			return
		end

		if (IsValid(v.ply)) then
			self:CreatePlayer(v.ply)
		end

		self.BuildIndex = self.BuildIndex + 1
	end
end

function PANEL:CreatePlayer(ply)
	local name = ply:Nick()
	local usergroup = ply:GetUserGroup()
	local rank = F4Menu.Config.Staff[usergroup]
	local rankName = istable(rank) and rank.str or (usergroup:sub(1, 1):upper() .. usergroup:sub(2))
	local rankColor = istable(rank) and rank.color or defaultRankColor

	local panel = self.Scroll:Add("DButton")
	panel:Dock(TOP)
	panel:DockMargin(0, 0, S(8), S(8))
	panel:SetText("")
	panel:SetTall(S(64))
	panel.Paint = function(pnl, w, h)
		XeninUI:DrawRoundedBox(6, 0, 0, w, h, rowColor)

		local x = pnl.Avatar:GetWide() + (pnl.Avatar.x * 2) + S(4)

		local width = math.max(0, w - x - S(8))
		if pnl.FittedTextWidth != width then
			pnl.FittedTextWidth = width
			pnl.FittedName = fitStaffText(name, "F4Menu.Jobs.Row.Name", width)
			pnl.FittedRank = fitStaffText(rankName, "F4Menu.Jobs.Row.Salary", width)
		end

		XeninUI:DrawShadowText(pnl.FittedName, "F4Menu.Jobs.Row.Name", x, h / 2, nameColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM, S(1), 150)
		XeninUI:DrawShadowText(pnl.FittedRank, "F4Menu.Jobs.Row.Salary", x, h / 2, rankColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP, S(1), 150)
	end
	panel.DoClick = function(pnl)
		if (!IsValid(ply)) then return end

		ply:ShowProfile()
	end

	panel.Avatar = panel:Add("XeninUI.Avatar")
	panel.Avatar:SetMouseInputEnabled(false)
	panel.Avatar:SetPlayer(ply, S(64))
	panel.Avatar:SetVertices(30)
	F4Menu:RoundAvatar(panel.Avatar, rowColor)

	panel.PerformLayout = function(pnl, w, h)
		pnl.Avatar:SetPos(S(10), S(10))
		pnl.Avatar:SetSize(h - S(10) * 2, h - S(10) * 2)
	end

	table.insert(self.Players, panel)
end

function PANEL:Paint(w, h)
	draw.SimpleText(F4Menu:GetPhrase("dashboard.onlineStaff.title"), "F4Menu.Dashboard.Navbar", 0, S(16), titleColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
end

vgui.Register("F4Menu.Dashboard.Staff", PANEL)

