-- oink.industries
-- lua source: addons/mutiny/lua/threebow/sh_util.lua

if(SERVER) then
	util.AddNetworkString("ThreebowNotify")
end

NOTIFY_GENERIC	= 0
NOTIFY_ERROR	= 1
NOTIFY_UNDO		= 2
NOTIFY_HINT		= 3
NOTIFY_CLEANUP	= 4

function Threebow.Notify(ply, notifType, length, str)
	if(SERVER) then
		if(!IsValid(ply)) then
			MsgC(Color(0, 0, 255), "[Threebow] ", Color(255, 255, 255, 255), str, "\n")
			return
		end

		net.Start("ThreebowNotify")
		net.WriteUInt(notifType, 8)
		net.WriteUInt(length, 8)
		net.WriteString(str)
		net.Send(ply)
	else
		surface.PlaySound("buttons/lightswitch2.wav")
		MsgC(Color(0, 0, 255), "[Threebow] ", Color(255, 255, 255, 255), str, "\n")
		notification.AddLegacy(str, notifType, length)
	end
end

if(CLIENT) then
	net.Receive("ThreebowNotify", function()
		Threebow.Notify(LocalPlayer(), net.ReadUInt(8), net.ReadUInt(8), net.ReadString())
	end)
end

function Threebow.CreatePrinter(prefix, color)
	return function(str)
		MsgC(color, "[", prefix, "] ", color_white, str, "\n")
	end
end
