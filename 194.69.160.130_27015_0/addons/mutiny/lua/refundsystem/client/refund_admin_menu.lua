-- oink.industries
-- lua source: addons/mutiny/lua/refundsystem/client/refund_admin_menu.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

RFSYS.ENUM.MONEY = RFSYS.ENUM.MONEY or 3

local function requestrefundata( id )

	net.Start("refund_requestdataadmin")
	net.WriteString( id )
	net.SendToServer()

end

local function changerefunddata( type, id, data )

	if type == "remove" then

		net.Start("refund_changedata")
		net.WriteString("remove")
		net.WriteString( id )
		net.WriteTable( data )
		net.SendToServer()

	elseif type == "reset" then

		net.Start("refund_changedata")
		net.WriteString("reset")
		net.WriteString( id )
		net.WriteTable( {} )
		net.SendToServer()

	else

		ErrorNoHalt( "[Refund] What did you just requested ?\n" )

	end

end

local function sortrefundtable( tbl )

	local finaltbl = {}

	for k,v in pairs( tbl ) do

		finaltbl[v.sessionid] = finaltbl[v.sessionid] or {}
		finaltbl[v.sessionid][v.identifier] = {  data = v.data, type = v.type, timestamp = v.timestamp }

	end

	return finaltbl

end

function RFSYS:adminchoose()
	local title = RFSYS.LANG.RefundChooseMenu
	local frame = vgui.Create("DPanel")
	frame:SetSize(380, 110)
	frame:Center()
	frame:MakePopup()

	local top = vgui.Create("DPanel", frame)
	top:Dock(TOP)
	top:SetTall(30)
	top.Paint = function(pnl, w, h)
		surface.SetDrawColor(RFSYS.COLORS.BackGround)
		surface.DrawRect(0, 0, w, h)

		surface.SetDrawColor(Color(10,10,10,255))
		surface.DrawRect(0, 28, w, 4)

		surface.SetFont("Trebuchet24")
		local sx, sy = surface.GetTextSize( title )

		local x, y = 0, h / 2

		x = 65 - (sx / 2) + 170

		draw.SimpleText(title, "HudHintTextLarge", x, h / 2, Color(212, 212, 212), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

	end

	local closeButton = vgui.Create("DButton", top)
	closeButton:Dock(RIGHT)
	closeButton:SetTall(top:GetTall())
	closeButton:SetText("")
	closeButton.DoClick = function(pnl)
	frame:Remove()
	end
	closeButton.textColor = Color(107, 107, 107)
	closeButton.Paint = function(pnl, w, h)
	draw.NoTexture()
	surface.SetDrawColor(Color(20,20,20))
	surface.DrawTexturedRectRotated(w / 2, h / 2, 11, 2, 45)
	surface.DrawTexturedRectRotated(w / 2, h / 2, 11, 2, 135)
	end
	closeButton.OnCursorEntered = function(pnl)
	pnl.textColor = Color(213, 213, 213)
	end
	closeButton.OnCursorExited = function(pnl)
	pnl.textColor = Color(107, 107, 107)
	end
	closeButton:SetWide(top:GetTall())

	local bottom = vgui.Create("DPanel", frame)
	bottom:Dock( FILL )
	bottom:DockMargin(0,2,0,2)
	bottom.Paint = function(pnl, w, h)

	end

	local refundmenuButton = vgui.Create( "DButton", bottom )
	refundmenuButton:SetText( "" )
	refundmenuButton:Dock(TOP)
	refundmenuButton:SetTall(30)
	refundmenuButton:DockMargin( 5 , 5 , 5, 0 )
	refundmenuButton.DoClick = function()
		frame:Remove()
		net.Start("refund_requestdata")
		net.SendToServer()
	end

	refundmenuButton.Paint = function() end

	refundmenuButton.PaintOver = function( me, w, h )

		if me:IsHovered() then
			draw.RoundedBox(2,0,0,w,h,Color(115,115,115,255))
		else
			draw.RoundedBox(2,0,0,w,h,RFSYS.COLORS.BackGround)
		end

		draw.SimpleText( RFSYS.LANG.RefundChMenu ,"HudHintTextLarge", w / 2, 15, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

	end

	local adminmenuButton = vgui.Create( "DButton", bottom )
	adminmenuButton:SetText( "" )
	adminmenuButton:Dock(TOP)
	adminmenuButton:SetTall(30)
	adminmenuButton:DockMargin( 5 , 5 , 5, 5 )
	adminmenuButton.DoClick = function()
		frame:Remove()
		net.Start("refund_adminmenu")
		net.SendToServer()
	end

	adminmenuButton.Paint = function() end
	adminmenuButton.PaintOver = function( me, w, h )

		if me:IsHovered() then
			draw.RoundedBox(2,0,0,w,h,Color(115,115,115,255))
		else
			draw.RoundedBox(2,0,0,w,h,RFSYS.COLORS.BackGround)
		end

		draw.SimpleText( RFSYS.LANG.RefundAdMenu ,"HudHintTextLarge", w / 2, 15, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

	end

	frame.PerformLayout = function(pnl, w, h) end
	frame.Paint = function(pnl, w, h)

		local x, y = pnl:LocalToScreen(0, 0)
		surface.SetDrawColor(0, 0, 0, 205)
		surface.DrawRect(x, y, w, h)

		surface.SetDrawColor(RFSYS.COLORS.BackGround2)
		surface.DrawRect(0, 0, w, h)

	end

end

net.Receive("refund_menuchoose", RFSYS.adminchoose )

function RFSYS:adminmenu()

	local title = RFSYS.LANG.RefundAdMenuTit
	local frame = vgui.Create("DPanel")
	frame:SetSize(380, 120)
	frame:Center()
	frame:MakePopup()

	local top = vgui.Create("DPanel", frame)
	top:Dock(TOP)
	top:SetTall(30)
	top.Paint = function(pnl, w, h)
		surface.SetDrawColor(RFSYS.COLORS.BackGround)
		surface.DrawRect(0, 0, w, h)

		surface.SetDrawColor(Color(10,10,10,255))
		surface.DrawRect(0, 28, w, 4)

		surface.SetFont("Trebuchet24")
		local sx, sy = surface.GetTextSize( title )

		local x, y = 0, h / 2

		x = (65 - (sx / 2) + 170) * 0.85

		draw.SimpleText(title, "HudHintTextLarge", x, h / 2, Color(212, 212, 212), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

	end

	local closeButton = vgui.Create("DButton", top)
	closeButton:Dock(RIGHT)
	closeButton:SetTall(top:GetTall())
	closeButton:SetText("")
	closeButton.DoClick = function(pnl)
	frame:Remove()
	end
	closeButton.textColor = Color(107, 107, 107)
	closeButton.Paint = function(pnl, w, h)
	draw.NoTexture()
	surface.SetDrawColor(Color(20,20,20))
	surface.DrawTexturedRectRotated(w / 2, h / 2, 11, 2, 45)
	surface.DrawTexturedRectRotated(w / 2, h / 2, 11, 2, 135)
	end
	closeButton.OnCursorEntered = function(pnl)
	pnl.textColor = Color(213, 213, 213)
	end
	closeButton.OnCursorExited = function(pnl)
	pnl.textColor = Color(107, 107, 107)
	end
	closeButton:SetWide(top:GetTall())

	local bottom = vgui.Create("DPanel", frame)
	bottom:Dock( FILL )
	bottom:DockMargin(0,2,0,2)
	bottom.Paint = function(pnl, w, h)

	end

	local SearchOnlineButton = vgui.Create( "DButton", bottom )
	SearchOnlineButton:SetText( "" )
	SearchOnlineButton:Dock(TOP)
	SearchOnlineButton:SetTall(35)
	SearchOnlineButton:DockMargin( 5 , 5 , 5, 0 )
	SearchOnlineButton.DoClick = function()
		frame:Remove()
		RFSYS:openplayerlist()
	end

	SearchOnlineButton.Paint = function() end
	SearchOnlineButton.PaintOver = function( me, w, h )

		if me:IsHovered() then
			draw.RoundedBox(4,0,0,w,h,RFSYS.COLORS.Selected)
		else
			draw.RoundedBox(4,0,0,w,h,RFSYS.COLORS.BackGround)
		end

		draw.SimpleText( RFSYS.LANG.SearchOnline ,"HudHintTextLarge", w / 2, 18, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

	end

	local SearchIDButton = vgui.Create( "DButton", bottom )
	SearchIDButton:SetText( "" )
	SearchIDButton:Dock(TOP)
	SearchIDButton:SetTall(35)
	SearchIDButton:DockMargin( 5 , 5 , 5, 5 )
	SearchIDButton.DoClick = function()
		frame:Remove()
		RFSYS:SearchID()
	end

	SearchIDButton.Paint = function() end
	SearchIDButton.PaintOver = function( me, w, h )

		if me:IsHovered() then
			draw.RoundedBox(4,0,0,w,h,RFSYS.COLORS.Selected)
		else
			draw.RoundedBox(4,0,0,w,h,RFSYS.COLORS.BackGround)
		end

		draw.SimpleText( RFSYS.LANG.SearchID ,"HudHintTextLarge", w / 2, 18, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

	end

	frame.PerformLayout = function(pnl, w, h) end
	frame.Paint = function(pnl, w, h)

		local x, y = pnl:LocalToScreen(0, 0)
		surface.SetDrawColor(0, 0, 0, 205)
		surface.DrawRect(x, y, w, h)

		surface.SetDrawColor(RFSYS.COLORS.BackGround2)
		surface.DrawRect(0, 0, w, h)

	end

end

function RFSYS:openplayerlist()
	local title = RFSYS.LANG.RefundPlyListTit
	local frame = vgui.Create("DPanel")
	frame:SetSize(350, 300)
	frame:Center()
	frame:SetSkin( "MerdSkin" )
	frame:MakePopup()

	frame.OnRemove = RFSYS.adminmenu

	local top = vgui.Create("DPanel", frame)
	top:Dock(TOP)
	top:SetTall(30)
	top.Paint = function(pnl, w, h)
		surface.SetDrawColor(RFSYS.COLORS.BackGround)
		surface.DrawRect(0, 0, w, h)

		surface.SetDrawColor(Color(10,10,10,255))
		surface.DrawRect(0, 28, w, 4)

		surface.SetFont("Trebuchet24")
		local sx, sy = surface.GetTextSize( title )

		local x, y = 0, h / 2

		x = 20 - (sx / 2) + 170

		draw.SimpleText(title, "HudHintTextLarge", x, h / 2, Color(212, 212, 212), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

	end

	local closeButton = vgui.Create("DButton", top)
	closeButton:Dock(RIGHT)
	closeButton:SetTall(top:GetTall())
	closeButton:SetText("")
	closeButton.DoClick = function(pnl)
		frame:Remove()
	end

	closeButton.textColor = Color(107, 107, 107)

	closeButton.Paint = function(pnl, w, h)
		draw.NoTexture()
		surface.SetDrawColor(Color(20,20,20))
		surface.DrawTexturedRectRotated(w / 2, h / 2, 11, 2, 45)
		surface.DrawTexturedRectRotated(w / 2, h / 2, 11, 2, 135)
	end

	closeButton.OnCursorEntered = function(pnl)
		pnl.textColor = Color(213, 213, 213)
	end

	closeButton.OnCursorExited = function(pnl)
		pnl.textColor = Color(107, 107, 107)
	end

	closeButton:SetWide(top:GetTall())

	local bottom = vgui.Create("DPanel", frame)
	bottom:Dock( FILL )
	bottom:DockMargin(5,5,5,5)
	bottom.Paint = function(pnl, w, h)

	end

	local PlyList = vgui.Create( "DListView", bottom )
	PlyList:Dock( FILL )
	PlyList:DockMargin(0,0,0,0)
	PlyList:SetMultiSelect( false )
	PlyList:AddColumn( "SteamID" )
	PlyList:AddColumn( "Name" )

	for k,v in pairs( player.GetAll() ) do
		PlyList:AddLine( v:SteamID(), v:Nick() )
	end

	PlyList.OnRowSelected = function( lst, index, pnl )
		local menu = DermaMenu()
		menu:AddOption( "Open Refund inventory", function() frame:Remove() requestrefundata( pnl:GetColumnText( 1 ) ) end ):SetIcon("icon16/package_green.png")
		menu:Open()
	end

	frame.PerformLayout = function(pnl, w, h) end
	frame.Paint = function(pnl, w, h)

		local x, y = pnl:LocalToScreen(0, 0)
		surface.SetDrawColor(0, 0, 0, 205)
		surface.DrawRect(x, y, w, h)

		surface.SetDrawColor(RFSYS.COLORS.BackGround2)
		surface.DrawRect(0, 0, w, h)

	end

end

net.Receive("refund_adminmenu", RFSYS.adminmenu )

function RFSYS:SearchID()
	local title = "Refund | Search by ID"
	local frame = vgui.Create("DFrame")
	frame:SetSize(300, 95)
	frame:Center()
	frame.btnMinim:SetVisible(false)
	frame.btnMaxim:SetVisible(false)
	frame.btnClose:SetVisible(false)
	frame:SetTitle( "" )
	frame:MakePopup()
	frame:SetDraggable( false )

	frame.Paint = function( me, w, h )

		surface.SetDrawColor(Color(85,85,85,240))
		surface.DrawRect(0, 0, w, h)

		surface.SetDrawColor(Color(10,10,10,255))
		surface.DrawRect(0, 28, w, 3)

		surface.SetFont("Trebuchet24")
		local sx, sy = surface.GetTextSize( title )

		local x, y = 0, h / 2

		x =  (sx / 2) - 16

		draw.SimpleText(title, "HudHintTextLarge", x, 15 , Color(212, 212, 212), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

	end

	local closeButton = vgui.Create("DButton", frame)
	closeButton:SetPos( 270 , 0 )
	closeButton:SetTall( 30 )
	closeButton:SetWide( 30 )
	closeButton:SetText("")
	closeButton.DoClick = function(pnl)
		frame:Remove()
	end

	closeButton.textColor = Color(107, 107, 107)

	closeButton.Paint = function(pnl, w, h)
		draw.NoTexture()
		surface.SetDrawColor(Color(20,20,20))
		surface.DrawTexturedRectRotated(w / 2, h / 2, 11, 2, 45)
		surface.DrawTexturedRectRotated(w / 2, h / 2, 11, 2, 135)
	end

	closeButton.OnCursorEntered = function(pnl)
		pnl.textColor = Color(213, 213, 213)
	end

	closeButton.OnCursorExited = function(pnl)
		pnl.textColor = Color(107, 107, 107)
	end

	local LabelInput = vgui.Create( "DLabel", frame )
	LabelInput:SetPos( 21, 40 )

	LabelInput:SetText( "Input SteamID32 or SteamID64" )
	LabelInput:SizeToContents()

	local TextEntrys = vgui.Create( "DTextEntry", frame )
	TextEntrys:SetPos( 19, 60 )
	TextEntrys:SetSize( 170, 20 )
	TextEntrys:SetText( "" )

	local DermaButton = vgui.Create( "DButton", frame )
	DermaButton:SetText( "Search" )
	DermaButton:SetPos( 194, 60 )
	DermaButton:SetSize( 90, 20 )
	DermaButton.DoClick = function()
		requestrefundata( TextEntrys:GetValue() )
	end

end

function RFSYS:openresulttable( data, id )
	local title = "Refund inventory of "..id
	if not data or not id then return end

	local frame = vgui.Create("DFrame")
	frame:SetSize(500, 550)
	frame:SetTitle("")
	frame:MakePopup()
	frame.btnMinim:SetVisible(false)
	frame.btnMaxim:SetVisible(false)
	frame.btnClose:SetVisible(false)
	frame:SetDraggable( false )
	frame:SetSkin( "MerdSkin" )
	frame:Center()

	frame.Paint = function( me, w, h )

		surface.SetDrawColor(RFSYS.COLORS.BackGround)
		surface.DrawRect(0, 0, w, 28)

		surface.SetDrawColor(Color(10,10,10,255))
		surface.DrawRect(0, 28, w, 3)

		surface.SetDrawColor(RFSYS.COLORS.BackGround2)
		surface.DrawRect(0, 31, w, h-31)

		draw.SimpleText(title, "HudHintTextLarge", w/2, 15 , Color(212, 212, 212), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

	end

	local closeButton = vgui.Create("DButton", frame)
	closeButton:SetPos( 500 - 30 , 0 )
	closeButton:SetTall( 30 )
	closeButton:SetWide( 30 )
	closeButton:SetText("")
	closeButton.DoClick = function(pnl)
		frame:Remove()
	end

	closeButton.textColor = Color(107, 107, 107)

	closeButton.Paint = function(pnl, w, h)
		draw.NoTexture()
		surface.SetDrawColor(Color(20,20,20))
		surface.DrawTexturedRectRotated(w / 2, h / 2, 11, 2, 45)
		surface.DrawTexturedRectRotated(w / 2, h / 2, 11, 2, 135)
	end

	closeButton.OnCursorEntered = function(pnl)
		pnl.textColor = Color(213, 213, 213)
	end

	closeButton.OnCursorExited = function(pnl)
		pnl.textColor = Color(107, 107, 107)
	end

	local ResetButton = vgui.Create( "DButton", frame )
	ResetButton:SetText( "" )
	ResetButton:Dock( TOP )
	ResetButton:DockMargin( 5, 10, 5, 0 )
	ResetButton:SetTall( 30 )
	ResetButton.DoClick = function()
		Derma_Query( "Do you want to delete all refunds from this player?", "", "Yes", function()

			changerefunddata( "reset", id )
			frame:Remove()

		end, "Cancel", function() end)
	end
	ResetButton.Paint = function() end
	ResetButton.PaintOver = function( me, w, h )

		if me:IsHovered() then
			draw.RoundedBox(4,0,0,w,h,RFSYS.COLORS.Selected)
		else
			draw.RoundedBox(4,0,0,w,h,RFSYS.COLORS.BackGround)
		end

		draw.SimpleText( "Remove all refunds" ,"HudHintTextLarge", w / 2, 15, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	local AddButton = vgui.Create( "DButton", frame )
	AddButton:SetText( "" )
	AddButton:Dock( TOP )
	AddButton:DockMargin( 5, 10, 5, 0 )
	AddButton:SetTall( 30 )
	AddButton.DoClick = function()

		self:AddRefundsAdminMenu( id )
		frame:Remove()

	end
	AddButton.Paint = function() end
	AddButton.PaintOver = function( me, w, h )

		if me:IsHovered() then
			draw.RoundedBox(4,0,0,w,h,RFSYS.COLORS.Selected)
		else
			draw.RoundedBox(4,0,0,w,h,RFSYS.COLORS.BackGround)
		end

		draw.SimpleText( "Add refund" ,"HudHintTextLarge", w / 2, 15, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	local RefundList = vgui.Create( "DCategoryList", frame )
	RefundList:Dock( FILL )
	RefundList:DockMargin(5,10,5,5)

	RefundList.Paint = function( me, w, h )

		draw.RoundedBox(2,0,0,w,h,RFSYS.COLORS.BackGround)

	end

	RefundList.PaintListViewLine = function() end

	for k,v in pairs( data ) do

		local sessionlist = RefundList:Add( ( tonumber(k) > 0 and "Session #"..k ) or "Admin Refund" )

		for s,m in pairs( v ) do

			local txt
			if tonumber(m.type) == RFSYS.ENUM.MONEY then
				txt = RFSYS.LANG.PrefixMNY .. DarkRP.formatMoney( tonumber( m.data ) )
			else
				txt = (tonumber(m.type) == RFSYS.ENUM.WEP and RFSYS.LANG.PrefixWEP..(weapons.Get( m.data ) and weapons.Get( m.data ).PrintName or m.data)) or (RFSYS.LANG.PrefixENT..util.JSONToTable( m.data )[1].." ("..DarkRP.formatMoney(tonumber(util.JSONToTable( m.data )[2])))..")" or "UNKNOWN"
			end

			local customjob = sessionlist:Add( txt )

			customjob.DoClick = function()

				local menu = DermaMenu()
				menu:AddOption( "Remove refund", function()

					changerefunddata( "remove", id, { sessionid = k, identifier = s } )
					frame:Remove()

				end):SetIcon( "icon16/delete.png" )

				menu:Open()

			end

		end

	end

	RefundList:InvalidateLayout( true )

end

function RFSYS:AddRefundsAdminMenu( id )
	local title = "Add refunds to " .. id .. " refund inventory"
	if not id then return end

	local frame = vgui.Create("DFrame")
	frame:SetSize(470, 310)
	frame:SetTitle("")
	frame:MakePopup()
	frame.btnMinim:SetVisible(false)
	frame.btnMaxim:SetVisible(false)
	frame.btnClose:SetVisible(false)
	frame:SetDraggable( false )
	frame:SetSkin( "MerdSkin" )
	frame:Center()

	frame.Paint = function( me, w, h )

		surface.SetDrawColor(RFSYS.COLORS.BackGround)
		surface.DrawRect(0, 0, w, 28)

		surface.SetDrawColor(Color(10,10,10,255))
		surface.DrawRect(0, 28, w, 3)

		surface.SetDrawColor(RFSYS.COLORS.BackGround2)
		surface.DrawRect(0, 31, w, h-31)

		draw.SimpleText(title, "HudHintTextLarge", w/2, 15 , Color(212, 212, 212), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

	end

	local closeButton = vgui.Create("DButton", frame)
	closeButton:SetPos( 470 - 30 , 0 )
	closeButton:SetTall( 30 )
	closeButton:SetWide( 30 )
	closeButton:SetText("")
	closeButton.DoClick = function(pnl)
		frame:Remove()
	end

	closeButton.textColor = Color(107, 107, 107)

	closeButton.Paint = function(pnl, w, h)
		draw.NoTexture()
		surface.SetDrawColor(Color(20,20,20))
		surface.DrawTexturedRectRotated(w / 2, h / 2, 11, 2, 45)
		surface.DrawTexturedRectRotated(w / 2, h / 2, 11, 2, 135)
	end

	closeButton.OnCursorEntered = function(pnl)
		pnl.textColor = Color(213, 213, 213)
	end

	closeButton.OnCursorExited = function(pnl)
		pnl.textColor = Color(107, 107, 107)
	end

	local BottomPanel = vgui.Create( "DPanel", frame )
	BottomPanel:Dock( FILL )
	BottomPanel:DockMargin(10,15,10,5)
	BottomPanel.Paint = function(me,w,h)
	end

	local InnerElement =  vgui.Create("DNumberWang", BottomPanel)
	InnerElement:SetSize(130, 32)
	InnerElement:SetPos( ( 440 / 2 ) - 130 / 2, ( 40 / 2 ) - 32 / 2 )
	InnerElement:SetMin(1)
	InnerElement:SetMax(math.huge)

	local RefundWeaponButton = vgui.Create( "DButton", frame )
	local RefundMoneyButton = vgui.Create( "DButton", frame )

	local SaveButton = vgui.Create( "DButton", frame )
	SaveButton:SetText( "" )
	SaveButton:Dock( BOTTOM )
	SaveButton:DockMargin( 5, 10, 5, 5 )
	SaveButton:SetTall( 30 )

	local RefundEvidence = vgui.Create( "DTextEntry", frame )
	RefundEvidence:Dock( BOTTOM )
	RefundEvidence:SetTall( 30 )
	RefundEvidence:DockMargin( 10, 0, 10, 8 )
	RefundEvidence:SetText( "" )
	RefundEvidence:SetPlaceholderText("Enter evidence for refund (screenshots url, etc)")

	local RefundReason = vgui.Create( "DTextEntry", frame )
	RefundReason:Dock( BOTTOM )
	RefundReason:SetTall( 30 )
	RefundReason:DockMargin( 10, 0, 10, 8 )
	RefundReason:SetText( "" )
	RefundReason:SetPlaceholderText("Enter reason for refund")

	SaveButton.DoClick = function()

		local type = RefundMoneyButton.selected and RFSYS.ENUM.MONEY or RFSYS.ENUM.WEP
		local value = InnerElement:GetValue()
		if tonumber( value ) and tonumber( value ) < 1 or tostring( value ) == "No weapon selected" then return end

		if type == RFSYS.ENUM.WEP and string.find( value, "||") then
			value = string.Trim( string.Explode( "||", value )[2] )
		end

		net.Start( "refund_changedata" )
		net.WriteString( "add" )
		net.WriteString( id )
		net.WriteString( RefundEvidence:GetValue() or "" )
		net.WriteString( RefundReason:GetValue() or "" )
		net.WriteTable( {
			type = type,
			info = value
		} )
		net.SendToServer()

		frame:Remove()

	end
	SaveButton.Paint = function() end
	SaveButton.PaintOver = function( me, w, h )

		if me:IsHovered() or me.selected then
			draw.RoundedBox(4,0,0,w,h,RFSYS.COLORS.Selected)
		else
			draw.RoundedBox(4,0,0,w,h,RFSYS.COLORS.BackGround)
		end

		draw.SimpleText( "Add to inventory" ,"HudHintTextLarge", w / 2, 15, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	RefundMoneyButton.selected = true
	RefundMoneyButton:SetText( "" )
	RefundMoneyButton:Dock( TOP )
	RefundMoneyButton:DockMargin( 5, 10, 5, 0 )
	RefundMoneyButton:SetTall( 30 )
	RefundMoneyButton.DoClick = function( me )

		if me.selected then return end

		InnerElement:Remove()

		InnerElement =  vgui.Create("DNumberWang", BottomPanel)
		InnerElement:SetSize(130, 32)
		InnerElement:SetPos( ( 440 / 2 ) - 130 / 2, ( 40 / 2 ) - 32 / 2 )
		InnerElement:SetMin(1)
		InnerElement:SetMax(math.huge)

		RefundWeaponButton.selected = false
		RefundMoneyButton.selected = true

	end
	RefundMoneyButton.Paint = function() end
	RefundMoneyButton.PaintOver = function( me, w, h )

		if me:IsHovered() or me.selected then
			draw.RoundedBox(4,0,0,w,h,RFSYS.COLORS.Selected)
		else
			draw.RoundedBox(4,0,0,w,h,RFSYS.COLORS.BackGround)
		end

		draw.SimpleText( "Refund money" ,"HudHintTextLarge", w / 2, 15, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	RefundWeaponButton.selected = false
	RefundWeaponButton:SetText( "" )
	RefundWeaponButton:Dock( TOP )
	RefundWeaponButton:DockMargin( 5, 10, 5, 0 )
	RefundWeaponButton:SetTall( 30 )
	RefundWeaponButton.DoClick = function( me )

		if me.selected then return end

		InnerElement:Remove()

		InnerElement =  vgui.Create("DComboBox", BottomPanel)
		InnerElement:SetSize(360, 34)
		InnerElement:SetPos( ( 440 / 2 ) - 360 / 2, ( 40 / 2 ) - 34 / 2 )

		InnerElement:SetValue( "No weapon selected" )

		for k,v in pairs( weapons.GetList() ) do
			InnerElement:AddChoice( ( v.PrintName and v.PrintName .. " || " .. v.ClassName ) or v.ClassName )
		end

		RefundWeaponButton.selected = true
		RefundMoneyButton.selected = false

	end
	RefundWeaponButton.Paint = function() end
	RefundWeaponButton.PaintOver = function( me, w, h )

		if me:IsHovered() or me.selected then
			draw.RoundedBox(4,0,0,w,h,RFSYS.COLORS.Selected)
		else
			draw.RoundedBox(4,0,0,w,h,RFSYS.COLORS.BackGround)
		end

		draw.SimpleText( "Refund weapon" ,"HudHintTextLarge", w / 2, 15, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

end

net.Receive("refund_dermanotify", function()

	local title = net.ReadString()
	local msg 	= net.ReadString()

	local notify = Derma_Message( msg, title, "OK" )

	notify:GetChild(0).Paint = function()

	end

end)

net.Receive("refund_requestdataadmin", function()

	local tbl = net.ReadTable()

	local sortedtable = sortrefundtable( tbl )

	RFSYS:openresulttable( sortedtable, net.ReadString() )

end)

