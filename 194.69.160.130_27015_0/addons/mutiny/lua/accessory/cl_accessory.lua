-- oink.industries
-- lua source: addons/mutiny/lua/accessory/cl_accessory.lua

local Vector = Vector
local Angle = Angle
local IsValid = IsValid
local pairs = pairs
local ipairs = ipairs
local Matrix = Matrix
local bit = bit
local player = player
local team = team
local bit_band = bit.band
local player_GetAll = player.GetAll
local team_GetName = team.GetName
local CurTime = CurTime

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local MatrixMeta = FindMetaTable("VMatrix")
local EntGetPos = EntMeta.GetPos
local EntGetAngles = EntMeta.GetAngles
local VecDistToSqr = VecMeta.DistToSqr
local MatGetAngles = MatrixMeta.GetAngles
local MatGetTranslation = MatrixMeta.GetTranslation
local LocalPlayer = LocalPlayer
local FrameNumber = FrameNumber

local cachedLocalPlayerPos
local cachedLocalPlayerPosFrame = 0

SH_ACC.RemoteEquips = SH_ACC.RemoteEquips or {}
SH_ACC.RemoteAdjust = SH_ACC.RemoteAdjust or {}
SH_ACC.RemoteVersion = SH_ACC.RemoteVersion or {}

function SH_ACC:AdjustmentColor(base, adjustment)
	if not adjustment or adjustment.cr == nil then return base end
	local function channel(value, fallback)
		value = tonumber(value)
		if not value or value ~= value or value == math.huge or value == -math.huge then return fallback end
		return math.Clamp(math.Round(value), 0, 255)
	end
	return Color(channel(adjustment.cr, base.r), channel(adjustment.cg, base.g), channel(adjustment.cb, base.b), base.a or 255)
end

local MySelf = LocalPlayer()
local MYSELFVALID = false
hook.Add("Think", "SH_ACC.Think0", function()
	MySelf = LocalPlayer()
	if (IsValid(MySelf)) then
		MYSELFVALID = true
		SH_ACC:PlayerReady(MySelf)
		hook.Remove("Think", "SH_ACC.Think0")

		net.Start("SH_ACC_READY")
		net.SendToServer()
	end
end)

function SH_ACC:PlayerReady(ply)
	if (!ply.SH_Accessories) then
		ply.SH_Accessories = {}
	end

	if (!ply.SH_AccessoryInfo) then
		ply.SH_AccessoryInfo = {
			inventory = {},
			equipped = {},
		}
	end

	if (ply == MySelf) then
		if ply.SH_AccAdjustLoaded then return end
		ply.SH_AccAdjustLoaded = true

		local t = util.JSONToTable(file.Read("sh_accessory_adjustments.txt", "DATA") or "") or {}
		if not istable(t) then t = {} end
		for model, adjustment in pairs(t) do
			if not isstring(model) or not istable(adjustment) then
				t[model] = nil
			elseif adjustment.cr ~= nil then
				local color = self:AdjustmentColor(color_white, adjustment)
				adjustment.cr, adjustment.cg, adjustment.cb = color.r, color.g, color.b
			end
		end
		for model, adjustment in pairs(ply.SH_AccessoryAdjust or {}) do
			t[model] = adjustment
		end
		ply.SH_AccessoryAdjust = t
	else
		ply.SH_AccessoryAdjust = ply.SH_AccessoryAdjust or {}
	end
end

local LocalToWorld = LocalToWorld
local angle_zero = Angle(0, 0, 0)
local vector_zero = Vector(0, 0, 0)
local flipped = setmetatable({}, { __mode = "k" })
local localAngles = setmetatable({}, { __mode = "k" })

local function FlippedOffset(offset)
	local lp = flipped[offset]
	if not lp or lp.x ~= offset.x or lp.y ~= -offset.y or lp.z ~= offset.z then
		lp = Vector(offset.x, -offset.y, offset.z)
		flipped[offset] = lp
	end
	return lp
end

local function AngleOffset(ang, offset)
	local newang = Angle(ang.p, ang.y, ang.r)
	newang:RotateAroundAxis(newang:Up(), offset.y)
	newang:RotateAroundAxis(newang:Right(), offset.p)
	newang:RotateAroundAxis(newang:Forward(), offset.r)
	return newang
end

local function LocalOffsetAngle(offset)
	local la = localAngles[offset]
	if not la or la.p ~= offset.p or la.y ~= offset.y or la.r ~= offset.r then
		la = { p = offset.p, y = offset.y, r = offset.r, a = AngleOffset(angle_zero, offset) }
		localAngles[offset] = la
	end
	return la.a
end

local function Offset(pos, ang, posOffset, angOffset)
	return LocalToWorld(posOffset and FlippedOffset(posOffset) or vector_zero, angOffset and LocalOffsetAngle(angOffset) or angle_zero, pos, ang)
end

local MAX_RENDER_DISTANCE = 2000
local MAX_RENDER_DISTANCE_SQR = MAX_RENDER_DISTANCE * MAX_RENDER_DISTANCE
local CHECK_INTERVAL = 3

local renderCheckCache = {}
local cacheCleanupTime = 0
local boneIds = {}
local boneSlots = {}
local boneStamp = 0

local RealTime = RealTime
local MODEL_RECHECK = 0.5
local plyModels = setmetatable({}, { __mode = "k" })
local plySteamIDs = setmetatable({}, { __mode = "k" })

local function PlayerModelCache(ply)
    local now = RealTime()
    local c = plyModels[ply]
    if c and now < c.t then return c end
    local m = ply:GetModel() or ""
    if not c then
        c = { m = m, bones = {}, offs = {} }
        plyModels[ply] = c
    elseif c.m ~= m then
        c.m, c.bones, c.offs = m, {}, {}
    end
    c.t = now + MODEL_RECHECK
    return c
end

local function PlayerSteamID(ply)
    local sid = plySteamIDs[ply]
    if sid then return sid end
    sid = ply:SteamID()
    if sid and sid ~= "" and sid ~= "NULL" and sid ~= "STEAM_ID_PENDING" then
        plySteamIDs[ply] = sid
    end
    return sid
end

local function IsWithinRenderDistance(ply, target)
    if not IsValid(ply) or not IsValid(target) then
        return false
    end

    local now = CurTime()
    local cache = renderCheckCache[target]
    if not cache then
        cache = { lastCheck = 0, isWithinDistance = false }
        renderCheckCache[target] = cache
    end

    if now - cache.lastCheck >= CHECK_INTERVAL then
        cache.lastCheck = now
        cache.isWithinDistance = VecDistToSqr(EntGetPos(ply), EntGetPos(target)) <= MAX_RENDER_DISTANCE_SQR
    end

    return cache.isWithinDistance
end

function SH_ACC:DrawAccessories(target, ply, distChecked)
    if not distChecked and not IsWithinRenderDistance(MySelf, target) then
        return
    end

    if not ply.SH_Accessories then
        SH_ACC:PlayerReady(ply)
    end

    if ply ~= MySelf then
        local sid = PlayerSteamID(ply)
        if sid then
            local ver = SH_ACC.RemoteVersion[sid] or 0
            if ply.SH_AccAppliedVersion ~= ver then
                ply.SH_AccAppliedVersion = ver

                ply:SH_RemoveAllAccessories()
                ply.SH_AccessoryInfo.equipped = {}

                for id in pairs(SH_ACC.RemoteEquips[sid] or {}) do
                    ply:SH_AddAccessory(id)
                    ply.SH_AccessoryInfo.equipped[id] = true
                end

                for _, adj in pairs(SH_ACC.RemoteAdjust[sid] or {}) do
                    adj.s = nil
                end
            end

            if SH_ACC.RemoteAdjust[sid] then
                ply.SH_AccessoryAdjust = SH_ACC.RemoteAdjust[sid]
            end
        end
    end

    local n = team_GetName(ply:Team())

    boneStamp = boneStamp + 1
    local precache, offs, modelKey
    if target == ply then
        local c = PlayerModelCache(target)
        precache, offs = c.bones, c.offs
        modelKey = c.m:lower()
    else
        local mdlName = target:GetModel() or ""
        modelKey = mdlName:lower()
        precache = boneIds[mdlName]
        if not precache then
            precache = {}
            boneIds[mdlName] = precache
        end
    end
    local previewmodel

    for id, cs in pairs(ply.SH_Accessories) do
        if ply == MySelf and IsValid(_SH_ACC_BUYMENU) and _SH_ACC_BUYMENU.m_Previewing then
            previewmodel = _SH_ACC_BUYMENU.m_PreviewModel

            local band = bit_band(_SH_ACC_BUYMENU.m_Previewing[2], cs.m_iOccupiedSlots)
            if band > 0 and previewmodel ~= cs then
                continue
            end
        end

        if not IsValid(cs) then
            ply:SH_RemoveAccessory(id)
            continue
        end

        if previewmodel ~= cs then
            if cs.m_JobNames and not cs.m_JobNames[n] then
                continue
            end

            if cs.m_JobNamesExclude and cs.m_JobNamesExclude[n] then
                continue
            end
        end

        if cs.m_bAwaitingContent then
            continue
        end

        local offset = cs.m_Offset
        if not offset then
            continue
        end

        if offset.scale then
            local fits = self.Offsets[cs.m_sModel]
            offset = fits and (fits[modelKey] or fits.default) or offset
            if cs.m_LastFitScale ~= offset.scale then
                cs:SetModelScale(offset.scale, 0)
                cs.m_LastFitScale = offset.scale
            end
            if offset.sling ~= nil and cs.m_LastSling ~= offset.sling then
                cs:SetBodygroup(1, offset.sling)
                cs.m_LastSling = offset.sling
            end
        end

        local boneid = precache[offset.bone]
        if boneid == nil then
            boneid = target:LookupBone(offset.bone) or false
            precache[offset.bone] = boneid
        end

        local pos, ang
        if boneid then
            local slot = boneSlots[boneid]
            if slot and slot.s == boneStamp then
                pos, ang = slot.p, slot.a
            else
                local mat = target:GetBoneMatrix(boneid)
                if not mat then
                    continue
                end

                pos, ang = MatGetTranslation(mat), MatGetAngles(mat)

                local offset2
                if offs then
                    offset2 = offs[offset.bone]
                    if offset2 == nil then
                        offset2 = self:GetModelOffset(offset.bone, target) or false
                        offs[offset.bone] = offset2
                    end
                else
                    offset2 = self:GetModelOffset(offset.bone, target)
                end
                if offset2 and (offset2.pos or offset2.ang) then
                    pos, ang = Offset(pos, ang, offset2.pos, offset2.ang)
                end

                if not slot then
                    slot = {}
                    boneSlots[boneid] = slot
                end
                slot.s, slot.p, slot.a = boneStamp, pos, ang
            end
        else
            if not self.DisplayWithEmptyBone then
                continue
            end

            pos = EntGetPos(target)
            ang = Angle(0, 0, 0)
        end

        local newpos, newang = Offset(pos, ang, offset.pos, offset.ang)

        local adjust = ply.SH_AccessoryAdjust and ply.SH_AccessoryAdjust[cs.m_sModel]
        if adjust then

            if not adjust.p and (adjust.px or adjust.py or adjust.pz) then
                adjust.p = Vector(adjust.px or 0, adjust.py or 0, adjust.pz or 0)
            end

            if not adjust.a and (adjust.ax or adjust.ay or adjust.az) then
                adjust.a = Angle(adjust.ax or 0, adjust.ay or 0, adjust.az or 0)
            end

            if not adjust.s and (adjust.sx or adjust.sy or adjust.sz) then
                local mat = Matrix()
                mat:Scale(Vector(adjust.sx or 1, adjust.sy or 1, adjust.sz or 1))
                adjust.s = mat

                cs:EnableMatrix("RenderMultiply", mat)
            end

            if adjust.p or adjust.a then
                newpos, newang = Offset(newpos, newang, adjust.p, adjust.a)
            end

            cs.m_bAppliedAdjustments = true
        else
            if cs.m_bAppliedAdjustments then
                cs.m_bAppliedAdjustments = nil
                cs:DisableMatrix("RenderMultiply")
            end
        end

        local baseColor = cs.m_OriginalColor or color_white
        local tint = adjust and adjust.cr ~= nil and self:AdjustmentColor(color_white, adjust)
        cs:SetColor(tint or baseColor)

        cs:SetPos(newpos)
        cs:SetAngles(newang)
        cs:SetRenderOrigin(newpos)
        cs:SetRenderAngles(newang)

        cs:SetupBones()
        if tint then
            local r, g, b = render.GetColorModulation()
            render.SetColorModulation(tint.r / 255, tint.g / 255, tint.b / 255)
            cs:DrawModel()
            render.SetColorModulation(r, g, b)
        else
            cs:DrawModel()
        end
        hook.Run("SH_ACC.PostDrawAccessory", target, ply, id, cs)
    end
end
hook.Remove("PostDrawTranslucentRenderables", "SH_ACC.PostDrawTranslucentRenderables")

hook.Add("PostPlayerDraw", "SH_ACC.PostPlayerDraw", function(ply, flags)
	if (flags == 0) then
		return end

	if (halo.RenderedEntity() == ply and ply:isCP()) then
		return end

	if (!MYSELFVALID or !ply:Alive()) then
		return end

	if (ply == MySelf) and (IsValid(_SH_ACC_BUYMENU) or IsValid(_SH_ACC_EDITOR)) then
		return end

	if (ply ~= MySelf) then
		local dist = SH_ACC.RenderDistance
		if (dist > 0) then

			local curFrame = FrameNumber()
			if curFrame ~= cachedLocalPlayerPosFrame then
				cachedLocalPlayerPosFrame = curFrame
				cachedLocalPlayerPos = EntGetPos(MySelf)
			end
			if cachedLocalPlayerPos and VecDistToSqr(cachedLocalPlayerPos, EntGetPos(ply)) >= dist * dist then
				return end
		end
	end

	SH_ACC:DrawAccessories(ply, ply, true)
end)

gameevent.Listen("player_disconnect")

hook.Add("player_disconnect", "SH_ACC.player_disconnect", function(data)
	SH_ACC.RemoteEquips[data.networkid] = nil
	SH_ACC.RemoteAdjust[data.networkid] = nil
	SH_ACC.RemoteVersion[data.networkid] = nil

	local owned = SH_ACC._ByOwner and SH_ACC._ByOwner[data.networkid]
	if owned then
		for ent in pairs(owned) do
			if IsValid(ent) then
				SafeRemoveEntity(ent)
			end
		end
		SH_ACC._ByOwner[data.networkid] = nil
	end

	local toRemove = {}
	for ent in pairs(renderCheckCache) do
		if not IsValid(ent) then
			toRemove[#toRemove + 1] = ent
		end
	end
	for i = 1, #toRemove do
		renderCheckCache[toRemove[i]] = nil
	end
end)

net.Receive("SH_ACC_MENU", function()
	local inv = {}
	for i = 1, net.ReadUInt(32) do
		inv[net.ReadString()] = true
	end

	local svmdl = net.ReadString()

	MySelf.m_sServerModel = svmdl
	MySelf.SH_AccessoryInfo.inventory = inv

	SH_ACC:ShowBuyMenu()
end)

net.Receive("SH_ACC_INV", function()
	local inv = {}
	for i = 1, net.ReadUInt(32) do
		inv[net.ReadString()] = true
	end

	MySelf.SH_AccessoryInfo.inventory = inv
end)

local function IsLocalSteamID(sid)
	return MYSELFVALID and MySelf:SteamID() == sid
end

net.Receive("SH_ACC_EQUIP", function()
	local sid = net.ReadString()
	local id = net.ReadString()
	local eq = net.ReadBool()

	if (sid == "") then
		return end

	local equips = SH_ACC.RemoteEquips[sid] or {}
	equips[id] = eq and true or nil
	SH_ACC.RemoteEquips[sid] = equips
	SH_ACC.RemoteVersion[sid] = (SH_ACC.RemoteVersion[sid] or 0) + 1

	if (IsLocalSteamID(sid)) then
		SH_ACC:PlayerReady(MySelf)

		if (eq) then
			MySelf:SH_AddAccessory(id)
		else
			MySelf:SH_RemoveAccessory(id)
		end
		MySelf.SH_AccessoryInfo.equipped[id] = eq and true or nil

		if (IsValid(_SH_ACC_BUYMENU)) then
			_SH_ACC_BUYMENU.m_Contents:RefreshOverview(true)
		end
	end
end)

net.Receive("SH_ACC_EQUIPS", function()
	local sid = net.ReadString()

	local eqs = {}
	for i = 1, net.ReadUInt(16) do
		eqs[i] = net.ReadString()
	end

	if (sid == "") then
		return end

	local equips = {}
	for _, id in ipairs (eqs) do
		equips[id] = true
	end
	SH_ACC.RemoteEquips[sid] = equips
	SH_ACC.RemoteVersion[sid] = (SH_ACC.RemoteVersion[sid] or 0) + 1

	if (IsLocalSteamID(sid)) then
		SH_ACC:PlayerReady(MySelf)

		MySelf:SH_RemoveAllAccessories()
		MySelf.SH_AccessoryInfo.equipped = {}

		for _, id in ipairs (eqs) do
			MySelf:SH_AddAccessory(id)
			MySelf.SH_AccessoryInfo.equipped[id] = true
		end

		if (IsValid(_SH_ACC_BUYMENU)) then
			_SH_ACC_BUYMENU.m_Contents:RefreshOverview(true)
		end
	end
end)

net.Receive("SH_ACC_ADJUST", function()
	local sid = net.ReadString()
	local mdl = net.ReadString()
	local tosend = net.ReadUInt(8)

	local tbl = {}
	if (bit.band(tosend, 1) > 0) then
		local pos = net.ReadVector()
		tbl.px = pos.x
		tbl.py = pos.y
		tbl.pz = pos.z
	end

	if (bit.band(tosend, 2) > 0) then
		local ang = net.ReadAngle()
		tbl.ax = ang.x
		tbl.ay = ang.y
		tbl.az = ang.z
	end

	if (bit.band(tosend, 4) > 0) then
		local siz = net.ReadVector()
		tbl.sx = siz.x
		tbl.sy = siz.y
		tbl.sz = siz.z
	end

	if bit.band(tosend, 8) > 0 then
		tbl.cr, tbl.cg, tbl.cb = net.ReadUInt(8), net.ReadUInt(8), net.ReadUInt(8)
	end

	if (sid == "") then
		return end

	local adjust = SH_ACC.RemoteAdjust[sid] or {}
	adjust[mdl] = tbl
	SH_ACC.RemoteAdjust[sid] = adjust
end)

net.Receive("SH_ACC_ADJUST_RESET", function()
	local sid = net.ReadString()
	local mdl = net.ReadString()

	local adjust = SH_ACC.RemoteAdjust[sid]
	if (adjust) then
		adjust[mdl] = nil
	end
end)

