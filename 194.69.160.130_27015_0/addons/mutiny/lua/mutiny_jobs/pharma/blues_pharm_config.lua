-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/pharma/blues_pharm_config.lua

BLUES_PHARMA = BLUES_PHARMA or {}
BLUES_PHARMA.CONFIG = {}

BLUES_PHARMA.CONFIG.OverdoseCooldownRate = 2

BLUES_PHARMA.CONFIG.AuthorisedRanks = {
	"owner",
	"superadmin"
}

BLUES_PHARMA.CONFIG.SellPrices = {
	[1] = 25000,
	[2] = 25000,
	[3] = 25000,
	[4] = 25000,
	[5] = 25000,
	[6] = 25000,
	[7] = 25000,
	[8] = 25000
}

BLUES_PHARMA.CONFIG.CanConsumePills = true

BLUES_PHARMA.CONFIG.Cam3D2DRenderDist = 400000

BLUES_PHARMA.CONFIG.AddMoney = function(user, amount)
	user:addMoney(amount, "Blues Pharma Sale")
end

hook.Add("loadCustomDarkRPItems", "BLUES_PHARMA:RegisterEntities", function()
DarkRP.createCategory{
		name = "Pharmaceuticals",
		categorises = "entities",
		startExpanded = true,
		color = Color(120, 170, 255, 255),
                allowed = {TEAM_PHARMACIST, TEAM_RDMER},
		sortOrder = 2,
	}

	DarkRP.createEntity("Guide Book", {
		ent = "bp_guide_book",
		model = "models/blues_pharm/book.mdl",
		price = 250,
		max = 1,
		cmd = "bpbuyguide",
                allowed = {TEAM_PHARMACIST, TEAM_RDMER},
		category = "Pharmaceuticals"
	})

	DarkRP.createEntity("Beaker", {
		ent = "bp_beaker",
		model = "models/blues_pharm/beaker.mdl",
		price = 500,
		max = 6,
		cmd = "bpbuybeaker",
                allowed = {TEAM_PHARMACIST, TEAM_RDMER},
		category = "Pharmaceuticals"
	})

	DarkRP.createEntity("Bunsen Burner", {
		ent = "bp_bunsen_burner",
		model = "models/blues_pharm/bunsen_burner.mdl",
		price = 5000,
		max = 4,
		cmd = "bpbuybunsenburner",
                allowed = {TEAM_PHARMACIST, TEAM_RDMER},
		category = "Pharmaceuticals"
	})

	DarkRP.createEntity("Freezer", {
		ent = "bp_freezer",
		model = "models/blues_pharm/freezer.mdl",
		price = 20000,
		max = 1,
		cmd = "bpbuyfreezer",
                allowed = {TEAM_PHARMACIST, TEAM_RDMER},
		category = "Pharmaceuticals"
	})

	DarkRP.createEntity("Pill Press", {
		ent = "bp_pill_press",
		model = "models/blues_pharm/pill_presser.mdl",
		price = 8000,
		max = 2,
		cmd = "bpbuypillpress",
                allowed = {TEAM_PHARMACIST, TEAM_RDMER},
		category = "Pharmaceuticals"
	})

	DarkRP.createEntity("Keto Acid", {
		ent = "bp_chemical_keto_acid",
		model = "models/blues_pharm/jar_1.mdl",
		price = 750,
		max = 2,
		cmd = "bpbuyketoacid",
                allowed = {TEAM_PHARMACIST, TEAM_RDMER},
		category = "Pharmaceuticals"
	})

	DarkRP.createEntity("Propionic Acid", {
		ent = "bp_chemical_prop_acid",
		model = "models/blues_pharm/jar_2.mdl",
		price = 750,
		max = 2,
		cmd = "bpbuypropacid",
                allowed = {TEAM_PHARMACIST, TEAM_RDMER},
		category = "Pharmaceuticals"
	})

	DarkRP.createEntity("Salicylic Acid", {
		ent = "bp_chemical_sali_acid",
		model = "models/blues_pharm/jar_2.mdl",
		price = 500,
		max = 2,
		cmd = "bpbuysaliacid",
                allowed = {TEAM_PHARMACIST, TEAM_RDMER},
		category = "Pharmaceuticals"
	})

	DarkRP.createEntity("Methyltestosterone", {
		ent = "bp_chemical_17alph",
		model = "models/blues_pharm/jar_3.mdl",
		price = 2000,
		max = 2,
		cmd = "bpbuymeth",
                allowed = {TEAM_PHARMACIST, TEAM_RDMER},
		category = "Pharmaceuticals"
	})

	DarkRP.createEntity("2-Napththol", {
		ent = "bp_chemical_2nap",
		model = "models/blues_pharm/jar_3.mdl",
		price = 1250,
		max = 2,
		cmd = "bpbuynapth",
                allowed = {TEAM_PHARMACIST, TEAM_RDMER},
		category = "Pharmaceuticals"
	})

	DarkRP.createEntity("Progestorone", {
		ent = "bp_chemical_prog",
		model = "models/blues_pharm/jar_3.mdl",
		price = 3000,
		max = 2,
		cmd = "bpbuyprog",
                allowed = {TEAM_PHARMACIST, TEAM_RDMER},
		category = "Pharmaceuticals"
	})

	DarkRP.createEntity("Acetone", {
		ent = "bp_chemical_acet2",
		model = "models/blues_pharm/jar_3.mdl",
		price = 750,
		max = 2,
		cmd = "bpbuyacet",
                allowed = {TEAM_PHARMACIST, TEAM_RDMER},
		category = "Pharmaceuticals"
	})

	DarkRP.createEntity("Acetic Anhydride", {
		ent = "bp_chemical_acet",
		model = "models/blues_pharm/jar_4.mdl",
		price = 1000,
		max = 2,
		cmd = "bpbuyacet2",
                allowed = {TEAM_PHARMACIST, TEAM_RDMER},
		category = "Pharmaceuticals"
	})

	DarkRP.createEntity("Selenium Dioxide", {
		ent = "bp_chemical_sele",
		model = "models/blues_pharm/jar_4.mdl",
		price = 2000,
		max = 2,
		cmd = "bpbuysele",
                allowed = {TEAM_PHARMACIST, TEAM_RDMER},
		category = "Pharmaceuticals"
	})

	DarkRP.createEntity("Deionized Water", {
		ent = "bp_chemical_deio",
		model = "models/blues_pharm/jar_5.mdl",
		price = 500,
		max = 2,
		cmd = "bpbuywater",
                allowed = {TEAM_PHARMACIST, TEAM_RDMER},
		category = "Pharmaceuticals"
	})
end)
