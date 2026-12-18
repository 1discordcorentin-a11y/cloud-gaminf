-- oink.industries
-- lua source: addons/mutiny/lua/chifumas/core/notifications.lua
if CHIFUMAS_LOADED then return end

local CurTime = CurTime
local RealTime = RealTime
local FrameTime = FrameTime
local ScrW, ScrH = ScrW, ScrH
local math_exp = math.exp
local table_insert = table.insert
local table_remove = table.remove
local draw_RoundedBox = draw.RoundedBox
local draw_RoundedBoxEx = draw.RoundedBoxEx
local draw_SimpleText = draw.SimpleText
local surface_SetDrawColor = surface.SetDrawColor
local surface_SetMaterial = surface.SetMaterial
local surface_DrawTexturedRect = surface.DrawTexturedRect
local surface_DrawTexturedRectRotated = surface.DrawTexturedRectRotated
local surface_SetFont = surface.SetFont
local surface_GetTextSize = surface.GetTextSize
local surface_GetAlphaMultiplier = surface.GetAlphaMultiplier
local surface_SetAlphaMultiplier = surface.SetAlphaMultiplier

local IN, OUT, COLLAPSE_DELAY = 0.34, 0.22, 0.1

local notifications = {}

local icons = {
	[NOTIFY_GENERIC] = Material("chifumas/notifications/generic.png"),
	[NOTIFY_ERROR] = Material("chifumas/notifications/error.png"),
	[NOTIFY_UNDO] = Material("chifumas/notifications/undo.png"),
	[NOTIFY_HINT] = Material("chifumas/notifications/hint.png"),
	[NOTIFY_CLEANUP] = Material("chifumas/notifications/cleanup.png")
}

local colors = {
	bg = Color(13, 13, 13, 220),
	text = Color(255, 255, 255),
	accent = Color(88, 209, 187),
	error = Color(230, 52, 52),
	hint = Color(241, 196, 15),
	undo = Color(0, 138, 255),
}

local iconColors = {
	[NOTIFY_GENERIC] = colors.accent,
	[NOTIFY_ERROR] = colors.error,
	[NOTIFY_UNDO] = colors.undo,
	[NOTIFY_HINT] = colors.hint,
	[NOTIFY_CLEANUP] = colors.accent,
}

local gradient = Material("gui/gradient")
local track = Color(255, 255, 255, 45)

local shadowCol = Color(0, 0, 0, 200)
local function ShadowText(text, font, x, y, col, alignx, aligny)
	draw_SimpleText(text, font, x + 1, y + 1, shadowCol, alignx or TEXT_ALIGN_LEFT, aligny or TEXT_ALIGN_TOP)
	draw_SimpleText(text, font, x, y, col, alignx or TEXT_ALIGN_LEFT, aligny or TEXT_ALIGN_TOP)
end

local function DrawBlur(x, y, w, h, amount)
	MutinyHUD.Blur(x, y, w, h, amount or 3)
end

local function draw_Icon(x, y, w, h, color, icon)
	surface_SetMaterial(icon)
	surface_SetDrawColor(color)
	surface_DrawTexturedRect(x, y, w, h)
end

local function Progress(now, t0, d)
	local p = (now - t0) / d
	if p <= 0 then return 0 end
	if p >= 1 then return 1 end
	return p
end

local function OutQuart(t)
	t = 1 - t
	return 1 - t * t * t * t
end

function notification.AddLegacy(text, type, time)
	local ss = ScrH() / 1080
	time = tonumber(time) or 3

	surface_SetFont("chifumas_19r")
	local w, h = surface_GetTextSize(text)

	table_insert(notifications, 1, {
		w = w + 60 * ss,
		h = h + 24 * ss,
		text = text,
		icon = icons[type] or icons[NOTIFY_GENERIC],
		iconType = type or NOTIFY_GENERIC,
		time = CurTime() + time,
		life = math.max(time, 0.01),
		born = RealTime(),
	})
end

hook.Add("HUDPaint", "Chifumas_Notifications", function()
	local ss = ScrH() / 1080
	local scrw = ScrW()
	local scrh = ScrH()
	local totalHeight = 0
	local curtime = CurTime()
	local now = RealTime()
	local settle = 1 - math_exp(-16 * FrameTime())

	if not MutinyHUD.Begin("chifumas.notifications") then
		for k = #notifications, 1, -1 do
			if notifications[k].time < curtime then
				table_remove(notifications, k)
			end
		end

		return
	end

	local baseAlpha = surface_GetAlphaMultiplier()
	local bar = 2 * ss

	for k = 1, #notifications do
		local v = notifications[k]
		local w = v.w
		local h = v.h
		local accentColor = iconColors[v.iconType] or colors.accent

		if not v.out and v.time <= curtime then v.out = now end

		local targetX = scrw - w - 20 * ss
		local targetY = scrh - 104 * ss - totalHeight

		if not v.y then v.y = targetY end
		v.y = v.y + (targetY - v.y) * settle

		local enter = OutQuart(Progress(now, v.born, IN))
		local leave = v.out and Progress(now, v.out, OUT) or 0
		local x = targetX + (1 - enter) * (w + 20 * ss) + leave * leave * (w + 20 * ss)
		local y = math.Round(v.y)
		local alpha = math.min(1, enter * 1.6) * (1 - leave)

		v.done = leave >= 1 and now >= v.out + OUT + COLLAPSE_DELAY

		if alpha > 0 then
			surface_SetAlphaMultiplier(baseAlpha * alpha)

			DrawBlur(x, y, w, h, 1)

			surface_SetDrawColor(accentColor.r, accentColor.g, accentColor.b, 75)
			surface_SetMaterial(gradient)
			surface_DrawTexturedRectRotated(x + w * 0.5, y + h * 0.5, h, w, 90)

			draw_RoundedBoxEx(8 * ss, x, y, w, h, colors.bg, true, true, false, false)

			track.r, track.g, track.b = accentColor.r, accentColor.g, accentColor.b
			draw_RoundedBox(0, x, y + h - bar, w, bar, track)
			draw_RoundedBox(0, x, y + h - bar, math.Round(w * math.Clamp((v.time - curtime) / v.life, 0, 1)), bar, accentColor)

			draw_Icon(x + 12 * ss, y + (h - 16 * ss) * 0.5, 16 * ss, 16 * ss, accentColor, v.icon)
			ShadowText(v.text, "chifumas_19r", x + 40 * ss, y + (h - 19 * ss) * 0.5, colors.text)
		end

		local slot = v.out and 1 - OutQuart(Progress(now, v.out + COLLAPSE_DELAY, OUT)) or 1
		totalHeight = totalHeight + (h + 4 * ss) * slot
	end

	surface_SetAlphaMultiplier(baseAlpha)

	for k = #notifications, 1, -1 do
		if notifications[k].done then
			table_remove(notifications, k)
		end
	end

	MutinyHUD.End()
end)

