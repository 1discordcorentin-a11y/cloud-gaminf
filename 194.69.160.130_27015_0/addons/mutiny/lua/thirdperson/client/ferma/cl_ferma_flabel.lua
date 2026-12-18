-- oink.industries
-- lua source: addons/mutiny/lua/thirdperson/client/ferma/cl_ferma_flabel.lua
FERMA = FERMA or {}
FLabel = {}

function FLabel:Style( style )

    self.FT = FERMA.CORE.Fermafy( style, self:GetParent() )
    FERMA.CORE.FermaDefaults( self )

    self.FT.FContent = style["content"] or ""
    self.FT.FFont = style["font-family"] or "Default"
    self.FT.FTextAlign = style["text-align"] or 5
    self.FT.FColor = style["color"] or Color( 255, 255, 255 )

    self:SetText( self.FT.FContent )
    self:SetFont( self.FT.FFont )
    self:SetColor( self.FT.FColor )
    self:SetContentAlignment( self.FT.FTextAlign )

end

function FLabel:Paint( w, h )

    FERMA.CORE.PaintFermafy( w, h, self.FT )

end

derma.DefineControl( "FLabel", "Better DLabel", FLabel, "DLabel" )
