-- oink.industries
-- lua source: addons/mutiny/lua/chifumas/core/doors.lua
if CHIFUMAS_LOADED then return end

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer

local draw_SimpleText = draw.SimpleText
local draw_DrawText = draw.DrawText
local util_TraceLine = util.TraceLine
local cam_Start3D2D = cam.Start3D2D
local cam_End3D2D = cam.End3D2D

local doorcache = {}
local trace = {}
local offset = Angle(0, 90, 90)

local doors_owned = chifumas.GetLanguage("doors_owned")
local doors_group = chifumas.GetLanguage("doors_group")
local doors_teams = chifumas.GetLanguage("doors_teams")
local doors_unowned = chifumas.GetLanguage("doors_unowned")
local doors_purchase = chifumas.GetLanguage("doors_purchase")

local c000 = Color(0, 0, 0)
local c242242242 = Color(242, 242, 242)

local groupNameCache = {}
local emptyCoOwners = {}

local alldoors = {}
local nextDoorScan = 0

timer.Create("Chifumas_DoorsRefresh", 1, 0, function()

	local client = LocalPlayer()

	if not IsValid(client) then return end

	local now = CurTime()

	if now >= nextDoorScan then
		nextDoorScan = now + 5

		local count = 0

		for k, v in ipairs(ents.GetAll()) do
			if not IsValid(v) then continue end

			local isdoor = v.chifumas_isdoor
			if isdoor == nil then
				isdoor = v:isDoor() or false
				v.chifumas_isdoor = isdoor
			end

			if not isdoor or not v:isKeysOwnable() then continue end

			count = count + 1
			alldoors[count] = v
		end

		for i = count + 1, #alldoors do
			alldoors[i] = nil
		end
	end

	local clientpos = EntGetPos(client)
	local doorcount = 0

	for k, v in ipairs(alldoors) do
		if not IsValid(v) then continue end

		local center = v.chifumas_obbcenter
		if center == nil then
			center = v:OBBCenter()
			v.chifumas_obbcenter = center
		end

		if VecDistToSqr(clientpos, v:LocalToWorld(center)) > 136900 then continue end

		doorcount = doorcount + 1
		doorcache[doorcount] = v
	end

	for i = doorcount + 1, #doorcache do
		doorcache[i] = nil
	end

end)

hook.Add("PostDrawTranslucentRenderables", "Chifumas_Doors", function(bDrawingDepth, bDrawingSkybox)
	if bDrawingDepth or bDrawingSkybox then return end
	if doorcache[1] == nil then return end

	local client = LocalPlayer()
	if not IsValid(client) then return end
	local clientPos = EntGetPos(client)
	local eyeDir = EyeVector()
	local eyeDot = EyePos():Dot(eyeDir)
	trace.start = clientPos + client:OBBCenter()
	trace.filter = client

	for k, v in ipairs(doorcache) do
		if not IsValid(v) then continue end
		if VecDistToSqr(clientPos, EntGetPos(v)) > 250000 then continue end

		local center = v.chifumas_obbcenter
		if center == nil then
			center = v:OBBCenter()
			v.chifumas_obbcenter = center
		end

		local pos = v:LocalToWorld(center)
		pos.z = pos.z + 17.5

		if pos:Dot(eyeDir) - eyeDot < -64 then continue end

		trace.endpos = pos

		local tr = util_TraceLine(trace)

		if tr.Entity ~= v then continue end
		if VecDistToSqr(pos, tr.HitPos) > 65 then continue end

		local owned = v:isKeysOwned()
		local owner = v:getDoorOwner()
		local title = v:getKeysTitle()
		local coowners = v:getKeysCoOwners() or emptyCoOwners
		local group = v:getKeysDoorGroup()
		local teams = v:getKeysDoorTeams()
		local disallowed = v:getKeysNonOwnable()

		cam_Start3D2D(tr.HitPos + tr.HitNormal, tr.HitNormal:Angle() + offset, .15)
			if owned then
				draw_SimpleText(title or doors_owned, "chifumas_40sb", 0, 0, c000, 1, 1)
				draw_SimpleText(title or doors_owned, "chifumas_40b", 0, 0, c242242242, 1, 1)

				local nick = owner:Nick()

				draw_SimpleText(nick, "chifumas_32sb", 0, 40, c000, 1, 1)
				draw_SimpleText(nick, "chifumas_32b", 0, 40, c242242242, 1, 1)

				local count = 1

				for k, v in pairs(coowners) do
					local ply = Player(k)

					if not IsValid(ply) then continue end

					local coownernick = ply:Nick()

					draw_SimpleText(coownernick, "chifumas_32sb", 0, 40 + (count * 32), c000, 1, 1)
					draw_SimpleText(coownernick, "chifumas_32b", 0, 40 + (count * 32), c242242242, 1, 1)

					count = count + 1
				end
			elseif group then
				draw_SimpleText(title or doors_group, "chifumas_40sb", 0, 0, c000, 1, 1)
				draw_SimpleText(title or doors_group, "chifumas_40b", 0, 0, c242242242, 1, 1)

				local name = groupNameCache[group]
				if not name then
					name = group:gsub(" ", "\n")
					groupNameCache[group] = name
				end

				draw_DrawText(name, "chifumas_32sb", 0, 40, c000, 1, 1)
				draw_DrawText(name, "chifumas_32b", 0, 40, c242242242, 1, 1)
			elseif teams then
				draw_SimpleText(title or doors_teams, "chifumas_40sb", 0, 0, c000, 1, 1)
				draw_SimpleText(title or doors_teams, "chifumas_40b", 0, 0, c242242242, 1, 1)

				local count = 0

				for k, v in pairs(teams) do
					if not v or not RPExtraTeams[k] then continue end

					local name = RPExtraTeams[k].name

					draw_SimpleText(name, "chifumas_32sb", 0, 40 + (count * 32), c000, 1, 1)
					draw_SimpleText(name, "chifumas_32b", 0, 40 + (count * 32), c242242242, 1, 1)

					count = count + 1
				end
			elseif not disallowed and not owned then
				draw_SimpleText(doors_unowned, "chifumas_40sb", 0, 0, c000, 1, 1)
				draw_SimpleText(doors_unowned, "chifumas_40b", 0, 0, c242242242, 1, 1)

				draw_SimpleText(doors_purchase, "chifumas_32sb", 0, 40, c000, 1, 1)
				draw_SimpleText(doors_purchase, "chifumas_32b", 0, 40, c242242242, 1, 1)
			end
		cam_End3D2D()
	end

end)
