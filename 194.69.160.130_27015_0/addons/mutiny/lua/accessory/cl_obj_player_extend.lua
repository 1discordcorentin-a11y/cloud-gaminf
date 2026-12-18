-- oink.industries
-- lua source: addons/mutiny/lua/accessory/cl_obj_player_extend.lua
local meta = FindMetaTable("Player")

function meta:SH_AddAccessory(id, nopreview)
	local acc = SH_ACC:GetAccessory(id)
	if (!acc) then
		return false
	end

	self.SH_Accessories = self.SH_Accessories or {}

	if (self.SH_Accessories[id]) then
		return false
	end

	local mdl = acc.mdl:lower()
	local offset = SH_ACC:GetOffset(mdl, self)
	assert(offset, "model '" .. acc.mdl .. "' does not have a registered offset")

	local cs = ents.CreateClientProp()
	if (IsValid(cs)) then
		local sid = self:SteamID()
		cs.m_sAccOwner = sid
		SH_ACC._ByOwner = SH_ACC._ByOwner or {}
		SH_ACC._ByOwner[sid] = SH_ACC._ByOwner[sid] or {}
		SH_ACC._ByOwner[sid][cs] = true
		cs.m_iOccupiedSlots = acc.slots
		cs.m_Offset = offset
		cs.m_sModel = mdl
		cs.m_bAwaitingContent = not file.Exists(mdl, "GAME")
		cs.m_JobNames = acc.jobs or nil
		cs.m_JobNamesExclude = acc.jobsexclude or nil
		cs:SetModel(mdl)
		cs:SetNoDraw(true)
		cs:SetSkin(acc.skin)

		cs:SetMaterial(acc.material)
		cs:SetColor(acc.color)
		cs.m_OriginalColor = acc.color
		cs:SetModelScale(acc.scale, 0)
		cs:SetPredictable(false)
		cs:DrawShadow(false)
		cs:DestroyShadow()
		cs:SetMoveType(MOVETYPE_NONE)
		cs:Spawn()

		self.SH_Accessories[id] = cs
	end

	if (!nopreview and self == LocalPlayer() and self:SH_CanAdjustAccessories()) then
		self:SH_BroadcastAdjustment(mdl)
	end

	return cs
end

timer.Create("SH_ACC.AwaitingContent", 1, 0, function()
	for _, ply in ipairs(player.GetAll()) do
		local waiting
		for id, cs in pairs(ply.SH_Accessories or {}) do
			if (IsValid(cs) and cs.m_bAwaitingContent and file.Exists(cs.m_sModel, "GAME")) then
				waiting = waiting or {}
				waiting[#waiting + 1] = id
			end
		end

		for _, id in ipairs(waiting or {}) do
			ply:SH_RemoveAccessory(id)
			ply:SH_AddAccessory(id, true)
		end
	end
end)

function meta:SH_RemoveAccessory(id)
	self.SH_Accessories = self.SH_Accessories or {}

	if (!self.SH_Accessories[id]) then
		return false
	end

	SafeRemoveEntityDelayed(self.SH_Accessories[id], 0)
	self.SH_Accessories[id] = nil

	return true
end

function meta:SH_RemoveAllAccessories(id)
	if (!self.SH_Accessories) then
		return false
	end

	for id, cs in pairs (self.SH_Accessories) do
		SafeRemoveEntityDelayed(cs, 0)
	end
	self.SH_Accessories = {}

	return true
end

function meta:SH_ResetAdjustments(mdl)
	if (!self.SH_AccessoryAdjust) then
		return end

	self.SH_AccessoryAdjust[mdl] = nil
	self:SH_SaveAdjustments()

	net.Start("SH_ACC_ADJUST_RESET")
		net.WriteString(mdl)
	net.SendToServer()
end

function meta:SH_SaveAdjustments()
	if (!self.SH_AccessoryAdjust) then
		return end

	local tosave = {}

	for mdl, adj in pairs (self.SH_AccessoryAdjust) do
		tosave[mdl] = {
			px = adj.px or 0,
			py = adj.py or 0,
			pz = adj.pz or 0,
			ax = adj.ax or 0,
			ay = adj.ay or 0,
			az = adj.az or 0,
			sx = adj.sx or 1,
			sy = adj.sy or 1,
			sz = adj.sz or 1,
			cr = adj.cr, cg = adj.cg, cb = adj.cb,
		}

		local t = tosave[mdl]
		if (t.px == 0 and t.py == 0 and t.pz == 0 and t.ax == 0 and t.ay == 0 and t.az == 0 and t.sx == 1 and t.sy == 1 and t.sz == 1) then
			continue end
	end

	file.Write("sh_accessory_adjustments.txt", util.TableToJSON(tosave))
end

function meta:SH_BroadcastAdjustment(mdl)
	local adj = self.SH_AccessoryAdjust and self.SH_AccessoryAdjust[mdl]
	if (adj) then
		net.Start("SH_ACC_ADJUST")
			net.WriteString(mdl)

			net.WriteVector(Vector(adj.px or 0, adj.py or 0, adj.pz or 0))
			net.WriteAngle(Angle(adj.ax or 0, adj.ay or 0, adj.az or 0))
			net.WriteVector(Vector(adj.sx or 1, adj.sy or 1, adj.sz or 1))
			net.WriteBool(adj.cr ~= nil)
			if adj.cr ~= nil then
				net.WriteUInt(math.Clamp(math.Round(tonumber(adj.cr) or 255), 0, 255), 8)
				net.WriteUInt(math.Clamp(math.Round(tonumber(adj.cg) or 255), 0, 255), 8)
				net.WriteUInt(math.Clamp(math.Round(tonumber(adj.cb) or 255), 0, 255), 8)
			end
		net.SendToServer()
	end
end
