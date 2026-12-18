-- oink.industries
-- lua source: addons/mutiny/lua/shelves/config.lua

EliteShelves.Config.UseShipments = false

EliteShelves.Config.AllowLockpicking = true
EliteShelves.Config.LockpickReward = {20, 40}

EliteShelves.Config.SafetyBox = false

EliteShelves.Config.UpgradePrices = {
	SmartAlert = 2500,
	Alarm = 15000,
	ReinforcedLock = 25000,
	DyePacks = 40000,
}

EliteShelves.Config.Admins = {
	["superadmin"] = true
}

EliteShelves.Config.RestrictAdminJob = false

EliteShelves.Config.ViewDistance = 200

EliteShelves.Config.RestrictedWeapons = {
	["weapon_pumpshotgun2"] = true,
	["deployable_shield"] = true,
	["heavy_shield"] = true,
	["riot_shield"] = true
}

EliteShelves.Config.RestrictedVariants = {
	["m9k_rpg7"] = true,
	["m9k_milkormgl"] = true,
	["m9k_minigun"] = true
}

EliteShelves.Config.AllowCustomChecks = true

EliteShelves.Config.BuyerCustomChecks = false

EliteShelves.Config.EnableBackglow = true
EliteShelves.Config.BackglowRainbow = true
EliteShelves.Config.BackglowColor = Color(0, 0, 255)
EliteShelves.Config.WideBackglow = true

EliteShelves.Config.DumbWeaponOffsets = {
	["lockpick"] = {
		pos = Vector(0, 0, 0),
		ang = Angle(0, 90, 0)
	}
}

EliteShelves.Config.SwayAmount = 1.5

EliteShelves.Config.HidePermshelfGlass = false

EliteShelves.Config.Icons = {
	SlotFilled = "https://cdn.mty.gg/2CCYxFB.png",
	EditSlot = "https://cdn.mty.gg/jospf0o.png",

	SmartAlertUpgrade = "https://cdn.mty.gg/pi8CoR7.png",
	AlarmUpgrade = "https://cdn.mty.gg/34ejaRK.png",
	ReinforcedLockUpgrade = "https://cdn.mty.gg/UUsFtSQ.png",
	DyePacksUpgrade = "https://cdn.mty.gg/SieJTc0.png"
}

EliteShelves.Config.Colors = {
	Primary = Color(26, 188, 156, 255),
	Success = Color(46, 204, 113, 255),
	Danger = Color(231, 76, 60, 255),
	Warning = Color(241, 196, 15, 255),

	BackgroundBlur = true,

	Background = Color(0, 0, 0),
}

EliteShelves.Lang = Threebow.LanguageManager()
	:AddString("add_weapon_prompt", "Press %s to Add a Weapon")
	:AddString("purchase_weapon_prompt", "Press %s to Purchase")
	:AddString("open_prompt", "Press %s to Open")

	:AddString("shelf_owners_updated", "Successfully updated shelf owners!")
	:AddString("shelf_weapons_updated", "Successfully updated shelf weapons!")

	:AddString("perm_shelf", "Permanent Shelf")
	:AddString("perm_shelf_saved", "Saved permanent shelf!")
	:AddString("perm_shelf_removed", "Removed permanent shelf!")
	:AddString("perm_shelf_spawned", "Permanent shelf spawned! Set this up how you want, then use the panel to save it.")

	:AddString("shelf_management", "Shelf Management")
	:AddString("tab_overview", "Overview")
	:AddString("tab_items", "Items")
	:AddString("tab_owners", "Owners")
	:AddString("tab_admin", "Admin")
	:AddString("tab_glass_color", "Glass Color")
	:AddString("tab_upgrades", "Upgrades")
	:AddString("tab_transactions", "Transactions")
	:AddString("is_perm_shelf", "This is a permanent shelf.")
	:AddString("current_balance", "Current Balance")
	:AddString("total_profit", "Total Profit")
	:AddString("items_sold", "Items Sold")
	:AddString("withdraw_balance", "Withdraw Balance")
	:AddString("no_players", "There are no more players online that can be added!")
	:AddString("min_price", "Minimum Price: %s")
	:AddString("sell_price", "Sell Price")
	:AddString("profit", "Profit")

	:AddString("enter_valid_number", "Enter a valid number!")
	:AddString("enter_higher_number", "Enter a higher number!")

	:AddString("add", "Add")
	:AddString("save", "Save")
	:AddString("remove", "Remove")
	:AddString("back", "Back")
	:AddString("open", "Open")
	:AddString("close", "Close")

	:AddString("cannot_afford", "You cannot afford this!")
	:AddString("weapon_purchased", "You have purchased a %s for %s!")

	:AddString("transaction_purchase", "Purchase")
	:AddString("player_purchased", "%s bought %s")
	:AddString("transaction_withdrawal", "Withdrawal")
	:AddString("player_withdrew", "%s withdrew balance")
	:AddString("transaction_robbery", "Robbery")
	:AddString("player_robbed", "%s robbed the shelf")

	:AddString("no_permission", "You are not allowed to take this weapon!")
	:AddString("customcheck_failed", "You cannot buy this because of a failed customcheck!")
	:AddString("no_transactions", "There are no transactions yet.")

	:AddString("upgrade_purchased", "This upgrade is purchased!")
	:AddString("upgrade_purchased_notification", "You have bought the %s upgrade for %s!")
	:AddString("buy_upgrade", "Buy for %s?")
	:AddString("cannot_afford_upgrade", "Cannot afford %s!")

	:AddString("alarm_notification", "One of your weapon shelves is getting robbed!")
	:AddString("lockpick_failed", "This shelf's locks are too strong for your lockpick! Try again.")
	:AddString("smartalert_notification", "%s has bought a %s for %s!")

	:AddString("upgrade_smartalert", "SmartAlert")
	:AddString("upgrade_smartalert_description", "Notifies you when a purchase is made")
	:AddString("upgrade_alarm", "Alarm")
	:AddString("upgrade_alarm_description", "Notifies you when a lockpicking is started")
	:AddString("upgrade_reinforcedlock", "Reinforced Lock")
	:AddString("upgrade_reinforcedlock_description", "Lower chance for lockpick attempts to be successful")
	:AddString("upgrade_dyepacks", "Dye Packs")
	:AddString("upgrade_dyepacks_description", "Gives out less money on a successful lockpick")
