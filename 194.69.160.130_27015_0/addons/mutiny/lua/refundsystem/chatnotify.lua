-- oink.industries
-- lua source: addons/mutiny/lua/refundsystem/chatnotify.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

RFSYS.Notify = RFSYS.Notify or {}
RFSYS.Notify.consoleprefix   = "[Refund] "
RFSYS.Notify.plyprefix       = "[Refund] "
RFSYS.Notify.prefixColor     = Color(160, 160, 255)

if SERVER then

  util.AddNetworkString("RFSYS.Notify.Notify")

else

  net.Receive("RFSYS.Notify.Notify",function()

    local color = net.ReadColor()
    local msg = net.ReadString()

    if not msg or not color then return end

    MutinyChat.AddText("Refunds",  RFSYS.Notify.prefixColor, RFSYS.Notify.plyprefix, color, msg)
    chat.PlaySound()

  end)

end

function RFSYS.Notify:NotifyPlayer( ply, color, msg )

  if SERVER then

    if not IsValid( ply ) or not color or ( ( not msg ) and IsColor( color ) )  then
      Error(RFSYS.Notify.consoleprefix.."Invalid request for notifing a player")
      return
    end

    if not msg then
      msg = color
      color = Color(230,230,230)
    end

    net.Start("RFSYS.Notify.Notify")
    net.WriteColor( color )
    net.WriteString( msg )
    net.Send( ply )

  else

    if ply != LocalPlayer() then
      Error(RFSYS.Notify.consoleprefix.."Cause you are running this function clientside you are only allowed to notify yourself!")
      return
    end

    if not msg then
      msg = color
      color = Color(230,230,230)
    end

    MutinyChat.AddText("Refunds",  RFSYS.Notify.prefixColor, RFSYS.Notify.plyprefix, color, msg)
    chat.PlaySound()

  end

end

function RFSYS.Notify:IsAllowedToGetMsg( ply, whitelist, exeptions )

  for k,v in pairs( exeptions ) do
    if not isstring( v ) then
      if ply == v then
        return whitelist
      end
    else
      if ply:IsUserGroup( v ) then return whitelist end
    end
  end

  return !whitelist

end

function RFSYS.Notify:NotifyAllPlayer( color, msg, whitelist, exeptions )

  if SERVER then

    if not color or ( ( not msg ) and IsColor( color ) )  then
      Error(RFSYS.Notify.consoleprefix.."Invalid request for notifing a player")
      return
    end

    if not msg then
      msg = color
      color = Color(230,230,230)
    end

    if not whitelist then

      for k,v in pairs( player.GetAll() ) do

        net.Start("RFSYS.Notify.Notify")
        net.WriteColor( color )
        net.WriteString( msg )
        net.Send( v )

      end

      return

    end

    if not exeptions and not isbool(whitelist) then
      exeptions = whitelist
      whitelist = false
    end

    for k,v in pairs( player.GetAll() ) do
      print( v, whitelist, exeptions )
      if self:IsAllowedToGetMsg( v, whitelist, exeptions ) then

        net.Start("RFSYS.Notify.Notify")
        net.WriteColor( color )
        net.WriteString( msg )
        net.Send( v )

      end

    end

  else

    Error(RFSYS.Notify.consoleprefix.."This function is serverside only!")

  end

end


