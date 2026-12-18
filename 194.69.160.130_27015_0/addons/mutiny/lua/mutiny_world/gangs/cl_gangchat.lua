-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_world/gangs/cl_gangchat.lua
local NAME_COLOR = Color( 255, 255, 255 )
local MESSAGE_COLOR = Color( 219, 219, 219 )

net.Receive( "Mutiny.GangChat", function()
	local col = net.ReadColor()
	local name = net.ReadString()
	local message = net.ReadString()

	chat.AddText( col, "[Gang] ", NAME_COLOR, name .. ": ", MESSAGE_COLOR, message )
	chat.PlaySound()
end )

