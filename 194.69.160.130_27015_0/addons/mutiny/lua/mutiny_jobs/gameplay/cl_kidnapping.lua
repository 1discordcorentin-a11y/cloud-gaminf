-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/gameplay/cl_kidnapping.lua
local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local PlyMeta = FindMetaTable("Player")
local EntGetPos = EntMeta.GetPos
local EntGetClass = EntMeta.GetClass
local VecDistToSqr = VecMeta.DistToSqr
local PlyGetEyeTrace = PlyMeta.GetEyeTrace
local IsValid = IsValid
local LocalPlayer = LocalPlayer
local CurTime = CurTime
local ScrW, ScrH = ScrW, ScrH
local math_Round = math.Round
local draw_SimpleText = draw.SimpleText
local surface_SetDrawColor = surface.SetDrawColor
local surface_DrawRect = surface.DrawRect
local draw_DrawText = draw.DrawText

local duration = CurTime()
local kidnapper = game.GetWorld()

surface.CreateFont( "KidnapFont", {
	font = "Tahoma",
	size = math.Round(38 * (ScrH() / 1080)),
	weight = 450,
} )

surface.CreateFont( "KidnapFontSmall", {
	font = "Tahoma",
	size = math.Round(28 * (ScrH() / 1080)),
	weight = 450,
} )

net.Receive("Kidnapped", function()
local v1 = net.ReadUInt( 8 ) or 0
local v2 = net.ReadEntity()

duration = CurTime() + v1
kidnapper = v2
end)

local blackColor = Color(0, 0, 0)
local whiteColor = Color(255, 255, 255)

local function DrawBlackScreen()
	local curtime = CurTime()
	if duration > curtime then
		local ss = ScrH() / 1080
		local scrw, scrh = ScrW(), ScrH()
		surface_SetDrawColor(blackColor)
		surface_DrawRect(0, 0, scrw, scrh)
		if kidnapper:IsValid() and kidnapper:IsPlayer() then
			draw_SimpleText("You have been knocked out by: "..kidnapper:Nick(), "KidnapFont", scrw / 2, scrh / 2, whiteColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		else
			draw_SimpleText("You have been knocked out by unknown forces", "KidnapFont", scrw / 2, scrh / 2, whiteColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
		draw_SimpleText("Time until you wake up: "..math_Round((duration - curtime) + 0.5), "KidnapFontSmall", scrw / 2, scrh / 2 + 40 * ss, whiteColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
end
hook.Add("HUDPaint", "kidnap_drawblackscreen", DrawBlackScreen)

local kosColor = Color(230, 30, 30)
local kosMaxDistSqr = 1500 * 1500
local kosFrame = 0
local kosPlayers = {}
local kosStamp = setmetatable({}, { __mode = "k" })
local FrameNumber = FrameNumber

hook.Add("PostPlayerDraw", "KidnapperRedGlow.Seen", function(ply)
	local frame = FrameNumber()
	if kosStamp[ply] == frame then return end
	local wep = ply:GetActiveWeapon()
	if !IsValid(wep) or EntGetClass(wep) != "weapon_kidnapper" then return end
	if kosFrame != frame then
		kosFrame = frame
		for i = #kosPlayers, 1, -1 do kosPlayers[i] = nil end
	end
	kosStamp[ply] = frame
	kosPlayers[#kosPlayers + 1] = ply
end)

hook.Add("PreDrawHalos", "KidnapperRedGlow", function()
	if kosFrame != FrameNumber() or kosPlayers[1] == nil then return end
	local lp = LocalPlayer()
	if !IsValid(lp) then return end
	local lpPos = EntGetPos(lp)
	local count = 0
	for i = 1, #kosPlayers do
		local ply = kosPlayers[i]
		if IsValid(ply) and ply:Alive() and VecDistToSqr(lpPos, EntGetPos(ply)) < kosMaxDistSqr and ply:GetColor().a == 255 then
			count = count + 1
			kosPlayers[count] = ply
		end
	end
	for i = count + 1, #kosPlayers do kosPlayers[i] = nil end
	if count > 0 then
		halo.Add(kosPlayers, kosColor, 2, 2, 1, true, false)
	end
end)

local gearColor = Color(255, 255, 255, 150)
local gearDistSqr = 200 * 200

hook.Add("HUDPaint", "DrawPlayerGearBoxes", function()
	local lp = LocalPlayer()
	local ent = PlyGetEyeTrace(lp).Entity
	if !ent:IsValid() or EntGetClass(ent) != "kidnapped_inventory" or VecDistToSqr(EntGetPos(lp), EntGetPos(ent)) > gearDistSqr then return end
	local owner = ent:GetNWEntity( "gear_owner", game.GetWorld() )
	if !owner:IsValid() then return end

	local p = ent:LocalToWorld(ent:OBBCenter()):ToScreen()
	draw_DrawText(owner:Nick().."'s gear","Trebuchet24",p.x,p.y,gearColor,1)

end)
