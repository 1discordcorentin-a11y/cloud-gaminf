-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_hud/cl_killfeed.lua
MutinyHUD = MutinyHUD or {}

local ID = "mutiny.killfeed"

local LIFETIME = 6
local FADE_IN = 0.25
local FADE_OUT = 0.5

local MAX_W = 380
local GUN_H = 36
local GUN_MAX_W = 150
local TYPE_SIZE = 24
local NAME_ROW = 34
local SLIM_ROW = 24
local DETAIL_ROW = 19
local GAP, STACK = 5, 8

local KIND_PLAYER = 0
local KIND_SUICIDE = 1

local textColour = Color(245, 245, 245)
local detailColour = Color(208, 208, 208)
local mutedColour = Color(190, 190, 190)
local dimColour = Color(155, 155, 155)
local shadowColour = Color(0, 0, 0, 160)

local typeIcons = {
	headshot = "mty_kill3_headshot",
	suicide = "mty_kill2_suicide",
	melee = "mty_kill2_melee",
	explosive = "mty_kill2_explosive",
	fire = "mty_kill2_fire",
	fall = "mty_kill2_fall",
	crush = "mty_kill2_crush",
	drown = "mty_kill2_drown",
	vehicle = "mty_kill2_vehicle",
	shock = "mty_kill2_shock",
	world = "mty_kill2_world",
}

local typeColours = {
	headshot = Color(240, 80, 80),
	explosive = Color(255, 150, 70),
	fire = Color(255, 130, 60),
	shock = Color(130, 195, 255),
	drown = Color(100, 175, 255),
}

local typeDefault = Color(225, 225, 225)

local entries = {}

hook.Add("InitPostEntity", "MutinyHUD.WarmKillIcons", function()
	timer.Simple(8, function()
		local ids = {}
		for _, id in pairs(typeIcons) do ids[#ids + 1] = id end
		MutinyHUD.WarmIcons(ids)
	end)
end)

local function Text(text, font, x, y, col, alpha, shadow, alignY)
	text = tostring(text)
	surface.SetFont(font)
	local dy = 0
	if alignY == TEXT_ALIGN_CENTER or alignY == TEXT_ALIGN_BOTTOM then
		local _, th = surface.GetTextSize(text)
		dy = alignY == TEXT_ALIGN_CENTER and th / 2 or th
	end
	surface.SetTextPos(math.ceil(x + shadow), math.ceil(y + shadow - dy))
	surface.SetTextColor(shadowColour.r, shadowColour.g, shadowColour.b, math.Clamp((shadowColour.a or 255) * (alpha or 1), 0, 255))
	surface.DrawText(text)
	surface.SetTextPos(math.ceil(x), math.ceil(y - dy))
	surface.SetTextColor(col.r, col.g, col.b, math.Clamp((col.a or 255) * (alpha or 1), 0, 255))
	surface.DrawText(text)
end

local function FitPair(a, b, font, budget)
	surface.SetFont(font)

	local aw = surface.GetTextSize(a)
	local bw = surface.GetTextSize(b)
	if aw + bw <= budget then return a, aw, b, bw end

	local half = budget * 0.5

	if aw <= half then
		local nb, nbw = MutinyHUD.TrimTo(b, font, budget - aw)
		return a, aw, nb, nbw
	end

	if bw <= half then
		local na, naw = MutinyHUD.TrimTo(a, font, budget - bw)
		return na, naw, b, bw
	end

	local na, naw = MutinyHUD.TrimTo(a, font, half)
	local nb, nbw = MutinyHUD.TrimTo(b, font, half)

	return na, naw, nb, nbw
end

local function LayoutDetail(segments, font, budget, iconW, iconGap)
	surface.SetFont(font)

	local spaceW = surface.GetTextSize(" ")
	local out, used = {}, 0

	for i = 1, #segments do
		local segment = segments[i]

		if segment.text and segment.text ~= "" then
			local lead = #out > 0 and spaceW or 0
			local mark = segment.crystal and iconW + iconGap or 0
			local room = budget - used - lead - mark
			local text, width = MutinyHUD.TrimTo(segment.text, font, room)

			if room > 0 and text ~= "" then
				out[#out + 1] = { text = text, col = segment.col, x = used + lead + mark, crystal = segment.crystal, iconX = used + lead }
				used = used + lead + mark + width
			end

			if text ~= segment.text or room <= 0 then break end
		end
	end

	return out, used
end

local function Build(entry, ss, icon, typeMat)
	entry.ss = ss
	entry.builtIcon = icon
	entry.typeMat = typeMat

	local nameFont = MutinyHUD.Font(18, ss)
	local detailFont = MutinyHUD.Font(15, ss)
	local gap = GAP * ss
	local gunH, gunW = 0, 0

	if icon then
		gunH = GUN_H * ss
		gunW = MutinyHUD.WeaponIconWidth(icon, gunH)

		local cap = GUN_MAX_W * ss
		if gunW > cap then
			gunH = gunH * (cap / gunW)
			gunW = cap
		end
	end

	local chevron = gunW > 0 and 0 or 16 * ss
	local textWidth = MAX_W * ss - (TYPE_SIZE + GAP) * ss

	if entry.kind == KIND_SUICIDE then
		local name, width = MutinyHUD.TrimTo(entry.victim, nameFont, textWidth)
		entry.attackerText, entry.attackerWidth = nil, 0
		entry.victimText, entry.victimWidth = name, width
		entry.rowWidth = width
		entry.rowH = SLIM_ROW * ss
	else
		local a, aw, v, vw = FitPair(entry.attacker, entry.victim, nameFont, textWidth - gunW - chevron - gap * 2)
		entry.attackerText, entry.attackerWidth = a, aw
		entry.victimText, entry.victimWidth = v, vw
		entry.rowWidth = aw + gap + gunW + chevron + gap + vw
		entry.rowH = math.max(gunH, (entry.icon and NAME_ROW or SLIM_ROW) * ss)
	end

	entry.rowH = math.max(entry.rowH, TYPE_SIZE * ss)

	local detail, detailWidth = {}, 0

	if entry.kind == KIND_SUICIDE then
		detail, detailWidth = MutinyHUD.LayoutSegments({ { text = "Took their own life", col = mutedColour } }, detailFont, textWidth)
	elseif entry.weaponName ~= "" then
		surface.SetFont(detailFont)
		local _, fontH = surface.GetTextSize("M")

		entry.crystalH = math.Round(fontH * 1.2)
		entry.crystalW = BRS_CRYSTALS and BRS_CRYSTALS.MarkWidth and BRS_CRYSTALS.MarkWidth(entry.crystalH) or 0
		entry.crystalY = math.Round((fontH - entry.crystalH) * 0.5)

		detail, detailWidth = LayoutDetail({
			{ text = entry.crystalPrefix or "", col = entry.crystalColour, crystal = entry.crystal },
			{ text = entry.rarity, col = entry.rarityColour or mutedColour },
			{ text = entry.nametag ~= "" and "\"" .. entry.nametag .. "\"" or "", col = textColour },
			{ text = entry.weaponName, col = detailColour },
			{ text = entry.skin ~= "" and "| " .. entry.skin or "", col = dimColour },
		}, detailFont, textWidth, entry.crystalW, math.Round(3 * ss))
	end

	entry.detail = detail
	entry.detailWidth = detailWidth
	entry.nameFont = nameFont
	entry.detailFont = detailFont
	entry.gap = gap
	entry.gunW = gunW
	entry.gunH = gunH
	entry.chevron = chevron
	entry.typeSize = TYPE_SIZE * ss
	entry.iconCol = (TYPE_SIZE + GAP) * ss
	entry.shadow = 1
	entry.h = entry.rowH + (#detail > 0 and DETAIL_ROW * ss or 0)
end

local function Chevron(x, y, size, col)
	draw.NoTexture()
	surface.SetDrawColor(col.r, col.g, col.b, col.a)
	surface.DrawPoly({
		{ x = x, y = y - size },
		{ x = x + size * 0.8, y = y },
		{ x = x, y = y + size },
	})
end

local function Entry(entry, right, y, ss, alpha)
	local shadow = entry.shadow
	local midY = y + entry.rowH * 0.5
	local textRight = right - entry.iconCol
	local x = textRight - entry.rowWidth

	if entry.attackerText then
		Text(entry.attackerText, entry.nameFont, x, midY, entry.attackerColour, alpha, shadow, TEXT_ALIGN_CENTER)
		x = x + entry.attackerWidth + entry.gap
	end

	if entry.gunW > 0 then
		MutinyHUD.DrawWeaponIcon(entry.builtIcon, x, midY - entry.gunH * 0.5, entry.gunH, alpha, shadow)
		x = x + entry.gunW + entry.gap
	elseif entry.chevron > 0 and entry.attackerText then
		Chevron(x + entry.chevron * 0.3, midY, 4 * ss, MutinyHUD.Fade(dimColour, alpha))
		x = x + entry.chevron + entry.gap
	end

	Text(entry.victimText, entry.nameFont, x, midY, entry.victimColour, alpha, shadow, TEXT_ALIGN_CENTER)

	if entry.typeMat then
		local size = entry.typeSize
		local ix = right - size
		local iy = midY - size * 0.5

		surface.SetMaterial(entry.typeMat)

		render.PushFilterMag(TEXFILTER.ANISOTROPIC)
		render.PushFilterMin(TEXFILTER.ANISOTROPIC)

		surface.SetDrawColor(0, 0, 0, 200 * alpha)
		surface.DrawTexturedRect(ix + shadow, iy + shadow, size, size)

		surface.SetDrawColor(entry.typeColour.r, entry.typeColour.g, entry.typeColour.b, 255 * alpha)
		surface.DrawTexturedRect(ix, iy, size, size)

		render.PopFilterMag()
		render.PopFilterMin()
	end

	if #entry.detail > 0 then
		local dx = textRight - entry.detailWidth
		local dy = y + entry.rowH

		for i = 1, #entry.detail do
			local segment = entry.detail[i]

			if segment.crystal then
				BRS_CRYSTALS.DrawArtCropped(segment.crystal, dx + segment.iconX, dy + entry.crystalY, entry.crystalW, entry.crystalH, 255 * alpha)
			end

			Text(segment.text, entry.detailFont, dx + segment.x, dy, segment.col, alpha, shadow, TEXT_ALIGN_TOP)
		end
	end
end

local function Overlaps(x, w, ox, ow)
	return ox < x + w and ox + ow > x
end

local function StartY(x, y, w, ss)
	local top = y
	local map = MutinyHUD.Get("mutiny.minimap")

	if map and not map.hidden and Overlaps(x, w, map.x, map.w) and map.y <= top + 40 * ss and map.y + map.h > top then
		top = map.y + map.h + 12 * ss
	end

	return top
end

hook.Add("HUDPaint", "MutinyHUD.Killfeed", function()
	if #entries == 0 then return end

	local now = CurTime()

	for i = #entries, 1, -1 do
		if now - entries[i].born > LIFETIME + FADE_OUT then
			table.remove(entries, i)
		end
	end

	if #entries == 0 then return end
	if not MutinyHUD.BeginOpacity(ID) then return end

	local ox, oy, scale = MutinyHUD.Origin(ID)
	local ss = MutinyHUD.DesignScale() * scale
	local right = ox + MAX_W * ss
	local y = StartY(ox, oy, MAX_W * ss, ss)

	local floor = ScrH() - 8
	local i = 1

	while i <= #entries do
		local entry = entries[i]
		local icon = entry.icon and MutinyHUD.WeaponIcon(entry.class) or nil
		local typeMat = entry.typeIconID and MutinyHUD.Icon(entry.typeIconID) or nil

		if entry.ss ~= ss or entry.builtIcon ~= icon or entry.typeMat ~= typeMat then
			Build(entry, ss, icon, typeMat)
		end

		if i > 1 and y + entry.h > floor then
			for k = #entries, i, -1 do
				table.remove(entries, k)
			end
			break
		end

		local age = now - entry.born
		local alpha, slide = 1, 0

		if age < FADE_IN then
			local t = math.Clamp(age / FADE_IN, 0, 1)
			t = 1 - (1 - t) * (1 - t) * (1 - t)
			alpha = t
			slide = (1 - t) * 40 * ss
		elseif age > LIFETIME then
			local t = math.Clamp((age - LIFETIME) / FADE_OUT, 0, 1)
			alpha = 1 - t
			slide = t * 24 * ss
		end

		if entry.y then
			entry.y = Lerp(FrameTime() * 12, entry.y, y)
		else
			entry.y = y
		end

		Entry(entry, right + slide, entry.y, ss, alpha)

		y = y + entry.h + STACK * ss
		i = i + 1
	end
	MutinyHUD.End()
end)

local function Push(entry)
	entry.icon = entry.class ~= ""
	entry.rarityColour = MutinyHUD.RarityColour(entry.rarity)
	entry.typeIconID = typeIcons[entry.killType or ""]
	entry.typeColour = typeColours[entry.killType or ""] or typeDefault

	if entry.crystal and entry.crystal ~= "" and BRS_CRYSTALS and BRS_CRYSTALS.GetType and BRS_CRYSTALS.GetType(entry.crystal) and BRS_CRYSTALS.DrawArtCropped then
		entry.crystalPrefix = BRS_CRYSTALS.GetPrefix(entry.crystal)
		entry.crystalColour = BRS_CRYSTALS.GetColor(entry.crystal)
	else
		entry.crystal = nil
	end

	if entry.kind ~= KIND_PLAYER then
		entry.attackerColour = mutedColour
	end

	table.insert(entries, 1, entry)
end

net.Receive("MTY.Killfeed", function()
	Push({
		killType = net.ReadString(),
		kind = net.ReadUInt(2),
		attackerID = net.ReadUInt(16),
		attacker = net.ReadString(),
		attackerColour = net.ReadColor(),
		victimID = net.ReadUInt(16),
		victim = net.ReadString(),
		victimColour = net.ReadColor(),
		class = net.ReadString(),
		weaponName = net.ReadString(),
		rarity = net.ReadString(),
		skin = net.ReadString(),
		nametag = net.ReadString(),
		crystal = net.ReadString(),
		born = CurTime(),
	})
end)

local function SuppressStockFeed()
	if not GAMEMODE then return end

	GAMEMODE.DrawDeathNotice = function() end
end

hook.Add("Initialize", "MutinyHUD.KillfeedSuppress", SuppressStockFeed)
SuppressStockFeed()

