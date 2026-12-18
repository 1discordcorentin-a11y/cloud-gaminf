-- oink.industries
-- lua source: addons/mutiny/lua/ballistic_shields/bs_config.lua
include( "ballistic_shields/sh_bs_util.lua" )

bshields.config.language = "English"

bshields.config.disablehud = false

bshields.config.rshielddmgmin = 16

bshields.config.rshielddmgmax = 24

bshields.config.hshieldexpl = 50

bshields.config.hshieldmelee = 20

bshields.config.rshieldmelee = 60

bshields.config.hshieldcd = 20

bshields.config.doorrespawn = 60

bshields.config.maxshields = 3

bshields.config.breachfdoors = false

bshields.config.breachudoors = true

bshields.config.removeonjobchange = true

bshields.config.removeondeath = false

bshields.config.hShieldTexture = "https://cdn.mty.gg/5v3S697.png"

bshields.config.rShieldTexture = ""

bshields.config.dShieldTexture = ""

bshields.config.rshieldbp = false

bshields.config.pmodels = {
	["models/player/ven/tk_501_01/tk_501.mdl"] = true,
	["models/player/ven/tk_501_02/tk_501.mdl"] = true,
	["models/player/ven/tk_incinerator_01/tk_incinerator.mdl"] = true,
	["models/player/ven/tk_incinerator_02/tk_incinerator.mdl"] = true
}
