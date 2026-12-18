-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_world/party/vgui/party_view.lua
local ScrW, ScrH = ScrW, ScrH

local PANEL = {}

AccessorFunc( PANEL, "party_id", "PartyID" )

function PANEL:Init()
	PARTY.Interface.CurrentFuckingView = self

	self:SetSize( ScrW(), ScrH() )
	self:SetBackgroundWidth( XeninUI.Frame.Width - 200 )
	self:SetBackgroundHeight( XeninUI.Frame.Height - 56 )
end

function PANEL:PostInit()
	self:SetTitle( "Party viewer" )

	local pnl = self.background:Add( "PARTY.Party" )
	pnl:Dock( FILL )
	pnl:LoadParty( self:GetPartyID() )

	self:AddHook( "PARTY.CL.PostPartyRemove", "PARTY.PartyView.Remove", function( s, id )
		if s:GetPartyID() == id then
			self:Remove()
		end
	end )
end

vgui.Register("PARTY.View", PANEL, "XeninUI.Popup")
