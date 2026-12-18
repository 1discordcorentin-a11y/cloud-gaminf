-- oink.industries
-- lua source: addons/mutiny/lua/jblacklist/sh_notify.lua
if SERVER then

	util.AddNetworkString("jBlacklist_Notify")
end

JBLACKLIST_NOTIFYENUM_WINDOW = 1
JBLACKLIST_NOTIFYENUM_POPUP = 2
JBLACKLIST_NOTIFYENUM_CHAT = 3

local Enum_ConfigValues = {
	[JBLACKLIST_NOTIFYENUM_WINDOW] = "PLAY_NOTIFICATION_SOUND_WINDOW",
	[JBLACKLIST_NOTIFYENUM_POPUP] = "PLAY_NOTIFICATION_SOUND_POPUP",
	[JBLACKLIST_NOTIFYENUM_CHAT] = "PLAY_NOTIFICATION_SOUND_CHAT"
}

function jBlacklist.Notify( Type, Message, ply, silent)

	silent = silent or false

	if SERVER then

		net.Start("jBlacklist_Notify")
			net.WriteInt(Type,3)
			net.WriteString(Message)
			net.WriteBool(silent)

		if ply then net.Send(ply) else net.Broadcast() end

	else

		if Type == JBLACKLIST_NOTIFYENUM_WINDOW then

			if XeninUI and XeninUI.SimpleQuery then

				XeninUI:SimpleQuery("JBlacklist - " .. jBlacklist.LoadedLanguage["TITLE_NOTIFICATION"], Message, jBlacklist.LoadedLanguage["OK"], function() end)
				jBlacklist.ConNotify("NOTIFICATION", Message)

			else

			local Window = Derma_Message(Message,"JBlacklist - " .. jBlacklist.LoadedLanguage["TITLE_NOTIFICATION"],jBlacklist.LoadedLanguage["OK"])

			Window.Paint = function( _, w, h)
				surface.SetDrawColor(61,61,61)
				surface.DrawRect(0,0,w,h)

				surface.SetDrawColor(36,36,36)
				surface.DrawRect(0,0,w,23)

				surface.SetDrawColor(31,31,31)
				surface.DrawOutlinedRect(0,0,w,h)
			end

			local OK_Button = Window:GetChildren()[6]:GetChildren()[1]

			OK_Button.Paint = function( s, w, h)
				surface.SetDrawColor(s:IsDown() and Color(110,110,110) or s:IsHovered() and Color(120,120,120) or Color(100,100,100))
				surface.DrawRect(0,0,w,h)

				surface.SetDrawColor(36,36,36)
				surface.DrawOutlinedRect(0,0,w,h)
			end

			OK_Button:SetTextColor(Color(255,255,255))

			jBlacklist.ConNotify("NOTIFICATION", Message)

			end

		elseif Type == JBLACKLIST_NOTIFYENUM_POPUP then

			notification.AddLegacy(Message,NOTIFY_ERROR,10)
			jBlacklist.ConNotify("NOTIFICATION", Message)

		elseif Type == JBLACKLIST_NOTIFYENUM_CHAT then

			MutinyChat.AddText("Blacklist", Color(28, 117, 219), "[JBlacklist] ", silent == true and Color(50,50,50), silent == true and ("(" .. jBlacklist.LoadedLanguage["ISSUE_SILENT"] .. ") "), Color(255,255,255), Message)

		end

		if jBlacklist.Configuration.GetConfigValue( Enum_ConfigValues[Type] ) == false then return end

		surface.PlaySound("buttons/button16.wav")

	end

end

function jBlacklist.ConNotify( Title, Message )

	print("[JBLACKLIST] : [" .. Title .. "] : " .. Message)

end

if CLIENT then

	function jBlacklist.DermaQuery( subtitle, confirmFunc, cancelFunc)

		confirmFunc = confirmFunc or function( ) end
		cancelFunc = cancelFunc or function( ) end

		if XeninUI and jBlacklist.UI then
			jBlacklist.UI.Confirm(jBlacklist.LoadedLanguage["TITLE_QUERY"], subtitle, confirmFunc, jBlacklist.LoadedLanguage["CONFIRM"], jBlacklist.LoadedLanguage["CANCEL"])
			return
		end

		local Window = Derma_Query(subtitle,"JBlacklist - " .. jBlacklist.LoadedLanguage["TITLE_QUERY"],jBlacklist.LoadedLanguage["CONFIRM"],confirmFunc, jBlacklist.LoadedLanguage["CANCEL"] ,cancelFunc)

		Window.Paint = function( _, w, h)
			surface.SetDrawColor(61,61,61)
			surface.DrawRect(0,0,w,h)

			surface.SetDrawColor(36,36,36)
			surface.DrawRect(0,0,w,23)

			surface.SetDrawColor(31,31,31)
			surface.DrawOutlinedRect(0,0,w,h)
		end

		local Buttons = Window:GetChildren()[6]:GetChildren()

		for i = 1,2 do

			local curButton = Buttons[i]

			curButton:SetTextColor(Color(255,255,255))

			curButton.Paint = function( s, w, h )

				surface.SetDrawColor(s:IsDown() and Color(110,110,110) or s:IsHovered() and Color(120,120,120) or Color(100,100,100))
				surface.DrawRect(0,0,w,h)

				surface.SetDrawColor(36,36,36)
				surface.DrawOutlinedRect(0,0,w,h)

			end

		end

	end

	function jBlacklist.StringRequest( subtitle, default, confirmFunc, cancelFunc)

		confirmFunc = confirmFunc or function( ) end
		cancelFunc = cancelFunc or function( ) end

		if XeninUI and jBlacklist.UI then
			return jBlacklist.UI.TextPrompt({
				title = jBlacklist.LoadedLanguage["TITLE_STRINGREQUEST"],
				desc = subtitle,
				default = default,
				onConfirm = confirmFunc,
				onCancel = cancelFunc,
			})
		end

		local Window = Derma_StringRequest("JBlacklist - " .. jBlacklist.LoadedLanguage["TITLE_STRINGREQUEST"],subtitle,default,confirmFunc,cancelFunc,jBlacklist.LoadedLanguage["CONFIRM"], jBlacklist.LoadedLanguage["CANCEL"])

		Window.Paint = function( _, w, h)
			surface.SetDrawColor(61,61,61)
			surface.DrawRect(0,0,w,h)

			surface.SetDrawColor(36,36,36)
			surface.DrawRect(0,0,w,23)

			surface.SetDrawColor(31,31,31)
			surface.DrawOutlinedRect(0,0,w,h)
		end

		local WindowChildren = Window:GetChildren()

		WindowChildren[5]:GetChildren()[2].Paint = function( s, w, h)

			surface.SetDrawColor(Color(100,100,100))
			surface.DrawRect(0,0,w,h)

			surface.SetDrawColor(36,36,36)
			surface.DrawOutlinedRect(0,0,w,h)
			s:DrawTextEntryText(Color(255,255,255),Color(158, 217, 255),Color(0,0,0))

		end

		local Buttons = WindowChildren[6]:GetChildren()

		for i = 1,2 do

			local curButton = Buttons[i]

			curButton:SetTextColor(Color(255,255,255))

			curButton.Paint = function( s, w, h )

				surface.SetDrawColor(s:IsDown() and Color(110,110,110) or s:IsHovered() and Color(120,120,120) or Color(100,100,100))
				surface.DrawRect(0,0,w,h)

				surface.SetDrawColor(36,36,36)
				surface.DrawOutlinedRect(0,0,w,h)

			end

		end

		return Window

	end

	net.Receive("jBlacklist_Notify",function(  )

		local type = net.ReadInt(3)
		local msg = net.ReadString()
		local silent = net.ReadBool()

		jBlacklist.Notify( type, msg, nil, silent)
	end)

end
