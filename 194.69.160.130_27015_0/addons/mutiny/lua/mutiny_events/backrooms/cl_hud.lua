-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/backrooms/cl_hud.lua
MutinyBackrooms = MutinyBackrooms or {}
MutinyBackrooms.HUD = MutinyBackrooms.HUD or {}

local H = MutinyBackrooms.HUD
local C = MutinyBackrooms.Config
local ACCENT = C.LightColor
local GREY = Color(150, 150, 160)

local function Font(size, ss)
	return "JobCreator:" .. math.Clamp(math.Round(size * ss), 6, 100)
end

local function WinSound()
	if file.Exists("sound/ui/achievement_earned.wav", "GAME") then
		return "ui/achievement_earned.wav"
	end
	return "garrysmod/save_load1.wav"
end

function H.Banner(title, line, accent, seconds, playSound)
	if IsValid(H.BannerPanel) then
		H.BannerPanel:Remove()
	end
	local ss = ScrH() / 1080
	local panel = vgui.Create("DPanel")
	panel:SetSize(560 * ss, 88 * ss)
	MutinyHUD.BannerSlot(panel, 20)
	panel:SetAlpha(0)
	panel:AlphaTo(255, 0.5)
	panel:SetMouseInputEnabled(false)
	panel.MutinyBackroomsKeep = true
	panel.Started = RealTime()
	panel.Window = seconds or 6
	H.BannerPanel = panel

	function panel:Paint(w, h)
		local s = ScrH() / 1080
		local frac = 1 - math.Clamp((RealTime() - self.Started) / self.Window, 0, 1)
		MutinyHUD.EventPlate(self, w, h, accent, { ss = s, frac = frac })
		draw.SimpleText(title, Font(24, s), w * 0.5, h * 0.36, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		if line and line ~= "" then
			draw.SimpleText(line, Font(16, s), w * 0.5, h * 0.68, accent, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
	end

	timer.Simple(panel.Window, function()
		if not IsValid(panel) then return end
		panel:AlphaTo(0, 0.4, 0, function()
			if IsValid(panel) then
				MutinyHUD.BannerRelease(panel)
				panel:Remove()
			end
		end)
	end)

	if playSound then
		surface.PlaySound(WinSound())
	end
end

local function Chip(text, color, pulse)
	if not (MutinyEvent and MutinyEvent.SetChip) then return end
	MutinyEvent.SetChip("backrooms", {
		text = text,
		color = color,
		pulse = pulse,
		pulseSpeed = 2,
		icon = (MutinyEvent.HQPath and MutinyEvent.HQPath("icon16/door_open.png")) or "icon16/door_open.png",
	})
end

local function RemoveChip()
	if MutinyEvent and MutinyEvent.RemoveChip then
		MutinyEvent.RemoveChip("backrooms")
	end
	timer.Remove("MutinyBackrooms.ChipClear")
end

local outSince = nil

local function Hidden()
	local S = MutinyBackrooms.Client
	if not S.inside then
		outSince = nil
		return false
	end
	local lp = LocalPlayer()
	if not IsValid(lp) then return true end
	if MutinyBackrooms.InBounds(lp:GetPos()) then
		outSince = nil
		return true
	end
	local now = RealTime()
	outSince = outSince or now
	if now - outSince > 1.5 and now - (S.enteredAt or 0) > 3 then
		S.inside = false
		outSince = nil
		return false
	end
	return true
end

MutinyBackrooms.HUD.Hidden = Hidden

hook.Add("HUDShouldDraw", "MutinyBackrooms.HideHUD", function(name)
	if Hidden() then return false end
end)

hook.Add("ScoreboardShow", "MutinyBackrooms.NoScoreboard", function()
	if Hidden() then return false end
end)

hook.Add("ChatText", "MutinyBackrooms.NoChat", function()
	if Hidden() then return true end
end)

hook.Add("ContextMenuOpen", "MutinyBackrooms.NoContextMenu", function()
	if Hidden() then return false end
end)

hook.Add("SpawnMenuOpen", "MutinyBackrooms.NoSpawnMenu", function()
	if Hidden() then return false end
end)

local BLOCKED_BINDS = { "gm_show", "menu", "inventory", "f4", "gang", "unbox", "phone", "emote", "shop", "bank", "map" }

hook.Add("PlayerBindPress", "MutinyBackrooms.NoMenuBinds", function(ply, bind, pressed)
	if not Hidden() then return end
	local b = string.lower(bind or "")
	for i = 1, #BLOCKED_BINDS do
		if string.find(b, BLOCKED_BINDS[i], 1, true) then return true end
	end
end)

H.Muted = H.Muted or {}
local muted = H.Muted

local function IsNotification(panel)
	local class = panel.GetClassName and panel:GetClassName() or ""
	local name = panel.GetName and panel:GetName() or ""
	return string.find(class, "[Nn]otif") ~= nil or string.find(name, "[Nn]otif") ~= nil
end

local SPARE = { "chat", "notif", "hud", "voice", "gmod", "spawnmenu", "contextmenu", "tooltip", "menubar", "dmenu" }

local function IsMenuPanel(panel)
	if panel == g_SpawnMenu or panel == g_ContextMenu then return false end
	if panel.MutinyBackroomsKeep then return false end
	if not panel:IsMouseInputEnabled() then return false end
	local class = string.lower(panel.GetClassName and panel:GetClassName() or "")
	local name = string.lower(panel.GetName and panel:GetName() or "")
	for i = 1, #SPARE do
		if string.find(class, SPARE[i], 1, true) or string.find(name, SPARE[i], 1, true) then return false end
	end
	local w, h = panel:GetSize()
	return w >= 160 and h >= 100
end

local function CloseMenu(panel)
	if panel._Remove then
		panel:_Remove()
	elseif panel.Close then
		panel:Close()
	else
		panel:Remove()
	end
	if IsValid(panel) and panel:IsVisible() then
		panel:SetVisible(false)
	end
	gui.EnableScreenClicker(false)
end

local function FirstPersonNow()
	if not ConVarExists("thirdperson_view") then return end
	if GetConVar("thirdperson_view"):GetBool() then
		RunConsoleCommand("thirdperson_view", "0")
	end
end

hook.Add("Think", "MutinyBackrooms.MuteNotifications", function()
	if not Hidden() then
		if next(muted) ~= nil then
			for panel in pairs(muted) do
				if IsValid(panel) then panel:SetVisible(true) end
			end
			table.Empty(muted)
		end
		return
	end
	FirstPersonNow()
	local world = vgui.GetWorldPanel()
	if not IsValid(world) then return end
	for _, panel in ipairs(world:GetChildren()) do
		if IsValid(panel) and panel:IsVisible() and not muted[panel] then
			if IsNotification(panel) then
				panel:SetVisible(false)
				muted[panel] = true
			elseif IsMenuPanel(panel) then
				CloseMenu(panel)
			end
		end
	end
end)

local function ForceFirstPerson()
	if not ConVarExists("thirdperson_view") then return end
	if H.TpPrev == nil then
		H.TpPrev = GetConVar("thirdperson_view"):GetBool()
	end
	RunConsoleCommand("thirdperson_view", "0")
end

local function RestoreThirdPerson()
	timer.Simple(0.2, function()
		if MutinyBackrooms.Client.inside then return end
		local prev = H.TpPrev
		H.TpPrev = nil
		if prev and ConVarExists("thirdperson_view") then
			RunConsoleCommand("thirdperson_view", "1")
		end
	end)
end

local REASONS = {
	paid = "2x Spooky Case",
	pending = "2x Spooky Case, arriving shortly",
	visit = "No reward. You were placed here, you did not fall.",
	cooldown = "No cases. Spooky Cases pay once every " .. ((C.Aggression and C.Aggression.WindowDays) or 3) .. " days.",
	error = "The reward could not be delivered. Tell a staff member.",
}

hook.Add("MutinyBackrooms.ClientEnter", "MutinyBackrooms.HUDEnter", function(kind)
	RemoveChip()
	outSince = nil
	ForceFirstPerson()
	timer.Simple(2, function()
		if not MutinyBackrooms.Client.inside then return end
		if kind ~= 0 then
			H.Banner("Backrooms", "Get out alive.", ACCENT, 4.5, false)
		end
		Chip("Backrooms", ACCENT, true)
	end)
end)

hook.Add("MutinyBackrooms.ClientLeave", "MutinyBackrooms.HUDLeave", function(result, cases, reason)
	RemoveChip()
	RestoreThirdPerson()
	if result == "escaped" then
		local paid = (reason == "paid" or reason == "pending")
		H.Banner("You escaped", REASONS[reason] or "", paid and ACCENT or GREY, 6, paid)
		if paid then
			MutinyBackrooms.Static(0.08, 40)
		end
	elseif result == "died" then
		Chip("The backrooms kept you", GREY, false)
		timer.Create("MutinyBackrooms.ChipClear", 4, 1, RemoveChip)
	elseif result == "rescued" or result == "ejected" then
		local paid = (reason == "paid" or reason == "pending")
		H.Banner("The rooms let you go.", paid and REASONS[reason] or (result == "ejected" and "You drifted out." or ""), paid and ACCENT or GREY, 4, paid)
	elseif result == "left" and reason == "left" then
		H.Banner("You were moved.", "", GREY, 3, false)
	end
end)

