-- oink.industries
-- lua source: addons/mutiny/lua/thirdperson/client/ferma/cl_ferma_fpanel.lua
FERMA = FERMA or {}
FPanel = {}

function FPanel:Style( style )

    self.FT = FERMA.CORE.Fermafy( style, self:GetParent() )
    FERMA.CORE.FermaDefaults( self )

end

function FPanel:Paint( w, h )

    FERMA.CORE.PaintFermafy( w, h, self.FT )

end

derma.DefineControl( "FPanel", "Better DPanel", FPanel, "DPanel" )
