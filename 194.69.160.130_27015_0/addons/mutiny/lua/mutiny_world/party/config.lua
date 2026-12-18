-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_world/party/config.lua

PARTY.Config = {
	invite_timeout = 30,
	ChatCommands = {
		["!party"] = true,
	},
	Cooldowns = {
		invite = 5,
	},
	MaxMembers = {
		normal = 16,
		premium = 16
	},
	InviteErrors = {
		[PARTY_ERROR_INVITE_INVALID]		= "Player is invalid (disconnected?)",
		[PARTY_ERROR_INVITE_PARTYISFULL]	= "Party is full",
		[PARTY_ERROR_INVITE_ACTIVE]			= "Player already has a pending invite",
		[PARTY_ERROR_INVITE_ALREADYINPARTY] = "Player is already in a party",
		[PARTY_ERROR_INVITE_COOLDOWN]		= "You have to wait before you invite this player again",
		[PARTY_ERROR_INVITE_BLOCKEDBYUSER]	= "Player has blocked invites"
	},
	InviteErrorsShort = {
		[PARTY_ERROR_INVITE_INVALID]		= "Invalid",
		[PARTY_ERROR_INVITE_ACTIVE]			= "Active invite",
		[PARTY_ERROR_INVITE_ALREADYINPARTY] = "In party",
		[PARTY_ERROR_INVITE_COOLDOWN]		= "Cooldown: %s",
		[PARTY_ERROR_INVITE_BLOCKEDBYUSER]	= "Blocked invites"
	},
	NameErrors = {
		[PARTY_ERROR_NAME_TAKEN]				= "Already taken",
		[PARTY_ERROR_NAME_EMPTY]				= "Can't be empty",
		[PARTY_ERROR_NAME_SHORT]				= "Too short",
		[PARTY_ERROR_NAME_LONG]					= "Too long",
		[PARTY_ERROR_NAME_CHAR]					= "Contains illegal character(s)",
		[PARTY_ERROR_NAME_BLACKLISTED]			= "Contains blacklisted string",
		[PARTY_ERROR_NAME_WHITESPACES]			= "Contains too many whitespaces",
		[PARTY_ERROR_NAME_STARTEND_WHITESPACE]	= "Can't start/end with a whitespace",
		[PARTY_ERROR_NAME_NUMBERS]				= "Can't have more numbers than letters"
	},
	DescErrors = {
		[PARTY_ERROR_DESC_LONG]					= "Too long (max. 64 chars)",
		[PARTY_ERROR_DESC_CHAR]					= "Contains illegal character(s)",
		[PARTY_ERROR_DESC_STARTEND_WHITESPACE]	= "Can't start or end with a whitespace"
	}
}
