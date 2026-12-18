-- oink.industries
-- lua source: addons/mutiny/lua/ldt_radio/shared/sh_utils.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

LDT_Radio.Radios = {}

LDT_Radio.Fetch = function(url, onSuccess, onError)
	http.Fetch(url, onSuccess, onError or function(err)
		print("[LDT_Radio] HTTP Error: " .. tostring(err))
	end, {})
end

timer.Simple(0, function()
    LDT_Radio.Fetch(LDT_Radio.Config.RadiosURL, function(body)
        local data = util.JSONToTable(body)
        if data then
            LDT_Radio.Radios = data
            print("[LDT_Radio] Loaded " .. table.Count(data) .. " radio countries")
        else
            print("[LDT_Radio] Failed to parse radio data")
            LDT_Radio.Radios = {}
        end
    end, function(err)
        print("[LDT_Radio] Failed to fetch radios: " .. tostring(err))
        LDT_Radio.Radios = {}
    end)
end)

function LDT_Radio.GetPlayerGroup(ply)
    if SG then
        return ply:GetSecondaryUserGroup() or ply:GetUserGroup()
    else
        return ply:GetUserGroup()
    end
end

function LDT_Radio.SetOwner(ent, ply)
	if IsValid(ply) then
		ent:SetRadioOwner(ply)

		if CPPI then
			ent:CPPISetOwner(ply)
		end
	else
		ent:SetRadioOwner(game.GetWorld())
	end
end

function LDT_Radio.GetOwner(ent)
	if IsValid(ent) then
		local ply = ent:GetRadioOwner()

		if IsValid(ply) then
			return ply
		else
			return false
		end
	else
		return false
	end
end

function LDT_Radio.GetLanguange(id)
    return LDT_Radio.Language[LDT_Radio.Config.Language][id]
end

LDT_Radio.VehicleChairs = {
    ["Seat_Airboat"] = true,
    ["Chair_Office2"] = true,
    ["Chair_Plastic"] = true,
    ["Seat_Jeep"] = true,
    ["Chair_Office1"] = true,
    ["Chair_Wood"] = true,
    ["prop_vehicle_prisoner_pod"] = true,
}

function LDT_Radio.GetVehicle(ent)
    if not IsValid(ent) then return end

    local vehc = ent:GetParent()
    ent = (IsValid(vehc) and vehc or ent)
    if LDT_Radio.VehicleChairs[ent:GetClass()] or not ent:IsVehicle() and ent:GetClass() != "gmod_sent_vehicle_fphysics_base" and not ent.isWacAircraft and not ent.LFS then return end
    return ent
end

function LDT_Radio.GetDriver(ent)
    if ent.isWacAircraft then
        return ent.seats[1]:GetDriver()
    else
        return ent:GetDriver()
    end
end
