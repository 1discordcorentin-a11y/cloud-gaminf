-- oink.industries
-- lua source: addons/mutiny/lua/xenin_f4/configuration/config.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local cfg = F4Menu:CreateConfig()

cfg:SetTitle("MUTINY")
cfg:SetColumnsPerRow(2)
cfg:SetCloseMenuAfterJobChange(true)
cfg:SetDefaultJobSequence("pose_standing_02")
cfg:SetRealtimeModelsEnabled(false)
cfg:SetHideModels(false)
cfg:SetEasySkins(true)
cfg:SetDebounceLength(0.2)
cfg:SetEmptySearchOnTabSwitch(true)
cfg:SetCategoriesStartExpanded(true)
cfg:SetCategoriesBackgroundFullyColored(false)
cfg:SetPrioritizeCanSee(true)
cfg:SetShowNeedToChangeFrom(false)
cfg:SetHideOnCustomCheckFail(false)
cfg:SetJobLevelIndictatorEnabled(true)
cfg:SetItemsLevelIndicatorEnabled(false)
cfg:SetRebuildJobsOnOpen(true)

cfg:SetCheckboxStates({
	jobFavourite = true,
	jobRecent = true,
	itemsFavourite = true
})

cfg:SetSaveCheckboxStates(true)
cfg:SetUseOfflineMoney(true)

cfg:SetItemsOrder({
	"Entities", "Weapons", "Shipments", "Ammo", "Vehicles", "Food"
})

cfg:SetJobSortOrder({
	"default", "alphabetically", "highestSalary", "lowestSalary", "mostPeople", "leastPeople"
})

cfg:SetItemsSortOrder({
	"default", "alphabetically", "highestPrice", "lowestPrice"
})

cfg:SetDashboardTabOrder({
	"General"
})

cfg:SetDashboardGeneralInfoOrder({
	"Online", "Jobs", "Most Cases Today", "Vaults"
})

cfg:SetSidebarColors({
	Player = { Color(208, 62, 106), Color(200, 60, 123) },
	PlayerAvatar = { Color(251, 211, 50), Color(69, 198, 103) },
	Commands = { Color(200, 60, 123), Color(176, 55, 180) },
})

cfg:SetColors({
	Top = XeninUI.Theme.Primary,
	Sidebar = XeninUI.Theme.Primary,
	Background = XeninUI.Theme.Background
})

cfg:AddStaff("superadmin", "Director", XeninUI.Theme.Red, 1)
cfg:AddStaff("serverdirector", "Server Director", XeninUI.Theme.Red, 2)
cfg:AddStaff("headadmin", "Head Admin", XeninUI.Theme.Red, 3)
cfg:AddStaff("senioradmin", "Senior Administrator", XeninUI.Theme.Purple, 4)
cfg:AddStaff("administrator", "Administrator", XeninUI.Theme.Yellow, 5)
cfg:AddStaff("senior-moderator", "Senior Moderator", XeninUI.Theme.Orange, 6)
cfg:AddStaff("moderator", "Moderator", XeninUI.Theme.Blue, 7)
cfg:AddStaff("t-moderator", "Trial Moderator", XeninUI.Theme.Blue, 8)
cfg:AddStaff("reserve-staff", "Reserve Staff", XeninUI.Theme.Blue, 8)

cfg:SetActiveTab("Dashboard")
cfg:SetResolution(1280, 750)

cfg:AddDivider()

cfg:AddTab({
	name = "Dashboard",
	desc = "Server stats & more",
	panel = "F4Menu.Dashboard",
	icon = "Tpm965d"
})
cfg:AddTab({
	name = "Jobs",
	desc = "Get a career!",
	panel = "F4Menu.Jobs",
	icon = "MsBaa8Y"
})
cfg:AddTab({
	name = "Shop",
	desc = "Entities & more",
	panel = "F4Menu.Items",
	icon = "HVnAVBY"
})

cfg:SetXeninInventory({
	enabled = false,
	name = "Inventory",
	desc = "Store your things",
	icon = "iCAiL7W"
})

cfg:SetXeninDeathscreen({
	enabled = false,
	name = "Deathscreen",
	desc = "Buy & equip cards",
	icon = "eQg85qn"
})

cfg:AddDivider()
cfg:AddURL({
	name = "Discord",
	desc = "Join our Discord",
	tabName = "Join the MUTINY Discord!",
	url = "https://discord.gg/MUTINY",
	icon = "vHESvbx"
})
cfg:AddWebsite({
	name = "Donate",
	desc = "Donate to support the server!",
	url = "https://mutinynetwork.com/donate",
	icon = "hnalpdT"
})
cfg:AddDivider()
cfg:AddTab({
	name = "Leaderboards",
	desc = "Top players on the server",
	panel = "F4Menu.Leaderboards",
	icon = "rFFulJK"
})

cfg:AddTab({
	name = "Dupe Market",
	desc = "Browse & sell dupes",
	panel = "F4Menu.DupeMarket",
	icon = "8033k1l",
	recreateOnSwitch = true
})
cfg:AddTab({
    name = "Gambling",
    desc = "Casino games & betting",
    panel = "F4Menu.Gambling",
    icon = "C3MyKJE",
    recreateOnSwitch = true
})

cfg:SetKeybindsEnabled(true)
cfg:SetShowKeybindButton(true)
cfg:SetKeybindableItems({
    entities = true,
    weapons = true,
    shipments = true,
    ammo = true,
    vehicles = true,
    food = true
})

cfg:SetBlockedKeybindKeys({})
