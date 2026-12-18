-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_world/party/vgui/questionpopup.lua

local PlyMeta = FindMetaTable("Player")
local PlyConCommand = PlyMeta.ConCommand
local LocalPlayer = LocalPlayer

local PANEL = {}

AccessorFunc( PANEL, "time_started", "TimeStarted", FORCE_NUMBER )
AccessorFunc( PANEL, "question_id", "QuestionID" )
AccessorFunc( PANEL, "msg", "MSG" )

function PANEL:Init()
	self:SetSize( 380, 105 )
	self:SetPos( ScrW()/2 - self:GetWide()/2, ScrH() - self:GetTall() - 16 )
end

function PANEL:Handle( b )

	if b == true then
		PlyConCommand(LocalPlayer(), "ans " .. self:GetQuestionID().. " 1\n")
	else
		PlyConCommand(LocalPlayer(), "ans " .. self:GetQuestionID() .. " 2\n")
	end

	self:Remove()

end

function PANEL:PostInit()

	self.top = self:Add( "XeninUI.Panel" )
	self.top:Dock( TOP )
	self.top:SetTall( 24 )
	self.top.Paint = function( s, w, h )
		draw.RoundedBoxEx( 6, 0, 0, w, h, XeninUI.Theme.Navbar, true, true, false, false )
		draw.SimpleText( "Question", "PARTY.InvitePopup.Title", w/2, h/2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )
	end

	self.text = self:Add( "DLabel" )
	self.text:Dock( TOP )
	self.text:DockMargin( 0, 4, 0, 0 )
	self.text:SetText( self:GetMSG() )
	self.text:SetFont( "JobCreator:20" )
	self.text:SizeToContentsY(0)
	self.text:SetContentAlignment( 5 )

	self.yes = self:Add( "XeninUI.Button" )
	self.yes:SetText( "(F7) Accept" )
	self.yes:SetFont( "PARTY.InvitePopup.Button" )
	self.yes:SetTextColorOn( XeninUI.Theme.Background )
	self.yes:SetTextColorOff( XeninUI.Theme.Green )
	self.yes:SetBackgroundColorOn( XeninUI.Theme.Green )
	self.yes:SetBackgroundColorOff( XeninUI.Theme.Background )
	self.yes:SetRoundness( 6 )
	self.yes:SetOutline( 1 )
	self.yes.DoClick = function( s )
		self:Handle( true )
	end
	self.yes:PostInit()

	self.no = self:Add( "XeninUI.Button" )
	self.no:SetText( "(F8) Decline" )
	self.no:SetFont( "PARTY.InvitePopup.Button" )
	self.no:SetTextColorOn( XeninUI.Theme.Background )
	self.no:SetTextColorOff( XeninUI.Theme.Red )
	self.no:SetBackgroundColorOn( XeninUI.Theme.Red )
	self.no:SetBackgroundColorOff( XeninUI.Theme.Background )
	self.no:SetRoundness( 6 )
	self.no:SetOutline( 1 )
	self.no.DoClick = function( s )
		self:Handle( false )
	end
	self.no:PostInit()

	self.time = self:Add( "Panel" )
	self.time:Dock( BOTTOM )
	self.time:SetTall( 4 )
	self.time.Paint = function( s, w, h )
		local tstart = self:GetTimeStarted()
		local tdur = 30
		local tend = tstart + tdur

		local p = (tend - CurTime()) / tdur

		local clr = XeninUI:LerpColor( p, XeninUI.Theme.Red, XeninUI.Theme.Green )

		draw.RoundedBox( 0, 0, 0, w*p, h, clr )
	end

	self:AddHook( "PlayerButtonDown", "PARTY.InvitePopup.Action - " .. math.random(1, 1000), function( s, p, btn )
		if !IsFirstTimePredicted() or !IsValid( self ) or p != LocalPlayer() then return end

		if btn == KEY_F7 then
			self.yes:DoClick()
		elseif btn == KEY_F8 then
			self.no:DoClick()
		end
	end )

end

function PANEL:PerformLayout( w, h )
	local x, y = self.text:GetPos()
	y = y + self.text:GetTall() + 4
	x = w/2

	self.yes:SizeToContentsX( 26 )
	self.yes:SetTall( 30 )
	self.yes:SetPos( x - self.yes:GetWide() - 4, y )

	self.no:SizeToContentsX( 26 )
	self.no:SetTall( 30 )
	self.no:SetPos( x + 4, y )
end

function PANEL:Paint( w, h )
	draw.RoundedBox( 6, 0, 0, w, h, XeninUI.Theme.Background )

	if (self:GetTimeStarted() + 30) < CurTime() then
		self:Handle( false )
	end
end

vgui.Register( "PARTY.QuestionPopup", PANEL, "XeninUI.Panel" )
