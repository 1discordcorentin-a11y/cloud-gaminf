-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_world/map/sh_pois.lua
MutinyMap.POI = MutinyMap.POI or {}

local POI = MutinyMap.POI
local mathClamp = math.Clamp
local mathFloor = math.floor

POI.Registry = POI.Registry or {}

local validCats = {}

if istable(MutinyMap.Config) and istable(MutinyMap.Config.Categories) then
	for _, cat in ipairs(MutinyMap.Config.Categories) do
		if istable(cat) and isstring(cat.key) then
			validCats[cat.key] = true
		end
	end
end

function POI.ValidCat(cat)
	if isstring(cat) and validCats[cat] then return cat end
	return "misc"
end

function POI.Register(class, def)
	if not isstring(class) or class == "" then return end
	if not istable(def) then return end

	local label = def.label
	if not isstring(label) and not isfunction(label) then
		label = class
	end

	local icon = def.icon
	if not isstring(icon) and not isfunction(icon) then
		icon = "map_pin_small"
	end

	local cat = def.cat
	if not isfunction(cat) then
		cat = POI.ValidCat(cat)
	end

	POI.Registry[class] = {
		label = label,
		icon = icon,
		cat = cat,
		priority = mathClamp(mathFloor(tonumber(def.priority) or 5), 1, 10),
	}
end

function POI.Get(class)
	return POI.Registry[class]
end

local function BricksShopName(ent)
	local key = 0
	if IsValid(ent) and isfunction(ent.GetNPCKeyVar) then
		key = ent:GetNPCKeyVar() or 0
	end

	local cfg = istable(BRICKS_SERVER) and istable(BRICKS_SERVER.CONFIG) and BRICKS_SERVER.CONFIG.NPCS
	local row = istable(cfg) and cfg[key]
	local name = istable(row) and row.Name

	if isstring(name) and name ~= "" then return name end

	return "Shop"
end

local defs = {
	bank_npc = { label = "Item Bank", icon = "npc_bank", cat = "services", priority = 8 },
	bank_computer = { label = "Banker Administration", icon = "npc_bankadmin", cat = "government", priority = 4 },
	bank_raid = { label = "Bank Raid", icon = "npc_bankraid", cat = "illegal", priority = 7 },
	pd_raid = { label = "PD Raid", icon = "npc_pdraid", cat = "illegal", priority = 7 },
	bp_pill_market = { label = "Pill Market", icon = "npc_pills", cat = "illegal", priority = 6 },
	bricks_server_npc = {
		label = BricksShopName,
		icon = function(ent)
			if BricksShopName(ent) == "Gang" then return "npc_gang" end
			return "npc_unboxing"
		end,
		cat = function(ent)
			if BricksShopName(ent) == "Gang" then return "social" end
			return "gambling"
		end,
		priority = 7,
	},
	carms_medic_npc = { label = "Medic NPC", icon = "npc_medic", cat = "services", priority = 8 },
	challenge_npc = { label = "Challenges", icon = "npc_challenge", cat = "misc", priority = 5 },
	cocaine_drugs_buyer = { label = "Tyrone Johnson", icon = "npc_tyrone", cat = "illegal", priority = 7 },
	deathscreen_npc = { label = "Deathcards", icon = "npc_deathcard", cat = "shops", priority = 4 },
	dummy = { label = "Training Dummy", icon = "npc_dummy", cat = "misc", priority = 2 },
	emotes_npc = { label = "Emotes", icon = "npc_emotes", cat = "shops", priority = 4 },
	eradication_npc = { label = "Purge Store", icon = "npc_purge", cat = "misc", priority = 3 },
	fishing_npc = { label = "Fishing Shop", icon = "npc_fishing", cat = "jobs", priority = 6 },
	guurgle_bailnpc = { label = "Jail Bailer", icon = "npc_bail", cat = "government", priority = 8 },
	hotel_manager = { label = "Hotel Manager", icon = "npc_hotel", cat = "services", priority = 5 },
	jc_npc = { label = "Custom Jobs", icon = "npc_jobs", cat = "jobs", priority = 6 },
	lean_buyer = { label = "Lean Buyer", icon = "npc_lean", cat = "illegal", priority = 6 },
	mutiny_bank_printer_npc = { label = "Printer Retrieval", icon = "npc_printer", cat = "services", priority = 5 },
	mutiny_candy_trader = { label = "Candy Trader", icon = "npc_unboxing", cat = "shops", priority = 6 },
	mutiny_xmas_trader = { label = "Christmas Workshop", icon = "npc_unboxing", cat = "shops", priority = 6 },
	mutiny_trick_or_treat = { label = "Trick or Treat", icon = "npc_unboxing", cat = "misc", priority = 2 },
	mutiny_golden_pumpkin = { label = "Golden Pumpkin", icon = "npc_unboxing", cat = "misc", priority = 8 },
	mutiny_pumpkin_patch = { label = "Pumpkin Patch", icon = "npc_unboxing", cat = "misc", priority = 9 },
	zpn_boss = { label = "Pumpkin Boss", icon = "npc_unboxing", cat = "misc", priority = 10 },
	mutiny_economy_trader_npc = { label = "Silas Sable", icon = "npc_trader", cat = "shops", priority = 6 },
	mutiny_henri = { label = "Henri Duval", icon = "npc_henri", cat = "jobs", priority = 4 },
	mutiny_mining_npc = { label = "Mining", icon = "npc_mining", cat = "jobs", priority = 6 },
	mutiny_nadal = { label = "Nuclear Nadal", icon = "npc_nadal", cat = "misc", priority = 4 },
	mutinycomp_npc = { label = "MutinyComp", icon = "npc_comp", cat = "misc", priority = 5 },
	npc_accessory_vendor = { label = "Accessories Vendor", icon = "npc_accessory", cat = "shops", priority = 4 },
	npc_mayorvoting = { label = "Mayor's Secretary", icon = "npc_vote", cat = "government", priority = 6 },
	npc_bankervoting = { label = "Bank Board Clerk", icon = "npc_bankvote", cat = "government", priority = 5 },
	pcasino_npc = { label = "Casino", icon = "npc_casino", cat = "gambling", priority = 6 },
	pvault_npc = { label = "Corrupt Banker", icon = "npc_launder", cat = "illegal", priority = 7 },
	scrap_npc = { label = "Arms Dealer", icon = "npc_arms", cat = "shops", priority = 7 },
	tasid_arenanpc = { label = "Arena Manager", icon = "npc_arena", cat = "misc", priority = 5 },
	titlestore_corenpc = { label = "Title Store", icon = "npc_titles", cat = "shops", priority = 4 },
	wms_npc = { label = "Winemaker", icon = "npc_wine", cat = "jobs", priority = 6 },
	xenin_coinflip_npc = { label = "Coinflip", icon = "npc_coinflip", cat = "gambling", priority = 5 },
	zcm_buyer_npc = { label = "Fireworks Buyer", icon = "npc_fireworks", cat = "illegal", priority = 6 },
	zgo2_npc = { label = "Weed Dealer", icon = "npc_weed", cat = "illegal", priority = 6 },
	zgo2_npc_export = { label = "Drug Exporter", icon = "npc_export", cat = "illegal", priority = 6 },
	zhits_phone = { label = "Hit Phone", icon = "npc_hits", cat = "illegal", priority = 6 },
	zmlab2_npc = { label = "Meth Buyer", icon = "npc_meth", cat = "illegal", priority = 6 },
	zrush_npc = { label = "Fuel Buyer", icon = "npc_fuel", cat = "jobs", priority = 6 },
	zyb_buyer_npc = { label = "Moonshine Buyer", icon = "npc_moonshine", cat = "illegal", priority = 6 },
	zbf_atm = { label = "ATM", icon = "map_atm", cat = "services", priority = 7 },
	cf_export_van = { label = "Export Van", icon = "map_van", cat = "illegal", priority = 6 },
	sell_market = { label = "Sell Market", icon = "npc_sellmarket", cat = "illegal", priority = 5 },
	price_display = { label = "Price Display", icon = "npc_prices", cat = "illegal", priority = 2 },
	wheel_of_luck = { label = "Wheel Of Luck", icon = "map_wheel", cat = "gambling", priority = 6 },
	pcasino_mystery_wheel = { label = "Mystery Wheel", icon = "npc_mysterywheel", cat = "gambling", priority = 5 },
	pcasino_mvp_wheel = { label = "MVP+ Wheel", icon = "npc_mvpwheel", cat = "gambling", priority = 5 },
	pvault_door = { label = "Vault", icon = "npc_vault", cat = "illegal", priority = 6 },
	ch_mayor_desk = { label = "Mayor Desk", icon = "npc_mayor", cat = "government", priority = 4 },
	ch_mayor_vault = { label = "Mayor Safe", icon = "npc_mayorsafe", cat = "government", priority = 5 },
	unified_vault_display = { label = "Vault Display", icon = "npc_vaultpool", cat = "government", priority = 3 },
	leaderboard_display = { label = "Leaderboard", icon = "map_scoreboard", cat = "misc", priority = 3 },
	casino_computer = { label = "Casino Computer", icon = "npc_casinopc", cat = "gambling", priority = 3 },
	zfs_shop = { label = "Smoothie Stand", icon = "npc_smoothie", cat = "shops", priority = 5 },
	ztm_buyermachine = { label = "Buyermachine", icon = "npc_trash", cat = "services", priority = 4 },
	zgw_goldwasher = { label = "GoldWasher", icon = "npc_goldwash", cat = "services", priority = 4 },
	ent_chess_board = { label = "Games", icon = "map_chess", cat = "misc", priority = 3 },
	ent_draughts_board = { label = "Games", icon = "map_chess", cat = "misc", priority = 3 },
}

for class, def in pairs(defs) do
	POI.Register(class, def)
end

