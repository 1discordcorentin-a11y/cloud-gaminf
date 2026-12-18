-- oink.industries
-- lua source: addons/mutiny/lua/zclib/util/sh_util.lua
zclib = zclib or {}
zclib.util = zclib.util or {}

local meta = zclib.meta
local IsValid = IsValid
local CurTime = CurTime

zclib.netdist = 1500

zclib.throw_distance = 1000

function zclib.Print(msg)
	print("[zclib] " .. msg)
end

function zclib.Notify(ply, msg, ntfType)
	if not IsValid(ply) then return end

	if SERVER then
		if DarkRP and DarkRP.notify then
			DarkRP.notify(ply, ntfType, 8, msg)
		else
			ply:ChatPrint(MutinyChat.Format("Addons", msg))
		end
	else
		zclib.vgui.Notify(msg, ntfType)
	end
end

function zclib.util.IsInsideViewCone(pos,eyepos,eyeangles,view_distance,cone_rad)
	local x = eyepos
	local dir = eyeangles:Forward()

	local cone_dist = (pos - x):Dot(dir)

	local cone_radius = (cone_dist / view_distance) * cone_rad

	local orth_distance = ((pos - x) - cone_dist * dir):Length()

	local is_point_inside_cone = (orth_distance < cone_radius)

	return is_point_inside_cone
end

if CLIENT then
	local cachedLpPos = nil
	local cachedLpPosFrame = 0
	local FrameNumber = FrameNumber
	local LocalPlayer = LocalPlayer
	local EntGetPos = FindMetaTable("Entity").GetPos

	function zclib.util.GetLocalPlayerPos()
		local frame = FrameNumber()
		if frame ~= cachedLpPosFrame then
			cachedLpPosFrame = frame
			local lp = LocalPlayer()
			if IsValid(lp) then
				cachedLpPos = EntGetPos(lp)
			end
		end
		return cachedLpPos
	end

	function zclib.util.LoopedSound(ent, soundfile, shouldplay,dist)
		local lpPos = zclib.util.GetLocalPlayerPos()
		if shouldplay and lpPos and zclib.util.InDistance(lpPos, EntGetPos(ent), dist or 500) then
			if ent.Sounds == nil then
				ent.Sounds = {}
			end

			if ent.Sounds[soundfile] == nil then
				ent.Sounds[soundfile] = CreateSound(ent, soundfile)
			end

			if ent.Sounds[soundfile]:IsPlaying() == false then
				ent.Sounds[soundfile]:Play()
				ent.Sounds[soundfile]:ChangeVolume(zclib.Convar.Get("zclib_cl_sfx_volume"), 0)
				ent.LastVolume = zclib.Convar.Get("zclib_cl_sfx_volume")
			else
				if ent.LastVolume ~= zclib.Convar.Get("zclib_cl_sfx_volume") then
					ent.LastVolume = zclib.Convar.Get("zclib_cl_sfx_volume")
					ent.Sounds[soundfile]:ChangeVolume(ent.LastVolume, 0)
				end
			end
		else
			if ent.Sounds == nil then
				ent.Sounds = {}
			end

			if ent.Sounds[soundfile] ~= nil and ent.Sounds[soundfile]:IsPlaying() == true then
				ent.Sounds[soundfile]:ChangeVolume(0, 0)
				ent.Sounds[soundfile]:Stop()
				ent.Sounds[soundfile] = nil
			end
		end
	end

	function zclib.util.ScreenPointToRay(ViewPos,filter,mask)
		local x, y = input.GetCursorPos()
		local dir = gui.ScreenToVector( x,y )

		local c_trace = zclib.util.TraceLine({
			start = ViewPos,
			endpos = ViewPos + dir:Angle():Forward() * 10000,
			filter = filter,
			mask = mask,
		}, "ScreenPointToRay")
		return c_trace
	end

	local wtr = { collisiongroup = COLLISION_GROUP_WORLD, output = {} }
	local woff = Vector(0,0,100000)
	function zclib.util.IsInWorld( pos )
		wtr.start = pos
		wtr.endpos = pos - woff
		return util.TraceLine( wtr ).HitWorld
	end
end

function zclib.util.FormatDate(date)
	local chars = string.Split( date, "/" )
	local CleanDate = chars[3] .. "/" .. chars[2] .. "/" .. chars[1] .. " - " .. chars[4]

	return CleanDate
end

function zclib.util.GetDate()
	return os.time()
end

function zclib.util.GenerateUniqueID(template)
	return string.gsub(template, "[xy]", function(c)
		local v = (c == "x") and math.random(0, 0xf) or math.random(8, 0xb)

		return tostring(string.format("%x", v))
	end) .. "a"
end

function zclib.util.UnitToMeter(unit)
	return math.Round(unit * 0.01953125) .. "m"
end

function zclib.util.StringClean(id)

	id = string.lower(id)

	local pattern = '[\\/:%*%?"<>!|]'
	id = string.gsub(id,pattern,"",99)

	id = string.Replace(id," ","_")

	return id
end

local uniqueIDs = {}
function zclib.util.StringToUniqueID(str)
	local id = uniqueIDs[str]
	if id then return id end
	local _bytes = {string.byte(str, 1, string.len(str))}
	local _seed = table.concat( _bytes,"", 1, #_bytes )
	math.randomseed( _seed )
	id = math.random(1,9999999)
	math.randomseed( os.time() + SysTime() * 1000000 + os.clock() * 1000 )
	uniqueIDs[str] = id
	return id
end

function zclib.util.FormatTime(time)
	local divid = time / 60
	local minutes = math.floor(time / 60)
	local seconds = math.Round(60 * (divid - minutes))

	local lang_m = zclib.Language["Minutes"]
	local lang_s = zclib.Language["Seconds"]

	if seconds > 0 and minutes > 0 then
		return minutes .. " " .. lang_m .. " | " .. seconds .. " " .. lang_s
	elseif seconds <= 0 and minutes > 0 then
		return minutes .. " " .. lang_m
	elseif seconds >= 0 and minutes <= 0 then
		return seconds .. " " .. lang_s
	end
end

local VecDistToSqr = FindMetaTable("Vector").DistToSqr
function zclib.util.InDistance(pos01, pos02, dist)
	return VecDistToSqr(pos01, pos02) < (dist * dist)
end

local CollisionCooldownList = {}

hook.Add("EntityRemoved", "zclib_CollisionCooldown_Prune", function(ent)
	CollisionCooldownList[ent] = nil
end)

function zclib.util.CollisionCooldown(ent)
	if zclib.Entity.GettingRemoved(ent) then return true end

	local Cooldown = CollisionCooldownList[ent]
	if Cooldown == nil then
		CollisionCooldownList[ent] = CurTime() + 0.5
		return false
	else
		if CurTime() < Cooldown then
			return true
		else
			CollisionCooldownList[ent] = CurTime() + 0.5
			return false
		end
	end
end

function zclib.util.SnapValue(snapval,val)
	val = val / snapval
	val = math.Round(val)
	val = val * snapval
	return val
end

function zclib.util.FunctionValidater(func)
	if (type(func) == "function") then return true end
	return false
end

function zclib.util.TraceLine(tracedata,identifier)
	return util.TraceLine(tracedata)
end

function zclib.util.GetRemain(HaveAmount, CapAmount, AddAmount)
	local diff = CapAmount - HaveAmount
	local add = math.Clamp(AddAmount, 0, diff)
	local remain = AddAmount - add
	return remain, add
end

function zclib.util.RandomChance(chance)
	if math.random(0, 100) < math.Clamp(chance,0,100) then
		return true
	else
		return false
	end
end

function zclib.util.GetRandomPositionInsideCircle(rad_min,rad_max,height)
	local randomAngle = math.random(360)
	local InnerCircleRadius = math.random(rad_min,rad_max)
	return Vector(math.cos(randomAngle) * InnerCircleRadius, math.sin(randomAngle) * InnerCircleRadius, height)
end

function zclib.util.CallDelayed(ent,func)
	timer.Simple(math.Rand(0.001,0.01),function()
		if IsValid(ent) and ent:IsValid() then
			pcall(func)
		end
	end)
end

