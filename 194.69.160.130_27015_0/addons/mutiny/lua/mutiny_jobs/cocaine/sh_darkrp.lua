-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/cocaine/sh_darkrp.lua
local function cocaineCategory(categorises)
	DarkRP.createCategory{
		name = "Cocaine Factory",
		categorises = categorises,
		startExpanded = true,
		color = Color(0, 107, 0, 255),
		canSee = function(ply) return ply:Team() == TEAM_COCAINE end,
		sortOrder = 1,
	}
end

local function MCocaine_DarkRPAdds()
	cocaineCategory("entities")
	cocaineCategory("weapons")
	cocaineCategory("shipments")

	local allowed = { TEAM_COCAINE }

	DarkRP.createEntity("Water Bottle", {
		ent = "cocaine_water",
		model = "models/craphead_scripts/the_cocaine_factory/utility/water.mdl",
		price = 75,
		max = 5,
		category = "Cocaine Factory",
		cmd = "buycocainewater",
		allowed = allowed,
	})

	DarkRP.createEntity("Stove", {
		ent = "cocaine_stove",
		model = "models/craphead_scripts/the_cocaine_factory/stove/gas_stove.mdl",
		price = 1500,
		max = 2,
		category = "Cocaine Factory",
		cmd = "buycocainestove",
		allowed = allowed,
	})

	DarkRP.createEntity("Cooking Pot", {
		ent = "cocaine_cooking_pot",
		model = "models/craphead_scripts/the_cocaine_factory/utility/pot.mdl",
		price = 50,
		max = 10,
		category = "Cocaine Factory",
		cmd = "buycocainepot",
		allowed = allowed,
	})

	DarkRP.createEntity("Bucket", {
		ent = "cocaine_bucket",
		model = "models/craphead_scripts/the_cocaine_factory/utility/bucket.mdl",
		price = 75,
		max = 10,
		category = "Cocaine Factory",
		cmd = "buycocainebucket",
		allowed = allowed,
	})

	DarkRP.createEntity("Leaves", {
		ent = "cocaine_leaves",
		model = "models/craphead_scripts/the_cocaine_factory/utility/leaves.mdl",
		price = 50,
		max = 10,
		category = "Cocaine Factory",
		cmd = "buycocaineleaves",
		allowed = allowed,
	})

	DarkRP.createEntity("Battery", {
		ent = "cocaine_battery",
		model = "models/craphead_scripts/the_cocaine_factory/utility/battery.mdl",
		price = 150,
		max = 10,
		category = "Cocaine Factory",
		cmd = "buycocainebattery",
		allowed = allowed,
	})

	DarkRP.createEntity("Gas Canister", {
		ent = "cocaine_gas",
		model = "models/craphead_scripts/the_cocaine_factory/utility/gas_tank.mdl",
		price = 350,
		max = 8,
		category = "Cocaine Factory",
		cmd = "buycocainegas",
		allowed = allowed,
	})

	DarkRP.createEntity("Drying Rack", {
		ent = "cocaine_drying_rack",
		model = "models/craphead_scripts/the_cocaine_factory/drying_rack/drying_rack.mdl",
		price = 1500,
		max = 2,
		category = "Cocaine Factory",
		cmd = "buycocainedryingrack",
		allowed = allowed,
	})

	DarkRP.createEntity("Cocaine Box", {
		ent = "cocaine_box",
		model = "models/craphead_scripts/the_cocaine_factory/utility/cocaine_box.mdl",
		price = 100,
		max = 4,
		category = "Cocaine Factory",
		cmd = "buycocainebox",
		allowed = allowed,
	})

	if not MCocaine.Config.InstallPlatesDefault then
		DarkRP.createEntity("Cooking Plate", {
			ent = "cocaine_cooking_plate",
			model = "models/craphead_scripts/the_cocaine_factory/utility/stove_upgrade.mdl",
			price = 250,
			max = 4,
			category = "Cocaine Factory",
			cmd = "buycocaineplate",
			allowed = allowed,
		})
	end

	DarkRP.createEntity("Cocaine Extractor", {
		ent = "cocaine_extractor",
		model = "models/craphead_scripts/the_cocaine_factory/extractor/extractor.mdl",
		price = 1750,
		max = 2,
		category = "Cocaine Factory",
		cmd = "buycocaineextractor",
		allowed = allowed,
	})

	DarkRP.createEntity("Baking Soda", {
		ent = "cocaine_baking_soda",
		model = "models/craphead_scripts/the_cocaine_factory/utility/soda.mdl",
		price = 50,
		max = 5,
		category = "Cocaine Factory",
		cmd = "buycocainesoda",
		allowed = allowed,
	})

	DarkRP.createShipment("Repair Wrench (Cocaine Factory)", {
		model = "models/craphead_scripts/the_cocaine_factory/wrench/w_wrench.mdl",
		entity = "cocaine_repair_wrench",
		price = 5000,
		amount = 10,
		separate = true,
		pricesep = 600,
		noship = false,
		allowed = allowed,
		category = "Cocaine Factory",
	})
end
hook.Add("loadCustomDarkRPItems", "MCocaine_DarkRPAdds", MCocaine_DarkRPAdds)

local CLASSES = {
	"cocaine_baking_soda",
	"cocaine_battery",
	"cocaine_bucket",
	"cocaine_cooking_plate",
	"cocaine_cooking_pot",
	"cocaine_gas",
	"cocaine_leaves",
	"cocaine_pack",
	"cocaine_water",
}

local function hidePrompts()
	local box = scripted_ents.GetStored("cocaine_box")
	if box and box.t then box.t.GetIgnoreInventory = function() return false end end
	for _, cls in ipairs(CLASSES) do
		local stored = scripted_ents.GetStored(cls)
		if stored and stored.t then
			stored.t.GetIgnoreInventory = function() return true end
		end
	end
end

hidePrompts()
hook.Add("InitPostEntity", "MCocaine.NoInventory.Prompts", hidePrompts)

