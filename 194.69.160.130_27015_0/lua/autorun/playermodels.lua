-- oink.industries
-- lua source: lua/autorun/playermodels.lua
local function AddPlayerModel( name, model )

	list.Set( "PlayerOptionsModel", name, model )
	player_manager.AddValidModel( name, model )
	
end

AddPlayerModel( "bloodz1", "models/player/bloodz/slow_1.mdl" )
AddPlayerModel( "bloodz2", "models/player/bloodz/slow_2.mdl" )
AddPlayerModel( "bloodz3", "models/player/bloodz/slow_3.mdl" )
AddPlayerModel( "cripz1", "models/player/cripz/slow_1.mdl" )
AddPlayerModel( "cripz2", "models/player/cripz/slow_2.mdl" )
AddPlayerModel( "cripz3", "models/player/cripz/slow_3.mdl" )

print("Owain is sexy, PoliceRP.xyz is the best")
print("<3 Obitus")
