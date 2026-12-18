-- oink.industries
-- lua source: addons/mutiny/lua/refundsystem/config.lua
local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

RFSYS = RFSYS or {}
RFSYS.Config = RFSYS.Config or {}
RFSYS.refund = RFSYS.refund or {}
RFSYS.LANG = RFSYS.LANG or {}
RFSYS.SessionID = RFSYS.SessionID or nil
RFSYS.ENUM = RFSYS.ENUM or {}
RFSYS.COLORS = RFSYS.COLORS or {}

RFSYS.ENUM.ENT = 0
RFSYS.ENUM.PRINT = 1
RFSYS.ENUM.WEP = 2
RFSYS.ENUM.MONEY = 3

RFSYS.Config.ShouldRefundonRestart = true

RFSYS.Config.ShouldRefundonCleanup = true

RFSYS.Config.CommandCoolDown = 30

RFSYS.Config.RateMoney = 1

RFSYS.Config.AdminGroups = { "administrator", "superadmin", "headadmin", "senior-moderator", "senioradmin", "serverdirector" }

RFSYS.Config.RefundChatCom = { "!refund", "/refund" }

RFSYS.Config.RankMoneyLimit = {
	["superadmin"] = 999999999999,
	["headadmin"] = 999999999999,
	["serverdirector"] = 999999999999,
        ["senior-moderator"] = 25000000,
        ["administrator"] = 50000000,
		["senioradmin"] = 100000000,
}

RFSYS.Config.MoneyPayType = "pocket"

RFSYS.Config.SearchForUpdate = true

RFSYS.Config.TrackStats = true

RFSYS.Config.Logging = true

RFSYS.Config.DisableCustSupport = {

	["bitminer2"] = true,
	["bitminer2dlc"] = true,
	["elegantprinters"] = true,
	["gprinter"] = true,
	["mclickers"] = true,
	["advancedoilmod"] = true,
	["advancedoilmod2"] = true,
	["zcrackermaker"] = true,
	["zlawnmover"] = true,
	["zweedproduction"] = true,
	["ugprinters"] = true,
	["AdvPrinters"] = true,
	["gsecurity"] = true,
	["gammaprinter"] = true,
	["rprint"] = true,
	["zyeastbeast"] = true,
	["zoilrush"] = true,
	["circleprinters"] = true,
	["zmethlab"] = true,
	["alcmoonshine"] = true,
	["crackcook"] = true,
	["beekeeping"] = true,
	["tierprinters"] = true,
	["cigarettefac"] = true,
	["ch_bitminers"] = true,
	["oneprint"] = true,
	["sprinter"] = true,
	["zerofarm"] = true,

}

RFSYS.Config.IsWhitelistBlacklistEnts = true

RFSYS.Config.WhitelistedEntities = {

}

RFSYS.Config.IsWhitelistBlacklistWep = false

RFSYS.Config.WhitelistedWeapons = {

}

RFSYS.Config.AutoBlacklistJobWeapons = true

RFSYS.Config.DontRefundNotCanDrop = true

RFSYS.Config.WhenShouldRefundsExpire = 86400 * 3

RFSYS.Config.OpenPopuponInitSpawn = 2

local rgb = Color
RFSYS.COLORS.BackGround = rgb(99 * 0.8, 110 * 0.8, 114 * 0.8)
RFSYS.COLORS.BackGround2 = rgb(45 *1, 52 *1, 54 *1)
RFSYS.COLORS.Selected = rgb(115, 115, 115)

RFSYS.COLORS.ListTextColor = rgb(205, 205, 185)
RFSYS.COLORS.ListBoxColor = rgb(99 * 0.86, 110 * 0.86, 114 * 0.86)
RFSYS.COLORS.ListBoxColor2 = rgb(99 * 0.9, 110 * 0.9, 114 * 0.9)
RFSYS.COLORS.ListBoxHover = rgb(99 * 1.2, 110 * 1.2, 114 * 1.2)
RFSYS.COLORS.ListBoxSelected = rgb(99 * 1.4, 110 * 1.4, 114 * 1.4)

RFSYS.LANG.Cancel = "Cancel"
RFSYS.LANG.OpenMenu = "Open menu"
RFSYS.LANG.PopupTitle = "You've got pending refunds"
RFSYS.LANG.NotifyTXT = {

	[[Welcome back on the server!]],
	[[It seems that you still have items in your refund inventory. It could be that the server crashed or the map just got]],
	[[cleaned up. You should claim these as soon as possible because they might expire before you have the opportunity to]],
	[[refund them. You can still open the refund menu, after closing this window with the chat command "/refund"]],

}

RFSYS.LANG.InitialTextMessage = "Hey! You have outstanding refunds. Do !refund to claim these."

RFSYS.LANG.ChooseSessionTXT = "Choose a session down below"
RFSYS.LANG.RefundAllTXT = "Or refund everything immediately"

RFSYS.LANG.RefundChooseMenu = "This menu is only visible to administrators"
RFSYS.LANG.RefundChMenu = "Open client refund menu"
RFSYS.LANG.RefundAdMenu = "Open admin refund menu"
RFSYS.LANG.RefundAdMenuTit = "Admin Menu"
RFSYS.LANG.RefundPlyListTit = "Playerlist"
RFSYS.LANG.SearchID = "Search player by ID"
RFSYS.LANG.SearchOnline = "Search online players"

RFSYS.LANG.ItemsName = "Items"
RFSYS.LANG.PrefixWEP 	= "Weapon: "
RFSYS.LANG.PrefixENT 	= "Entity: "
RFSYS.LANG.PrefixMNY 	= "Money: "
RFSYS.LANG.PrefixPRINT 	= "Printer: "

RFSYS.LANG.AllItems = "Refund all items"
RFSYS.LANG.SelectedItems = "Refund selected items (#n)"
RFSYS.LANG.AllItemsS = "Refund all items (#n)"
RFSYS.LANG.TitleSubMenu = "Refund | Session ##s | #n Item(s) found"
RFSYS.LANG.TitleSubMenuAdmin = "Refund | Admin Refund | #n Item(s) found"
RFSYS.LANG.ReceivedMoney = "You have received #n$"
RFSYS.LANG.ReceivedMoneyBank = "You have received #n$ on your personal bank account"

RFSYS.LANG.WaitCool = [[Wait a moment before you can open the refund menu again!]]
RFSYS.LANG.NoRefunds = [[You have got no refunds]]

RFSYS.LANG.NewRefunds = [[You have got new refunds! Type "/refund" to see them]]

