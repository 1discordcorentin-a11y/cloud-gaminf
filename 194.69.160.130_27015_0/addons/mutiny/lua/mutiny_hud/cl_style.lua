-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_hud/cl_style.lua
MutinyHUD = MutinyHUD or {}

local pool, poolIndex = {}, 0
for i = 1, 24 do pool[i] = Color(255, 255, 255, 255) end

function MutinyHUD.Font(size, ss)
	return "JobCreator:" .. math.Clamp(math.Round(size * ss), 6, 100)
end

function MutinyHUD.Fade(col, alpha, mul)
	poolIndex = poolIndex % 24 + 1

	local c = pool[poolIndex]
	c.r, c.g, c.b = col.r, col.g, col.b
	c.a = math.Clamp((col.a or 255) * (alpha or 1) * (mul or 1), 0, 255)

	return c
end

function MutinyHUD.TrimTo(text, font, budget)
	surface.SetFont(font)

	local width = surface.GetTextSize(text)
	if width <= budget then return text, width end

	local dots = surface.GetTextSize("...")
	if budget <= dots then return "", 0 end

	local out = text
	while #out > 1 do
		out = string.sub(out, 1, #out - 1)
		if surface.GetTextSize(out) + dots <= budget then break end
	end

	out = out .. "..."

	return out, surface.GetTextSize(out)
end

function MutinyHUD.LayoutSegments(segments, font, budget)
	surface.SetFont(font)

	local out, used = {}, 0

	for i = 1, #segments do
		local segment = segments[i]

		if segment.text and segment.text ~= "" then
			local text = (#out > 0 and " " or "") .. segment.text
			local width = surface.GetTextSize(text)

			if used + width <= budget then
				out[#out + 1] = { text = text, col = segment.col, x = used }
				used = used + width
			else
				local trimmed, trimmedWidth = MutinyHUD.TrimTo(text, font, budget - used)
				if trimmed ~= "" then
					out[#out + 1] = { text = trimmed, col = segment.col, x = used }
					used = used + trimmedWidth
				end
				break
			end
		end
	end

	return out, used
end

local plateBlur = Material("pp/blurscreen")
local plateGrad = Material("gui/gradient")

local plateBg = Color(13, 13, 13, 220)
local plateWash = Color(255, 255, 255, 255)
local plateTrack = Color(255, 255, 255, 255)
local plateBar = Color(255, 255, 255, 255)

local function PlateScale(panel)
	if not panel.MutinyBannerSlotted then return 1 end
	local _, _, scale = MutinyHUD.Origin("events.banner")
	return scale or 1
end

MutinyHUD.SeasonProviders = MutinyHUD.SeasonProviders or {}

local function SeasonMat()
	for _, provider in pairs(MutinyHUD.SeasonProviders) do
		local mat, mul = provider()
		if mat then return mat, mul or 1 end
	end

	local MH = MutinyHalloween
	if MH and MH.HudPatternMat then
		local mat = MH.HudPatternMat()
		if mat then return mat, 1 end
	end
end

function MutinyHUD.Pattern(mat, x, y, w, h, ss, alpha)
	if not mat then return end

	ss = ss or (ScrH() / 1080)
	local size = math.max(96, math.Round(384 * ss))

	surface.SetDrawColor(255, 255, 255, math.min(255, alpha or 6))
	surface.SetMaterial(mat)

	local x1, y1 = x + w, y + h
	local gy = math.floor(y / size) * size
	while gy < y1 do
		local cy0 = math.max(gy, y)
		local cy1 = math.min(gy + size, y1)
		local gx = math.floor(x / size) * size
		while gx < x1 do
			local cx0 = math.max(gx, x)
			local cx1 = math.min(gx + size, x1)
			surface.DrawTexturedRectUV(math.floor(cx0), math.floor(cy0), math.floor(cx1 - cx0), math.floor(cy1 - cy0),
				(cx0 - gx) / size, (cy0 - gy) / size, (cx1 - gx) / size, (cy1 - gy) / size)
			gx = gx + size
		end
		gy = gy + size
	end
end

function MutinyHUD.SeasonPattern(x, y, w, h, ss, alpha)
	local mat, mul = SeasonMat()
	if mat then MutinyHUD.Pattern(mat, x, y, w, h, ss, (alpha or 6) * mul) end
end

function MutinyHUD.EventPlate(panel, w, h, accent, opts)
	if not accent then return end

	opts = opts or {}

	local alpha = math.Clamp(opts.alpha or 1, 0, 1)
	if alpha <= 0 then return end

	local ss = opts.ss or (ScrH() / 1080)
	local radius = math.Round((opts.radius or 8) * ss)
	local barH = math.max(1, math.Round((opts.bar or 4) * ss))
	local frac = math.Clamp(opts.frac or 1, 0, 1)

	if opts.blur ~= false and IsValid(panel) then
		local scale = PlateScale(panel)
		local sx, sy = panel:LocalToScreen(0, 0)
		local passes = opts.blur or 3
		local scrw, scrh = ScrW(), ScrH()

		surface.SetDrawColor(255, 255, 255, 255)
		surface.SetMaterial(plateBlur)

		for i = 1, passes do
			plateBlur:SetFloat("$blur", (i / passes) * 3)
			plateBlur:Recompute()
			render.UpdateScreenEffectTexture()
			render.SetScissorRect(sx, sy, sx + w * scale, sy + h * scale, true)
			surface.DrawTexturedRect(-sx / scale, -sy / scale, scrw / scale, scrh / scale)
			render.SetScissorRect(0, 0, 0, 0, false)
		end
	end

	plateWash.r, plateWash.g, plateWash.b = accent.r, accent.g, accent.b
	plateWash.a = (opts.wash or 0.3) * 255 * alpha
	surface.SetDrawColor(plateWash)
	surface.SetMaterial(plateGrad)
	surface.DrawTexturedRectRotated(w * 0.5, h * 0.5, h, w, 90)

	plateBg.a = (opts.opacity or 220) * alpha
	draw.RoundedBoxEx(radius, 0, 0, w, h, plateBg, true, true, false, false)

	MutinyHUD.SeasonPattern(0, 0, w, h, ss, 6 * alpha)

	plateTrack.r, plateTrack.g, plateTrack.b = accent.r, accent.g, accent.b
	plateTrack.a = 45 * alpha
	draw.RoundedBox(0, 0, h - barH, w, barH, plateTrack)

	if frac > 0 then
		plateBar.r, plateBar.g, plateBar.b = accent.r, accent.g, accent.b
		plateBar.a = (accent.a or 255) * alpha
		draw.RoundedBox(0, 0, h - barH, w * frac, barH, plateBar)
	end
end

local rarityFallback = {
	["Common"] = Color(154, 154, 154),
	["Uncommon"] = Color(104, 255, 104),
	["Rare"] = Color(42, 133, 219),
	["Epic"] = Color(152, 68, 255),
	["Legendary"] = Color(253, 162, 77),
}

function MutinyHUD.RarityColour(rarity)
	if not rarity or rarity == "" then return nil end

	if BRICKS_SERVER and BRICKS_SERVER.Func and BRICKS_SERVER.Func.GetRarityInfo then
		local info = BRICKS_SERVER.Func.GetRarityInfo(rarity)
		if info and info[1] == rarity then
			local col = BRICKS_SERVER.Func.GetRarityColor(info)
			if col then return col end
		end
	end

	return rarityFallback[rarity]
end

local ICON_CDN = "https://cdn.mty.gg/"
local ICON_DIR = "mutiny_killicons"

file.CreateDir(ICON_DIR)

local iconMats = {}
local iconFetching = {}
local iconRetry = {}

local function IconPath(id)
	return ICON_DIR .. "/" .. string.gsub(id, "[^%w_%-]", "_") .. ".png"
end

local picmip = GetConVar("mat_picmip")

local function LoadIcon(id)
	local path = IconPath(id)
	if not file.Exists(path, "DATA") then return nil end

	if picmip and picmip:GetInt() > 0 then
		local crisp = Material("data/" .. path, "smooth")
		if crisp and not crisp:IsError() then
			iconMats[id] = crisp
			return crisp
		end
	end

	local mat = Material("../data/" .. path, "smooth mips")
	if mat and not mat:IsError() then
		iconMats[id] = mat
		return mat
	end

	file.Delete(path)

	return nil
end

function MutinyHUD.Icon(id)
	if not id or id == "" then return nil end
	if iconMats[id] then return iconMats[id] end
	if (iconRetry[id] or 0) > CurTime() then return nil end

	local mat = LoadIcon(id)
	if mat then return mat end

	if not iconFetching[id] then
		iconFetching[id] = true

		http.Fetch(ICON_CDN .. id .. ".png", function(body, _, _, code)
			iconFetching[id] = nil

			if code == 200 and body and #body > 8 and string.sub(body, 1, 4) == "\137PNG" then
				file.Write(IconPath(id), body)
				LoadIcon(id)
			else
				iconRetry[id] = CurTime() + 30
			end
		end, function()
			iconFetching[id] = nil
			iconRetry[id] = CurTime() + 30
		end)
	end

	return nil
end

function MutinyHUD.WarmIcons(ids)
	local index = 0

	timer.Create("MutinyHUD.WarmIcons", 0.35, #ids, function()
		index = index + 1
		MutinyHUD.Icon(ids[index])
	end)
end

local RT_W, RT_H = 320, 120
local POOL = 20
local FOV = 28
local CAM_ANG = Angle(8, 100, 0)

MutinyHUD.WeaponIconAspect = RT_W / RT_H

local slots = MutinyHUD.WeaponIconSlots or {}
MutinyHUD.WeaponIconSlots = slots
local lookup = MutinyHUD.WeaponIconLookup or {}
MutinyHUD.WeaponIconLookup = lookup
local failed = {}
local queue = {}
local queued = {}
local clock = 0
for i = 1, #slots do clock = math.max(clock, slots[i].used or 0) end

local function ModelFor(class)
	local model

	if BRICKS_SERVER and BRICKS_SERVER.Func and BRICKS_SERVER.Func.GetWeaponModel then
		model = BRICKS_SERVER.Func.GetWeaponModel(class)
	end

	if not model or model == "" then
		local stored = weapons.GetStored(class)
		model = stored and stored.WorldModel
	end

	if not model or model == "" then return nil end
	if not file.Exists(model, "GAME") then return nil end

	return model
end

local function Frame(mn, mx)
	local center = (mn + mx) * 0.5
	local forward, right, up = CAM_ANG:Forward(), CAM_ANG:Right(), CAM_ANG:Up()
	local extentR, extentU, extentF = 0, 0, 0

	for i = 0, 7 do
		local corner = Vector(
			i % 2 == 0 and mn.x or mx.x,
			math.floor(i * 0.5) % 2 == 0 and mn.y or mx.y,
			i < 4 and mn.z or mx.z
		) - center

		extentR = math.max(extentR, math.abs(corner:Dot(right)))
		extentU = math.max(extentU, math.abs(corner:Dot(up)))
		extentF = math.max(extentF, math.abs(corner:Dot(forward)))
	end

	local tanH = math.tan(math.rad(FOV) * 0.5)
	local tanV = tanH / MutinyHUD.WeaponIconAspect
	local dist = math.max(math.max(extentR / tanH, extentU / tanV) * 1.02 + extentF, 8)

	local fillX = math.Clamp(extentR / (dist * tanH) * 1.08, 0.04, 1)
	local fillY = math.Clamp(extentU / (dist * tanV) * 1.08, 0.04, 1)

	return center, dist, fillX, fillY
end

local function Render(slot, model)
	local ent = ClientsideModel(model, RENDERGROUP_OTHER)
	if not IsValid(ent) then return false end

	ent:SetNoDraw(true)
	ent:SetPos(vector_origin)
	ent:SetAngles(angle_zero)

	local mn, mx = ent:GetRenderBounds()
	if mn:Distance(mx) < 1 then
		ent:Remove()
		return false
	end

	local center, dist, fillX, fillY = Frame(mn, mx)
	local camPos = center - CAM_ANG:Forward() * dist

	slot.aspect = (RT_W * fillX) / (RT_H * fillY)
	slot.u0 = 0.5 - fillX * 0.5
	slot.u1 = 0.5 + fillX * 0.5
	slot.v0 = 0.5 - fillY * 0.5
	slot.v1 = 0.5 + fillY * 0.5
	slot.model = model

	render.PushRenderTarget(slot.rt)
	render.Clear(0, 0, 0, 0, true, true)
	render.ClearDepth()

	cam.Start3D(camPos, CAM_ANG, FOV, 0, 0, RT_W, RT_H, 1, dist * 4)
		render.SuppressEngineLighting(true)
		render.SetColorModulation(1.25, 1.25, 1.25)
		render.SetBlend(1)
		render.SetModelLighting(4, 2.6, 2.6, 2.7)
		render.SetModelLighting(0, 1.9, 1.9, 2.0)
		render.SetModelLighting(2, 1.7, 1.7, 1.8)
		render.SetModelLighting(3, 1.2, 1.2, 1.3)
		render.SetModelLighting(1, 1.0, 1.0, 1.1)
		render.SetModelLighting(5, 0.8, 0.8, 0.9)
		render.OverrideAlphaWriteEnable(true, true)
		ent:SetupBones()
		ent:DrawModel()
		render.OverrideAlphaWriteEnable(false)
		render.SetColorModulation(1, 1, 1)
		render.SuppressEngineLighting(false)
	cam.End3D()

	render.PopRenderTarget()

	ent:Remove()

	return true
end

local function Acquire()
	if #slots < POOL then
		local index = #slots + 1
		local rt = GetRenderTarget("mty_wepicon_" .. index, RT_W, RT_H)
		if not rt then return nil end

		local slot = {
			rt = rt,
			mat = CreateMaterial("mty_wepicon_mat_" .. index, "UnlitGeneric", {
				["$basetexture"] = rt:GetName(),
				["$translucent"] = "1",
				["$vertexalpha"] = "1",
				["$vertexcolor"] = "1",
			}),
			used = 0,
		}

		slots[index] = slot

		return slot
	end

	local oldest, best = nil, math.huge

	for i = 1, #slots do
		if slots[i].used < best then
			best = slots[i].used
			oldest = slots[i]
		end
	end

	if oldest and oldest.class then
		lookup[oldest.class] = nil
		oldest.class = nil
	end

	return oldest
end

function MutinyHUD.WeaponIcon(class)
	if not isstring(class) or class == "" then return nil end
	if failed[class] then return nil end

	local slot = lookup[class]
	if slot then
		clock = clock + 1
		slot.used = clock
		return slot
	end

	if not queued[class] then
		queued[class] = true
		queue[#queue + 1] = class
	end

	return nil
end

hook.Add("PreDrawHUD", "MutinyHUD.WeaponIcons", function()
	if #queue == 0 then return end

	local class = table.remove(queue, 1)
	queued[class] = nil

	if lookup[class] or failed[class] then return end

	local model = ModelFor(class)
	if not model then
		failed[class] = true
		return
	end

	local slot = Acquire()
	if not slot then return end

	if not Render(slot, model) then
		failed[class] = true
		return
	end

	clock = clock + 1
	slot.class = class
	slot.used = clock
	lookup[class] = slot
end)

function MutinyHUD.WeaponIconWidth(icon, height)
	return height * (icon.aspect or 2)
end

function MutinyHUD.DrawWeaponIcon(icon, x, y, height, alpha, shadow)
	local width = height * (icon.aspect or 2)

	if shadow and shadow > 0 then
		surface.SetMaterial(icon.mat)
		surface.SetDrawColor(0, 0, 0, 190 * alpha)
		surface.DrawTexturedRectUV(x + shadow, y + shadow, width, height, icon.u0, icon.v0, icon.u1, icon.v1)
	end

	surface.SetMaterial(icon.mat)
	surface.SetDrawColor(255, 255, 255, 255 * alpha)
	surface.DrawTexturedRectUV(x, y, width, height, icon.u0, icon.v0, icon.u1, icon.v1)

	return width
end

hook.Add("OnScreenSizeChanged", "MutinyHUD.WeaponIcons", function()
	for i = 1, #slots do
		slots[i].class = nil
		slots[i].used = 0
	end

	for class in pairs(lookup) do
		lookup[class] = nil
	end
end)

local discMat, discRejected

function MutinyHUD.Disc()
	if discMat then return discMat end
	if discRejected then return nil end

	local mats = onyx and onyx.spoly and onyx.spoly.materials
	local mat = mats and mats.onyx_circle
	if not mat or mat:IsError() then return nil end

	local ok, valid = pcall(function()
		local tex = mat:GetTexture("$basetexture")
		if not tex or tex:Width() < 64 then return false end

		local mid = tex:GetColor(math.floor(tex:Width() / 2), math.floor(tex:Height() / 2))
		local corner = tex:GetColor(1, 1)

		return mid ~= nil and corner ~= nil and mid.r > 200 and corner.r < 60
	end)

	if not ok or not valid then
		discRejected = true
		return nil
	end

	discMat = mat

	return mat
end

local floor = math.floor

local function PillRadius(radius, w, h)
	local m = w < h and w or h
	if m < 4 then return nil end

	local r = floor(radius + 0.5)
	local half = floor(m / 2)
	if r > half then r = half end
	if r < 2 or r * 2 < m - 2 then return nil end

	return r
end

local function SmoothBox(r, x, y, w, h, col, tl, tr, bl, br)
	local mat = MutinyHUD.Disc()
	if not mat then return false end

	surface.SetDrawColor(col.r, col.g, col.b, col.a)
	surface.DrawRect(x + r, y, w - r * 2, h)
	surface.DrawRect(x, y + r, r, h - r * 2)
	surface.DrawRect(x + w - r, y + r, r, h - r * 2)

	if not tl then surface.DrawRect(x, y, r, r) end
	if not tr then surface.DrawRect(x + w - r, y, r, r) end
	if not bl then surface.DrawRect(x, y + h - r, r, r) end
	if not br then surface.DrawRect(x + w - r, y + h - r, r, r) end

	if tl or tr or bl or br then
		surface.SetMaterial(mat)
		render.PushFilterMin(TEXFILTER.ANISOTROPIC)
		render.PushFilterMag(TEXFILTER.ANISOTROPIC)

		if tl then surface.DrawTexturedRectUV(x, y, r, r, 0, 0, 0.5, 0.5) end
		if tr then surface.DrawTexturedRectUV(x + w - r, y, r, r, 0.5, 0, 1, 0.5) end
		if bl then surface.DrawTexturedRectUV(x, y + h - r, r, r, 0, 0.5, 0.5, 1) end
		if br then surface.DrawTexturedRectUV(x + w - r, y + h - r, r, r, 0.5, 0.5, 1, 1) end

		render.PopFilterMag()
		render.PopFilterMin()
	end

	return true
end

local baseRoundedBoxEx = MutinyHUD.BaseRoundedBoxEx or draw.RoundedBoxEx
MutinyHUD.BaseRoundedBoxEx = baseRoundedBoxEx

function draw.RoundedBoxEx(bordersize, x, y, w, h, color, tl, tr, bl, br)
	if bordersize > 1 then
		local rw, rh = floor(w + 0.5), floor(h + 0.5)
		local r = PillRadius(bordersize, rw, rh)
		if r and SmoothBox(r, floor(x + 0.5), floor(y + 0.5), rw, rh, color, tl, tr, bl, br) then return end
	end

	return baseRoundedBoxEx(bordersize, x, y, w, h, color, tl, tr, bl, br)
end

local xeninMasking = 0
local xeninWrap = MutinyHUD.XeninPillWrap or { base = {}, fn = {} }
MutinyHUD.XeninPillWrap = xeninWrap

local function XeninBase(name)
	local current = XeninUI[name]
	if current ~= xeninWrap.fn[name] then xeninWrap.base[name] = current end

	return xeninWrap.base[name]
end

local function SmoothXeninPills()
	if not XeninUI or not XeninUI.DrawRoundedBoxEx or not XeninUI.Mask then return end

	local baseEx = XeninBase("DrawRoundedBoxEx")
	local baseMask = XeninBase("Mask")
	local baseMaskInverse = XeninUI.MaskInverse and XeninBase("MaskInverse")

	xeninWrap.fn.DrawRoundedBoxEx = function(self, radius, x, y, w, h, col, tl, tr, bl, br)
		local fw, fh = floor(w), floor(h)
		radius = math.min(radius, floor(math.min(fw, fh) / 2))
		if xeninMasking == 0 then
			local r = PillRadius(floor(radius), fw, fh)
			if r and SmoothBox(r, floor(x), floor(y), fw, fh, col, tl, tr, bl, br) then return end
		end

		return baseEx(self, radius, x, y, w, h, col, tl, tr, bl, br)
	end

	xeninWrap.fn.Mask = function(self, maskFn, drawFn, pixel)
		xeninMasking = xeninMasking + 1
		local a, b = baseMask(self, maskFn, drawFn, pixel)
		xeninMasking = xeninMasking - 1

		return a, b
	end

	XeninUI.DrawRoundedBoxEx = xeninWrap.fn.DrawRoundedBoxEx
	XeninUI.Mask = xeninWrap.fn.Mask

	if baseMaskInverse then
		xeninWrap.fn.MaskInverse = function(self, maskFn, drawFn, pixel)
			xeninMasking = xeninMasking + 1
			local a, b = baseMaskInverse(self, maskFn, drawFn, pixel)
			xeninMasking = xeninMasking - 1

			return a, b
		end

		XeninUI.MaskInverse = xeninWrap.fn.MaskInverse
	end
end

SmoothXeninPills()
hook.Add("XeninUI.Loaded", "MutinyHUD.SmoothPills", SmoothXeninPills)

