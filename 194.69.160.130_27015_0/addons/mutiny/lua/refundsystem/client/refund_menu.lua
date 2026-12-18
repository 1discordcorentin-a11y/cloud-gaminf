-- oink.industries
-- lua source: addons/mutiny/lua/refundsystem/client/refund_menu.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local TYPE_ENT = 0
local TYPE_PRINT = 1
local TYPE_WEP = 2

surface.CreateFont("RFSYS.Font1", {
  font = "Roboto",
  weight = 5000,
  size = 23
})

surface.CreateFont("RFSYS.Font2", {
  font = "Roboto",
  size = 14
})

surface.CreateFont("RFSYS.Font3", {
  font = "Roboto",
  size = 17
})

local blurMat = Material("pp/blurscreen")
local blur = function(pnl, x, y, w, h)
  local X, Y = pnl:LocalToScreen(0, 0)

  surface.SetDrawColor(255, 255, 255)
  surface.SetMaterial(blurMat)

  for i = 1, 2 do
    blurMat:SetFloat("$blur", i * 1.5)
    blurMat:Recompute()

    render.UpdateScreenEffectTexture()

    render.SetScissorRect(x, y, x + w, y + h, true)
    surface.DrawTexturedRect(X * -1, Y * -1, ScrW(), ScrH())
    render.SetScissorRect(0, 0, 0, 0, false)
  end

  surface.SetDrawColor(0, 0, 0)
  surface.DrawOutlinedRect(x, y, w, h)
end

function RFSYS:popup()
	local title = RFSYS.LANG.PopupTitle
	local ply = LocalPlayer()

	local frame = vgui.Create("DPanel")
	frame:SetSize(700, 155)
	frame:Center()
	frame:MakePopup()

	local top = vgui.Create("DPanel", frame)
	top:Dock(TOP)
	top:SetTall(35)
	top.Paint = function(pnl, w, h)
		surface.SetDrawColor(RFSYS.COLORS.BackGround)
		surface.DrawRect(0, 0, w, h)

		surface.SetFont("Trebuchet24")
		local sx, sy = surface.GetTextSize( title )

		local x, y = 0, h / 2

		x = 175 - (sx / 2) + 170

		draw.SimpleText(title, "Trebuchet24", x, h / 2, Color(212, 212, 212), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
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

	local TextDisplay = vgui.Create( "RichText", frame)

	TextDisplay:SetPos( 8, 40 )
	TextDisplay:SetSize( 800 - 6, 100 )
	function TextDisplay:PerformLayout()
		self:SetFontInternal( "Trebuchet18" )
		self:InsertColorChange(240,230,230,255)
	end
	TextDisplay:SetVerticalScrollbarEnabled(false)

	for k,v in pairs( RFSYS.LANG.NotifyTXT ) do
		TextDisplay:InsertColorChange(220,230,230,255)
		TextDisplay:AppendText(v.."\n")

	end

	local bottom = vgui.Create("DPanel", frame)
	bottom:Dock( BOTTOM )
	bottom:SetTall(40)
	bottom.Paint = function(pnl, w, h)

	surface.SetDrawColor(RFSYS.COLORS.BackGround2)
	surface.DrawRect(0, 0, w, h)

	end

	local AcceptButton = vgui.Create( "DButton", bottom )
	AcceptButton:SetText( "" )
	AcceptButton:SetPos( 5, 5 )
	AcceptButton:SetSize( 345, 30 )
	AcceptButton.DoClick = function()
		frame:Remove()
		net.Start("refund_requestdata")
		net.SendToServer()
	end

	AcceptButton.Paint = function() end

	AcceptButton.PaintOver = function( me, w, h )

		if me:IsHovered() then
			draw.RoundedBox(5,0,0,w,h,RFSYS.COLORS.Selected)
		else
			draw.RoundedBox(5,0,0,w,h,RFSYS.COLORS.BackGround)
		end

		draw.SimpleText( RFSYS.LANG.OpenMenu ,"HudHintTextLarge", w / 2, 15, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	local AbbortButton = vgui.Create( "DButton", bottom )
	AbbortButton:SetText( "" )
	AbbortButton:SetPos( 340 + 5 + 10, 5 )
	AbbortButton:SetSize( 340, 30 )
	AbbortButton.DoClick = function()
		frame:Remove()
	end

	AbbortButton.Paint = function() end

	AbbortButton.PaintOver = function( me, w, h )

		if me:IsHovered() then
			draw.RoundedBox(5,0,0,w,h,RFSYS.COLORS.Selected)
		else
			draw.RoundedBox(5,0,0,w,h,RFSYS.COLORS.BackGround)
		end

		draw.SimpleText( RFSYS.LANG.Cancel ,"HudHintTextLarge", w / 2, 15, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	frame.PerformLayout = function(pnl, w, h)

	end

	frame.Paint = function(pnl, w, h)
	local x, y = pnl:LocalToScreen(0, 0)

	surface.SetDrawColor(0, 0, 0, 205)
	surface.DrawRect(x, y, w, h)

	surface.SetDrawColor(RFSYS.COLORS.BackGround2)
	surface.DrawRect(0, 0, w, h)

	end

end

function RFSYS:menu(data)
	local title = "Refund Menu"
	local ply = LocalPlayer()

	local frame = vgui.Create("EditablePanel")
	frame:SetSize(500, 305)
	frame:Center()
	frame:SetSkin( "MerdSkin" )
	frame:MakePopup()

	local top = vgui.Create("DPanel", frame)
	top:Dock(TOP)
	top:SetTall(35)
	top.Paint = function(pnl, w, h)
		surface.SetDrawColor(RFSYS.COLORS.BackGround)
		surface.DrawRect(0, 0, w, h)
		surface.SetFont("HudHintTextLarge")
		local sx, sy = surface.GetTextSize( title )
		local x, y = 0, h / 2
		x = 175 - (sx / 2) + 60
		draw.SimpleText(title, "RFSYS.Font1", x, h / 2, Color(212, 212, 212), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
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

	local ListDScrollPanel = vgui.Create( "DScrollPanel", frame )
	ListDScrollPanel:Dock( FILL )
	ListDScrollPanel:DockMargin(5,25,5,20)

	local Sbar = ListDScrollPanel:GetVBar()
	Sbar:SetWide( 10 )

	local labelinfotop = vgui.Create( "DLabel", frame )
	labelinfotop:SetFont( "Trebuchet18" )
	labelinfotop:SetText( RFSYS.LANG.ChooseSessionTXT )
	labelinfotop:SetPos(10,43)
	labelinfotop:SizeToContents()

	local labelinfobottom = vgui.Create( "DLabel", frame )
	labelinfobottom:SetFont( "Trebuchet18" )
	labelinfobottom:SetText( RFSYS.LANG.RefundAllTXT )
	labelinfobottom:SetPos(10,247)
	labelinfobottom:SizeToContents()

	for k,v in pairs( data ) do

		local SessionButton = ListDScrollPanel:Add( "DButton" )
		SessionButton:SetText( "" )
		SessionButton:SetTall( 50 )
		SessionButton:Dock( TOP )
		SessionButton:DockMargin( 5, 5, 5, 5 )
		SessionButton.DoClick = function()
			self:submenu(k,v)
			frame:Remove()
		end
		SessionButton.Count = #v
		SessionButton.Paint = function() end

		SessionButton.PaintOver = function( me, w, h )

			if tonumber(k) > 1 then

				if me:IsHovered() then
					draw.RoundedBox(5,0,0,w,h,RFSYS.COLORS.Selected)
				else
					draw.RoundedBox(5,0,0,w,h,RFSYS.COLORS.BackGround)
				end

				draw.SimpleText("Session #"..k.." ("..table.Count(v).." "..RFSYS.LANG.ItemsName..")","Trebuchet24", w / 2, 25, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

			else

				if me:IsHovered() then
					draw.RoundedBox(5,0,0,w,h,RFSYS.COLORS.Selected)
				else
					draw.RoundedBox(5,0,0,w,h, Color(99 * 0.3, 110 * 0.4, 114 * 0.3) )
					draw.RoundedBox(5,1,1,w-2,h-2, Color( 99 * 0.7, 110 , 114 * 0.7 ) )
				end

				draw.SimpleText("Admin Refund ("..table.Count(v).." "..RFSYS.LANG.ItemsName..")","Trebuchet24", w / 2, 25, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

			end

		end

	end

	local AllRefundButton = vgui.Create( "DButton", frame )
	AllRefundButton:SetText( "" )
	AllRefundButton:SetTall( 30 )
	AllRefundButton:Dock( BOTTOM )
	AllRefundButton:DockMargin( 10, 0, 10, 8 )

	AllRefundButton.DoClick = function()
		net.Start("refund_execute")
		net.WriteString("all")
		net.SendToServer()
		frame:Remove()
	end

	AllRefundButton.Paint = function() end

	AllRefundButton.PaintOver = function( me, w, h )

		if me:IsHovered() then
			draw.RoundedBox(5,0,0,w,h,RFSYS.COLORS.Selected)
		else
			draw.RoundedBox(5,0,0,w,h,RFSYS.COLORS.BackGround)
		end

		draw.SimpleText( RFSYS.LANG.AllItems ,"HudHintTextLarge", w / 2, 15, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	frame.Paint = function(pnl, w, h)

	local x, y = pnl:LocalToScreen(0, 0)

	surface.SetDrawColor(0, 0, 0, 215)
	surface.DrawRect(x, y, w, h)

	surface.SetDrawColor(RFSYS.COLORS.BackGround2)
	surface.DrawRect(0, 0, w, h)

	surface.SetFont("RFSYS.Font1")

	end
end

function RFSYS:submenu(seasid,data)

	local ply = LocalPlayer()
	local title
	if tonumber( seasid ) < 1 then
		title = string.Replace( RFSYS.LANG.TitleSubMenuAdmin , "#n", tostring( table.Count(data) ) )
	else
		title = string.Replace( RFSYS.LANG.TitleSubMenu , "#s" , tostring( seasid ))
		title = string.Replace( title , "#n", tostring( table.Count(data) ) )
	end

	local frame = vgui.Create("EditablePanel")
	frame:SetSize(630, math.Clamp( 237 + (table.Count( data ) * 33) * 0.99 , 170, ScrH() - 100   )  )
	frame:Center()
	frame:MakePopup()
	frame:SetSkin( "MerdSkin" )

	frame.OnRemove = function()
		net.Start("refund_requestdata")
		net.SendToServer()
	end

	local top = vgui.Create("DPanel", frame)
	top:Dock(TOP)
	top:SetTall(35)
	top.Paint = function(pnl, w, h)
		surface.SetDrawColor( RFSYS.COLORS.BackGround )
		surface.DrawRect(0, 0, w, h-3)
		surface.SetFont("HudHintTextLarge")
		local sx, sy = surface.GetTextSize( title )
		local x, y = 0, h / 2
		x = 175 - (sx / 2) + 105
		draw.SimpleText(title, "RFSYS.Font1", x, h / 2, Color(212, 212, 212), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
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

	local ListDScrollPanel = vgui.Create( "DScrollPanel", frame )
	ListDScrollPanel:Dock( FILL )
	ListDScrollPanel:DockMargin(16,14,16,25)

	local Sbar = ListDScrollPanel:GetVBar()
	Sbar:SetWide( 5 )

	local buttontbl = {}

	for k,v in pairs( data ) do

		local ItemButton = vgui.Create( "DButton", ListDScrollPanel )
		ItemButton:SetText( "" )
		ItemButton:SetTall( 29 )
		ItemButton:Dock( TOP )
		ItemButton:DockMargin( 0, 0, 0, 4 )
		ItemButton.selected = false
		ItemButton.data = v
		ItemButton.identifier = k
		table.insert(buttontbl, ItemButton)

		if tonumber(v.type) == RFSYS.ENUM.MONEY then
			ItemButton.text = RFSYS.LANG.PrefixMNY .. DarkRP.formatMoney( tonumber( v.data ) )
		else
			ItemButton.text = (tonumber(v.type) == TYPE_WEP and RFSYS.LANG.PrefixWEP..(weapons.Get( v.data ) and weapons.Get( v.data ).PrintName or v.data)) or (tonumber(v.type) == TYPE_ENT and RFSYS.LANG.PrefixENT.. (( scripted_ents.Get( util.JSONToTable( v.data )[1] ) and scripted_ents.Get( util.JSONToTable( v.data )[1] ).PrintName ) or util.JSONToTable( v.data )[1] ).." ("..DarkRP.formatMoney(tonumber(util.JSONToTable( v.data )[2])))..")" or "UNKNOWN"
		end

		ItemButton.Paint = function() end

		ItemButton.PaintOver = function( me, w, h )

			if me.selected then
				draw.RoundedBox(3,0,0,w,h,RFSYS.COLORS.Selected)
			else
				draw.RoundedBox(3,0,0,w,h,RFSYS.COLORS.BackGround)
			end

			draw.SimpleText(me.text,"HudHintTextLarge", w / 2, 14, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end

		ItemButton.DoClick = function( me )
			me.selected = !me.selected
		end

	end

	local AllRefundButton = vgui.Create( "DButton", frame )
	AllRefundButton:SetText( "" )
	AllRefundButton:SetTall( 26 )
	AllRefundButton:Dock( BOTTOM )
	AllRefundButton:DockMargin( 5, 0, 5, 5 )

	local RefundButton = vgui.Create( "DButton", frame )
	RefundButton:SetText( "" )
	RefundButton:SetTall( 26 )
	RefundButton:Dock( BOTTOM )
	RefundButton:DockMargin( 5, 0, 5, 5 )

	AllRefundButton.DoClick = function()
		net.Start("refund_execute")
		net.WriteString("session")
		net.WriteInt(seasid,32)
		net.SendToServer()
		frame:Remove()
	end

	AllRefundButton.Paint = function() end

	AllRefundButton.PaintOver = function( me, w, h )

		if me:IsHovered() then
			draw.RoundedBox(3,0,0,w,h,Color(100,100,100,255))
		else
			draw.RoundedBox(3,0,0,w,h,RFSYS.COLORS.BackGround)
		end

		local text = string.Replace( RFSYS.LANG.AllItemsS , "#n", table.Count( buttontbl ) )
		draw.SimpleText( text ,"HudHintTextLarge", w / 2, 13, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	RefundButton.DoClick = function()

		local dcount = {}
		for k,v in pairs( buttontbl ) do
			if v.selected then
				local data = v.data
				data.identifier = v.identifier
				table.insert(dcount, data)
			end
		end

		net.Start("refund_execute")
		net.WriteString("selected")
		net.WriteInt(seasid,32)
		net.WriteTable( dcount )
		net.SendToServer()

		frame:Remove()
	end

	RefundButton.Paint = function() end

	RefundButton.PaintOver = function( me, w, h )

		if me:IsHovered() then
			draw.RoundedBox(3,0,0,w,h,RFSYS.COLORS.Selected)
		else
			draw.RoundedBox(3,0,0,w,h,RFSYS.COLORS.BackGround)
		end

		local count = 0
		for k,v in pairs( buttontbl ) do
			if v.selected then
				count = count + 1
			end
		end
		local text = string.Replace( RFSYS.LANG.SelectedItems, "#n", count )
		draw.SimpleText( text ,"HudHintTextLarge", w / 2, 13, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	frame.Paint = function(pnl, w, h)

	local x, y = pnl:LocalToScreen(0, 0)

	surface.SetDrawColor(0, 0, 0, 205)
	surface.DrawRect(x, y, w, h)

	surface.SetDrawColor(RFSYS.COLORS.BackGround2)
	surface.DrawRect(0, 0, w, h)

	surface.SetDrawColor(RFSYS.COLORS.BackGround)
	surface.DrawRect(0, h-72, w, 5)

	end
end

net.Receive("refund_requestdata", function( len, ply )

	local data = net.ReadTable()
	if not data then return end
	RFSYS:menu(data)

end)

net.Receive("refund_notify", function()

	RFSYS:popup()

end)
