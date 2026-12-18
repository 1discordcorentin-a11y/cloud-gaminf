-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_fishing/ui/menu.lua
net.Receive("Fishing:OpenMenu", function()
	net.Start("Fishing:RequestStats")
	net.SendToServer()

	if IsValid(FISHING.Menu) then
		FISHING.Menu:Remove()
	end

	local C = FISHING.Colors
	local S = FISHING.Scale
	local jf = FISHING.Font

	local frame = vgui.Create("XeninUI.Frame")
	frame.MtyHwWebOptOut = true
	local fw, fh = FISHING.FrameSize()
	frame:SetSize(fw, fh)
	frame:Center()
	frame:SetTitle("MUTINY Fishing")
	frame:MakePopup()
	frame:SetAlpha(0)
	frame:AlphaTo(255, 0.18, 0)
	FISHING.Menu = frame

	frame.OnRemove = function(s)
		if FISHING.Menu == s then
			FISHING.Menu = nil
		end
	end

	local sidebar = frame:Add("XeninUI.SidebarV2F4")
	sidebar:Dock(LEFT)
	sidebar:SetWide(S(238))
	frame.Sidebar = sidebar

	local body = frame:Add("Panel")
	body:Dock(FILL)
	body:DockPadding(S(16), S(14), S(16), S(16))
	sidebar:SetBody(body)

	local player = sidebar:Add("Panel")
	player:Dock(TOP)
	player:SetTall(S(68))

	local avatar = player:Add("XeninUI.Avatar")
	avatar:SetPlayer(LocalPlayer(), 64)
	avatar:SetVertices(30)

	player.PerformLayout = function(pnl, pw, ph)
		local av = ph - S(24)
		avatar:SetPos(S(12), S(12))
		avatar:SetSize(av, av)
	end

	player.Paint = function(pnl, pw, ph)
		local stats = FISHING.GetPlayerStats()
		local level = stats.level or FISHING.Levels[1]
		local av = ph - S(24)
		local tx = S(12) + av + S(10)
		local maxW = pw - tx - S(10)
		draw.SimpleText(FISHING.FitText(LocalPlayer():Nick(), jf(16), maxW), jf(16), tx, ph / 2 - S(1), C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
		local lvText = "Level " .. (level.level or 1)
		draw.SimpleText(lvText, jf(14), tx, ph / 2 + S(1), FISHING.LevelColor(level.level), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		surface.SetFont(jf(14))
		local lw = surface.GetTextSize(lvText .. "   ")
		if lw < maxW - S(40) then
			draw.SimpleText(FISHING.FitText(level.title or "", jf(14), maxW - lw), jf(14), tx + lw, ph / 2 + S(1), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		end
	end

	sidebar:CreateDivider(C.Accent, C.AccentEnd)

	sidebar:CreatePanel("Fish Inventory", "Your raw catch", "FishingInventory", "iCAiL7W")
	sidebar:CreatePanel("Bait Shop", "Bait and gear", "FishingShop", "gAQedr3")
	sidebar:CreatePanel("Catch of the Day", "Daily streak", "FishingCOTD", "rFFulJK")
	sidebar:CreatePanel("Fish Index", "Species catalogue", "FishingIndex", "Tpm965d")
	sidebar:CreatePanel("My Stats", "Level and records", "FishingStats", "0DZWUuH")
	sidebar:CreatePanel("Leaderboard", "Top anglers", "FishingLeaderboard", "4KksBuK")

	sidebar:SetActive(FISHING.LastMenuTab or 1)

	local baseSetActive = sidebar.SetActive
	sidebar.SetActive = function(s, id)
		FISHING.LastMenuTab = id
		baseSetActive(s, id)
	end
end)

