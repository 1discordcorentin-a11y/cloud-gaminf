-- oink.industries
-- lua source: lua/autorun/kyloren_playermodel.lua
player_manager.AddValidModel( "Kylo Ren", 				"models/grealms/characters/kyloren/kyloren.mdl" )

list.Set( "PlayerOptionsModel",  "Kylo Ren", 				"models/grealms/characters/kyloren/kyloren.mdl" )

local Category = "Force Awakens - Kylo Ren"

local NPC = { 	Name = "Kylo Ren (Friendly)", 
				Class = "npc_citizen",
				Model = "models/grealms/characters/nutscript/kyloren/kyloren.mdl",
				Health = "300",
				KeyValues = { citizentype = 4 },
                                Category = Category    }

list.Set( "NPC", "ForceAwakens_Kylo_Rebel", NPC )

local NPC = { 	Name = "Kylo Ren (Enemy)", 
				Class = "npc_combine_s",
				Model = "models/grealms/characters/nutscript/kyloren/kyloren.mdl",
				Health = "300",
				Squadname = "Darkside",
				Numgrenades = "4",
                                Category = Category    }

list.Set( "NPC", "ForceAwakens_Kylo_Combine", NPC )

