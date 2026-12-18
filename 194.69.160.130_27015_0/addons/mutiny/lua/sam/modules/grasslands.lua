-- oink.industries
-- lua source: addons/mutiny/lua/sam/modules/grasslands.lua
local sam, command = sam, sam.command

local LANDING = Vector(1500, -1500, 12193)
local LANDING_ANGLE = Angle(0, 135, 0)
local OFFSETS = {
	Vector(0, 0, 0), Vector(64, 0, 0), Vector(-64, 0, 0), Vector(0, 64, 0), Vector(0, -64, 0),
	Vector(64, 64, 0), Vector(-64, -64, 0), Vector(64, -64, 0), Vector(-64, 64, 0),
	Vector(128, 0, 0), Vector(-128, 0, 0), Vector(0, 128, 0), Vector(0, -128, 0),
}

local function landingSpot(ply)
	local mins, maxs = ply:GetHull()

	for i = 1, #OFFSETS do
		local pos = LANDING + OFFSETS[i]
		local tr = util.TraceHull({
			start = pos,
			endpos = pos,
			mins = mins,
			maxs = maxs,
			mask = MASK_PLAYERSOLID,
			filter = ply,
		})

		if not tr.Hit then return pos end
	end

	return LANDING
end

command.new("grasslands")
	:Aliases("grassland")
	:DisallowConsole()
	:SetPermission("grasslands", "admin")

	:SetCategory("Teleport")

	:Help("Teleport yourself to the Grasslands above the city.")

	:OnExecute(function(ply)
		if (CLIENT) then return end

		if not util.IsInWorld(LANDING) then
			return sam.player.send_message(ply, "The Grasslands are not on this map.")
		end

		local exclusive = ply:sam_get_exclusive(ply)
		if exclusive then
			return ply:sam_send_message(exclusive)
		end

		if not ply:Alive() then
			ply:Spawn()
		end

		ply.sam_tele_pos, ply.sam_tele_ang = ply:GetPos(), ply:EyeAngles()

		ply:ExitVehicle()
		ply:SetLocalVelocity(vector_origin)
		ply:SetPos(landingSpot(ply))
		ply:SetEyeAngles(LANDING_ANGLE)

		sam.player.send_message(ply, "You teleported to the Grasslands. Type !return to go back.")
	end)
:End()

