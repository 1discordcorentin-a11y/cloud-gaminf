-- oink.industries
-- lua source: addons/mutiny/lua/zclib/cache/sh_metamethods.lua
zclib = zclib or {}
zclib.meta = zclib.meta or {}

local EntMeta = FindMetaTable("Entity")
local PlyMeta = FindMetaTable("Player")
local VecMeta = FindMetaTable("Vector")
local AngMeta = FindMetaTable("Angle")

zclib.meta.IsValid = IsValid
zclib.meta.CurTime = CurTime
zclib.meta.FrameNumber = FrameNumber
zclib.meta.pairs = pairs
zclib.meta.ipairs = ipairs

zclib.meta.EntGetPos = EntMeta.GetPos
zclib.meta.EntGetAngles = EntMeta.GetAngles
zclib.meta.EntGetClass = EntMeta.GetClass
zclib.meta.EntGetVelocity = EntMeta.GetVelocity
zclib.meta.EntGetModel = EntMeta.GetModel
zclib.meta.EntHealth = EntMeta.Health
zclib.meta.EntAlive = EntMeta.Alive
zclib.meta.EntGetOwner = EntMeta.GetOwner
zclib.meta.EntEntIndex = EntMeta.EntIndex
zclib.meta.EntGetNWInt = EntMeta.GetNWInt
zclib.meta.EntGetNWFloat = EntMeta.GetNWFloat
zclib.meta.EntGetNWString = EntMeta.GetNWString
zclib.meta.EntGetNWBool = EntMeta.GetNWBool
zclib.meta.EntWorldToLocal = EntMeta.WorldToLocal
zclib.meta.EntLocalToWorld = EntMeta.LocalToWorld
zclib.meta.EntEyePos = EntMeta.EyePos
zclib.meta.EntGetForward = EntMeta.GetForward
zclib.meta.EntGetRight = EntMeta.GetRight
zclib.meta.EntGetUp = EntMeta.GetUp

zclib.meta.PlyGetPos = EntMeta.GetPos
zclib.meta.PlyGetEyeTrace = PlyMeta.GetEyeTrace
zclib.meta.PlyGetAngles = EntMeta.GetAngles
zclib.meta.EntEyeAngles = EntMeta.EyeAngles
zclib.meta.PlyAlive = EntMeta.Alive
zclib.meta.PlyHealth = EntMeta.Health
zclib.meta.PlyArmor = PlyMeta.Armor
zclib.meta.PlyIsPlayer = EntMeta.IsPlayer
zclib.meta.PlyTeam = PlyMeta.Team
zclib.meta.PlySteamID = PlyMeta.SteamID
zclib.meta.PlySteamID64 = PlyMeta.SteamID64
zclib.meta.PlyGetActiveWeapon = PlyMeta.GetActiveWeapon
zclib.meta.PlyHasWeapon = PlyMeta.HasWeapon
zclib.meta.PlyGetUserGroup = PlyMeta.GetUserGroup
zclib.meta.PlyGetFOV = PlyMeta.GetFOV
zclib.meta.PlyInVehicle = PlyMeta.InVehicle
zclib.meta.PlyGetVehicle = PlyMeta.GetVehicle
zclib.meta.PlyIsSpeaking = PlyMeta.IsSpeaking
zclib.meta.PlyIsTyping = PlyMeta.IsTyping
zclib.meta.PlyNick = PlyMeta.Nick
zclib.meta.PlyName = PlyMeta.Name

zclib.meta.VecDistToSqr = VecMeta.DistToSqr
zclib.meta.VecDistance = VecMeta.Distance
zclib.meta.VecLength = VecMeta.Length
zclib.meta.VecLengthSqr = VecMeta.LengthSqr
zclib.meta.VecNormalize = VecMeta.Normalize
zclib.meta.VecDot = VecMeta.Dot

zclib.meta.AngForward = AngMeta.Forward
zclib.meta.AngRight = AngMeta.Right
zclib.meta.AngUp = AngMeta.Up

if CLIENT then
    timer.Simple(1, function()
        local nilMethods = {}
        for k, v in pairs(zclib.meta) do
            if v == nil then
                table.insert(nilMethods, k)
            end
        end
        if #nilMethods > 0 then
            print("[ZCLIB DEBUG] NIL metamethods found: " .. table.concat(nilMethods, ", "))
        else
            print("[ZCLIB DEBUG] All metamethods OK!")
        end
    end)
end

if CLIENT then
	local cachedLP = nil
	local cachedLPPos = nil
	local cachedLPFrame = 0

	function zclib.meta.GetLP()
		local frame = FrameNumber()
		if frame ~= cachedLPFrame then
			cachedLPFrame = frame
			cachedLP = LocalPlayer()
			if zclib.meta.IsValid(cachedLP) then
				cachedLPPos = zclib.meta.PlyGetPos(cachedLP)
			end
		end
		return cachedLP
	end

	function zclib.meta.GetLPPos()
		local frame = FrameNumber()
		if frame ~= cachedLPFrame then
			cachedLPFrame = frame
			cachedLP = LocalPlayer()
			if zclib.meta.IsValid(cachedLP) then
				cachedLPPos = zclib.meta.PlyGetPos(cachedLP)
			end
		end
		return cachedLPPos
	end
end

