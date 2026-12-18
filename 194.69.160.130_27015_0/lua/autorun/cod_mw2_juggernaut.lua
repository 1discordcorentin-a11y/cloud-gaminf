-- oink.industries
-- lua source: lua/autorun/cod_mw2_juggernaut.lua
local function AddPlayerModel( name, model )
	list.Set( "PlayerOptionsModel", name, model )
	player_manager.AddValidModel( name, model )
end

AddPlayerModel( "Juggernaut",		              "Models/mw2guy/riot/juggernaut.mdl" )

