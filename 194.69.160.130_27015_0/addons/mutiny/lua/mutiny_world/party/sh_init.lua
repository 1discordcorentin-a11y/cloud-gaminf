-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_world/party/sh_init.lua

PARTY.List = {}

PARTY_CHANGETYPE_NAME = 1
PARTY_CHANGETYPE_DESC = 2

PARTY_JOINMODE_PUBLIC = 1
PARTY_JOINMODE_INVITE = 2

PARTY_FF_OFF = 1
PARTY_FF_ON = 2

PARTY_ERROR_NAME_TAKEN					= 0
PARTY_ERROR_NAME_EMPTY					= 1
PARTY_ERROR_NAME_SHORT					= 2
PARTY_ERROR_NAME_LONG					= 3
PARTY_ERROR_NAME_CHAR					= 4
PARTY_ERROR_NAME_BLACKLISTED			= 5
PARTY_ERROR_NAME_WHITESPACES			= 6
PARTY_ERROR_NAME_STARTEND_WHITESPACE	= 7
PARTY_ERROR_NAME_NUMBERS				= 8

PARTY_ERROR_DESC_LONG					= 1
PARTY_ERROR_DESC_CHAR					= 2
PARTY_ERROR_DESC_STARTEND_WHITESPACE	= 3

PARTY_ERROR_JOIN_INVALID		= 1
PARTY_ERROR_JOIN_ALREADYINPARTY = 2
PARTY_ERROR_JOIN_MAXMEMBERS 	= 3
PARTY_ERROR_JOIN_NOINVITE		= 4

PARTY_ERROR_INVITE_INVALID			= 1
PARTY_ERROR_INVITE_PARTYISFULL		= 2
PARTY_ERROR_INVITE_ACTIVE			= 3
PARTY_ERROR_INVITE_ALREADYINPARTY	= 4
PARTY_ERROR_INVITE_COOLDOWN 		= 5
PARTY_ERROR_INVITE_BLOCKEDBYUSER	= 6

PARTY_ERROR_LEAVE_INVALID	= 1
PARTY_ERROR_LEAVE_NOMEMBER	= 2

PARTY_ERROR_DISBAND_PERMISSION = 1

PARTY_ERROR_CHANGEOWNER_INVALID 	= 1
PARTY_ERROR_CHANGEOWNER_NOMEMBER 	= 2

PARTY_INVITE_ACCEPT		= 1
PARTY_INVITE_DECLINE	= 2
PARTY_INVITE_TIMEOUT	= 3

PARTY_LEAVE_DISCONNECT = 0
PARTY_LEAVE_NORMAL	= 1
PARTY_LEAVE_KICKED	= 2
PARTY_LEAVE_DISBAND = 3

PARTY_REMOVE_INVALID	= 1
PARTY_REMOVE_EMPTY 		= 2
PARTY_REMOVE_DISBAND 	= 3

PARTY_UPDATE_FULL		= 1
PARTY_UPDATE_NAME		= 2
PARTY_UPDATE_DESC		= 3
PARTY_UPDATE_PARTY		= 4
PARTY_UPDATE_MEMBERS	= 5
PARTY_UPDATE_JOINMODE	= 6
PARTY_UPDATE_INVITES	= 7
PARTY_UPDATE_JOINMODE	= 8
PARTY_UPDATE_FF	= 9
PARTY_UPDATE_PASSWORD	= 10

function PARTY:Debug( s )
	print( "<PARTY>" .. s )
end

if CLIENT then
	CreateClientConVar( "party_block_invites", "0", true, true )
	CreateClientConVar( "party_disable_hud", "1", true, true )
	CreateClientConVar( "party_disable_halo", "1", true, true )
	CreateClientConVar( "party_disable_stencil", "0", true, true )
	CreateClientConVar( "party_disable_ping_chat", "0", true, false )
	CreateClientConVar( "party_disable_death_sound", "0", true, false )
end

PARTY.Resources:SH( "config" )
PARTY.Resources:SH( "sh_funcs" )
PARTY.Resources:SH( "sh_party_meta" )
PARTY.Resources:SH( "sh_player" )

PARTY.Resources:SV( "sv_player" )
PARTY.Resources:SV( "sv_net" )
PARTY.Resources:SV( "sv_misc" )

PARTY.Resources:CL( "cl_net" )
PARTY.Resources:CL( "cl_interface" )

PARTY.Resources:VGUI( "frame" )
PARTY.Resources:VGUI( "config" )
PARTY.Resources:VGUI( "party" )
PARTY.Resources:VGUI( "invite" )
PARTY.Resources:VGUI( "invite_row" )
PARTY.Resources:VGUI( "member_row" )
PARTY.Resources:VGUI( "create" )
PARTY.Resources:VGUI( "parties" )
PARTY.Resources:VGUI( "party_row" )
PARTY.Resources:VGUI( "party_view" )
PARTY.Resources:VGUI( "prefix" )
PARTY.Resources:VGUI( "password" )
PARTY.Resources:VGUI( "passwordenter" )
PARTY.Resources:VGUI( "name_desc_change" )
PARTY.Resources:VGUI( "invite_popup" )
PARTY.Resources:VGUI( "teamdisplay" )
PARTY.Resources:VGUI( "teamdisplay_row" )
PARTY.Resources:VGUI( "notifdisplay" )
PARTY.Resources:VGUI( "questionpopup" )
PARTY.Resources:SV( "sv_ping" )
PARTY.Resources:CL( "cl_ping" )
