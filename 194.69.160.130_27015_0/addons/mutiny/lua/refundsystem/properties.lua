-- oink.industries
-- lua source: addons/mutiny/lua/refundsystem/properties.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local function requestrefundata( id )

	net.Start("refund_requestdataadmin")
	net.WriteString( id )
	net.SendToServer()

end

properties.Add("openrefundinv",
{
	MenuLabel	=	"Open Refund inventory",
	Order		=	8000,
	MenuIcon	=	"icon16/package_green.png",

	Filter		=	function( self, ent, ply )

						if ( !IsValid( ent ) || !IsValid( ply ) ) then return false end
						if ( !ent:IsPlayer() ) then return false end
						if ent:IsBot() then return end
						if ply:IsAdmin() or table.HasValue( RFSYS.Config.AdminGroups, ply:GetUserGroup() ) then

							return true

						else

							return false

						end

					end,

	Action		=	function( self, ent )

						requestrefundata( ent:SteamID() )

					end,

	Receive		=	function( self, length, ply )

					end

})

