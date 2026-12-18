-- oink.industries
-- lua source: addons/mutiny/lua/xenin_f4/core/config_wrapper.lua
﻿F4Menu.Lang = F4Menu.Lang or {}
F4Menu.Lang.english = [==[
{
    "phrases": {
        "dashboard": {
            "tabs": {
                "general": {
                    "name": "General",
                    
                    "online": {
                        "title": "Online",
                        "data": ":online:/:max:"
                    },
                    "totalMoney": {
                        "title": "Total money"
                    },
                    "jobDistribution": {
                        "title": "Job distribution"
                    },
                    "richestPlayer": {
                        "title": "Richest player",
                        "economy": ":percentage:% of economy"
                    }
                },
                "economy": {
                    "name": "Economy graph",
                    "noData": "No Data",
                    "days": [
                        "Today",
                        "1 day ago",
                        "2 days ago",
                        "3 days ago",
                        "4 days ago",
                        "5 days ago",
                        "6 days ago"
                    ]
                }
            },
            "favouriteJobs": {
                "title": "Favourite jobs",
                "none": "No favourite jobs"
            },
            "onlineStaff": {
                "title": "Online Staff",
                "none": "No online staff"
            }
        },
        "jobs": {
            "top": {
                "search": "Search by job name",
                "sort": {
                    "default": "Default sort",
                    "alphabetically": "Alphabetically",
                    "highestSalary": "Highest salary",
                    "lowestSalary": "Lowest salary",
                    "mostPeople": "Most people",
                    "leastPeople": "Least people"
                },
                "showRecentJobs": "Show recent jobs",
                "showFavouriteJobs": "Show favourite jobs"
            },
            "slideout": {
                "tabs": {
                    "description": "DESCRIPTION",
                    "weapons": "WEAPONS",
                    "ranks": "RANKS"
                },
                "levelRequirement": "Level: :level:",
                "prestigeRequirement": "Prestige: :prestige:",
                "donatorJob": "Donator Job!",
                "button": {
                    "become": "BECOME",
                    "areThisJob": "YOU ARE THIS JOB",
                    "jobIsFull": "JOB IS FULL",
                    "customCheckFailed": "CHECK FAILED",
                    "tooLowLevel": "TOO LOW LEVEL",
                    "tooLowPrestige": "TOO LOW PRESTIGE"
                },
                "anHour": "/h",
                "ranks": {
                    "title": "Ranks that can access this job"
                }
            },
            "favouriteJobs": "Favourite jobs",
            "recentJobs": "Recent jobs",
            "salary": "Salary: :money:"
        },
        "items": {
            "tabs": {
                "entities": "ENTITIES",
                "weapons": "WEAPONS",
                "shipments": "SHIPMENTS",
                "ammo": "AMMO",
                "vehicles": "VEHICLES",
                "food": "FOOD"
            },
            "food": {
                "categoryName": "Food"
            },
            "vehicles": {
                "categoryName": "Vehicles"  
            },
            "top": {
                "search": "Search by name",
                "sort": {
                    "default": "Default sort",
                    "alphabetically": "Alphabetically",
                    "highestPrice": "Highest price",
                    "lowestPrice": "Lowest price"
                },
                "showFavourite": "Show favourite"
            },
            "favourites": "Favourites"
        },
        "options": {
            "general": {
                "name": "General",
                
                "dropMoney": {
                    "name": "Drop Money",
                    "desc": "Amount of money you want to drop",
                    "placeholder": "$1000"
                },
                "giveMoney": {
                    "name": "Give Money",
                    "desc": "Give money to the person you are facing",
                    "placeholder": "$1000"
                },
                "changeName": {
                    "name": "Change Name",
                    "desc": "Type your new name out",
                    "placeholder": "Name"
                },
                "changeJobTitle": {
                    "name": "Change Job Title",
                    "desc": "Type your new job title",
                    "placeholder": "Job title"
                },
                "requestGunLicense": {
                    "name": "Request Gun License"
                },
                "sellAllDoors": {
                    "name": "Sell All Doors"
                },
                "dropWeapon": {
                    "name": "Drop Weapon"
                },
                "cheque": {
                    "name": "Cheque",
                    "desc": "Write a cheque to a specific player",
                    "amount": "$1000"
                }
            },
            "mayor": {
                "name": "Mayor",
                
                "startLockdown": { 
                    "name": "Start Lockdown"
                },
                "stopLockdown": {
                    "name": "Stop Lockdown"
                },
                "giveLicense": {
                    "name": "Give License"
                },
                "addLaw": {
                    "name": "Add Law",
                    "desc": "Add a law",
                    "placeholder": "Law"
                },
                "removeLaw": {
                    "name": "Remove Law",
                    "desc": "Remove a law",
                    "placeholder": "Law"
                },
                "resetLaws": {
                    "name": "Reset Laws"
                },
                "placeLawboard": {
                    "name": "Place Lawboard"
                },
                "broadcastToCity": {
                    "name": "Broadcast to the city",
                    "desc": "What message would you like to broadcast?",
                    "placeholder": "Message"
                },
                "startLottery": {
                    "name": "Start Lottery",
                    "desc": "How much money to enter the lottery?",
                    "placeholder": "$1000"
                }
            },
            "police": {
                "name": "Police",
                
                "wanted": {
                    "name": "Make Wanted",
                    "desc": "Write the reason & select a player",
                    "placeholder": "Reason"
                },
                "warrant": {
                    "name": "Make a warrant",
                    "desc": "Write the reason & select a player",
                    "placeholder": "Reason"
                },
                "unwarrant": {
                    "name": "Remove a warrant",
                    "desc": "Select a player"
                }
            }
        }
    }
}
]==]


local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local CONFIG = {}

function CONFIG:Init()
	F4Menu.Config = {}
	F4Menu.Config.Staff = {}
	F4Menu.Config.Tabs = {}
	F4Menu.Config.Rules = {}
	F4Menu.Config.FAQ = {}

	F4Menu:CreateCommands()

	self:SetColumnsPerRow(2)
	self:SetCloseMenuAfterJobChange(false)
	self:SetDefaultJobSequence("pose_standing_02")
	self:SetEasySkins(true)
	self:SetDebounceLength(0.2)
	self:SetEmptySearchOnTabSwitch(true)
	self:SetCategoriesStartExpanded(true)
	self:SetMoneyConfig()
	self:SetItemsOrder()
	self:SetTitle("Xenin F4")
	self:SetResolution(1280, 750)
	self:SetLanguage()
	self:SetCategoriesBackgroundFullyColored(false)
	self:SetUseOfflineMoney(true)
	self:SetRealtimeModelsEnabled(true)
	self:SetSidebarColors({
		Player = {
			Color(208, 62, 106),
			Color(200, 60, 123)
		},
		PlayerAvatar = {
			Color(251, 211, 50),
			Color(69, 198, 103)
		},
		Commands = {
			Color(200, 60, 123),
			Color(176, 55, 180)
		}
	})
	self:SetColors({
		Top = XeninUI.Theme.Primary,
		Sidebar = XeninUI.Theme.Primary,
		Background = XeninUI.Theme.Background
	})
	self:SetDisabledCommands({})
	self:SetRichestPlayerConfig({})
	self:SetPrioritizeCanSee(true)
	self:SetShowNeedToChangeFrom(false)
	self:SetHideOnCustomCheckFail(false)
	self:SetJobSortOrder({
		"default",
		"alphabetically",
		"highestSalary",
		"lowestSalary",
		"mostPeople",
		"leastPeople"
	})
	self:SetHideModels(false)
	self:SetDashboardGeneralInfoOrder({
		"Online",
		"Money",
		"Jobs",
		"Richest Player"
	})
	self:SetDashboardTabOrder({
		"General",
		"Economy"
	})
	self:SetCheckboxStates({
		jobFavourite = true,
		jobRecent = true,
		itemsFavourite = true
	})
	self:SetSaveCheckboxStates(true)
	self:SetItemsSortOrder({
		"default",
		"alphabetically",
		"highestPrice",
		"lowestPrice"
	})
	self:SetJobLevelIndictatorEnabled(true)
	self:SetItemsLevelIndicatorEnabled(false)
	self:SetRebuildJobsOnOpen(false)

	self:SetKeybindsEnabled(true)
self:SetShowKeybindButton(true)
self:SetKeybindableItems({
    entities = true,
    weapons = true,
    shipments = true,
    ammo = true,
    vehicles = true,
    food = true
})
self:SetBlockedKeybindKeys({
    [KEY_ESCAPE] = true,
    [KEY_TAB] = true,
    [KEY_ENTER] = true,
    [KEY_SPACE] = true,
    [KEY_W] = true,
    [KEY_A] = true,
    [KEY_S] = true,
    [KEY_D] = true,
    [MOUSE_LEFT] = true,
    [MOUSE_RIGHT] = true,
    [MOUSE_MIDDLE] = true,
})

	if CLIENT then
		if IsValid(F4Menu.Frame) then
			F4Menu.Frame:Remove()
		end
	end

	F4Menu.CFG = self

	hook.Run("F4Menu.ConfigChanged", F4Menu.CFG)
end

function CONFIG:AddCategory(name, customCheck)
	F4Menu:CreateCommandCategory(name, {
		customCheck = customCheck or function()
			return true end,
		dontTranslate = true
	})
end

function CONFIG:AddCommand(category, name, command)
	local cat, id = F4Menu:GetCommandCategoryByName(category)
	if (!cat) then Error("[XENIN F4] Tried to add a command named " .. name .. ", but the category didn't exist\n")end

	F4Menu:AddCommand(id, {
		name = name,
		dontTranslate = true,
		func = function(ply)
			ply:ConCommand("say " .. command)
		end
	})
end

function CONFIG:SetRebuildJobsOnOpen(bool)
	F4Menu.Config.RebuildJobsOnOpen = bool
end

function CONFIG:SetJobLevelIndictatorEnabled(bool)
	F4Menu.Config.JobLevelIndictatorEnabled = bool
end

function CONFIG:SetItemsLevelIndicatorEnabled(bool)
	F4Menu.Config.ItemsLevelIndicatorEnabled = bool
end

function CONFIG:SetItemsSortOrder(tbl)
	F4Menu.Config.ItemsSortOrder = tbl
end

function CONFIG:SetCheckboxStates(tbl)
	F4Menu.Config.CheckboxStates = tbl
end

function CONFIG:SetSaveCheckboxStates(bool)
	F4Menu.Config.SaveCheckboxStates = bool
end

function CONFIG:SetDashboardTabOrder(tbl)
	F4Menu.Config.DashboardTabOrder = tbl
end

function CONFIG:SetDashboardGeneralInfoOrder(tbl)
	F4Menu.Config.DashboardGeneralInfoOrder = tbl
end

function CONFIG:SetHideModels(bool)
	F4Menu.Config.HideModels = bool
end

function CONFIG:SetHideOnCustomCheckFail(bool)
	F4Menu.Config.SetHideOnCustomCheckFail = bool
end

function CONFIG:SetShowNeedToChangeFrom(bool)
	F4Menu.Config.ShowNeedToChangeFrom = bool
end

function CONFIG:SetDisabledCommands(tbl)
	F4Menu.Config.DisabledCommands = tbl
end

function CONFIG:SetResolution(width, height)
	if isfunction(width) then
		F4Menu.Config.Resolution = width
	else
		F4Menu.Config.Resolution = {
			width or 1280,
			height or 750
		}
	end
end

function CONFIG:SetPrioritizeCanSee(bool)
	F4Menu.Config.PrioritizeCanSee = bool
end

function CONFIG:SetRealtimeModelsEnabled(bool)
	F4Menu.Config.RealtimeModels = bool
end

function CONFIG:SetColumnsPerRow(num)
	F4Menu.Config.ColumnsPerRow = num
end

function CONFIG:SetCloseMenuAfterJobChange(bool)
	F4Menu.Config.CloseMenuAfterJobChange = bool
end

function CONFIG:SetDefaultJobSequence(seq)
	F4Menu.Config.DefaultJobSequence = seq
end

function CONFIG:SetEasySkins(bool)
	F4Menu.Config.EasySkins = bool
end

function CONFIG:SetDebounceLength(len)
	F4Menu.Config.DebounceLength = len
end

function CONFIG:SetEmptySearchOnTabSwitch(bool)
	F4Menu.Config.EmptySearchOnTabSwitch = bool
end

function CONFIG:SetCategoriesStartExpanded(bool)
	F4Menu.Config.CategoriesStartExpanded = bool
end

function CONFIG:SetCategoriesBackgroundFullyColored(bool)
	F4Menu.Config.CategoriesBackgroundFullyColored = bool
end

function CONFIG:SetUseOfflineMoney(bool)
	F4Menu.Config.UseOfflineMoney = bool
end

function CONFIG:SetItemsOrder(tbl)
	tbl = tbl or {
		"Entities",
		"Weapons",
		"Shipments",
		"Ammo",
		"Vehicles",
		"Food"
	}

	F4Menu.Config.ItemsOrder = tbl
end

function CONFIG:SetJobSortOrder(tbl)
	tbl = tbl or {
		"default",
		"alphabetically",
		"highestSalary",
		"lowestSalary",
		"mostPeople",
		"leastPeople"
	}

	F4Menu.Config.JobSortOrder = tbl
end

function CONFIG:SetSidebarColors(tbl)
	F4Menu.Config.SidebarColors = tbl
end

function CONFIG:SetColors(tbl)
	F4Menu.Config.Colors = tbl
end

function CONFIG:SetMoneyConfig(tbl)
	tbl = tbl or {}
	tbl.CacheInterval = tbl.CacheInterval or 120
	tbl.DaysSinceLastLogin = tbl.DaysSinceLastLogin or 14
	if (tbl.IncludeBATM == false) then
		tbl.IncludeBATM = false
	else
		tbl.IncludeBATM = tbl.IncludeBATM or true
	end

	F4Menu.Config.TotalMoney = tbl
end

function CONFIG:SetRichestPlayerConfig(tbl)
	tbl = tbl or {}
	tbl.CacheInterval = tbl.CacheInterval or 1800
	if (tbl.IncludeBATM == false) then
		tbl.IncludeBATM = false
	else
		tbl.IncludeBATM = tbl.IncludeBATM or true
	end

	F4Menu.Config.RichestPlayer = tbl
end

function CONFIG:AddStaff(id, name, col, sortOrder)
	F4Menu.Config.Staff[id] = {
		str = name,
		color = col,
		sortOrder = sortOrder or 1
	}
end

function CONFIG:AddTab(tbl)
	local id = #F4Menu.Config.Tabs + 1
	F4Menu.Config.Tabs[id] = tbl
	F4Menu.Config.Tabs[id].type = "tab"
end

function CONFIG:AddURL(tbl)
	local id = #F4Menu.Config.Tabs + 1
	F4Menu.Config.Tabs[id] = tbl
	F4Menu.Config.Tabs[id].type = "url"
end

function CONFIG:AddWebsite(tbl)
	local id = #F4Menu.Config.Tabs + 1
	F4Menu.Config.Tabs[id] = tbl
	F4Menu.Config.Tabs[id].type = "website"
end

function CONFIG:AddDivider(startCol, endCol)
	F4Menu.Config.Tabs[#F4Menu.Config.Tabs + 1] = {
		type = "divider",
		startColor = startCol,
		endColor = endCol
	}
end

function CONFIG:SetActiveTab(name)
	F4Menu.Config.DefaultTab = name
end

function CONFIG:SetTitle(name)
	F4Menu.Config.Title = name
end

function CONFIG:SetXeninInventory(tbl)
	if (!tbl.enabled) then return end
	tbl.panel = "XeninInventory.XeninInventory"
	tbl.recreateOnSwitch = true

	self:AddTab(tbl)
end

function CONFIG:SetXeninCoinflips(tbl)
	if (!tbl.enabled) then return end
	tbl.panel = "Coinflip.Frame.F4"
	tbl.recreateOnSwitch = true

	self:AddTab(tbl)
end

function CONFIG:SetXeninDeathscreen(tbl)
	if (!tbl.enabled) then return end
	tbl.panel = "XeninDS.Shop"
	tbl.recreateOnSwitch = true

	self:AddTab(tbl)
end

function CONFIG:AddRule(tbl)
	table.insert(F4Menu.Config.Rules, tbl)
end

function CONFIG:SetLanguage()
	F4Menu.Language = XeninUI:Language("xenin_f4menu")
	F4Menu.Language:SetLocalLanguage("english", F4Menu.Lang.english)
	F4Menu.Language:SetActiveLanguage("english")
end

function CONFIG:SetKeybindsEnabled(bool)
    F4Menu.Config.KeybindsEnabled = bool
end

function CONFIG:SetShowKeybindButton(bool)
    F4Menu.Config.ShowKeybindButton = bool
end

function CONFIG:SetKeybindableItems(tbl)
    F4Menu.Config.KeybindableItems = tbl
end

function CONFIG:SetBlockedKeybindKeys(tbl)
    F4Menu.Config.BlockedKeybindKeys = tbl
end

function F4Menu:CreateConfig()
	local tbl = table.Copy(CONFIG)
	tbl:Init()

	return tbl
end

local builtinPhrases

local function BuiltinPhrase(phrase, replacement)
	if (builtinPhrases == nil) then
		local decoded = F4Menu.Lang and util.JSONToTable(F4Menu.Lang.english or "") or nil
		builtinPhrases = decoded and decoded.phrases or false
	end
	if (not builtinPhrases) then return nil end

	local node = builtinPhrases
	for part in string.gmatch(tostring(phrase), "[^%.]+") do
		if (not istable(node)) then return nil end
		node = node[part]
	end
	if (istable(node)) then return node end
	if (not isstring(node)) then return nil end

	for key, value in pairs(replacement or {}) do
		node = string.Replace(node, ":" .. tostring(key) .. ":", tostring(value))
	end

	return node
end

function F4Menu:GetPhrase(phrase, replacement)
	local text = F4Menu.Language and F4Menu.Language:GetPhrase(phrase, replacement)
	if (istable(text)) then return text end
	if (isstring(text) and text != "") then return text end

	local builtin = BuiltinPhrase(phrase, replacement)
	if (builtin != nil) then return builtin end

	return ""
end

function F4Menu:CreateCommandCategory(name, options)
	options = options or {}
	table.Merge(options, {
		name = name,
		commands = {}
	})
	local id = table.insert(F4Menu.Commands, options)

	local tbl = {}
	tbl.ID = id
	function tbl:AddCommand(tbl)
		local id = self.ID
		if (!id) then return self, Error("The category for " .. name .. " command doesn't seem to exist")end

		F4Menu:AddCommand(id, tbl)

		return self
	end

	return tbl
end

function F4Menu:AddCommand(cat, tbl)
	self.Commands[cat].commands[#self.Commands[cat].commands + 1] = tbl
end

function F4Menu:GetCommandCategoryByName(name)
	for i, v in ipairs(F4Menu.Commands) do
		if (v.name != name) then continue end

		return v, i
	end
end

if (CLIENT and F4Menu.Language and F4Menu.Language.SetLocalLanguage) then
	F4Menu.Language:SetLocalLanguage("english", F4Menu.Lang.english)
end

