-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_world/map/cl_blips.lua
MutinyMap.Blips = MutinyMap.Blips or {}

local Blips = MutinyMap.Blips
local config = MutinyMap.Config

local mathMin = math.min

local snapshot = {}
local social = {}
local property = {}
local hidden = {}
local doorPos = {}
local drawnFrame = {}

local zoneCache = {}
local zoneCacheAt = 0

local colorAlly = Color(34, 197, 94)
local colorEnemy = Color(244, 67, 54)

local cookieName = "mutiny_map_hidden_cats"

for cat in string.gmatch(cookie.GetString(cookieName, ""), "[^,]+") do
	hidden[cat] = true
end

function Blips.CatVisible(cat)
	if not isstring(cat) then return true end
	return hidden[cat] ~= true
end

function Blips.SetCatVisible(cat, visible)
	if not isstring(cat) then return end

	hidden[cat] = (not visible) and true or nil

	local keys = {}
	for k in pairs(hidden) do
		keys[#keys + 1] = k
	end

	cookie.Set(cookieName, table.concat(keys, ","))
end

net.Receive("MutinyMap.Blips", function()
	local len = net.ReadUInt(32)
	if len <= 0 or len > 2097152 then return end

	local raw = util.Decompress(net.ReadData(len))
	if not raw then return end

	local list = util.JSONToTable(raw)
	if not istable(list) then return end

	local out = {}

	for i = 1, #list do
		local e = list[i]
		if istable(e) then
			local x = tonumber(e.x)
			local y = tonumber(e.y)
			if x and y and x > -30000 and y > -30000 then
				out[#out + 1] = {
					x = x,
					y = y,
					z = tonumber(e.z) or 0,
					icon = isstring(e.i) and e.i or "map_pin_small",
					label = isstring(e.l) and e.l or "Unknown",
					cat = isstring(e.k) and e.k or "misc",
					kind = "static",
					priority = tonumber(e.p) or 5,
					class = isstring(e.c) and e.c or nil,
				}
			end
		end
	end

	snapshot = out
end)

net.Receive("MutinyMap.Social", function()
	local count = net.ReadUInt(8)
	local now = CurTime()

	for i = 1, count do
		local idx = net.ReadUInt(13)
		local gang = net.ReadBool()
		local x = net.ReadInt(16) * 4
		local y = net.ReadInt(16) * 4
		local z = net.ReadInt(16) * 4

		if x > -30000 and y > -30000 then
			local entry = social[idx]
			if not entry then
				entry = { x = x, y = y, z = z }
				social[idx] = entry
			end

			entry.tx = x
			entry.ty = y
			entry.tz = z
			entry.kind = gang and "gang" or "party"
			entry.icon = gang and "map_gang" or "map_party"
			entry.color = gang and config.GangColor or config.PartyColor
			entry.cat = "social"
			entry.priority = 8
			entry.expire = now + 3

			local e = Entity(idx)
			if IsValid(e) and isfunction(e.Nick) then
				entry.label = e:Nick()
			elseif not entry.label then
				entry.label = gang and "Gang Member" or "Party Member"
			end
		end
	end
end)

hook.Add("Think", "MutinyMap.SocialLerp", function()
	local f = mathMin(FrameTime() * 6, 1)
	local now = CurTime()

	for idx, e in pairs(social) do
		if (e.expire or 0) < now then
			social[idx] = nil
		else
			e.x = e.x + (e.tx - e.x) * f
			e.y = e.y + (e.ty - e.y) * f
			e.z = e.z + (e.tz - e.z) * f
		end
	end
end)

local sentReady = false

hook.Add("InitPostEntity", "MutinyMap.BlipsReady", function()
	timer.Simple(2, function()
		if sentReady then return end
		sentReady = true
		net.Start("MutinyMap.Ready")
		net.SendToServer()
	end)
end)

timer.Create("MutinyMap.PropertyScan", 5, 0, function()
	local lp = LocalPlayer()
	if not IsValid(lp) then return end
	if not istable(DarkRP) or not istable(DarkRP.doorData) then return end

	local uid = lp:UserID()
	local positions = {}

	for idx, data in pairs(DarkRP.doorData) do
		if istable(data) then
			local owned = data.owner == uid

			if not owned and istable(data.extraOwners) and data.extraOwners[uid] then
				owned = true
			end

			if owned then
				local ent = Entity(idx)
				if IsValid(ent) then
					local cached = doorPos[idx]
					local pos = ent:GetPos()
					if pos.x > -30000 and pos.y > -30000 then
						if not cached then
							cached = {}
							doorPos[idx] = cached
						end
						cached.x = pos.x
						cached.y = pos.y
						cached.z = pos.z
					end

					if cached then
						positions[#positions + 1] = cached
					end
				end
			end
		end
	end

	local clusters = {}

	for i = 1, #positions do
		local p = positions[i]
		local placed = false

		for j = 1, #clusters do
			local c = clusters[j]
			local dx = p.x - c.ax
			local dy = p.y - c.ay
			if dx * dx + dy * dy < 176400 then
				c.sx = c.sx + p.x
				c.sy = c.sy + p.y
				c.sz = c.sz + p.z
				c.n = c.n + 1
				placed = true
				break
			end
		end

		if not placed then
			clusters[#clusters + 1] = { ax = p.x, ay = p.y, sx = p.x, sy = p.y, sz = p.z, n = 1 }
		end
	end

	local out = {}

	for j = 1, #clusters do
		local c = clusters[j]
		out[#out + 1] = {
			x = c.sx / c.n,
			y = c.sy / c.n,
			z = c.sz / c.n,
			icon = "map_property",
			label = c.n > 1 and ("Property (" .. c.n .. ")") or "Property",
			cat = "social",
			kind = "property",
			color = config.PropertyColor,
			priority = 7,
		}
	end

	property = out
end)

local liveBlip = {
	x = 0,
	y = 0,
	z = 0,
	icon = "map_party",
	label = "",
	cat = "social",
	kind = "party",
	priority = 9,
}

function Blips.Iterate(fn)
	if not isfunction(fn) then return end

	for i = 1, #snapshot do
		fn(snapshot[i])
	end

	for i = 1, #property do
		fn(property[i])
	end

	local frame = FrameNumber()
	local lp = LocalPlayer()

	if IsValid(lp) then
		local pid
		if isfunction(lp.GetPartyID) then
			pid = lp:GetPartyID()
		end
		if pid == 0 then pid = nil end

		local gid = 0
		if isfunction(lp.GetGangID) then
			gid = lp:GetGangID() or 0
		end

		if pid ~= nil or gid > 0 then
			for _, ply in player.Iterator() do
				if ply ~= lp and IsValid(ply) and not ply:IsDormant() and ply:Alive() then
					local isParty = pid ~= nil and isfunction(ply.GetPartyID) and ply:GetPartyID() == pid
					local isGang = false

					if not isParty and gid > 0 and isfunction(ply.GetGangID) and ply:GetGangID() == gid then
						isGang = true
					end

					if isParty or isGang then
						local pos = ply:GetPos()
						if pos.x > -30000 and pos.y > -30000 then
							drawnFrame[ply:EntIndex()] = frame

							liveBlip.x = pos.x
							liveBlip.y = pos.y
							liveBlip.z = pos.z
							liveBlip.kind = isParty and "party" or "gang"
							liveBlip.icon = isParty and "map_party" or "map_gang"
							liveBlip.color = isParty and config.PartyColor or config.GangColor
							liveBlip.label = ply:Nick()

							fn(liveBlip)
						end
					end
				end
			end
		end
	end

	for idx, e in pairs(social) do
		if drawnFrame[idx] ~= frame then
			fn(e)
		end
	end
end

function Blips.Zones()
	local now = RealTime()
	if now < zoneCacheAt then return zoneCache end
	zoneCacheAt = now + 2

	local out = {}

	if istable(GANGTURF) and isfunction(GANGTURF.GetMapTerritories) then
		local ok, territories = pcall(GANGTURF.GetMapTerritories, GANGTURF)
		if ok and istable(territories) then
			local gid = 0
			local lp = LocalPlayer()
			if IsValid(lp) and isfunction(lp.GetGangID) then
				gid = lp:GetGangID() or 0
			end

			local owners = istable(GANGTURF.TerritoryOwners) and GANGTURF.TerritoryOwners or nil

			for _, t in pairs(territories) do
				local owner = istable(t) and istable(t.points) and owners and owners[t.id] or nil
				if owner == 0 then owner = nil end

				if owner then
					local ownerName

					if isfunction(GANGTURF.GetCachedGangName) then
						local okn, name = pcall(GANGTURF.GetCachedGangName, GANGTURF, owner)
						if okn and isstring(name) then
							ownerName = name
						end
					end

					out[#out + 1] = {
						kind = "turf",
						id = t.id,
						name = isstring(t.name) and t.name or "Territory",
						pos = t.pos,
						points = t.points,
						minZ = tonumber(t.minZ),
						maxZ = tonumber(t.maxZ),
						owner = owner,
						ownerName = ownerName,
						color = (gid > 0 and owner == gid) and colorAlly or colorEnemy,
					}
				end
			end
		end
	end

	zoneCache = out

	return zoneCache
end

