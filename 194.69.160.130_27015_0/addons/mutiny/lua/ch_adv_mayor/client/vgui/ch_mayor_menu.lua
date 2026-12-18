-- oink.industries
-- lua source: addons/mutiny/lua/ch_adv_mayor/client/vgui/ch_mayor_menu.lua
CH_Mayor.Colors = CH_Mayor.Colors or {}
CH_Mayor.Materials = CH_Mayor.Materials or {}
CH_Mayor.UI = CH_Mayor.UI or {}

CH_Mayor.ScrW = ScrW()
CH_Mayor.ScrH = ScrH()

CH_Mayor.Materials.CheckmarkIcon = Material( "materials/craphead_scripts/advanced_mayor/gui/checkmark.png", "noclamp smooth" )
CH_Mayor.Materials.CloseIcon = Material( "materials/craphead_scripts/advanced_mayor/gui/close.png", "noclamp smooth" )
CH_Mayor.Materials.BackIcon = Material( "materials/craphead_scripts/advanced_mayor/gui/entities/arrowbtn.png", "noclamp smooth" )
CH_Mayor.Materials.BackIconBig = Material( "materials/craphead_scripts/advanced_mayor/gui/entities/arrowbtn.png", "noclamp smooth" )

CH_Mayor.Materials.WavingHand = Material( "materials/craphead_scripts/advanced_mayor/gui/waving_hand.png", "noclamp smooth" )
CH_Mayor.Materials.Cursor = Material( "materials/craphead_scripts/advanced_mayor/gui/entities/cursor.png", "noclamp smooth" )
CH_Mayor.Materials.StripesBG = Material( "materials/craphead_scripts/advanced_mayor/gui/bg_stripes.png", "noclamp smooth" )

CH_Mayor.Materials.Icon_Dashboard = Material( "materials/craphead_scripts/advanced_mayor/gui/dashboard.png", "noclamp smooth" )
CH_Mayor.Materials.Icon_Upgrades = Material( "materials/craphead_scripts/advanced_mayor/gui/upgrades.png", "noclamp smooth" )
CH_Mayor.Materials.Icon_Taxes = Material( "materials/craphead_scripts/advanced_mayor/gui/taxes.png", "noclamp smooth" )
CH_Mayor.Materials.Icon_Catalog = Material( "materials/craphead_scripts/advanced_mayor/gui/catalog.png", "noclamp smooth" )
CH_Mayor.Materials.Icon_Laws = Material( "materials/craphead_scripts/advanced_mayor/gui/laws.png", "noclamp smooth" )
CH_Mayor.Materials.Icon_Licenses = Material( "materials/craphead_scripts/advanced_mayor/gui/licenses.png", "noclamp smooth" )
CH_Mayor.Materials.Icon_OfficialsManagement = Material( "materials/craphead_scripts/advanced_mayor/gui/officials_management.png", "noclamp smooth" )
CH_Mayor.Materials.Icon_CivilianManagement = Material( "materials/craphead_scripts/advanced_mayor/gui/civilian_management.png", "noclamp smooth" )
CH_Mayor.Materials.Icon_Wanted = Material( "materials/craphead_scripts/advanced_mayor/gui/wanted.png", "noclamp smooth" )
CH_Mayor.Materials.Icon_Warrant = Material( "materials/craphead_scripts/advanced_mayor/gui/warrant.png", "noclamp smooth" )
CH_Mayor.Materials.Icon_Announcement = Material( "materials/craphead_scripts/advanced_mayor/gui/announcement.png", "noclamp smooth" )
CH_Mayor.Materials.Icon_Lockdown = Material( "materials/craphead_scripts/advanced_mayor/gui/lockdown.png", "noclamp smooth" )
CH_Mayor.Materials.Icon_Economy = Material( "materials/craphead_scripts/advanced_mayor/gui/economy.png", "noclamp smooth" )

CH_Mayor.Materials.Icon_ItemInspect = Material( "materials/craphead_scripts/advanced_mayor/gui/inspect.png", "noclamp smooth" )

CH_Mayor.Materials.Icon_Ent_AnnouncementLeft = Material( "materials/craphead_scripts/advanced_mayor/gui/entities/announcement_left.png", "noclamp smooth" )
CH_Mayor.Materials.Icon_Ent_AnnouncementRight = Material( "materials/craphead_scripts/advanced_mayor/gui/entities/announcement_right.png", "noclamp smooth" )
CH_Mayor.Materials.Icon_Ent_Wanted = Material( "materials/craphead_scripts/advanced_mayor/gui/entities/wanted.png", "noclamp smooth" )
CH_Mayor.Materials.Icon_Ent_Exclamation = Material( "materials/craphead_scripts/advanced_mayor/gui/entities/danger.png", "noclamp smooth" )
CH_Mayor.Materials.Icon_Ent_Leaderboard = Material( "materials/craphead_scripts/advanced_mayor/gui/entities/trophy.png", "noclamp smooth" )
CH_Mayor.Materials.Icon_Ent_Cityboard = Material( "materials/craphead_scripts/advanced_mayor/gui/entities/city_board.png", "noclamp smooth" )

CH_Mayor.Materials.Icon_Ent_Leaderboard_First = Material( "materials/craphead_scripts/advanced_mayor/gui/entities/first.png", "noclamp smooth" )
CH_Mayor.Materials.Icon_Ent_Leaderboard_Second = Material( "materials/craphead_scripts/advanced_mayor/gui/entities/second.png", "noclamp smooth" )
CH_Mayor.Materials.Icon_Ent_Leaderboard_Third = Material( "materials/craphead_scripts/advanced_mayor/gui/entities/third.png", "noclamp smooth" )

CH_Mayor.Colors.GrayBG = Color( 30, 30, 30, 255 )
CH_Mayor.Colors.GrayFront = Color( 22, 22, 22, 255 )
CH_Mayor.Colors.GrayAlpha = Color( 22, 22, 22, 225 )

CH_Mayor.Colors.Green = Color( 52, 178, 52, 255 )
CH_Mayor.Colors.Red = Color( 201, 29, 29, 255 )
CH_Mayor.Colors.WhiteAlpha = Color( 255, 255, 255, 5 )
CH_Mayor.Colors.WhiteAlpha2 = Color( 255, 255, 255, 100 )
CH_Mayor.Colors.GMSBlue = Color( 52, 152, 219, 255 )

local UI = CH_Mayor.UI

UI.Accent = Color( 158, 53, 210 )
UI.Green = Color( 46, 204, 113 )
UI.Red = Color( 230, 58, 64 )
UI.Blue = Color( 52, 152, 219 )
UI.Gold = Color( 233, 196, 106 )

UI.TextPrimary = Color( 224, 224, 224 )
UI.TextSecondary = Color( 180, 180, 180 )
UI.Muted = Color( 150, 150, 150 )
UI.SubMuted = Color( 108, 108, 108 )

UI.Background = Color( 30, 30, 30 )
UI.Surface = Color( 48, 48, 48 )
UI.Card = Color( 41, 41, 41 )

function UI.Sync()
	local theme = XeninUI and XeninUI.Theme
	if not theme then
		return
	end

	UI.Background = theme.Background or UI.Background
	UI.Surface = theme.Primary or UI.Surface
	UI.Card = theme.Navbar or UI.Card
end

function UI.Scale( value )
	return math.Round( value * ( ScrH() / 1080 ) )
end

function UI.FrameSize()
	local w = math.Clamp( ScrW() * 0.56, UI.Scale( 880 ), UI.Scale( 1060 ) )
	local h = math.Clamp( ScrH() * 0.66, UI.Scale( 560 ), UI.Scale( 660 ) )

	return math.Round( w ), math.Round( h )
end

function UI.Lighten( col, amount )
	return Color( math.min( 255, col.r + amount ), math.min( 255, col.g + amount ), math.min( 255, col.b + amount ), col.a or 255 )
end

function UI.Hover( pnl, on )
	pnl.HoverAmt = pnl.HoverAmt or 0

	local rate = FrameTime() * 10
	if on then
		pnl.HoverAmt = math.min( 1, pnl.HoverAmt + rate )
	else
		pnl.HoverAmt = math.max( 0, pnl.HoverAmt - rate )
	end

	return pnl.HoverAmt
end

function UI.Clean( text )
	text = tostring( text or "" )
	text = string.Replace( text, "\n", " " )
	text = string.Replace( text, "\r", " " )

	return text
end

function UI.FitText( text, font, maxWidth )
	text = tostring( text or "" )

	surface.SetFont( font )
	if surface.GetTextSize( text ) <= maxWidth then
		return text
	end

	local trimmed = text
	while string.len( trimmed ) > 1 and surface.GetTextSize( trimmed .. "..." ) > maxWidth do
		trimmed = string.sub( trimmed, 1, -2 )
	end

	return trimmed .. "..."
end

function UI.Match( filter, ... )
	if not filter or filter == "" then
		return true
	end

	for i = 1, select( "#", ... ) do
		local value = select( i, ... )
		if value and string.find( string.lower( tostring( value ) ), filter, 1, true ) then
			return true
		end
	end

	return false
end

function UI.Notify( message, isError )
	if XeninUI and XeninUI.PushNotify then
		XeninUI:PushNotify( message, isError and "error" or "success", 4 )
	else
		notification.AddLegacy( message, isError and NOTIFY_ERROR or NOTIFY_GENERIC, 4 )
	end

	if isError then
		surface.PlaySound( "common/wpn_denyselect.wav" )
	end
end

function UI.Header( parent, title, subtitle )
	local pnl = parent:Add( "Panel" )
	pnl:Dock( TOP )
	pnl:SetTall( UI.Scale( subtitle and 44 or 32 ) )
	pnl:DockMargin( 0, 0, UI.Scale( 6 ), UI.Scale( 8 ) )
	pnl.Paint = function( s, w, h )
		XeninUI:DrawRoundedBox( UI.Scale( 6 ), 0, 0, w, h, UI.Card )
		XeninUI:DrawRoundedBoxEx( UI.Scale( 6 ), 0, 0, UI.Scale( 3 ), h, UI.Accent, true, false, true, false )

		if subtitle then
			draw.SimpleText( title, "JobCreator:17B", UI.Scale( 14 ), h / 2 - UI.Scale( 8 ), UI.TextPrimary, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER )
			draw.SimpleText( subtitle, "JobCreator:13", UI.Scale( 14 ), h / 2 + UI.Scale( 9 ), UI.SubMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER )
		else
			draw.SimpleText( title, "JobCreator:17B", UI.Scale( 14 ), h / 2, UI.TextPrimary, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER )
		end
	end

	return pnl
end

function UI.Scroll( parent )
	local scroll = parent:Add( "XeninUI.ScrollPanel" )
	scroll:Dock( FILL )

	return scroll
end

function UI.Row( parent, tall )
	local row = parent:Add( "Panel" )
	row:Dock( TOP )
	row:SetTall( tall )
	row:DockMargin( 0, 0, UI.Scale( 6 ), UI.Scale( 6 ) )
	row.Paint = function( s, w, h )
		XeninUI:DrawRoundedBox( UI.Scale( 6 ), 0, 0, w, h, UI.Card )
	end

	return row
end

function UI.Empty( parent, text )
	local pnl = parent:Add( "Panel" )
	pnl:Dock( TOP )
	pnl:SetTall( UI.Scale( 72 ) )
	pnl.Paint = function( s, w, h )
		draw.SimpleText( text, "JobCreator:15", w / 2, h / 2, UI.SubMuted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )
	end

	return pnl
end

function UI.Btn( parent, text, col, onClick )
	col = col or UI.Surface

	local btn = parent:Add( "XeninUI.ButtonV2" )
	btn:SetText( text )
	btn:SetFont( "JobCreator:14" )

	if btn.SetRoundness then
		btn:SetRoundness( UI.Scale( 5 ) )
	end
	if btn.SetSolidColor then
		btn:SetSolidColor( col )
	end
	if btn.SetHoverColor then
		btn:SetHoverColor( UI.Lighten( col, 24 ) )
	end

	btn.DoClick = function( s )
		if onClick then
			onClick( s )
		end
	end

	return btn
end

function UI.SetBtnColor( btn, col )
	if not IsValid( btn ) then
		return
	end

	if btn.SetSolidColor then
		btn:SetSolidColor( col )
	end
	if btn.SetHoverColor then
		btn:SetHoverColor( UI.Lighten( col, 24 ) )
	end
end

function UI.Entry( parent, placeholder, numeric )
	local entry = parent:Add( "XeninUI.TextEntry" )

	if entry.SetFont then
		entry:SetFont( "JobCreator:15" )
	end
	if placeholder and entry.SetPlaceholder then
		entry:SetPlaceholder( placeholder )
	end

	local inner = entry.textentry
	if IsValid( inner ) then
		inner:SetAllowNonAsciiCharacters( false )

		if numeric then
			inner:SetNumeric( true )
		end
	end

	return entry
end

function UI.EntryText( entry )
	if not IsValid( entry ) or not entry.GetText then
		return ""
	end

	return entry:GetText() or ""
end

function UI.EntryOnEnter( entry, callback )
	local inner = entry.textentry
	if IsValid( inner ) then
		inner.OnEnter = function()
			callback()
		end
	else
		entry.OnEnter = function()
			callback()
		end
	end
end

function UI.Search( parent, placeholder, onChange )
	local entry = UI.Entry( parent, placeholder, false )
	entry:Dock( TOP )
	entry:SetTall( UI.Scale( 30 ) )
	entry:DockMargin( 0, 0, UI.Scale( 6 ), UI.Scale( 8 ) )

	local inner = entry.textentry
	if IsValid( inner ) then
		inner:SetUpdateOnType( true )
		inner.OnValueChange = function( s, text )
			onChange( string.lower( string.Trim( text or "" ) ) )
		end
	else
		entry.OnChange = function( s )
			onChange( string.lower( string.Trim( UI.EntryText( s ) ) ) )
		end
	end

	return entry
end

function UI.StatCard( parent, title, valueFn, subFn, valueCol )
	local card = parent:Add( "Panel" )
	card.Paint = function( s, w, h )
		XeninUI:DrawRoundedBox( UI.Scale( 6 ), 0, 0, w, h, UI.Card )

		draw.SimpleText( title, "JobCreator:13", w / 2, UI.Scale( 16 ), UI.SubMuted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )
		draw.SimpleText( UI.FitText( valueFn(), "JobCreator:20B", w - UI.Scale( 16 ) ), "JobCreator:20B", w / 2, h / 2 + UI.Scale( 2 ), valueCol or UI.TextPrimary, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )

		if subFn then
			draw.SimpleText( UI.FitText( subFn(), "JobCreator:13", w - UI.Scale( 16 ) ), "JobCreator:13", w / 2, h - UI.Scale( 16 ), UI.SubMuted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )
		end
	end

	return card
end

function UI.SpawnIcon( parent, model, size )
	local icon = parent:Add( "SpawnIcon" )
	icon:SetSize( size, size )
	icon:SetModel( model or "models/player/kleiner.mdl" )
	icon:SetMouseInputEnabled( false )
	icon:SetTooltip( nil )

	return icon
end

CH_Mayor.MenuSections = {
	{ name = "Dashboard", panel = "CH_Mayor.TabDashboard", icon = "Icon_Dashboard" },
	{ name = "Upgrades", panel = "CH_Mayor.TabUpgrades", icon = "Icon_Upgrades" },
	{ name = "Taxes", panel = "CH_Mayor.TabTaxes", icon = "Icon_Taxes" },
	{ name = "Catalog", panel = "CH_Mayor.TabCatalog", icon = "Icon_Catalog" },
	{ name = "Laws", panel = "CH_Mayor.TabLaws", icon = "Icon_Laws" },
	{ name = "Licenses", panel = "CH_Mayor.TabLicenses", icon = "Icon_Licenses" },
	{ name = "Officials", panel = "CH_Mayor.TabOfficials", icon = "Icon_OfficialsManagement" },
	{ name = "Civilians", panel = "CH_Mayor.TabCivilians", icon = "Icon_CivilianManagement" },
	{ name = "Wanted", panel = "CH_Mayor.TabWanted", icon = "Icon_Wanted" },
	{ name = "Warrants", panel = "CH_Mayor.TabWarrant", icon = "Icon_Warrant" },
	{ name = "Announcement", panel = "CH_Mayor.TabAnnouncement", icon = "Icon_Announcement" },
	{ name = "Lockdown", panel = "CH_Mayor.TabLockdown", icon = "Icon_Lockdown" },
	{ name = "Statistics", panel = "CH_Mayor.TabStatistics", icon = "Icon_Economy" },
}

local function styleSidebarButton( sidebar, btn, section )
	local mat = CH_Mayor.Materials[ section.icon ]
	local name = section.name

	btn.Paint = function( pnl, w, h )
		local active = sidebar.Active == pnl.Id
		local amount = math.Clamp( ( pnl.GradientAlpha or 0 ) / 255, 0, 1 )

		if amount > 0.01 then
			surface.SetDrawColor( 255, 255, 255, 14 * amount )
			surface.DrawRect( 0, 0, w, h )
		end

		if active then
			surface.SetDrawColor( UI.Accent )
			surface.DrawRect( 0, 0, UI.Scale( 3 ), h )
		end

		if mat then
			local shade = active and 255 or 185
			surface.SetDrawColor( shade, shade, shade, 255 )
			surface.SetMaterial( mat )
			surface.DrawTexturedRect( UI.Scale( 16 ), h / 2 - UI.Scale( 9 ), UI.Scale( 18 ), UI.Scale( 18 ) )
		end

		draw.SimpleText( name, active and "JobCreator:15B" or "JobCreator:15", UI.Scale( 44 ), h / 2, active and color_white or UI.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER )
	end
end

function CH_Mayor.OpenMenu( section )
	if IsValid( CH_Mayor.Menu ) then
		CH_Mayor.Menu:Remove()
	end

	if not XeninUI or not XeninUI.Frame then
		LocalPlayer():ChatPrint(MutinyChat.Format("Mayor",  "The mayor menu failed to load." ))
		return
	end

	UI.Sync()

	local frame = vgui.Create( "XeninUI.Frame" )
	CH_Mayor.Menu = frame

	frame:SetSize( UI.FrameSize() )
	frame:Center()
	frame:MakePopup()
	frame:SetTitle( "City Management" )

	local sidebar = frame:Add( "XeninUI.SidebarV2F4" )
	sidebar:Dock( LEFT )
	sidebar:SetWide( UI.Scale( 184 ) )

	local body = frame:Add( "Panel" )
	body:Dock( FILL )
	body:DockPadding( UI.Scale( 12 ), UI.Scale( 10 ), UI.Scale( 12 ), UI.Scale( 12 ) )

	sidebar:SetBody( body )

	frame.Sidebar = sidebar
	frame.Body = body

	local target = 1

	for i, entry in ipairs( CH_Mayor.MenuSections ) do
		sidebar:CreatePanel( entry.name, nil, entry.panel, "0DZWUuH", { Height = UI.Scale( 40 ) } )

		local btn = sidebar.Sidebar[ i ]
		if IsValid( btn ) then
			styleSidebarButton( sidebar, btn, entry )
		end

		if section and ( section == entry.name or section == entry.panel ) then
			target = i
		end
	end

	sidebar:SetActive( target )

	return frame
end

function CH_Mayor.CloseMenu()
	if IsValid( CH_Mayor.Menu ) then
		CH_Mayor.Menu:Remove()
	end
end

function CH_Mayor.RefreshMenu()
	local frame = CH_Mayor.Menu
	if not IsValid( frame ) then
		return
	end

	local sidebar = frame.Sidebar
	if not IsValid( sidebar ) or not sidebar.Panels then
		return
	end

	local info = sidebar.Panels[ sidebar.Active or 0 ]
	if info and IsValid( info.instance ) and info.instance.Rebuild then
		info.instance:Rebuild()
	end
end

net.Receive( "CH_Mayor_Net_ShowMayorMenu", function( len, ply )
	CH_Mayor.DashboardMenu()
end )

function CH_Mayor.KeyShowMayorMenu()
	if not CH_Mayor.Config.UseMayorMenuKey then
		return
	end

	local ply = LocalPlayer()
	local cur_time = CurTime()

	if ( ply.CH_Mayor_NetDelay or 0 ) > cur_time then
		return
	end

	if not ply:CH_Mayor_IsMayor() then
		return
	end

	if input.IsKeyDown( CH_Mayor.Config.MayorMenuKey ) then
		if IsValid( CH_Mayor.Menu ) then
			CH_Mayor.Menu:Remove()
		else
			CH_Mayor.DashboardMenu()
		end

		ply.CH_Mayor_NetDelay = cur_time + 2
	end
end
hook.Add( "Think", "CH_Mayor.KeyShowMayorMenu", CH_Mayor.KeyShowMayorMenu )

