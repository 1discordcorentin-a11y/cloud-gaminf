-- oink.industries
-- lua source: addons/mutiny/lua/shelves/sh_init.lua

function EliteShelves.GetMinPrice(ship)

	return EliteShelves.Config.UseShipments && math.ceil(ship.price / ship.amount) || ship.pricesep
end

function EliteShelves.IsAdmin(ply)
	if(EliteShelves.Config.Admins[ply:GetUserGroup()]) then return true end
	if(EliteShelves.Config.Admins[ply:SteamID()]) then return true end
	if(EliteShelves.Config.Admins[ply:SteamID64()]) then return true end
	return false
end

hook.Add("canLockpick", "EliteShelves", function(ply, ent, tr)
	if(EliteShelves.Config.AllowLockpicking && ent:GetClass() == "elite_gun_shelf" && !ent:CanUse(ply) && !ent:GetPermShelf()) then
		return true
	end
end)
