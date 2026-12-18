-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/mining/client/mutiny_mining_client.lua
MUTINY_Mining.Colors = MUTINY_Mining.Colors or {}
MUTINY_Mining.Materials = MUTINY_Mining.Materials or {}

MUTINY_Mining.ScrW = ScrW()
MUTINY_Mining.ScrH = ScrH()

MUTINY_Mining.Theme = setmetatable({
	Text = color_white,
	TextDim = Color(200, 205, 215),
	TextMuted = Color(130, 140, 155),
	Gold = Color(255, 215, 0),
	Silver = Color(192, 192, 192),
	Bronze = Color(205, 127, 50),
	Disabled = Color(65, 70, 80),
}, {
	__index = function(_, key)
		if not XeninUI or not XeninUI.Theme then return color_white end
		local xt = XeninUI.Theme
		local map = {
			Accent = xt.Primary,
			AccentLight = xt.Accent or xt.Primary,
			AccentDark = xt.Primary,
			Card = xt.Navbar,
			CardHover = xt.Navbar,
			CardDark = xt.Background,
			Background = xt.Background,
			Navbar = xt.Navbar,
			Green = xt.Green,
			GreenLight = xt.Green,
			GreenDark = xt.GreenDark or xt.Green,
			Red = xt.Red,
			RedLight = xt.Red,
			Bar = xt.Background,
		}
		return map[key] or xt[key]
	end
})

MUTINY_Mining.Materials.CheckmarkIcon = Material( "materials/craphead_scripts/mining/gui/checkmark.png", "noclamp smooth" )
MUTINY_Mining.Materials.CloseIcon = Material( "materials/craphead_scripts/mining/gui/close.png", "noclamp smooth" )
MUTINY_Mining.Materials.BackIcon = Material( "materials/craphead_scripts/mining/gui/arrowbtn.png", "noclamp smooth" )
MUTINY_Mining.Materials.CrosshairIcon = Material( "materials/craphead_scripts/mining/hud/crosshair.png", "noclamp smooth" )
MUTINY_Mining.Materials.AutoFillIcon = Material( "materials/craphead_scripts/mining/gui/autofill.png", "noclamp smooth" )
MUTINY_Mining.Materials.WavingHand = Material( "materials/craphead_scripts/mining/gui/waving_hand.png", "noclamp smooth" )

MUTINY_Mining.Materials.ArrowUpIcon = Material( "materials/craphead_scripts/mining/gui/increase.png", "noclamp smooth" )
MUTINY_Mining.Materials.ArrowDownIcon = Material( "materials/craphead_scripts/mining/gui/decrease.png", "noclamp smooth" )
MUTINY_Mining.Materials.ArrowExchangeIcon = Material( "materials/craphead_scripts/mining/gui/arrow_exchange.png", "noclamp smooth" )

MUTINY_Mining.Materials.MenuDashboard = Material( "materials/craphead_scripts/mining/gui/dashboard.png", "noclamp smooth" )
MUTINY_Mining.Materials.MenuInventory = Material( "materials/craphead_scripts/mining/gui/inventory.png", "noclamp smooth" )
MUTINY_Mining.Materials.MenuSkills = Material( "materials/craphead_scripts/mining/gui/skills.png", "noclamp smooth" )
MUTINY_Mining.Materials.MenuCrafting = Material( "materials/craphead_scripts/mining/gui/crafting.png", "noclamp smooth" )
MUTINY_Mining.Materials.MenuLeaderboard = Material( "materials/craphead_scripts/mining/gui/leaderboard.png", "noclamp smooth" )
MUTINY_Mining.Materials.MenuTransactions = Material( "materials/craphead_scripts/mining/gui/transactions.png", "noclamp smooth" )
MUTINY_Mining.Materials.MenuStats = Material( "materials/craphead_scripts/mining/gui/stats.png", "noclamp smooth" )
MUTINY_Mining.Materials.MenuOptions = Material( "materials/craphead_scripts/mining/gui/options.png", "noclamp smooth" )

MUTINY_Mining.Materials.Diamond = Material( "materials/craphead_scripts/mining/hud/diamond.png", "noclamp smooth" )
MUTINY_Mining.Materials.StripesBG = Material( "materials/craphead_scripts/mining/gui/bg_stripes.png", "noclamp smooth" )
MUTINY_Mining.Materials.SkillsInfo = Material( "materials/craphead_scripts/mining/gui/skills/info.png", "noclamp smooth" )

MUTINY_Mining.Materials.SkillsPlus = Material( "materials/craphead_scripts/mining/gui/skills/plus.png", "noclamp smooth" )
MUTINY_Mining.Materials.SkillsMinus = Material( "materials/craphead_scripts/mining/gui/skills/minus.png", "noclamp smooth" )

MUTINY_Mining.Materials.CraftingInspect = Material( "materials/craphead_scripts/mining/gui/crafting/inspect.png", "noclamp smooth" )
MUTINY_Mining.Materials.CraftingCost = Material( "materials/craphead_scripts/mining/gui/crafting/dollar.png", "noclamp smooth" )

MUTINY_Mining.Materials.LeaderboardFirst = Material( "materials/craphead_scripts/mining/gui/leaderboards/first.png", "noclamp smooth" )
MUTINY_Mining.Materials.LeaderboardSecond = Material( "materials/craphead_scripts/mining/gui/leaderboards/second.png", "noclamp smooth" )
MUTINY_Mining.Materials.LeaderboardThird = Material( "materials/craphead_scripts/mining/gui/leaderboards/third.png", "noclamp smooth" )

MUTINY_Mining.Colors.GrayBG = Color( 30, 30, 30, 255 )
MUTINY_Mining.Colors.GrayFront = Color( 22, 22, 22, 255 )
MUTINY_Mining.Colors.GrayAlpha = Color( 22, 22, 22, 225 )
MUTINY_Mining.Colors.Green = Color( 52, 178, 52, 255 )
MUTINY_Mining.Colors.Red = Color( 201, 29, 29, 255 )
MUTINY_Mining.Colors.WhiteAlpha = Color( 255, 255, 255, 5 )
MUTINY_Mining.Colors.WhiteAlpha2 = Color( 255, 255, 255, 100 )
MUTINY_Mining.Colors.GMSBlue = Color( 52, 152, 219, 255 )

function MUTINY_Mining.IsPlayerLoadedIn()
	if IsValid( LocalPlayer() ) then
		net.Start( "MUTINY_Mining_Net_HUDPaintLoad" )
		net.SendToServer()
		hook.Remove( "HUDPaint", "MUTINY_Mining.IsPlayerLoadedIn" )
	end
end
hook.Add( "HUDPaint", "MUTINY_Mining.IsPlayerLoadedIn", MUTINY_Mining.IsPlayerLoadedIn )

net.Receive( "MUTINY_Mining_Net_PlayerInventory", function( length, ply )
	local ply = LocalPlayer()
	ply.MUTINY_Mining_Inventory = {
		["Gold"] = net.ReadUInt( 32 ),
		["Stone"] = net.ReadUInt( 32 ),
		["Iron"] = net.ReadUInt( 32 ),
		["Diamond"] = net.ReadUInt( 32 ),
		["Ruby"] = net.ReadUInt( 32 ),
		["Amethyst"] = net.ReadUInt( 32 ),
		["Rare"] = net.ReadUInt( 32 ),
		["Emerald"] = net.ReadUInt( 32 ),
		["Bloodstone"] = net.ReadUInt( 32 ),
	}
end )

MUTINY_Mining.Leaderboards = MUTINY_Mining.Leaderboards or {}
net.Receive( "MUTINY_Mining_Net_Leaderboards", function( len, ply )
	local ply = LocalPlayer()
	local temp_table = {}
	local leaderboard = net.ReadString()
	local amount_of_entries = net.ReadUInt( 5 )
	for i = 1, amount_of_entries do
		temp_table[ i ] = {
			Name = net.ReadString(),
			Amount = net.ReadDouble(),
		}
	end
	MUTINY_Mining.Leaderboards[ leaderboard ] = temp_table
end )

MUTINY_Mining.MineralPrices = MUTINY_Mining.MineralPrices or {}
net.Receive( "MUTINY_Mining_Net_MineralPrices", function( length, ply )
	local amount_of_entries = net.ReadUInt( 4 )
	for i = 1, amount_of_entries do
		local name = net.ReadString()
		local price = net.ReadDouble()
		local change = net.ReadDouble()
		MUTINY_Mining.MineralPrices[ name ] = {
			Name = name,
			Price = price,
			Change = change,
		}
	end
end )

net.Receive( "MUTINY_Mining_Net_PlayerSkills", function( length, ply )
	local ply = LocalPlayer()
	ply.MUTINY_Mining_Skills = {
		["Points"] = net.ReadUInt( 10 ),
		["Capacity"] = net.ReadUInt( 10 ),
		["Extraction"] = net.ReadUInt( 10 ),
		["Experience"] = net.ReadUInt( 10 ),
		["Speed"] = net.ReadUInt( 10 ),
		["Payout"] = net.ReadUInt( 10 ),
		["Chance"] = net.ReadUInt( 10 ),
	}
end )

net.Receive( "MUTINY_Mining_Net_PlayerStats", function( length, ply )
	local ply = LocalPlayer()
	ply.MUTINY_Mining_Stats = {
		["MineralsMined"] = net.ReadUInt( 32 ),
		["MineralsSold"] = net.ReadUInt( 32 ),
		["MoneyEarned"] = net.ReadUInt( 32 ),
	}
end )

net.Receive( "MUTINY_Mining_Net_PlayerTransactions", function( len, ply )
	local ply = LocalPlayer()
	local amount_of_entries = net.ReadUInt( 6 )
	ply.MUTINY_Mining_Transactions = MUTINY_Mining_Transactions or {}
	for i = 1, amount_of_entries do
		ply.MUTINY_Mining_Transactions[ i ] = {
			Mineral = net.ReadString(),
			Amount = net.ReadUInt( 32 ),
			Price = net.ReadUInt( 32 ),
			TimeStamp = net.ReadString(),
		}
	end
end )

net.Receive( "MUTINY_Mining_Net_PlayerXP", function( length, ply )
	local ply = LocalPlayer()
	ply.MUTINY_Mining_Experience = {
		["xp"] = net.ReadUInt( 32 ),
		["level"] = net.ReadUInt( 32 ),
	}
	ply.MUTINY_Mining_JackhammerCooling = net.ReadFloat()
	local show = net.ReadBool()
	if show then
		LocalPlayer().MUTINY_Mining_ShowHUD = CurTime() + MUTINY_Mining.Config.HUDShowTime
	end
end )

