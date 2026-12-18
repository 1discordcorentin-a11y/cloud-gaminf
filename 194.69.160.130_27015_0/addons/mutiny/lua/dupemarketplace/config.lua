-- oink.industries
-- lua source: addons/mutiny/lua/dupemarketplace/config.lua
DupeMarket.Config = {
	MaxActiveListings = 25,
	ListingTiers = {
		["user"] = 25,
		["vip"] = 40,
		["vip+"] = 50,
		["mvp"] = 60,
		["mvp+"] = 75,
		["reserve-staff"] = 75,
		["t-moderator"] = 75,
		["moderator"] = 75,
		["senior-moderator"] = 75,
		["administrator"] = 100,
		["senioradmin"] = 100,
		["headadmin"] = 150,
		["serverdirector"] = 150,
		["superadmin"] = 200,
	},
	MaxPrice = 50000000,
	MinPrice = 1000,
	MaxRentHourlyRate = 1000000,
	MaxRentHours = 168,
	MaxDupeFileSize = 16777216,
	MaxEntitiesPerDupe = 400,
	MaxConstraintsPerDupe = 1000,
	SellerCut = 0.90,
	MaxDescriptionLength = 500,
	MaxNameLength = 64,
	MaxReviewLength = 300,
	MaxReplyLength = 300,
	SpawnCooldown = 10,
	UploadCooldown = 30,
	ListingsPerPage = 60,
	MaxListingsPerPage = 120,
	MenuTitle = "Dupe Marketplace",
	ChatCommands = {
		["!dupemarket"] = true,
		["/dupemarket"] = true,
		["!dm"] = true,
		["/dm"] = true,
	},

	ApprovalRanks = {
		["administrator"] = true,
		["senioradmin"] = true,
		["headadmin"] = true,
		["superadmin"] = true,
	},
	DeletionRanks = {
		["headadmin"] = true,
		["superadmin"] = true,
	},
	RemovalRanks = {
		["administrator"] = true,
		["senioradmin"] = true,
		["headadmin"] = true,
		["superadmin"] = true,
	},
	DenialBanThreshold = 3,
	DenialBanDuration = 604800,
	ReuploadTimeoutTiers = {3600, 21600, 86400, 604800},
}

function DupeMarket:GetMaxListingsForPlayer(ply)
	local best = DupeMarket.Config.MaxActiveListings
	if not IsValid(ply) then return best end

	local tiers = DupeMarket.Config.ListingTiers
	local rank = ply.sam_getrank and ply:sam_getrank()
	if rank and tiers[rank] and tiers[rank] > best then
		best = tiers[rank]
	end
	local group = ply.GetUserGroup and ply:GetUserGroup()
	if group and tiers[group] and tiers[group] > best then
		best = tiers[group]
	end
	return best
end

function DupeMarket:CanDeleteAnyListing(ply)
	if not IsValid(ply) then return false end
	if not ply.sam_getrank then return false end
	return DupeMarket.Config.DeletionRanks[ply:sam_getrank() or ""] == true
end

function DupeMarket:CanRemoveAnyListing(ply)
	if not IsValid(ply) then return false end

	local ranks = DupeMarket.Config.RemovalRanks
	local rank = ply.sam_getrank and ply:sam_getrank()
	if rank and ranks[rank] then return true end
	local group = ply.GetUserGroup and ply:GetUserGroup()
	if group and ranks[group] then return true end
	return false
end

