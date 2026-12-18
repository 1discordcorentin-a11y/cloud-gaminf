-- oink.industries
-- lua source: addons/mutiny/lua/thirdperson/client/ferma/cl_ferma_fcolormixer.lua
FERMA = FERMA or {}
FColorMixer = {}

function FColorMixer:Style( style )

    self.FT = FERMA.CORE.Fermafy( style, self:GetParent() )
    FERMA.CORE.FermaDefaults( self )

    self.FT.FAlphaBar = style["alphabar"] or false
    self.FT.FPalette = style["palette"] or false
    self.FT.FWangs = style["wangs"] or false
    self.FT.FColor = style["color"] or Color( 0, 0, 255 )

    if( self.FT.FAlphaBar ~= nil ) then
        self:SetAlphaBar( self.FT.FAlphaBar )
    end

    if( self.FT.FPalette ~= nil ) then
        self:SetPalette( self.FT.FPalette )
    end

    if( self.FT.FWangs ~= nil ) then
        self:SetWangs( self.FT.FWangs )
    end

    self:SetColor( self.FT.FColor )

end

derma.DefineControl( "FColorMixer", "Better DColorMixer", FColorMixer, "DColorMixer" )
