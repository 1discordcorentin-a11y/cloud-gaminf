-- oink.industries
-- lua source: addons/mutiny/lua/entities/elite_gun_shelf/shared.lua

ENT.Type = "anim"
ENT.Base = "base_gmodentity"
ENT.RenderGroup = RENDERGROUP_BOTH
ENT.AutomaticFrameAdvance = true
ENT.DarkRPCanLockpick = true

ENT.PrintName = "Gun Shelf"
ENT.Author = "Arion Studios - Threebow"
ENT.Spawnable = true
ENT.Category = "Elite Gun Shelves"

ENT.Anchors = {
	{
		pos = Vector(0, 0, 36),
		iconPos = {x = 0.5, y = 0.20},
		ui = {
			x = 0,
			y = 0,
			w = 1,
			h = 0.24
		},
		obb = Vector(10, 36, 10)
	},
	{
		pos = Vector(0, 0, 11.5),
		iconPos = {x = 0.5, y = 0.41},
		ui = {
			x = 0,
			y = 0.248,
			w = 1,
			h = 0.246
		},
		obb = Vector(10, 36, 10)
	},
	{
		pos = Vector(0, 0, -12),
		iconPos = {x = 0.5, y = 0.61},
		ui = {
			x = 0,
			y = 0.505,
			w = 1,
			h = 0.247
		},
		obb = Vector(10, 36, 10)
	},
	{
		pos = Vector(0, 0, -36.5),
		iconPos = {x = 0.5, y = 0.8},
		ui = {
			x = 0,
			y = 0.759,
			w = 1,
			h = 0.242
		},
		obb = Vector(10, 36, 10)
	}
}

ENT.TransactionTypes = {
	PURCHASE = "purchase",
	WITHDRAWAL = "withdrawal",
	ROBBERY = "robbery"
}

ENT.Upgrades = {"SmartAlert", "Alarm", "ReinforcedLock", "DyePacks"}

function ENT:GetSellableWeapons(ply)

	EliteShelves.CachedShipments = EliteShelves.CachedShipments || table.Copy(CustomShipments)

	return Threebow.Filter(EliteShelves.CachedShipments, function(v, k)

		if(EliteShelves.Config.RestrictedWeapons[v.entity]) then return false end

		if(ply && v.allowed && !(EliteShelves.IsAdmin(ply) && (Either(EliteShelves.Config.RestrictAdminJob, self:GetPermShelf(), true)))) then
			if(istable(v.allowed)) then
				if(istable(v.allowed) && !table.HasValue(v.allowed, ply:Team())) then return false end
			else
				if(ply:Team() != v.allowed) then return false end
			end
		end

		if(!EliteShelves.Config.AllowCustomChecks && v.customCheck) then return false end

		v.minPrice = EliteShelves.GetMinPrice(v)
		return Either(EliteShelves.Config.UseShipments, !v.noship, v.amount == 1 || v.separate || v.noship)
	end)
end

function ENT:FindWeapon(class)

	self.WepCache = self.WepCache || {}
	if(self.WepCache[class]) then return self.WepCache[class] end

	local wep = Threebow.Find(self:GetSellableWeapons(), function(v) return v.entity == class end)
	self.WepCache[class] = wep
	return wep
end

function ENT:IsHovering(ply, anchor)
	if(!self:GetOpen()) then return false end
	return tobool(util.IntersectRayWithOBB(ply:EyePos(), ply:GetAimVector()*150, self:LocalToWorld(anchor.pos), self:GetAngles(), -anchor.obb, anchor.obb))
end

local upgradeSuffix = "Upgrade"

function ENT:SetupDataTables()
	self:NetworkVar("Entity", 0, "owning_ent")

	self:NetworkVar("Int", 0, "Balance")
	self:NetworkVar("Int", 1, "ItemsSold")
	self:NetworkVar("Int", 2, "Profit")

	self:NetworkVar("Bool", 0, "PermShelf")
	self:NetworkVar("Bool", 1, "Open")

	for k, name in ipairs(self.Upgrades) do
		self:NetworkVar("Bool", 1 + k, name..upgradeSuffix)
	end
end

function ENT:HasUpgrade(name)
	return self["Get"..name..upgradeSuffix](self)
end

function ENT:SetUpgrade(name, bool)
	self["Set"..name..upgradeSuffix](self, bool)
end

function ENT:CanUse(ply)
	if(self:GetPermShelf()) then
		return EliteShelves.IsAdmin(ply)
	else
		return tobool(self:GetOwners()[ply])
	end
end

function ENT:GetOwners()
	local tbl = self.Owners || {}
	tbl[self:Getowning_ent()] = true

	for ply, _ in pairs(tbl) do
		if(isentity(ply) && !IsValid(ply)) then tbl[ply] = nil end
	end

	return tbl
end

function ENT:GetWeapons()
	return self.Weapons || {}
end
