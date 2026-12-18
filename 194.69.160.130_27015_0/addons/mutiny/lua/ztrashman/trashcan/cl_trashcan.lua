-- oink.industries
-- lua source: addons/mutiny/lua/ztrashman/trashcan/cl_trashcan.lua
if SERVER then return end

local EntMeta = FindMetaTable("Entity")
local PlyMeta = FindMetaTable("Player")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local EntGetOwner = EntMeta.GetOwner
local EntAlive = EntMeta.Alive
local EntGetClass = EntMeta.GetClass
local VecDistToSqr = VecMeta.DistToSqr
local PlyTeam = PlyMeta.Team
local PlyGetActiveWeapon = PlyMeta.GetActiveWeapon
local IsValid = IsValid
local LocalPlayer = LocalPlayer

local last_entcatch = -1
local near_trashcans = {}

local function DrawTrashcans()
	local lp = LocalPlayer()
	if IsValid(lp) and EntAlive(lp) and IsValid(PlyGetActiveWeapon(lp)) and EntGetClass(PlyGetActiveWeapon(lp)) ~= "ztm_trashcollector" then return end

	if CurTime() > last_entcatch then
		near_trashcans = {}

		for k, v in pairs(ents.FindInSphere(EntGetPos(lp), 500)) do
			if IsValid(v) and ztm.config.TrashCans.models[v:GetModel()] and v:GetNWInt("ztm_trash", nil) ~= nil and v:GetNWInt("ztm_trash") > 0 then
				table.insert(near_trashcans, v)
			end
		end

		last_entcatch = CurTime() + 1
	end

	if near_trashcans and table.Count(near_trashcans) > 0 then
		for k, v in pairs(near_trashcans) do
			if IsValid(v) then
				ztm.HUD.DrawTrash(v:GetNWInt("ztm_trash", 0),EntGetPos(v) + Vector(0, 0, 50))
			end
		end
	end
end

zclib.Hook.Add("PostDrawOpaqueRenderables", "ztm_Trashcans", function()
	if ztm.config.TrashCans.Enabled then
		DrawTrashcans()
	end
end)

