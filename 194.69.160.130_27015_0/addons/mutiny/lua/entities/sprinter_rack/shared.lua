-- oink.industries
-- lua source: addons/mutiny/lua/entities/sprinter_rack/shared.lua
ENT.Type = "anim"
ENT.Base = "base_gmodentity"
ENT.PrintName = "Printer Rack"
ENT.Author = "Stromic"
ENT.Category = "sPrinter"
ENT.Spawnable = true
ENT.isRack = true
ENT.sPrinter_ent = true
ENT.authorized = {}

ENT.SLOT_COUNT = 8

ENT.SLOT_NW = "sp_slot"
ENT.SLOT_SEP = "\31"

local SIDES = {[1] = -21.8, [2] = 34.3}
local HEIGHTS = {70.5, 58.56, 46.6, 34.56}
local BASE_Y = -2

ENT.SlotLayout = {}
for i = 1, ENT.SLOT_COUNT do
	local side = (i % 2 == 1) and 1 or 2
	local height = math.ceil(i / 2)
	ENT.SlotLayout[i] = {
		side = side,
		height = height,
		pos = Vector(SIDES[side], BASE_Y, HEIGHTS[height])
	}
end

function ENT:SetupDataTables()
	self:NetworkVar("Bool",0,"Power")
	self:NetworkVar("Bool",1,"Locked")
	self:NetworkVar("Entity",0,"owning_ent")
end

function ENT:SlotKey(i, field)
	return "sp_s" .. i .. "_" .. field
end

