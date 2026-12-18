-- oink.industries
-- lua source: addons/mutiny/lua/scb/sh_scb_config.lua
if SCB_LOADED then return end

local config = scb.config

config.chatbox_title = "discord.gg/MUTINY"

config.timestamps_format = "%I:%M:%S %p"

config.parse_in_chat = true

config.hide_language_sign = true

config.enable_custom_join_messages = false

config.enable_custom_leave_messages = true

config.enable_avatars = true

config.permissions = {

	menu = {
		"superadmin",
		"76561198261855442",
		"STEAM_0:0:150794857",
	},

	rainbow = {
		"superadmin",
		"admin",
                "t-moderator",
"senior-moderator",
"administrator",
"headadmin",
"serverdirector",
		"vip",
		"vip+",
"mvp",
"mvp+",
"moderator",
"senioradmin",
"gamemaker",
"reserve-staff",
	},

	flashing = {
		true,
	},

	colored_texts = {
		true,
	},

	custom_emojis = {
		true,
		"superadmin",
	}
}

config.colors = {
	red = "f44336",
	pink = "E91E63",
	purple = "9C27B0",
	blue = "1773c4",
	cyan = "00BCD4",
	green = "4CAF50",
	yellow = "FFEB3B",
	orange = "FF9800",
	brown = "7b5804",
	grey = "9E9E9E",
	white = "E0E0E0",
	black = "080808"
}

scb.language = {
	save = "SAVE",
	cancel = "CANCEL",
	edit = "Edit",
	search = "Search...",
	team = "TEAM",
	dead = "*DEAD* ",
	console = "Console",
	remove = "Remove",

	type_something = "type something...",

	settings_title = "Settings",

	client_title = "Client",
	tags_title = "Tags",
	emojis_title = "Emojis",

	show_avatars = "Show avatars",
	show_time = "Show timestapms",
	disable_rainbow = "Disable rainbow colors",
	disable_flashing = "Disable flashing texts",
	blur_theme = "Blur theme",
	join_messages = "Join/Disconnect messages",
	scale = "Scale",
	messages_fade = "Messages fade out time",
	max_messages = "Max messages",
	reset_size = "Reset chatbox size",
	reset_position = "Reset chatbox position",
	clear_reload = "Clear & Reload images (can fix problems if some images are outdated or not loading)",

	add_tag = "Add Tag",
	tag_owner = "SteamID/SteamID64/Rank",
	tag = "Tag",

	add_emoji = "Add Emoji",
	emoji_name = "Name",
	emoji_url = "URL",

	copy_text = "Copy Text",
	copy_message = "Copy Message",
	copy_steamid = "Copy Steamid",
	copy_steamid64 = "Copy Steamid64",
	show_profile = "Show Player Profile",
	copy_time = "Copy Message Time",
	copy_url = "Copy URL",

	bot_joined = "{#1773c4 NAME} joined the game",
	bot_left = "{#f44336 NAME} left the game",

	player_connecting = "{#1773c4 NAME} is connecting",
	player_left = "",

	select_player = "Select Player",
	search_players = "Search players...",
	pm_notification = "wants to chat with you",
	blocked_player = "You have been blocked by this player.",
	blocked_message = "(blocked message)",
	block_player = "Block",
	unblock_player = "Unblock",
	send_message = "Message",
	chat_tab = "Chat",
}
