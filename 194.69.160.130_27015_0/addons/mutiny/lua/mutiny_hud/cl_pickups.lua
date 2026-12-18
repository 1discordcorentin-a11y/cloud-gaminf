-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_hud/cl_pickups.lua
MutinyHUD = MutinyHUD or {}

local ID = "mutiny.pickups"

local MAX_ENTRIES = 5
local LIFETIME = 4
local FADE_IN = 0.22
local FADE_OUT = 0.45

local MAX_W = 300
local GUN_H = 28
local GUN_MAX_W = 110
local ICON = 16
local GAP, STACK = 6, 6

local textColour = Color(245, 245, 245)
local mutedColour = Color(212, 212, 212)
local dimColour = Color(155, 155, 155)
local weaponColour = Color(88, 209, 187)
local ammoColour = Color(90, 170, 255)
local itemColour = Color(70, 210, 130)
local shadowColour = Color(0, 0, 0, 215)

local function CrispIcon(path)
	local mat = Material("../materials/" .. path, "smooth")
	if mat and not mat:IsError() then return mat end
	return Material(path, "smooth")
end

local icons = {
	weapon = CrispIcon("icon16/gun.png"),
	ammo = CrispIcon("icon16/bullet_yellow.png"),
	item = CrispIcon("icon16/box.png"),
}

local entries = {}

local function Text(text, font, x, y, col, alpha, shadow)
	draw.SimpleText(text, font, x + shadow, y + shadow, MutinyHUD.Fade(shadowColour, alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	draw.SimpleText(text, font, x, y, MutinyHUD.Fade(col, alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
end

local function Phrase(token, fallback)
	local phrase = language.GetPhrase(token)
	if not phrase or phrase == "" or phrase == token then return fallback end
	return phrase
end

local function Prettify(name)
	name = string.gsub(tostring(name or ""), "^item_", "")
	name = string.gsub(name, "_", " ")
	if name == "" then return "Item" end
	return string.upper(string.sub(name, 1, 1)) .. string.sub(name, 2)
end

local function Segments(entry)
	if entry.kind == "weapon" then
		local rarity = ""
		local rarityColour

		local info = playerHUDRarity and playerHUDRarity[entry.class]
		if info then
			rarity = info.rarity or ""
			rarityColour = MutinyHUD.RarityColour(rarity) or info.color
		end

		local skin = BRICKS_SERVER_GetActiveBoosterSkin and BRICKS_SERVER_GetActiveBoosterSkin(entry.class)
		local nametag = BRICKS_SERVER_GetActiveNametag and BRICKS_SERVER_GetActiveNametag(entry.class)

		return {
			{ text = rarity, col = rarityColour or weaponColour },
			{ text = nametag and "\"" .. nametag .. "\"" or "", col = textColour },
			{ text = entry.name, col = textColour },
			{ text = skin and "| " .. skin.name or "", col = dimColour },
		}, rarityColour
	end

	if entry.kind == "ammo" then
		return {
			{ text = entry.name, col = mutedColour },
			{ text = "+" .. entry.amount, col = ammoColour },
		}
	end

	return { { text = entry.name, col = mutedColour } }
end

local function Entry(entry, right, y, ss, alpha)
	local segments, rarityColour = Segments(entry)
	local font = MutinyHUD.Font(16, ss)
	local shadow = math.max(math.Round(2 * ss), 1)
	local gap = GAP * ss
	local icon = entry.kind == "weapon" and MutinyHUD.WeaponIcon(entry.class) or nil
	local gunH = GUN_H * ss
	local imgW = ICON * ss

	if icon then
		imgW = MutinyHUD.WeaponIconWidth(icon, gunH)

		local cap = GUN_MAX_W * ss
		if imgW > cap then
			gunH = gunH * (cap / imgW)
			imgW = cap
		end
	end

	local laid, width = MutinyHUD.LayoutSegments(segments, font, MAX_W * ss - imgW - gap)
	local h = icon and gunH or ICON * ss * 1.4
	local x = right - (imgW + gap + width)
	local midY = y + h * 0.5

	if icon then
		MutinyHUD.DrawWeaponIcon(icon, x, midY - gunH * 0.5, gunH, alpha, shadow)
	else
		local size = ICON * ss
		local col = rarityColour or entry.accent
		surface.SetMaterial(icons[entry.kind] or icons.item)
		surface.SetDrawColor(col.r, col.g, col.b, 255 * alpha)
		render.PushFilterMag(TEXFILTER.ANISOTROPIC)
		render.PushFilterMin(TEXFILTER.ANISOTROPIC)
		surface.DrawTexturedRect(x + (imgW - size) * 0.5, midY - size * 0.5, size, size)
		render.PopFilterMag()
		render.PopFilterMin()
	end

	local tx = x + imgW + gap

	for i = 1, #laid do
		Text(laid[i].text, font, tx + laid[i].x, midY, laid[i].col, alpha, shadow)
	end

	return h
end

hook.Add("HUDPaint", "MutinyHUD.Pickups", function()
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
	local y = oy

	for i = 1, #entries do
		local entry = entries[i]
		local age = now - entry.born
		local alpha, slide = 1, 0

		if age < FADE_IN then
			local t = math.Clamp(age / FADE_IN, 0, 1)
			t = 1 - (1 - t) * (1 - t) * (1 - t)
			alpha = t
			slide = (1 - t) * 34 * ss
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

		y = y + Entry(entry, right + slide, entry.y, ss, alpha) + STACK * ss
	end
	MutinyHUD.End()
end)

local function Push(entry)
	entry.born = CurTime()

	entries[#entries + 1] = entry

	while #entries > MAX_ENTRIES do
		table.remove(entries, 1)
	end
end

hook.Add("HUDWeaponPickedUp", "MutinyHUD.Pickups", function(wep)
	local client = LocalPlayer()
	if not IsValid(client) or not client:Alive() then return end
	if not IsValid(wep) or not isfunction(wep.GetPrintName) then return end

	local class = wep:GetClass()

	for i = 1, #entries do
		local entry = entries[i]
		if entry.kind == "weapon" and entry.class == class then
			entry.born = CurTime()
			return
		end
	end

	Push({
		kind = "weapon",
		class = class,
		name = wep.BRS_OriginalPrintName or wep:GetPrintName() or class,
		accent = weaponColour,
	})
end)

hook.Add("HUDAmmoPickedUp", "MutinyHUD.Pickups", function(itemName, amount)
	local client = LocalPlayer()
	if not IsValid(client) or not client:Alive() then return end

	amount = tonumber(amount) or 0
	if amount <= 0 then return end

	for i = 1, #entries do
		local entry = entries[i]
		if entry.kind == "ammo" and entry.token == itemName then
			entry.amount = entry.amount + amount
			entry.born = CurTime()
			return
		end
	end

	Push({
		kind = "ammo",
		token = itemName,
		name = Phrase(itemName .. "_ammo", Prettify(itemName) .. " Ammo"),
		amount = amount,
		accent = ammoColour,
	})
end)

hook.Add("HUDItemPickedUp", "MutinyHUD.Pickups", function(itemName)
	local client = LocalPlayer()
	if not IsValid(client) or not client:Alive() then return end

	Push({
		kind = "item",
		name = Phrase(itemName, Prettify(itemName)),
		accent = itemColour,
	})
end)

local function SuppressStockPickups()
	if not GAMEMODE then return end

	GAMEMODE.HUDWeaponPickedUp = function() end
	GAMEMODE.HUDAmmoPickedUp = function() end
	GAMEMODE.HUDItemPickedUp = function() end
	GAMEMODE.HUDDrawPickupHistory = function() end
end

hook.Add("Initialize", "MutinyHUD.PickupsSuppress", SuppressStockPickups)
SuppressStockPickups()

