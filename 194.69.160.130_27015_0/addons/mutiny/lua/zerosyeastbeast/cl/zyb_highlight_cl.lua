-- oink.industries
-- lua source: addons/mutiny/lua/zerosyeastbeast/cl/zyb_highlight_cl.lua
if (not CLIENT) then return end

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local PlyMeta = FindMetaTable("Player")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local PlyGetEyeTrace = PlyMeta.GetEyeTrace
local IsValid = IsValid
local LocalPlayer = LocalPlayer

zyb = zyb or {}
zyb.f = zyb.f or {}

local zyb_LastHighlight = -1
local zyb_Halotable = {}
local trace
local traceEnt
function zyb.f.DrawHalo_Upgrades()
	if zyb.config.UpgradeCleaning then
		if CurTime() > zyb_LastHighlight then

			zyb_Halotable = {}

			trace = PlyGetEyeTrace(LocalPlayer())
			traceEnt = trace.Entity

			if IsValid(traceEnt) and traceEnt:GetClass() == "zyb_upgrade" and traceEnt:GetNoDraw() == false and traceEnt:GetIsDirty() and zyb.f.InDistance(EntGetPos(LocalPlayer()), EntGetPos(traceEnt), 200) then
				table.insert(zyb_Halotable, traceEnt)
			end

			zyb_LastHighlight = CurTime() + 0.1
		end

		halo.Add(zyb_Halotable, HSVToColor(math.abs(math.sin(CurTime()) * 180), 1, 1), 5, 5, 5, true, true)
	end
end

hook.Add("PreDrawHalos", "zyb_AddHalos", zyb.f.DrawHalo_Upgrades)

