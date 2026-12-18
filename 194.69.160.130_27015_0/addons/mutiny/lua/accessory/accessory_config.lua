-- oink.industries
-- lua source: addons/mutiny/lua/accessory/accessory_config.lua
SH_ACC.DatabaseMode = 1

SH_ACC.FreeAccess = false

SH_ACC.FreeAccessCommand = {
	"/accessory",
	"/accessories",
	"/acc",
}

SH_ACC.AllowedUsergroups = {

}

SH_ACC.PurchaseFrac = 0.5

SH_ACC.PurchaseFracUsergroups = {

}

SH_ACC.PurchaseFracPlayers = {

}

SH_ACC.MaximumWearable = 0

SH_ACC.MaximumWearableUsergroups = {

}

SH_ACC.MaximumWearablePlayers = {

}

SH_ACC.DisableKeyShortcuts = false

SH_ACC.DisableInfoTab = false

SH_ACC.NPCSpawns = {

}

SH_ACC.DelayedEquipTime = 6

SH_ACC.DelayedUnequipTime = 1


SH_ACC.AllowAdjusting = true

SH_ACC.AllowAdjustingUsergroups = {

}

SH_ACC.AllowAdjustingPlayers = {

}

SH_ACC.AdjustFactor = 5

SH_ACC.AdjustFactorUsergroups = {

}

SH_ACC.AdjustFactorPlayers = {

}

SH_ACC.IndividiualAdjustFactor = {
	translate = 0.5,
	rotate = 1,
	scale = 0.01,
}

SH_ACC.AllowSelling = true

SH_ACC.AllowSellingUsergroups = {

}

SH_ACC.AllowSellingPlayers = {

}

SH_ACC.SellFrac = 0.5

SH_ACC.SellFracUsergroups = {

}

SH_ACC.SellFracPlayers = {

}

SH_ACC.DrawOnBodies = true

SH_ACC.DrawOnArrested = false

SH_ACC.DisplayWithEmptyBone = false

SH_ACC.RenderDistance = 0

SH_ACC.DrawBackgroundBlur = false

SH_ACC.EquipMessages = true

SH_ACC.ShopCategories = {
	{text = "head", slot = SH_SLOT_HEAD, icon = Material("shenesis/accessory/hat.png", "noclamp smooth")},
	{text = "eyes", slot = SH_SLOT_EYES, icon = Material("shenesis/accessory/sunglasses.png", "noclamp smooth")},
	{text = "mouth", slot = SH_SLOT_MOUTH, icon = Material("shenesis/accessory/mask.png", "noclamp smooth")},
	{text = "neck", slot = SH_SLOT_NECK, icon = Material("shenesis/accessory/scarf.png", "noclamp smooth")},
	{text = "back", slot = SH_SLOT_BACK, icon = Material("shenesis/accessory/backpack.png", "noclamp smooth")},
}

SH_ACC.Font = "Circular Std Medium"

SH_ACC.FontBold = "Circular Std Bold"

SH_ACC.Style = {
	header = Color(52, 152, 219),
	bg = Color(52, 73, 94),
	inbg = Color(44, 62, 80),

	close_hover = Color(231, 76, 60),
	hover = Color(255, 255, 255, 10),
	hover2 = Color(255, 255, 255, 5),

	text = Color(255, 255, 255),
	text_down = Color(0, 0, 0),
	can_afford = Color(46, 204, 17),
	cant_afford = Color(231, 76, 60),
	equipped = Color(52, 152, 219),
	possessed = Color(241, 196, 15),
	restricted = Color(230, 126, 34),

	menu = Color(127, 140, 141),
}

SH_ACC.SlotText = {
	[SH_SLOT_HEAD] = "head",
	[SH_SLOT_EYES] = "eyes",
	[SH_SLOT_MOUTH] = "mouth",
	[SH_SLOT_BACK] = "back",
	[SH_SLOT_NECK] = "neck",
}

SH_ACC.Language = {
	accessory_vendor = "Accessories Vendor",
	accessory_changer = "Accessory Changer",

	toggle = "Toggle",
	purchase = "Purchase",
	sell = "Sell",
	equip = "Equip",
	unequip = "Unequip",
	adjust = "Adjust",
	adjust_desc = "Adjusting your accessory allows you to translate, rotate or scale the model a little in case it doesn't fit perfectly. Note that adjustments apply on all playermodels.",
	quick_switch = "Quick switching..",
	accessory_limit = "Accessory limit",
	search = "Search",

	none = "None",
	free = "Free",
	equipped = "Equipped",
	possessed = "Possessed",
	restricted = "Restricted",
	job_specific = "Job Specific",
	yes = "Yes",
	no = "No",
	info = "Info",

	translate = "Translate",
	rotate = "Rotate",
	scale = "Scale",
	reset_adjustments = "Reset adjustments",

	confirm_action = "Confirm action",
	buy_confirm = "Do you really want to buy the %s accessory for %s?",
	sell_confirm = "Do you really want to sell the %s accessory for %s? It will be automatically unequipped.",
	this_accessory_covers_x = "Fills multiple slots: %s",
	failed_to_perform_action = "Failed to perform action.",
	cant_afford_x = "You don't have enough money to purchase %s!",
	reached_acc_limit = "You have reached the limit of accessories you can wear.",
	cannot_purchase_accessory = "Cannot purchase accessory",
	cannot_sell_accessory = "Cannot sell accessory",
	bad_usergroup = "Your user group does not allow you to wear accessories.",

	you_equipped_x = "You now wear %s.",
	you_equipped_x_swapped_with_y = "You now wear %s (swapped with %s).",
	you_unequipped_x = "You no longer wear %s.",
	you_purchased_x = "You have purchased %s!",
	you_sold_x_for_y = "You have sold %s for %s!",
	equipping_to_acc = "Equipping %s, please wait..",
	unequipping_acc = "Taking %s off, please wait..",

	left_click_help = "LEFT CLICK: Rotate horizontally",
	right_click_help = "RIGHT CLICK: Zoom",
	middle_click_help = "MIDDLE MOUSE BUTTON: Drag view",

	overview = "Overview",
	head = "Head",
	eyes = "Eyes",
	mouth = "Mouth",
	back = "Back",
	neck = "Neck",
}

