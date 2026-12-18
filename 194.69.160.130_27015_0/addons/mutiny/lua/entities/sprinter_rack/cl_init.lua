-- oink.industries
-- lua source: addons/mutiny/lua/entities/sprinter_rack/cl_init.lua
include("shared.lua")

local IsValid = IsValid
local band, rshift = bit.band, bit.rshift
local angle_zero = Angle(0, 0, 0)

local proxyMeta = {}
proxyMeta.__index = proxyMeta

local EyePos = EyePos
local SLOT_DRAW_DIST_SQR = 2400 * 2400
local slotKeys = {}
for i = 1, ENT.SLOT_COUNT do
	slotKeys[i] = ENT.SLOT_NW .. i
end

function ENT:GetSlot(i)
	local raw = self:GetNW2String(slotKeys[i] or (self.SLOT_NW .. i), "")
	local cache = self._slotData
	if not cache then cache = {} self._slotData = cache end
	local c = cache[i]
	if c and c.raw == raw then return c.val end

	local val
	if raw ~= "" then
		local p = string.Explode(self.SLOT_SEP, raw)
		val = {
			name         = p[1] or "",
			money        = tonumber(p[2]) or 0,
			battery      = tonumber(p[3]) or 0,
			health       = tonumber(p[4]) or 0,
			power        = p[5] == "1",
			siphoned     = p[6] == "1",
			siphonExpire = tonumber(p[7]) or 0,
			upg          = tonumber(p[8]) or 0,
			set          = tonumber(p[9]) or 0,
		}
	end
	cache[i] = {raw = raw, val = val}
	return val
end

function proxyMeta:IsValid()
	if not IsValid(self.__rack) then return false end
	local s = self.__rack:GetSlot(self.__slot)
	return s ~= nil and s.name ~= "" and sPrinter.config.printers[s.name] ~= nil
end

function proxyMeta:GetMoney()
	local s = self.__rack:GetSlot(self.__slot)
	return s and s.money or 0
end

function proxyMeta:GetWithdrawAmount()
	return self:GetMoney()
end

function proxyMeta:GetBattery()
	local s = self.__rack:GetSlot(self.__slot)
	return s and s.battery or 0
end

function proxyMeta:Health()
	local s = self.__rack:GetSlot(self.__slot)
	return s and s.health or 0
end

function proxyMeta:GetPower()
	local s = self.__rack:GetSlot(self.__slot)
	return s and s.power or false
end

function proxyMeta:GetNW2Bool(key, default)
	if key == "sPrinter_Siphoned" then
		local s = self.__rack:GetSlot(self.__slot)
		return s and s.siphoned or false
	end
	return default
end

function proxyMeta:drawingOverlay(t)
	return IsValid(self.__rack) and self.__rack:drawingOverlay(t) or false
end

function proxyMeta:GetPos()
	return IsValid(self.__rack) and self.__rack:GetPos() or Vector()
end

function ENT:hasPrinter(i)
	local s = self:GetSlot(i)
	local name = s and s.name or ""
	local cfg = name ~= "" and sPrinter.config.printers[name] or nil
	if not cfg then
		if self._slotProxy then self._slotProxy[i] = nil end
		return nil
	end

	self._slotProxy = self._slotProxy or {}
	local p = self._slotProxy[i]
	if not p then
		p = setmetatable({__rack = self, __slot = i}, proxyMeta)
		self._slotProxy[i] = p
	end

	if p.__src == s and p.__cfg == cfg then return p end
	p.__src, p.__cfg = s, cfg

	p.name = name

	local packed = s.upg or 0
	local upgrades = {}
	if cfg.upgrades then
		for k, v in pairs(cfg.upgrades) do
			upgrades[k] = {
				upgrade   = v.upgrade,
				baseprice = v.baseprice,
				max       = v.max,
				icon      = v.icon,
				stage     = band(rshift(packed, (k - 1) * 4), 0xF)
			}
		end
	end

	p.data = {
		rechargeprice = cfg.rechargeprice,
		repairprice   = cfg.repairprice,
		maxstorage    = cfg.maxstorage,
		upgrades      = upgrades
	}

	local pset = s.set or 0
	p.settings = {
		[1] = band(pset, 1) ~= 0,
		[2] = band(rshift(pset, 1), 1) ~= 0,
		[3] = band(rshift(pset, 2), 1) ~= 0,
		[4] = band(rshift(pset, 3), 1) ~= 0
	}

	return p
end

function ENT:RefreshSlotModels()
	if not self.SLOT_COUNT or not self.SlotLayout then return end
	self.slotModels = self.slotModels or {}
	self.slotModelName = self.slotModelName or {}

	local pos, ang = self:GetPos(), self:GetAngles()
	local moved = pos ~= self._lastModelPos or ang ~= self._lastModelAng
	self._lastModelPos, self._lastModelAng = pos, ang

	for i = 1, self.SLOT_COUNT do
		local s = self:GetSlot(i)
		local name = s and s.name or ""
		local mdl = self.slotModels[i]

		if name == "" then
			if IsValid(mdl) then mdl:Remove() end
			self.slotModels[i] = nil
			self.slotModelName[i] = nil
		else
			local created = false
			if not IsValid(mdl) or self.slotModelName[i] ~= name then
				if IsValid(mdl) then mdl:Remove() end
				mdl = ClientsideModel("models/stromic/money_printer.mdl")
				if IsValid(mdl) then
					mdl:SetNoDraw(true)
					local cfg = sPrinter.config.printers[name]
					if cfg and cfg.bodycolor then
						mdl:SetColor(Color(cfg.bodycolor.r, cfg.bodycolor.g, cfg.bodycolor.b, 255))
					end
				end
				self.slotModels[i] = mdl
				self.slotModelName[i] = name
				created = true
			end

			if IsValid(mdl) then
				if not mdl:GetNoDraw() then mdl:SetNoDraw(true) end
				if moved or created then
					mdl:SetPos(self:LocalToWorld(self.SlotLayout[i].pos))
					mdl:SetAngles(self:LocalToWorldAngles(angle_zero))
				end
				mdl:SetSkin((s and s.power) and 1 or 0)
				mdl:SetupBones()
				mdl:DrawModel()
			end
		end
	end
end

local SCREEN_W, SCREEN_H, SCREEN_SLOTS, SCREEN_REFRESH = 540, 598, 16, 0.5
local screenOffset, screenAngle = Vector(-5.25 - 5.65, -6.5, 42.52 + 32.9), Angle(0, 0, 80)
local screenSlots = sPrinter and sPrinter.RackScreenSlots or {}
if sPrinter then sPrinter.RackScreenSlots = screenSlots end
local screenPending = {}
local screenShown = {}
local function OffscreenMouse() return -10000 end

local function ScreenSlot(ent)
	local slot = ent._screenSlot
	if slot and slot.owner == ent then return slot end
	local frame = FrameNumber()
	local free
	for i = 1, #screenSlots do
		local s = screenSlots[i]
		if not IsValid(s.owner) or frame - s.used > 2 then
			free = s
			break
		end
	end
	if not free then
		local i = #screenSlots + 1
		if i > SCREEN_SLOTS then return end
		local tex = GetRenderTargetEx("mty_rackscreen_" .. i, SCREEN_W, SCREEN_H, RT_SIZE_LITERAL, MATERIAL_RT_DEPTH_NONE, bit.bor(4, 8, 256), 0, IMAGE_FORMAT_BGRA8888)
		free = {
			tex = tex,
			mat = CreateMaterial("mty_rackscreen_" .. i, "UnlitGeneric", { ["$basetexture"] = tex:GetName(), ["$translucent"] = 1, ["$vertexalpha"] = 1, ["$vertexcolor"] = 1 }),
			used = 0,
		}
		screenSlots[i] = free
	end
	if IsValid(free.owner) and free.owner._screenSlot == free then free.owner._screenSlot = nil end
	free.owner, free.at = ent, nil
	ent._screenSlot = free
	return free
end

local function ScreenIsStatic(ent)
	if ent.overlayDrawn or ent.stopHover or ent:GetLocked() then return false end
	local power = ent:GetPower()
	local now = RealTime()
	if ent._screenPower ~= power then
		ent._screenPower = power
		ent._screenLiveUntil = now + 1
	end
	if ent._screenLiveUntil and now < ent._screenLiveUntil then return false end
	local lp = LocalPlayer()
	if not IsValid(lp) or lp:GetEyeTrace().Entity == ent then return false end
	for i = 1, ent.SLOT_COUNT or 8 do
		local s = ent:GetSlot(i)
		if s and s.siphoned then return false end
	end
	return true
end

local function DrawCachedScreen(ent, opacity)
	local slot = ent._screenSlot
	if not IsValid(ent.rackScreen) or not ScreenIsStatic(ent) then
		if slot and slot.owner == ent then slot.at = nil end
		return false
	end
	slot = ScreenSlot(ent)
	if not slot then return false end
	slot.used = FrameNumber()
	if not slot.at or RealTime() - slot.at >= SCREEN_REFRESH then
		screenPending[ent] = slot
	end
	if not slot.at then return false end
	cam.Start3D2D(ent:LocalToWorld(screenOffset), ent:LocalToWorldAngles(screenAngle), 0.03)
		surface.SetDrawColor(255, 255, 255, opacity)
		surface.SetMaterial(slot.mat)
		surface.DrawTexturedRect(0, 0, SCREEN_W, SCREEN_H)
	cam.End3D2D()
	return true
end

local function PaintScreen(pnl)
	pnl:SetAlpha(255)
	cam.Start2D()
		pnl:SetPaintedManually(false)
		pnl:PaintManual()
		pnl:SetPaintedManually(true)
	cam.End2D()
end

hook.Add("PostRender", "sPrinter.RackScreenCache", function()
	if next(screenShown) ~= nil then
		local frame = FrameNumber()
		for ent, at in pairs(screenShown) do
			if frame - at > 1 then
				screenShown[ent] = nil
				if IsValid(ent) and IsValid(ent.rackScreen) then ent.rackScreen:SetVisible(false) end
			end
		end
	end
	if next(screenPending) == nil then return end
	local oldX, oldY = gui.MouseX, gui.MouseY
	gui.MouseX, gui.MouseY = OffscreenMouse, OffscreenMouse
	for ent, slot in pairs(screenPending) do
		screenPending[ent] = nil
		if IsValid(ent) and slot.owner == ent and IsValid(ent.rackScreen) then
			render.PushRenderTarget(slot.tex)
			render.OverrideAlphaWriteEnable(true, true)
			render.Clear(0, 0, 0, 255)
			render.OverrideAlphaWriteEnable(true, false)
			local ok = pcall(PaintScreen, ent.rackScreen)
			render.OverrideAlphaWriteEnable(false)
			render.PopRenderTarget()
			slot.at = ok and RealTime() or nil
		end
	end
	gui.MouseX, gui.MouseY = oldX, oldY
end)

function ENT:Draw()
	if not self._slotBoundsSet then
		local mins, maxs = self:GetRenderBounds()
		mins.x = math.min(mins.x, -50)
		mins.y = math.min(mins.y, -50)
		mins.z = math.min(mins.z, -20)
		maxs.x = math.max(maxs.x, 60)
		maxs.y = math.max(maxs.y, 50)
		maxs.z = math.max(maxs.z, 100)
		self:SetRenderBounds(mins, maxs)
		self._slotBoundsSet = true
	end

	self:DrawModel()
	if EyePos():DistToSqr(self:GetPos()) <= SLOT_DRAW_DIST_SQR then
		self:RefreshSlotModels()
	end

	if not sPrinter then return end

	local logoCfg = sPrinter.config["logo"]["sprinter_rack"]
	if logoCfg.enabled then
		sPrinter.drawLogo(self, logoCfg.id)
	end

	local opacity = sPrinter.fadeByDistance(self)
	if opacity > 0 then
		local screen = self.rackScreen
		if IsValid(screen) and not screen:IsVisible() then screen:SetVisible(true) end
		if not DrawCachedScreen(self, opacity) then
			sPrinter.drawRackScreen(self, opacity)
		end
		if IsValid(self.rackScreen) then screenShown[self] = FrameNumber() end
	end
end

function ENT:Think()
	self:SetNextClientThink(CurTime() + 10)
	return true
end

function ENT:OnRemove()
	if IsValid(self.rackScreen) then
		self.rackScreen:Remove()
	end

	if self.slotModels then
		for _, mdl in pairs(self.slotModels) do
			if IsValid(mdl) then mdl:Remove() end
		end
		self.slotModels = nil
		self.slotModelName = nil
	end
end

function ENT:AttemptUnlock()
	net.Start("sP:Networking")
	net.WriteEntity(self)
	net.WriteUInt(5,3)
	net.WriteUInt(0,2)
	net.WriteBool(false)
	net.SendToServer()
end

function ENT:HackHandler(success)
	net.Start("sP:Networking")
	net.WriteEntity(self)
	net.WriteUInt(5,3)
	net.WriteUInt(2,2)
	net.WriteBool(!success)
	net.SendToServer()
end

function ENT:drawingOverlay(type)
	return self:GetLocked() or self.overlayDrawn and type ~= "topbar"
end

for _, rack in ipairs(ents.FindByClass("sprinter_rack")) do
	if IsValid(rack.rackScreen) then screenShown[rack] = 0 end
end

