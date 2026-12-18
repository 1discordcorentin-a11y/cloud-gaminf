-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/seasonal/cl_halloween_day_effects.lua
local old = MUTINY_HALLOWEEN_EFFECTS
if old and old.Shutdown then old.Shutdown() end
local enabled = CreateClientConVar("mutiny_halloween_effects", "1", true, false, "Show Halloween accessory effects", 0, 1)
local profiles = {
  ["hwday_birdmask"]={["model"]="models/splicermasks/birdmask.mdl",["kind"]="glow",["color"]={110,255,186},["accent"]={96,210,255},["points"]={Vector(1.247948,-1.542847,3.864121),Vector(1.272458,1.391574,3.863945)},["emitPoints"]={Vector(5.946208,-0.076104,0.884621)},["right"]=Vector(0.000061,1.000000,-0.000061),["up"]=Vector(-0.000122,0.000061,1.000000),["flow"]=Vector(0.249878,0.000046,1.000030),["strength"]=0.77,["rate"]=2,["frequency"]=2.15,["size"]=0.6904523,["rx"]=0.8630654,["ry"]=1.655546,["particle"]="mist",["particleSize"]=0.224397,["speed"]=2.2,["split"]=false,["alternate"]=false},
  ["hwday_butterflymask"]={["model"]="models/splicermasks/butterflymask.mdl",["kind"]="glow",["color"]={96,210,255},["accent"]={174,96,255},["points"]={Vector(-1.596551,-3.952616,5.739196),Vector(-1.246342,3.868977,5.739196)},["emitPoints"]={Vector(-1.474012,-4.308149,2.824395),Vector(-1.192785,4.224502,2.824395)},["right"]=Vector(0.000041,1.000000,0.000000),["up"]=Vector(0.000000,-0.000000,1.000000),["flow"]=Vector(0.250000,-0.000010,1.000000),["strength"]=0.95,["rate"]=3,["frequency"]=2.15,["size"]=0.9480736,["rx"]=1.185092,["ry"]=1.388,["particle"]="spark",["particleSize"]=0.3081239,["speed"]=2.2,["split"]=false,["alternate"]=true},
  ["hwday_catmask"]={["model"]="models/splicermasks/catmask.mdl",["kind"]="glow",["color"]={255,215,108},["accent"]={255,166,56},["points"]={Vector(0.575363,-1.402452,5.851706),Vector(0.545762,2.799770,5.851706)},["emitPoints"]={Vector(0.575363,-1.402452,5.851706),Vector(0.545762,2.799770,5.851706)},["right"]=Vector(0.000041,1.000000,0.000000),["up"]=Vector(-0.000000,-0.000000,1.000000),["flow"]=Vector(0.250000,-0.000010,1.000000),["strength"]=0.77,["rate"]=2,["frequency"]=2.15,["size"]=1.050555,["rx"]=1.313194,["ry"]=1.062792,["particle"]="spark",["particleSize"]=0.3414305,["speed"]=2.2,["split"]=false,["alternate"]=false},
  ["hwday_rabbitmask"]={["model"]="models/splicermasks/rabbitmask.mdl",["kind"]="horns",["color"]={96,210,255},["accent"]={174,96,255},["points"]={Vector(-2.688187,-1.580845,12.441585),Vector(-2.690287,1.900104,12.598569)},["emitPoints"]={Vector(-2.688187,-1.580845,12.441585),Vector(-2.690287,1.900104,12.598569)},["right"]=Vector(0.000061,1.000000,-0.000061),["up"]=Vector(-0.000122,0.000061,1.000000),["flow"]=Vector(0.249878,0.000046,1.000030),["strength"]=1.12,["rate"]=4,["frequency"]=2.15,["size"]=0.4411854,["rx"]=0.3609699,["ry"]=1.464385,["particle"]="mist",["particleSize"]=0.2085604,["speed"]=2.2,["split"]=false,["alternate"]=false},
  ["hwday_spidermask"]={["model"]="models/splicermasks/spidermask.mdl",["kind"]="web",["color"]={174,96,255},["accent"]={110,255,186},["points"]={Vector(0.212242,0.085729,5.086114),Vector(0.209444,-1.825212,3.255179),Vector(0.209578,1.996670,3.255179)},["emitPoints"]={Vector(0.212242,0.085729,5.086114),Vector(0.209444,-1.825212,3.255179),Vector(0.209578,1.996670,3.255179)},["right"]=Vector(0.000041,1.000000,0.000000),["up"]=Vector(0.000000,-0.000000,1.000000),["flow"]=Vector(0.250000,-0.000010,1.000000),["strength"]=0.77,["rate"]=2,["frequency"]=2.15,["size"]=0.4777353,["rx"]=0.8686096,["ry"]=0.7960587,["particle"]="mist",["particleSize"]=0.2258385,["speed"]=2.2,["split"]=false,["alternate"]=false},
  ["hwday_weldingmask"]={["model"]="models/splicermasks/weldingmask.mdl",["kind"]="sweep",["color"]={255,166,56},["accent"]={255,215,108},["points"]={Vector(6.014898,0.108339,6.486617),Vector(6.057586,4.336511,6.486617)},["emitPoints"]={Vector(6.445598,2.053281,6.486617)},["right"]=Vector(0.000041,1.000000,-0.000000),["up"]=Vector(-0.000000,0.000000,1.000000),["flow"]=Vector(0.250000,-0.000010,1.000000),["strength"]=0.58,["rate"]=1.2,["frequency"]=1.55,["size"]=0.4228173,["rx"]=0.8456347,["ry"]=1.245112,["particle"]="spark",["particleSize"]=0.219865,["speed"]=2.2,["split"]=false,["alternate"]=false},
  ["hwday_balloon_boy"]={["model"]="models/adrianthepuppeteer/ported/balloon_boy_mask.mdl",["kind"]="glow",["color"]={255,166,56},["accent"]={91,147,255},["points"]={Vector(-4.053546,-2.711323,5.619370),Vector(4.053547,-2.711322,5.619370)},["emitPoints"]={Vector(-4.053546,-2.711323,5.619370),Vector(4.053547,-2.711322,5.619370)},["right"]=Vector(1.000000,0.000000,0.000000),["up"]=Vector(-0.000000,0.000000,1.000000),["flow"]=Vector(0.000000,-0.250000,1.000000),["strength"]=0.77,["rate"]=2,["frequency"]=2.15,["size"]=1.297135,["rx"]=1.621419,["ry"]=2.21663,["particle"]="spark",["particleSize"]=0.4215689,["speed"]=2.2,["split"]=true,["alternate"]=true},
  ["hwday_bonnie"]={["model"]="models/adrianthepuppeteer/ported/bonnie_mask.mdl",["kind"]="glow",["color"]={174,96,255},["accent"]={96,210,255},["points"]={Vector(-3.900220,-1.453122,0.970804),Vector(3.930235,-1.440316,0.970804)},["emitPoints"]={Vector(-3.900220,-1.453122,0.970804),Vector(3.930235,-1.440316,0.970804)},["right"]=Vector(1.000000,-0.000000,0.000000),["up"]=Vector(-0.000000,-0.000000,1.000000),["flow"]=Vector(-0.000000,-0.250000,1.000000),["strength"]=0.95,["rate"]=3,["frequency"]=2.15,["size"]=1.361818,["rx"]=1.702273,["ry"]=3.456479,["particle"]="mist",["particleSize"]=0.4425909,["speed"]=2.2,["split"]=false,["alternate"]=false},
  ["hwday_chica"]={["model"]="models/adrianthepuppeteer/ported/chic_amask.mdl",["kind"]="glow",["color"]={255,166,56},["accent"]={255,215,108},["points"]={Vector(-4.212668,-0.539301,4.252739),Vector(4.212655,-0.539076,4.252739)},["emitPoints"]={Vector(-4.212668,-0.539301,4.252739),Vector(4.212655,-0.539076,4.252739)},["right"]=Vector(1.000000,-0.000000,0.000000),["up"]=Vector(-0.000000,-0.000000,1.000000),["flow"]=Vector(-0.000000,-0.250000,1.000000),["strength"]=0.77,["rate"]=2,["frequency"]=2.15,["size"]=1.348052,["rx"]=1.685065,["ry"]=1.974449,["particle"]="spark",["particleSize"]=0.4381168,["speed"]=2.2,["split"]=false,["alternate"]=false},
  ["hwday_foxy"]={["model"]="models/adrianthepuppeteer/ported/foxy_mask.mdl",["kind"]="glow",["color"]={255,75,67},["accent"]={96,210,255},["points"]={Vector(3.913908,-0.820587,5.334862)},["emitPoints"]={Vector(-4.145907,-1.256309,5.229417)},["right"]=Vector(1.000000,0.000000,-0.000000),["up"]=Vector(0.000000,-0.000000,1.000000),["flow"]=Vector(0.000000,-0.250000,1.000000),["strength"]=1.12,["rate"]=4,["frequency"]=2.15,["size"]=2.072953,["rx"]=2.303281,["ry"]=2.107786,["particle"]="mist",["particleSize"]=0.5988531,["speed"]=2.2,["split"]=false,["alternate"]=false},
  ["hwday_mangle"]={["model"]="models/adrianthepuppeteer/ported/mangle_mask.mdl",["kind"]="glow",["color"]={255,104,198},["accent"]={96,210,255},["points"]={Vector(-4.824206,-2.169938,4.760754),Vector(4.824208,-2.170036,4.760754)},["emitPoints"]={Vector(-4.824206,-2.169938,4.760754),Vector(4.824208,-2.170036,4.760754)},["right"]=Vector(1.000000,0.000000,-0.000000),["up"]=Vector(0.000000,-0.000000,1.000000),["flow"]=Vector(0.000000,-0.250000,1.000000),["strength"]=1.25,["rate"]=5,["frequency"]=2.15,["size"]=1.837793,["rx"]=2.297241,["ry"]=2.102466,["particle"]="spark",["particleSize"]=0.5972828,["speed"]=2.2,["split"]=true,["alternate"]=true},
  ["hwday_vanny"]={["model"]="models/adrianthepuppeteer/ported/vanny_mask.mdl",["kind"]="glow",["color"]={255,104,198},["accent"]={174,96,255},["points"]={Vector(-4.208064,-3.659411,2.093580),Vector(3.853175,-3.738799,2.093580)},["emitPoints"]={Vector(-0.177444,-5.512191,-1.495521)},["right"]=Vector(1.000000,-0.000000,-0.000000),["up"]=Vector(0.000000,0.000000,1.000000),["flow"]=Vector(0.000000,-0.250000,1.000000),["strength"]=1.4,["rate"]=6,["frequency"]=2.15,["size"]=1.896762,["rx"]=2.370953,["ry"]=2.392734,["particle"]="mist",["particleSize"]=0.6164477,["speed"]=2.2,["split"]=false,["alternate"]=false},
  ["hwday_gas_mask"]={["model"]="models/splinks/kf2/cosmetics/gas_mask.mdl",["kind"]="glow",["color"]={146,235,91},["accent"]={110,255,186},["points"]={Vector(5.657013,-2.333460,-2.417623),Vector(6.872953,4.557898,-2.417643)},["emitPoints"]={Vector(5.657013,-2.333460,-2.417623),Vector(6.872953,4.557898,-2.417643)},["right"]=Vector(0.000002,1.000000,-0.000002),["up"]=Vector(0.000003,0.000002,1.000000),["flow"]=Vector(0.250003,0.000002,0.999999),["strength"]=0.95,["rate"]=3,["frequency"]=2.15,["size"]=0.746564,["rx"]=1.14856,["ry"]=1.643442,["particle"]="mist",["particleSize"]=0.2986256,["speed"]=2.2,["split"]=false,["alternate"]=false},
  ["hwday_briars_helmet"]={["model"]="models/splinks/kf2/cosmetics/briars_helmet.mdl",["kind"]="sweep",["color"]={96,210,255},["accent"]={204,233,255},["points"]={Vector(6.738864,-2.306899,2.895312),Vector(6.738839,2.732785,2.895301)},["emitPoints"]={Vector(6.738864,-2.306899,2.895312),Vector(6.738839,2.732785,2.895301)},["right"]=Vector(0.000002,1.000000,-0.000002),["up"]=Vector(0.000003,0.000002,1.000000),["flow"]=Vector(0.250003,0.000002,0.999999),["strength"]=1.12,["rate"]=4,["frequency"]=2.15,["size"]=0.5330435,["rx"]=0.96917,["ry"]=1.22871,["particle"]="spark",["particleSize"]=0.2519842,["speed"]=2.2,["split"]=false,["alternate"]=false},
  ["hwday_albert_hat"]={["model"]="models/splinks/kf2/cosmetics/albert_hat.mdl",["kind"]="sweep",["color"]={96,210,255},["accent"]={204,233,255},["points"]={Vector(2.999506,-3.449044,3.536836),Vector(2.930027,3.585848,3.536820)},["emitPoints"]={Vector(2.999506,-3.449044,3.536836),Vector(2.930027,3.585848,3.536820)},["right"]=Vector(0.000002,1.000000,-0.000002),["up"]=Vector(0.000003,0.000002,1.000000),["flow"]=Vector(0.250003,0.000002,0.999999),["strength"]=0.58,["rate"]=1.2,["frequency"]=1.55,["size"]=0.397131,["rx"]=1.13466,["ry"]=0.61895,["particle"]="mist",["particleSize"]=0.2950116,["speed"]=2.2,["split"]=false,["alternate"]=false},
  ["hwday_coleman_hat"]={["model"]="models/splinks/kf2/cosmetics/coleman_hat.mdl",["kind"]="sweep",["color"]={255,166,56},["accent"]={255,215,108},["points"]={Vector(5.227735,-1.252857,6.034726),Vector(8.487260,0.273115,3.511170)},["emitPoints"]={Vector(5.227735,-1.252857,6.034726),Vector(8.487260,0.273115,3.511170)},["right"]=Vector(0.000002,1.000000,-0.000002),["up"]=Vector(0.000003,0.000002,1.000000),["flow"]=Vector(0.250003,0.000002,0.999999),["strength"]=0.58,["rate"]=1.2,["frequency"]=1.55,["size"]=0.2811025,["rx"]=0.80315,["ry"]=0.66409,["particle"]="spark",["particleSize"]=0.208819,["speed"]=2.2,["split"]=false,["alternate"]=false},
  ["hwday_scullyphones"]={["model"]="models/splinks/kf2/cosmetics/scullyphones.mdl",["kind"]="soundwave",["color"]={96,210,255},["accent"]={174,96,255},["points"]={Vector(2.499536,-3.833094,1.257525),Vector(2.499553,4.101990,1.257507)},["emitPoints"]={Vector(2.499536,-3.833094,1.257525),Vector(2.499553,4.101990,1.257507)},["right"]=Vector(0.000002,1.000000,-0.000002),["up"]=Vector(0.000003,0.000002,1.000000),["flow"]=Vector(0.250003,0.000002,0.999999),["strength"]=0.77,["rate"]=2,["frequency"]=2.15,["size"]=0.5742495,["rx"]=0.939681,["ry"]=1.123694,["particle"]="spark",["particleSize"]=0.2714634,["speed"]=2.2,["split"]=false,["alternate"]=false},
  ["hwday_cinema_glasses"]={["model"]="models/splinks/kf2/cosmetics/3d_glasses.mdl",["kind"]="glow",["color"]={255,75,67},["accent"]={96,210,255},["points"]={Vector(5.666682,-1.984233,1.232337),Vector(5.666693,2.051350,1.232328)},["emitPoints"]={Vector(5.666682,-1.984233,1.232337),Vector(5.666693,2.051350,1.232328)},["right"]=Vector(0.000002,1.000000,-0.000002),["up"]=Vector(0.000003,0.000002,1.000000),["flow"]=Vector(0.250003,0.000002,0.999999),["strength"]=0.58,["rate"]=1.2,["frequency"]=1.55,["size"]=0.2615655,["rx"]=0.74733,["ry"]=0.23521,["particle"]="spark",["particleSize"]=0.1943058,["speed"]=2.2,["split"]=true,["alternate"]=true},
  ["hwday_wasteland_pack"]={["model"]="models/fallout 3/campish_pack.mdl",["kind"]="glow",["color"]={146,235,91},["accent"]={110,255,186},["points"]={Vector(9.6,-7.068722,26.936603),Vector(9.6,4.115658,26.936589)},["emitPoints"]={Vector(7.5,-1.476591,35.5)},["right"]=Vector(-0.000088,-1.000000,0.000000),["up"]=Vector(0.000021,0.000000,1.000000),["flow"]=Vector(-0.249979,0.000022,1.000005),["strength"]=0.95,["rate"]=3,["frequency"]=2.15,["size"]=1.817471,["rx"]=2.79611,["ry"]=4.01103,["particle"]="mist",["particleSize"]=0.7269885,["speed"]=2.2,["split"]=false,["alternate"]=false},
  ["hwday_ac_hathalloweentriangle0"]={["model"]="models/catcraze777/animal_crossing/humans_acnh/hat/hathalloweentriangle0_pm.mdl",["kind"]="glow",["color"]={255,166,56},["accent"]={255,215,108},["points"]={Vector(-12.481439,-13.342364,88.413030),Vector(-12.481354,13.342503,88.413000)},["emitPoints"]={Vector(-12.481439,-13.342364,88.413030),Vector(-12.481354,13.342503,88.413000)},["right"]=Vector(0.000003,1.000000,-0.000001),["up"]=Vector(0.000003,0.000001,1.000000),["flow"]=Vector(0.250003,0.000000,0.999999),["strength"]=0.58,["rate"]=1.2,["frequency"]=1.55,["size"]=2.223739,["rx"]=4.447478,["ry"]=3.75757,["particle"]="spark",["particleSize"]=1.156344,["speed"]=2.2,["split"]=false,["alternate"]=false},
  ["hwday_ac_ornamentfhalloween0"]={["model"]="models/catcraze777/animal_crossing/humans_acnh/hat/ornamentfhalloween0_pm.mdl",["kind"]="horns",["color"]={255,75,67},["accent"]={255,166,56},["points"]={Vector(1.551875,-7.915434,8.459053),Vector(1.551920,7.915446,8.459035)},["emitPoints"]={Vector(1.551875,-7.915434,8.459053),Vector(1.551920,7.915446,8.459035)},["right"]=Vector(0.000003,1.000000,-0.000001),["up"]=Vector(0.000003,0.000001,1.000000),["flow"]=Vector(0.250003,0.000000,0.999999),["strength"]=0.77,["rate"]=2,["frequency"]=2.15,["size"]=1.251137,["rx"]=1.137398,["ry"]=1.212426,["particle"]="spark",["particleSize"]=0.5914467,["speed"]=2.2,["split"]=false,["alternate"]=true},
  ["hwday_ac_costumeskullwhite"]={["model"]="models/catcraze777/animal_crossing/humans_acnh/hat/costumeskullwhite_pm.mdl",["kind"]="glow",["color"]={110,255,186},["accent"]={96,210,255},["points"]={Vector(12.605860,-6.684638,83.526371),Vector(12.605898,6.684629,83.526357)},["emitPoints"]={Vector(-15.077715,0.000064,74.065504)},["right"]=Vector(0.000003,1.000000,-0.000001),["up"]=Vector(0.000003,0.000001,1.000000),["flow"]=Vector(0.250003,0.000000,0.999999),["strength"]=0.95,["rate"]=3,["frequency"]=2.15,["size"]=2.228211,["rx"]=4.456422,["ry"]=4.505209,["particle"]="mist",["particleSize"]=1.15867,["speed"]=2.2,["split"]=false,["alternate"]=false},
  ["hwday_ac_hatwizard0"]={["model"]="models/catcraze777/animal_crossing/humans_acnh/hat/hatwizard0_pm.mdl",["kind"]="constellation",["color"]={96,210,255},["accent"]={174,96,255},["points"]={Vector(0.257102,0.000039,90.546098),Vector(13.486521,-4.657846,82.573619),Vector(15.285607,6.351579,78.188756)},["emitPoints"]={Vector(0.257102,0.000039,90.546098),Vector(13.486521,-4.657846,82.573619),Vector(15.285607,6.351579,78.188756)},["right"]=Vector(0.000003,1.000000,-0.000001),["up"]=Vector(0.000003,0.000001,1.000000),["flow"]=Vector(0.250003,0.000000,0.999999),["strength"]=0.77,["rate"]=2,["frequency"]=2.15,["size"]=1.693759,["rx"]=4.234398,["ry"]=3.986223,["particle"]="spark",["particleSize"]=1.100943,["speed"]=2.2,["split"]=false,["alternate"]=false},
  ["hwday_ac_hatviking0"]={["model"]="models/catcraze777/animal_crossing/humans_acnh/hat/hatviking0_pm.mdl",["kind"]="glow",["color"]={255,215,108},["accent"]={96,210,255},["points"]={Vector(-7.511967,-20.413492,85.717996),Vector(-7.511850,20.413605,85.717950)},["emitPoints"]={Vector(-7.511967,-20.413492,85.717996),Vector(-7.511850,20.413605,85.717950)},["right"]=Vector(0.000003,1.000000,-0.000001),["up"]=Vector(0.000003,0.000001,1.000000),["flow"]=Vector(0.250003,0.000000,0.999999),["strength"]=0.77,["rate"]=2,["frequency"]=2.15,["size"]=2.296524,["rx"]=5.103387,["ry"]=3.441277,["particle"]="mist",["particleSize"]=1.326881,["speed"]=2.2,["split"]=false,["alternate"]=false},
  ["hwday_ac_fullfacekingtut0"]={["model"]="models/catcraze777/animal_crossing/humans_acnh/hat/fullfacekingtut0_pm.mdl",["kind"]="rune",["color"]={255,215,108},["accent"]={96,210,255},["points"]={Vector(19.705691,-0.000021,86.746145)},["emitPoints"]={Vector(19.705691,-0.000021,86.746145)},["right"]=Vector(0.000003,1.000000,-0.000001),["up"]=Vector(0.000003,0.000001,1.000000),["flow"]=Vector(0.250003,0.000000,0.999999),["strength"]=1.25,["rate"]=5,["frequency"]=2.15,["size"]=2.934371,["rx"]=5.868742,["ry"]=5.234749,["particle"]="chaff",["particleSize"]=1.5,["speed"]=2.2,["split"]=false,["alternate"]=false},
  ["hwday_ac_fullfaceknightiron"]={["model"]="models/catcraze777/animal_crossing/humans_acnh/hat/fullfaceknightiron_pm.mdl",["kind"]="sweep",["color"]={204,233,255},["accent"]={96,210,255},["points"]={Vector(13.294086,-12.256881,71.864413),Vector(13.294156,12.256842,71.864386)},["emitPoints"]={Vector(13.294086,-12.256881,71.864413),Vector(13.294156,12.256842,71.864386)},["right"]=Vector(0.000003,1.000000,-0.000001),["up"]=Vector(0.000003,0.000001,1.000000),["flow"]=Vector(0.250003,0.000000,0.999999),["strength"]=0.58,["rate"]=1.2,["frequency"]=1.55,["size"]=1.532108,["rx"]=4.377451,["ry"]=4.722036,["particle"]="spark",["particleSize"]=1.138137,["speed"]=2.2,["split"]=false,["alternate"]=false},
  ["hwday_ac_costumesamurai0"]={["model"]="models/catcraze777/animal_crossing/humans_acnh/hat/costumesamurai0_pm.mdl",["kind"]="glow",["color"]={255,75,67},["accent"]={255,215,108},["points"]={Vector(6.778490,0.000016,87.432675)},["emitPoints"]={Vector(6.778490,0.000016,87.432675)},["right"]=Vector(0.000003,1.000000,-0.000001),["up"]=Vector(0.000003,0.000001,1.000000),["flow"]=Vector(0.250003,0.000000,0.999999),["strength"]=1.12,["rate"]=4,["frequency"]=2.15,["size"]=6.397771,["rx"]=7.108635,["ry"]=5.875493,["particle"]="spark",["particleSize"]=1.5,["speed"]=2.2,["split"]=false,["alternate"]=true},
  ["hwday_ac_ornamentcpirate0"]={["model"]="models/catcraze777/animal_crossing/humans_acnh/hat/ornamentcpirate0_pm.mdl",["kind"]="constellation",["color"]={96,210,255},["accent"]={204,233,255},["points"]={Vector(9.127708,-7.110100,4.970161),Vector(12.924849,-0.000029,7.120651),Vector(9.127756,7.110059,4.970145)},["emitPoints"]={Vector(9.127708,-7.110100,4.970161),Vector(12.924849,-0.000029,7.120651),Vector(9.127756,7.110059,4.970145)},["right"]=Vector(0.000003,1.000000,-0.000001),["up"]=Vector(0.000003,0.000001,1.000000),["flow"]=Vector(0.250003,0.000000,0.999999),["strength"]=0.77,["rate"]=2,["frequency"]=2.15,["size"]=1.279814,["rx"]=2.844032,["ry"]=1.194727,["particle"]="mist",["particleSize"]=0.7394483,["speed"]=2.2,["split"]=false,["alternate"]=false},
  ["hwday_ac_maskfox0"]={["model"]="models/catcraze777/animal_crossing/humans_acnh/hat/maskfox0_pm.mdl",["kind"]="glow",["color"]={255,75,67},["accent"]={255,215,108},["points"]={Vector(18.393495,-5.360330,70.071717),Vector(18.393526,5.360257,70.071705)},["emitPoints"]={Vector(18.303903,-8.040483,63.534200),Vector(18.303949,8.040396,63.534182)},["right"]=Vector(0.000003,1.000000,-0.000001),["up"]=Vector(0.000003,0.000001,1.000000),["flow"]=Vector(0.250003,0.000000,0.999999),["strength"]=0.95,["rate"]=3,["frequency"]=2.15,["size"]=1.474081,["rx"]=2.680147,["ry"]=4.08595,["particle"]="mist",["particleSize"]=0.6968381,["speed"]=2.2,["split"]=false,["alternate"]=false},
  ["hwday_kh_crown"]={["model"]="models/ianmata1998/kingdomhearts2/crown_gold.mdl",["kind"]="constellation",["color"]={255,215,108},["accent"]={174,96,255},["points"]={Vector(-4.416594,2.108329,5.598852),Vector(-0.017186,-5.329847,4.744154),Vector(4.386347,2.102554,5.453206)},["emitPoints"]={Vector(-4.416594,2.108329,5.598852),Vector(-0.017186,-5.329847,4.744154),Vector(4.386347,2.102554,5.453206)},["right"]=Vector(1.000000,0.000000,-0.000000),["up"]=Vector(0.000000,0.000000,1.000000),["flow"]=Vector(0.000000,-0.250000,1.000000),["strength"]=1.12,["rate"]=4,["frequency"]=2.15,["size"]=0.4403533,["rx"]=0.8807065,["ry"]=0.6119402,["particle"]="spark",["particleSize"]=0.2289837,["speed"]=2.2,["split"]=false,["alternate"]=false},
  ["hwday_fn_bearhalloween"]={["model"]="models/konnie/asapgaming/fortnite/backpacks/bearhalloween.mdl",["kind"]="glow",["color"]={255,166,56},["accent"]={255,104,198},["points"]={Vector(-3.084990,-1.975254,6.573736),Vector(-3.110587,2.005237,6.573736)},["emitPoints"]={Vector(1.528970,-1.324207,9.608564),Vector(1.712634,1.354216,9.546900)},["right"]=Vector(-0.000004,-1.000000,-0.000000),["up"]=Vector(-0.000000,-0.000000,1.000000),["flow"]=Vector(-0.250000,0.000001,1.000000),["strength"]=0.95,["rate"]=3,["frequency"]=2.15,["size"]=0.8085373,["rx"]=1.243903,["ry"]=1.288932,["particle"]="spark",["particleSize"]=0.3234149,["speed"]=2.2,["split"]=false,["alternate"]=true},
  ["hwday_fn_blackwidow"]={["model"]="models/konnie/asapgaming/fortnite/backpacks/blackwidow.mdl",["kind"]="glow",["color"]={146,235,91},["accent"]={174,96,255},["points"]={Vector(0.625644,-0.000931,19.589864)},["emitPoints"]={Vector(0.625644,-0.000931,19.589864)},["right"]=Vector(-0.000004,-1.000000,-0.000000),["up"]=Vector(0.000000,-0.000000,1.000000),["flow"]=Vector(-0.250000,0.000001,1.000000),["strength"]=0.95,["rate"]=3,["frequency"]=2.15,["size"]=3.594379,["rx"]=3.594379,["ry"]=2.880989,["particle"]="mist",["particleSize"]=0.9345385,["speed"]=2.2,["split"]=false,["alternate"]=false},
  ["hwday_fn_ghostportal"]={["model"]="models/konnie/asapgaming/fortnite/backpacks/ghostportal.mdl",["kind"]="portal",["color"]={174,96,255},["accent"]={96,210,255},["points"]={Vector(0.000418,-0.048201,10.722026)},["emitPoints"]={Vector(0.001768,-1.022607,9.628242),Vector(-2.709362,0.926217,12.034567)},["right"]=Vector(-0.000004,-1.000000,0.000000),["up"]=Vector(-0.000000,0.000000,1.000000),["flow"]=Vector(-0.250000,0.000001,1.000000),["strength"]=1.4,["rate"]=6,["frequency"]=2.15,["size"]=1.948814,["rx"]=2.92322,["ry"]=4.375137,["particle"]="mist",["particleSize"]=0.4222429,["speed"]=2.2,["split"]=false,["alternate"]=false},
  ["hwday_fn_moth"]={["model"]="models/konnie/asapgaming/fortnite/backpacks/moth.mdl",["kind"]="glow",["color"]={96,210,255},["accent"]={174,96,255},["points"]={Vector(-2.188284,-6.901789,21.985446),Vector(-2.188226,6.901808,21.985446)},["emitPoints"]={Vector(-2.923427,-8.873728,9.724307),Vector(-2.923352,8.873754,9.724308)},["right"]=Vector(-0.000004,-1.000000,-0.000000),["up"]=Vector(-0.000000,-0.000000,1.000000),["flow"]=Vector(-0.250000,0.000001,1.000000),["strength"]=0.95,["rate"]=3,["frequency"]=2.15,["size"]=1.971942,["rx"]=3.286571,["ry"]=4.227979,["particle"]="spark",["particleSize"]=0.8545084,["speed"]=2.2,["split"]=false,["alternate"]=true},
  ["hwday_fn_plague"]={["model"]="models/konnie/asapgaming/fortnite/backpacks/plague.mdl",["kind"]="glow",["color"]={146,235,91},["accent"]={110,255,186},["points"]={Vector(-0.967785,-3.664183,8.408072),Vector(-4.725819,-0.393338,8.607913),Vector(-4.008819,3.161907,8.408072)},["emitPoints"]={Vector(-4.289269,-3.806379,9.806963),Vector(-3.775448,2.877486,10.006804)},["right"]=Vector(-0.000004,-1.000000,0.000000),["up"]=Vector(-0.000000,0.000000,1.000000),["flow"]=Vector(-0.250000,0.000001,1.000000),["strength"]=1.12,["rate"]=4,["frequency"]=2.15,["size"]=0.8532596,["rx"]=1.422099,["ry"]=1.998416,["particle"]="mist",["particleSize"]=0.3697458,["speed"]=2.2,["split"]=false,["alternate"]=false},
  ["hwday_fn_ravenquill"]={["model"]="models/konnie/asapgaming/fortnite/backpacks/ravenquill.mdl",["kind"]="glow",["color"]={112,103,148},["accent"]={96,210,255},["points"]={Vector(-2.743262,-3.916057,15.644450),Vector(-2.031669,2.225502,15.644450)},["emitPoints"]={Vector(-0.401563,-4.939661,18.137733),Vector(0.003970,3.249087,18.137733)},["right"]=Vector(-0.000004,-1.000000,0.000000),["up"]=Vector(-0.000000,0.000000,1.000000),["flow"]=Vector(-0.250000,0.000001,1.000000),["strength"]=1.25,["rate"]=5,["frequency"]=2.15,["size"]=1.330672,["rx"]=2.047187,["ry"]=2.266621,["particle"]="feather",["particleSize"]=0.5322687,["speed"]=2.2,["split"]=false,["alternate"]=false},
  ["hwday_fn_werewolf"]={["model"]="models/konnie/asapgaming/fortnite/backpacks/werewolf.mdl",["kind"]="sweep",["color"]={174,96,255},["accent"]={255,215,108},["points"]={Vector(-1.269400,-0.041186,14.036343),Vector(0.145108,-8.559831,4.401165)},["emitPoints"]={Vector(-1.269400,-0.041186,14.036343),Vector(0.145108,-8.559831,4.401165)},["right"]=Vector(-0.000004,-1.000000,0.000000),["up"]=Vector(-0.000000,0.000000,1.000000),["flow"]=Vector(-0.250000,0.000001,1.000000),["strength"]=0.77,["rate"]=2,["frequency"]=2.15,["size"]=1.490762,["rx"]=2.12966,["ry"]=2.919751,["particle"]="spark",["particleSize"]=0.5537116,["speed"]=2.2,["split"]=false,["alternate"]=false},
  ["hwday_fn_scarecrow"]={["model"]="models/konnie/asapgaming/fortnite/backpacks/scarecrow.mdl",["kind"]="glow",["color"]={255,166,56},["accent"]={255,215,108},["points"]={Vector(-4.279364,-1.840598,11.668929),Vector(-4.363578,1.595698,11.668929)},["emitPoints"]={Vector(-3.907876,-2.465380,10.169559),Vector(-4.359578,2.220478,10.169559)},["right"]=Vector(-0.000004,-1.000000,0.000000),["up"]=Vector(-0.000000,0.000000,1.000000),["flow"]=Vector(-0.250000,0.000001,1.000000),["strength"]=0.77,["rate"]=2,["frequency"]=2.15,["size"]=0.9371713,["rx"]=1.561952,["ry"]=1.665967,["particle"]="chaff",["particleSize"]=0.4061076,["speed"]=2.2,["split"]=false,["alternate"]=false},
  ["hwday_fn_delosmuertos"]={["model"]="models/konnie/asapgaming/fortnite/backpacks/delosmuertos.mdl",["kind"]="glow",["color"]={255,104,198},["accent"]={96,210,255},["points"]={Vector(-1.930564,-2.026787,5.234898),Vector(-1.899607,1.942327,5.234898)},["emitPoints"]={Vector(-1.930564,-2.026787,5.234898),Vector(-1.899607,1.942327,5.234898)},["right"]=Vector(-0.000004,-1.000000,0.000000),["up"]=Vector(-0.000000,0.000000,1.000000),["flow"]=Vector(-0.250000,0.000001,1.000000),["strength"]=0.95,["rate"]=3,["frequency"]=2.15,["size"]=0.9922785,["rx"]=0.9922785,["ry"]=1.006539,["particle"]="spark",["particleSize"]=0.2579924,["speed"]=2.2,["split"]=true,["alternate"]=true},
  ["hwday_fn_garageband"]={["model"]="models/konnie/asapgaming/fortnite/backpacks/garageband.mdl",["kind"]="soundwave",["color"]={174,96,255},["accent"]={96,210,255},["points"]={Vector(-0.419970,-1.863516,6.991535)},["emitPoints"]={Vector(-0.448625,-1.573021,7.590490),Vector(-0.381297,-3.025497,4.396064)},["right"]=Vector(-0.000004,-1.000000,-0.000000),["up"]=Vector(-0.000000,-0.000000,1.000000),["flow"]=Vector(-0.250000,0.000001,1.000000),["strength"]=1.12,["rate"]=4,["frequency"]=2.15,["size"]=1.161981,["rx"]=2.323961,["ry"]=2.39582,["particle"]="spark",["particleSize"]=0.3776437,["speed"]=2.2,["split"]=false,["alternate"]=false}
}

local FX = {Version = 4, Profiles = profiles}
MUTINY_HALLOWEEN_EFFECTS = FX

local sin, cos, pi, floor, atan2, sqrt = math.sin, math.cos, math.pi, math.floor, math.atan2, math.sqrt
local min, max, Rand = math.min, math.max, math.Rand
local matCore = Material("sprites/light_glow02_add")
local matRay = Material("trails/laser")
local smoke = {}
for i = 1, 16 do smoke[i] = string.format("particle/smokesprites_%04d", i) end
local flames = {"particles/flamelet1", "particles/flamelet2", "particles/flamelet3", "particles/flamelet4", "particles/flamelet5"}
local straw = {"effects/fleck_wood1", "effects/fleck_wood2"}
local SILVER = {214, 224, 236}
local RATE = {1.6, 2.6, 3.6, 5, 6.5, 8}
local CORE = {2.2, 2.5, 2.8, 3.1, 3.4, 3.8}
local COST = {glow = 4, horns = 2, sweep = 4, soundwave = 6, constellation = 4, rune = 10, web = 12, portal = 22}
local MAX_RATE, MAX_DRAWS, MAX_DISTANCE, FULL_DISTANCE = 160, 700, 1000, 450
local states = setmetatable({}, {__mode = "k"})
local hotCache = {}
local emissions, particles = {}, {}
local emitter, emitterBorn, emitterLast = nil, 0, 0
local lastFrame, drawBudget = -1, 0
local stats = {emitted = 0, drawn = 0, denied = 0, skipped = 0}
local viewPos, viewRight, viewUp = Vector(), Vector(0, 1, 0), Vector(0, 0, 1)

local function Finite(n)
    return type(n) == "number" and n == n and n ~= math.huge and n ~= -math.huge
end

local function Hot(rgb, t)
    t = floor(t * 20 + .5) / 20
    local byT = hotCache[rgb]
    if not byT then byT = {} hotCache[rgb] = byT end
    local out = byT[t]
    if not out then
        out = {rgb[1] + (255 - rgb[1]) * t, rgb[2] + (255 - rgb[2]) * t, rgb[3] + (255 - rgb[3]) * t}
        byT[t] = out
    end
    return out
end

for id, p in pairs(profiles) do
    local s = p.strength
    p.tier = s < .6 and 1 or s < .8 and 2 or s < 1 and 3 or s < 1.15 and 4 or s < 1.3 and 5 or 6
    p.seed = (tonumber(util.CRC(id)) or 0) % 997 / 97
    p.blinks = string.find(p.model, "adrianthepuppeteer", 1, true) ~= nil
    p.warm = p.color[1] > p.color[3]
    p.straw = string.find(p.model, "scarecrow", 1, true) ~= nil
    p.cost = (p.kind == "rune" or p.kind == "portal" or p.kind == "sweep" or p.kind == "web") and COST[p.kind] or (COST[p.kind] or 4) * #p.points
end

local function Tint(rgb, alpha)
    return Color(rgb[1], rgb[2], rgb[3], max(0, min(255, floor(alpha))))
end

local function Additive(rgb, alpha)
    local k = max(0, min(1, alpha / 255))
    return Color(rgb[1] * k, rgb[2] * k, rgb[3] * k, 255)
end

local function StopParticles(kill)
    if kill then
        local now = CurTime()
        for i = 1, #particles do
            local entry = particles[i]
            if entry.untilTime > now then pcall(entry.particle.SetDieTime, entry.particle, 0) end
        end
        particles = {}
    end
    if emitter then emitter:Finish() emitter = nil end
end

function FX.Shutdown() StopParticles(true) end

function FX.GetStats()
    return {emitted = stats.emitted, drawn = stats.drawn, denied = stats.denied, skipped = stats.skipped,
        emitterActive = emitter ~= nil, trackedParticles = #particles, rateLimit = MAX_RATE}
end

local function Purge(now)
    for i = #emissions, 1, -1 do
        if emissions[i] <= now - 1 or emissions[i] > now then table.remove(emissions, i) end
    end
    for i = #particles, 1, -1 do
        if particles[i].untilTime <= now then table.remove(particles, i) end
    end
end

local function Transform(cs, owner)
    local scale = cs:GetModelScale()
    if not Finite(scale) or scale <= 0 or scale > 16 then return end
    local adjust = IsValid(owner) and owner.SH_AccessoryAdjust
    adjust = adjust and adjust[cs.m_sModel or cs:GetModel()]
    local sx, sy, sz = 1, 1, 1
    if adjust then
        sx, sy, sz = adjust.sx or 1, adjust.sy or 1, adjust.sz or 1
        if not Finite(sx) or not Finite(sy) or not Finite(sz) or min(sx, sy, sz) <= 0 or max(sx, sy, sz) > 8 then return end
    end
    local function point(v)
        return cs:LocalToWorld(Vector(v.x * scale * sx, v.y * scale * sy, v.z * scale * sz))
    end
    return point, scale, math.Clamp((sx + sy + sz) / 3, .6, 1.6)
end

local function Axis(ang, v)
    local d = ang:Forward() * v.x - ang:Right() * v.y + ang:Up() * v.z
    d:Normalize()
    return d
end

local function Lift(at, d)
    local dir = viewPos - at
    local len = dir:Length()
    if len < .001 then return at end
    return at + dir * (min(d, len * .5) / len)
end

local function Flare(at, size, rgb, alpha)
    render.SetMaterial(matCore)
    render.DrawSprite(at, size, size, Additive(rgb, alpha * .75))
    local hot = Additive(Hot(rgb, .7), alpha)
    render.DrawSprite(at, size * .5, size * .5, hot)
    render.DrawSprite(at, size * .28, size * .28, hot)
end

local function Ray(at, dir, length, width, rgb, alpha)
    if alpha < 1 then return end
    local c = Tint(rgb, alpha)
    render.SetMaterial(matRay)
    render.StartBeam(3)
    render.AddBeam(at - dir * length, 0, 0, c)
    render.AddBeam(at, width, .5, c)
    render.AddBeam(at + dir * length, 0, 1, c)
    render.EndBeam()
end

local function Core(at, size, rgb, alpha)
    if alpha < 1 then return end
    Flare(Lift(at, size * .75), size, rgb, alpha)
end

local function Line(from, to, width, rgb, alpha)
    if alpha < 1 then return end
    render.SetMaterial(matRay)
    render.DrawBeam(from, to, width, 0, 1, Tint(rgb, alpha))
end

local function Streak(from, to, width, rgb, alpha)
    if alpha < 1 then return end
    render.SetMaterial(matRay)
    render.StartBeam(2)
    render.AddBeam(from, 0, 0, Tint(rgb, 0))
    render.AddBeam(to, width, 1, Tint(rgb, alpha))
    render.EndBeam()
end

local function Glint(at, size, rgb, alpha, rays, spin)
    if alpha < 1 then return end
    at = Lift(at, size * .75)
    Flare(at, size, rgb, alpha)
    if rays <= 0 then return end
    local a = spin or 0
    local d1 = viewRight * cos(a) + viewUp * sin(a)
    local d2 = viewRight * -sin(a) + viewUp * cos(a)
    Ray(at, d1, size * 1.9 * rays, size * .11, Hot(rgb, .35), alpha)
    Ray(at, d2, size * 1.2 * rays, size * .09, Hot(rgb, .35), alpha * .85)
end

local function Star(at, size, rgb, alpha, spin)
    if alpha < 1 then return end
    at = Lift(at, size * .75)
    Flare(at, size * .55, rgb, alpha)
    local d1 = viewRight * cos(spin) + viewUp * sin(spin)
    local d2 = viewRight * -sin(spin) + viewUp * cos(spin)
    Ray(at, d1, size * 1.5, size * .08, rgb, alpha)
    Ray(at, d2, size * 1.5, size * .08, rgb, alpha)
end

local function Arc(center, axisA, axisB, ra, rb, from, span, segments, width, rgb, alpha)
    if alpha < 1 then return end
    local c = Tint(rgb, alpha)
    local open = span < pi * 2 - .01
    render.SetMaterial(matRay)
    render.StartBeam(segments + 1)
    for j = 0, segments do
        local a = from + span * j / segments
        local w = open and (j == 0 or j == segments) and 0 or width
        render.AddBeam(center + axisA * (cos(a) * ra) + axisB * (sin(a) * rb), w, j / segments, c)
    end
    render.EndBeam()
end

local function Blink(now, seed)
    local t = (now + seed * 1.37) % 5.5
    if t < .08 or (t > .15 and t < .21) then return .08 end
    return 1
end

local function DrawProfile(profile, point, scale, size, boost, fade, now, seed, cs, target)
    local tier = profile.tier
    local color, accent = profile.color, profile.accent
    local reach = CORE[tier] * size
    local core = reach * boost
    local kind = profile.kind
    if kind == "glow" then
        local blink = profile.blinks and Blink(now, seed) or 1
        local rays = tier >= 3 and 1 or tier == 2 and .6 or .45
        for i, anchor in ipairs(profile.points) do
            local rgb = profile.split and i % 2 == 0 and accent or color
            local flicker = .82 + .12 * sin(now * 6.1 + seed + i) + .06 * sin(now * 15.7 + seed * 1.7 + i)
            Glint(point(anchor), core, rgb, 245 * fade * flicker * blink, rays, .12 * sin(now * .7 + i))
        end
    elseif kind == "horns" then
        local rgb = profile.warm and Hot(color, .25) or color
        for i, anchor in ipairs(profile.points) do
            Glint(point(anchor), core * .8, rgb, 225 * fade * (.78 + .22 * sin(now * 9.3 + seed + i * 2)), tier >= 2 and .5 or 0, .3)
        end
    elseif kind == "sweep" then
        local a, b = profile.points[1], profile.points[2]
        local period = 2.5 - tier * .15
        local u = ((now + seed * .61) % period) / .85
        if u <= 1 then
            local env = sin(pi * u)
            local at = point(a + (b - a) * u)
            Streak(Lift(point(a + (b - a) * max(0, u - .35)), core * .4), Lift(at, core * .4), core * .3, Hot(accent, .2), 230 * fade * env)
            Glint(at, core * 1.1, Hot(accent, .3), 255 * fade * env, 1, now * 1.5)
        end
    elseif kind == "soundwave" then
        local center = cs:WorldSpaceCenter()
        for i, anchor in ipairs(profile.points) do
            local at = Lift(point(anchor), 1.2 * size)
            Core(at, core * .6, color, 210 * fade * (.85 + .15 * sin(now * 4 + i)))
            local d = at - center
            local heading = atan2(d:Dot(viewUp), d:Dot(viewRight))
            for k = 0, 2 do
                local age = (now * .8 + k / 3 + i * .23 + seed * .1) % 1
                local r = reach * (.5 + 1.9 * age)
                Arc(at, viewRight, viewUp, r, r, heading - .8, 1.6, 8, core * .15, k == 1 and accent or color, 235 * fade * (1 - age) * min(1, age * 5))
            end
        end
    elseif kind == "constellation" then
        for i, anchor in ipairs(profile.points) do
            local t = (now * 1.2 + i * .83 + seed * .29) % 2.4
            local tw = t < .55 and sin(pi * t / .55) or 0
            local rgb = i % 2 == 0 and accent or color
            Star(point(anchor), core * (.6 + .7 * tw), Hot(rgb, .15 + .35 * tw), (120 + 135 * tw) * fade, .3 + now * .4 + i)
        end
    elseif kind == "rune" then
        Glint(point(profile.points[1]), core * .9, Hot(color, .2), 245 * fade * (.85 + .15 * sin(now * 3.1)), 1, .1 * sin(now))
        local bone = IsValid(target) and target:LookupBone("ValveBiped.Bip01_Head1")
        local m = bone and target:GetBoneMatrix(bone)
        if m then
            local center = m:GetTranslation()
            center.z = center.z + 5 * size
            local radius = 14 * size
            for k = 0, 1 do
                local a = now * 1.5 + k * pi + seed
                local c = center + Vector(0, 0, sin(now * 2.3 + k * 2) * 1.5 * size)
                Arc(c, Vector(1, 0, 0), Vector(0, 1, 0), radius, radius, a - 1.1, 1.1, 8, core * .13, color, 200 * fade)
                Glint(c + Vector(cos(a) * radius, sin(a) * radius, 0), core * .55, Hot(accent, .3), 245 * fade, .6, now)
            end
        end
    elseif kind == "web" then
        local hub = point(profile.points[1])
        for i = 2, #profile.points do
            local tip = point(profile.points[i])
            Line(Lift(hub, .9 * size), Lift(tip, .9 * size), core * .06, SILVER, 150 * fade)
            local u = ((now * .5 + i * .37 + seed * .2) % 1.6) / .6
            if u <= 1 then Glint(hub + (tip - hub) * u, core * .55, Hot(accent, .4), 245 * fade * sin(pi * u), .5, 0) end
        end
        for i, anchor in ipairs(profile.points) do
            Core(point(anchor), core * .45, color, (170 + 70 * sin(now * 3 + i)) * fade)
        end
    elseif kind == "portal" then
        local ang = cs:GetAngles()
        local ax, ay = Axis(ang, profile.right), Axis(ang, profile.up)
        local normal = ax:Cross(ay)
        local base = point(profile.points[1])
        if normal:Dot(base - target:WorldSpaceCenter()) < 0 then normal = -normal end
        local center = base + normal * (1.5 * size)
        local rx, ry = profile.rx * scale, profile.ry * scale
        local outer, inner = Hot(color, .3), Hot(accent, .3)
        Arc(center, ax, ay, rx * 1.12, ry * 1.12, 0, pi * 2, 24, core * .07, color, 120 * fade)
        for k = 0, 5 do
            Arc(center, ax, ay, rx, ry, -now * 1.1 + k * pi / 3, .7, 5, core * .2, outer, 255 * fade)
        end
        for k = 0, 3 do
            Arc(center, ax, ay, rx * .62, ry * .62, now * 1.6 + k * pi / 2, .8, 5, core * .16, inner, 245 * fade)
        end
        for k = 0, 4 do
            local u = (now / 1.4 + k / 5 + seed * .1) % 1
            local a = k * 1.26 + u * 4.2
            local r = 1 - u
            local rb = min(1, r + .12)
            local at = center + ax * (cos(a) * rx * r) + ay * (sin(a) * ry * r)
            local back = center + ax * (cos(a - .5) * rx * rb) + ay * (sin(a - .5) * ry * rb)
            local env = sin(pi * u)
            Streak(back, at, core * .12, accent, 230 * fade * env)
            Core(at, core * .4, Hot(accent, .35), 245 * fade * env)
        end
    end
end

local function NewParticle(material, position, now, life)
    local part = emitter:Add(material, position)
    if not part then return end
    emissions[#emissions + 1] = now
    stats.emitted = stats.emitted + 1
    particles[#particles + 1] = {particle = part, untilTime = now + life}
    part:SetDieTime(life)
    part:SetCollide(false)
    return part
end

local function Emit(profile, point, size, boost, fade, now, state, owner, cs)
    if fade < .12 or now < (state.nextEmit or 0) then return end
    local style = profile.particle
    if profile.kind == "horns" then style = profile.warm and "flame" or "mist" end
    local rate = RATE[profile.tier] * (style == "flame" and 4 or 1) * (fade < 1 and .5 or 1)
    state.nextEmit = now + 1 / rate
    if #emissions >= MAX_RATE then stats.denied = stats.denied + 1 return end
    state.emitted = (state.emitted or 0) + 1
    local position = point(profile.emitPoints[state.emitted % #profile.emitPoints + 1])
    if emitter and now - emitterBorn > 8 then StopParticles(false) end
    if not emitter then emitter = ParticleEmitter(position, false) emitterBorn = now end
    if not emitter then return end
    emitterLast = now
    local ang = cs:GetAngles()
    local up = Axis(ang, profile.flow)
    local side = Axis(ang, profile.right)
    local inherit = owner:GetVelocity() * .8
    local rgb = (profile.alternate and state.emitted % 2 == 0) and profile.accent or profile.color
    local tier = profile.tier
    if style == "feather" then style = state.emitted % 2 == 0 and "spark" or "mist" end
    if style == "flame" then
        local life = Rand(.3, .45)
        local part = NewParticle(flames[math.random(#flames)], position, now, life)
        if not part then return end
        part:SetVelocity(inherit + up * Rand(4, 7) * size + side * Rand(-1.5, 1.5))
        part:SetStartAlpha(230 * fade)
        part:SetEndAlpha(0)
        part:SetStartSize(Rand(1.3, 1.8) * size * boost)
        part:SetEndSize(.3 * size)
        part:SetRoll(Rand(-pi, pi))
        part:SetRollDelta(Rand(-2, 2))
        part:SetColor(255, 230, 200)
        part:SetGravity(Vector(0, 0, 10))
    elseif style == "mist" then
        local life = Rand(1.3, 1.9)
        local part = NewParticle(smoke[math.random(#smoke)], position, now, life)
        if not part then return end
        part:SetVelocity(inherit + up * Rand(3, 5.5) * size + side * Rand(-1.5, 1.5))
        part:SetAirResistance(25)
        part:SetStartAlpha((40 + 7 * tier) * fade)
        part:SetEndAlpha(0)
        part:SetStartSize((.9 + .12 * tier) * size)
        part:SetEndSize((2.6 + .35 * tier) * size)
        part:SetRoll(Rand(-pi, pi))
        part:SetRollDelta(Rand(-.6, .6))
        local c = Hot(rgb, .25)
        part:SetColor(c[1], c[2], c[3])
        part:SetGravity(Vector(0, 0, 3))
    elseif style == "chaff" and profile.straw then
        local life = Rand(1, 1.5)
        local part = NewParticle(straw[math.random(#straw)], position, now, life)
        if not part then return end
        part:SetVelocity(inherit + side * Rand(-6, 6) + up * Rand(2, 6))
        part:SetStartAlpha(255)
        part:SetEndAlpha(255)
        part:SetStartSize(Rand(.5, .8) * size)
        part:SetEndSize(.05)
        part:SetRoll(Rand(-pi, pi))
        part:SetRollDelta(Rand(-5, 5))
        part:SetColor(235, 200, 120)
        part:SetLighting(true)
        part:SetGravity(Vector(0, 0, -45))
    else
        local falling = style == "chaff"
        local life = falling and Rand(1, 1.4) or Rand(.7, 1.1)
        local part = NewParticle("effects/spark", position, now, life)
        if not part then return end
        local drift = falling and up * Rand(-1, 2) or up * Rand(9, 15) * size
        part:SetVelocity(inherit + drift + side * Rand(-4, 4) * size)
        part:SetAirResistance(falling and 30 or 8)
        part:SetStartAlpha(255 * fade)
        part:SetEndAlpha(0)
        part:SetStartSize((.3 + .04 * tier) * size * boost)
        part:SetEndSize(0)
        part:SetStartLength((falling and .5 or 1.8) * size * boost)
        part:SetEndLength(.1)
        local c = Hot(rgb, .3)
        part:SetColor(c[1], c[2], c[3])
        part:SetGravity(Vector(0, 0, falling and -8 or 4))
    end
end

hook.Add("Think", "MutinyHalloweenEffects.Lifecycle", function()
    local now = CurTime()
    Purge(now)
    if not enabled:GetBool() then StopParticles(true) return end
    if emitter and now - emitterLast > 1.1 then StopParticles(false) end
end)
hook.Add("ShutDown", "MutinyHalloweenEffects.Cleanup", FX.Shutdown)
hook.Add("OnReloaded", "MutinyHalloweenEffects.Cleanup", FX.Shutdown)
hook.Add("PostCleanupMap", "MutinyHalloweenEffects.Cleanup", FX.Shutdown)
cvars.AddChangeCallback("mutiny_halloween_effects", function(_, _, value)
    if tonumber(value) == 0 then StopParticles(true) end
end, "MutinyHalloweenEffects.OptOut")

hook.Add("SH_ACC.PostDrawAccessory", "MutinyHalloweenEffects.Draw", function(target, owner, id, cs)
    if not enabled:GetBool() then return end
    local profile = profiles[id]
    if not profile or not IsValid(cs) or not IsValid(target) or not IsValid(owner) then return end
    local model = cs:GetModel()
    if type(model) ~= "string" or string.lower(model) ~= profile.model then return end
    if render.GetRenderTarget and render.GetRenderTarget() ~= nil then return end
    local distance = EyePos():DistToSqr(cs:GetPos())
    if not Finite(distance) or distance >= MAX_DISTANCE * MAX_DISTANCE then return end
    local frame = FrameNumber()
    local state = states[cs]
    if not state or state.id ~= id then state = {id = id} states[cs] = state end
    if state.frame == frame then return end
    state.frame = frame
    local point, scale, size = Transform(cs, owner)
    if not point then return end
    if frame ~= lastFrame then
        lastFrame = frame
        drawBudget = MAX_DRAWS
        local view = EyeAngles()
        viewPos, viewRight, viewUp = EyePos(), view:Right(), view:Up()
    end
    local fade, boost = 1, max(1, min(2, sqrt(sqrt(distance) / 120)))
    if distance > FULL_DISTANCE * FULL_DISTANCE then
        fade = max(0, min(1, (MAX_DISTANCE - sqrt(distance)) / (MAX_DISTANCE - FULL_DISTANCE)))
    end
    local now = CurTime()
    if state.lastTime and now < state.lastTime then state.nextEmit = now end
    state.lastTime = now
    if drawBudget >= profile.cost then
        drawBudget = drawBudget - profile.cost
        stats.drawn = stats.drawn + profile.cost
        DrawProfile(profile, point, scale, size, boost, fade, now, profile.seed + owner:EntIndex() * .917, cs, target)
    else
        stats.skipped = stats.skipped + 1
    end
    Emit(profile, point, size, boost, fade, now, state, owner, cs)
end)

