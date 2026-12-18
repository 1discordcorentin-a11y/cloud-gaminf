-- oink.industries
-- lua source: addons/mutiny/lua/ztrashman/util/player/cl_player.lua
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

ztm = ztm or {}

local last_entcatch = -1
local near_players = {}

local trash_icon_size = 100

local wMod = ScrW() / 1920
local hMod = ScrH() / 1080

local function DrawPlayerTrash()
	local lp = LocalPlayer()
	if not IsValid(lp) or not EntAlive(lp) or not IsValid(PlyGetActiveWeapon(lp)) or EntGetClass(PlyGetActiveWeapon(lp)) ~= "ztm_trashcollector" then return end

	if CurTime() > last_entcatch then

		near_players = {}

		for k, v in pairs(ents.FindInSphere(EntGetPos(lp),500)) do

			if IsValid(v) and v:IsPlayer() and EntAlive(v) and v:GetNWInt("ztm_trash",nil) ~= nil and v:GetNWInt("ztm_trash",0) > 0 then

				table.insert(near_players,v)
			end
		end

		last_entcatch = CurTime() + 1
	end

	if near_players and table.Count(near_players) > 0 then

		for k, v in pairs(near_players) do
			if IsValid(v) and EntAlive(v) and v ~= lp then

				local pos = EntGetPos(v) + Vector(0,0,30)
				pos = pos:ToScreen()

				surface.SetDrawColor(ztm.default_colors["grey01"])
				surface.SetMaterial(ztm.default_materials["ztm_trash_icon"])
				surface.DrawTexturedRect(pos.x - ((trash_icon_size * wMod) / 2), pos.y - ((trash_icon_size * hMod) / 2), trash_icon_size * wMod, trash_icon_size * hMod)

				draw.DrawText(v:GetNWInt("ztm_trash", 0) .. ztm.config.UoW, zclib.GetFont("ztm_playertrash_font02"), pos.x, pos.y + (-10 * hMod), ztm.default_colors["black02"], TEXT_ALIGN_CENTER)
				draw.DrawText(v:GetNWInt("ztm_trash", 0) .. ztm.config.UoW, zclib.GetFont("ztm_playertrash_font01"), pos.x, pos.y + (-10 * hMod), ztm.default_colors["white01"], TEXT_ALIGN_CENTER)
			end
		end
	end
end

zclib.Hook.Add("HUDPaint", "ztm_playertrash", function()
	if ztm.config.PlayerTrash.Enabled then
		DrawPlayerTrash()
	end
end)

