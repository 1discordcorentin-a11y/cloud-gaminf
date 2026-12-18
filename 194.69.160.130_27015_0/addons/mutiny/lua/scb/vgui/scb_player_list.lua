-- oink.industries
-- lua source: addons/mutiny/lua/scb/vgui/scb_player_list.lua
if SCB_LOADED then return end

local scb = scb
local SUI = scb.SUI
local language = scb.language

local PANEL = {}

function PANEL:Init()
	self:SetSize(SUI.Scale(300), SUI.Scale(400))
	self:Center()
	self:SetTitle(language.select_player or "Select Player")
	self:MakePopup()

	self.show_blocked = false

	local tab_bar = self:Add("Panel")
	tab_bar:Dock(TOP)
	tab_bar:SetTall(SUI.Scale(24))
	tab_bar:DockMargin(4, 4, 4, 0)

	local active_col = Color(55, 55, 60, 220)
	local inactive_col = Color(35, 35, 40, 180)
	local hover_col = Color(65, 65, 70, 220)

	local players_tab = tab_bar:Add("DButton")
	players_tab:Dock(LEFT)
	players_tab:SetWide(SUI.Scale(80))
	players_tab:SetText("")
	players_tab.Paint = function(s, w, h)
		local col = not self.show_blocked and active_col or (s:IsHovered() and hover_col or inactive_col)
		draw.RoundedBoxEx(3, 0, 0, w, h, col, true, true, false, false)
		draw.SimpleText("Players", SCB_14, w / 2, h / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	players_tab.DoClick = function()
		if self.show_blocked then
			self.show_blocked = false
			self:RefreshPlayerList()
		end
	end

	local blocked_tab = tab_bar:Add("DButton")
	blocked_tab:Dock(LEFT)
	blocked_tab:SetWide(SUI.Scale(80))
	blocked_tab:DockMargin(2, 0, 0, 0)
	blocked_tab:SetText("")
	blocked_tab.Paint = function(s, w, h)
		local col = self.show_blocked and active_col or (s:IsHovered() and hover_col or inactive_col)
		draw.RoundedBoxEx(3, 0, 0, w, h, col, true, true, false, false)
		draw.SimpleText("Blocked", SCB_14, w / 2, h / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	blocked_tab.DoClick = function()
		if not self.show_blocked then
			self.show_blocked = true
			self:RefreshPlayerList()
		end
	end

	local search = self:Add("SCB.TextEntry")
	search:Dock(TOP)
	search:DockMargin(4, 4, 4, 4)
	search:SetPlaceholder(language.search_players or "Search players...")
	search.OnValueChange = function(s, value)
		self:RefreshPlayerList(value:lower())
	end

	local scroll = self:Add("SCB.ScrollPanel")
	scroll:Dock(FILL)
	scroll:DockMargin(4, 0, 4, 4)
	self.scroll = scroll

	self:RefreshPlayerList()
end

function PANEL:RefreshPlayerList(search)
	self.scroll:Clear()

	if not scb.blocked_players then
		scb.blocked_players = {}
	end

	if self.show_blocked then
		self:ShowBlockedPlayers(search)
		return
	end

	local players = player.GetAll()
	table.sort(players, function(a, b)
		return a:Nick() < b:Nick()
	end)

	for _, ply in ipairs(players) do
		if ply == LocalPlayer() then continue end

		local nick = ply:Nick():lower()
		if search and not nick:find(search, 1, true) then continue end

		local steamid = ply:SteamID64()
		local is_blocked = scb.blocked_players[steamid] == true

		local panel = self.scroll:Add("DButton")
		panel:Dock(TOP)
		panel:DockMargin(2, 2, 2, 2)
		panel:SetTall(SUI.Scale(48))
		panel:SetText("")

		local avatar = panel:Add("Panel")
		avatar:SetSize(SUI.Scale(32), SUI.Scale(32))
		avatar:SetPos(SUI.Scale(8), SUI.Scale(8))
		avatar:SUI_TDLib()
			:CircleAvatar()
		avatar:SetPlayer(ply, 32)

		local name = panel:Add("SCB.Label")
		name:SetPos(SUI.Scale(48), SUI.Scale(4))
		name:SetText(ply:Nick())
		name:SetFont(SCB_16)
		name:SizeToContents()

		local team_label = panel:Add("SCB.Label")
		team_label:SetPos(SUI.Scale(48), SUI.Scale(22))
		team_label:SetText(team.GetName(ply:Team()))
		team_label:SetTextColor(team.GetColor(ply:Team()))
		team_label:SetFont(SCB_14)
		team_label:SizeToContents()

		local block_btn = panel:Add("DButton")
		block_btn:SetText("")
		block_btn:Dock(RIGHT)
		block_btn:DockMargin(0, SUI.Scale(14), SUI.Scale(8), SUI.Scale(14))
		block_btn:SetWide(SUI.Scale(50))

		local block_text = is_blocked and (language.unblock_player or "Unblock") or (language.block_player or "Block")
		local block_col = is_blocked and Color(255, 100, 100) or Color(180, 180, 180)
		local block_hover = is_blocked and Color(255, 150, 150) or Color(220, 220, 220)

		block_btn.Paint = function(s, w, h)
			local col = s:IsHovered() and block_hover or block_col
			draw.RoundedBox(3, 0, 0, w, h, Color(col.r, col.g, col.b, 30))
			draw.SimpleText(block_text, SCB_14, w / 2, h / 2, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end

		block_btn.DoClick = function()
			scb.toggle_block_player(steamid)
			self:RefreshPlayerList(search)
		end

		panel:SUI_TDLib()
			:ClearPaint()
			:Background(SUI.GetColor("on_sheet"), 3)
			:FadeHover(SUI.GetColor("on_sheet_hover"), _, 3)

		panel.DoClick = function()
			local chatbox = scb.chatbox
			if IsValid(chatbox) and chatbox.text_entry then
				chatbox.text_entry:SetValue("/pm " .. ply:Nick() .. " ")
				chatbox.text_entry:RequestFocus()
				chatbox.text_entry:SetCaretPos(#chatbox.text_entry:GetValue())
			end
			self:Remove()
		end
	end
end

function PANEL:ShowBlockedPlayers(search)
	local blocked_col = Color(255, 100, 100)
	local unblock_hover = Color(255, 150, 150)

	for steamid, _ in pairs(scb.blocked_players) do
		local ply = player.GetBySteamID64(steamid)
		local nick = IsValid(ply) and ply:Nick() or steamid

		if search and not nick:lower():find(search, 1, true) then continue end

		local panel = self.scroll:Add("DButton")
		panel:Dock(TOP)
		panel:DockMargin(2, 2, 2, 2)
		panel:SetTall(SUI.Scale(40))
		panel:SetText("")

		if IsValid(ply) then
			local avatar = panel:Add("Panel")
			avatar:SetSize(SUI.Scale(28), SUI.Scale(28))
			avatar:SetPos(SUI.Scale(8), SUI.Scale(6))
			avatar:SUI_TDLib()
				:CircleAvatar()
			avatar:SetPlayer(ply, 32)
		end

		local name_x = IsValid(ply) and SUI.Scale(44) or SUI.Scale(8)
		local name_label = panel:Add("SCB.Label")
		name_label:SetPos(name_x, SUI.Scale(4))
		name_label:SetText(nick)
		name_label:SetFont(SCB_16)
		name_label:SizeToContents()

		if not IsValid(ply) then
			local offline = panel:Add("SCB.Label")
			offline:SetPos(name_x, SUI.Scale(20))
			offline:SetText("Offline")
			offline:SetTextColor(Color(120, 120, 120))
			offline:SetFont(SCB_14)
			offline:SizeToContents()
		end

		local unblock_btn = panel:Add("DButton")
		unblock_btn:SetText("")
		unblock_btn:Dock(RIGHT)
		unblock_btn:DockMargin(0, SUI.Scale(10), SUI.Scale(8), SUI.Scale(10))
		unblock_btn:SetWide(SUI.Scale(55))

		unblock_btn.Paint = function(s, w, h)
			local col = s:IsHovered() and unblock_hover or blocked_col
			draw.RoundedBox(3, 0, 0, w, h, Color(col.r, col.g, col.b, 30))
			draw.SimpleText(language.unblock_player or "Unblock", SCB_14, w / 2, h / 2, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end

		unblock_btn.DoClick = function()
			scb.toggle_block_player(steamid)
			self:RefreshPlayerList(search)
		end

		panel:SUI_TDLib()
			:ClearPaint()
			:Background(SUI.GetColor("on_sheet"), 3)
			:FadeHover(SUI.GetColor("on_sheet_hover"), _, 3)
	end
end

sui.register("PlayerList", PANEL, "SCB.Frame")

