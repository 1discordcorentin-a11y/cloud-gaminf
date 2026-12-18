-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/backrooms/sh_config.lua
MutinyBackrooms = MutinyBackrooms or {}

MutinyBackrooms.Config = {
	Areas = {
		{ mins = Vector(-15360, 7200, -40), maxs = Vector(-6900, 15960, 400) },
		{ mins = Vector(-7200, 8900, -40), maxs = Vector(-5800, 10300, 400) },
		{ mins = Vector(-12600, 15900, -40), maxs = Vector(-11200, 16400, 400) },
		{ mins = Vector(-16100, 3000, -470), maxs = Vector(-7100, 7250, 400) },
	},

	Patterns = {
		[0] = { name = "idle", str = "mmmmmmmmmmmmmmmmmmmmmmmmmmmmmlmmmmmmmmmmmmmmmmmmmmkmm", priority = 0, loop = true },
		[1] = { name = "uneasy", str = "mmmmmmmmmmkmmmmmmmmmmmmmmmmmmmmmjmmmmmmmmmmmmmmmnmmmm", priority = 1, loop = true },
		[2] = { name = "stutter", str = "mmamammmmammamamaaamammma", priority = 4, loop = true },
		[3] = { name = "brownout", str = "jjihgfeeefghijj", priority = 3, loop = true },
		[4] = { name = "die", str = "mmkigecaaaaaaaaaaaaaaaaa", priority = 7, dark = true },
		[5] = { name = "surgedie", str = "zzzzaaaaaaaaaaaaaaaaaaaa", priority = 7, dark = true },
		[6] = { name = "dark", str = "a", priority = 7, dark = true, loop = true },
		[7] = { name = "strike", str = "aaaaaacaaaaaeaaaadcaaaafgikmkmmm", priority = 6 },
		[8] = { name = "strobe", str = "mamama", priority = 5 },
		[9] = { name = "warmup", str = "aaaaaammammammmmm", priority = 2 },
		[10] = { name = "restore", str = "abcdefghijklm", priority = 6 },
	},

	Atmos = {
		calm = { fog = { 34, 30, 14, 600, 2600, 0.80 }, sat = 0.90, con = 1.04, bri = 0.00, vig = 0.12, band = 0.10, dsp = 18 },
		uneasy = { fog = { 30, 26, 12, 450, 2000, 0.90 }, sat = 0.85, con = 1.08, bri = -0.02, vig = 0.22, band = 0.14, dsp = 18 },
		dread = { fog = { 28, 22, 8, 300, 1400, 0.97 }, sat = 0.80, con = 1.12, bri = -0.04, vig = 0.34, band = 0.20, dsp = 18 },
		terror = { fog = { 40, 34, 10, 220, 1250, 0.95 }, sat = 0.76, con = 1.16, bri = -0.06, vig = 0.45, band = 0.24, dsp = 24 },
		blackout = { fog = { 4, 4, 3, 40, 380, 1.00 }, sat = 0.75, con = 1.30, bri = -0.25, vig = 0.45, band = 0.28, dsp = 24 },
		chase = { fog = { 26, 8, 6, 120, 900, 1.00 }, sat = 0.75, con = 1.18, bri = -0.05, vig = 0.45, band = 0.24, dsp = 24 },
		ExitLift = 300,
		DreadUneasy = 0.25,
		DreadDread = 0.55,
		DreadTerror = 0.80,
	},

	ExitCenter = Vector(-15304, 11794, 120),
	LightColor = Color(236, 255, 182),

	Panels = {
		Vector(-14075, 8794, 176), Vector(-11749, 8155, 176), Vector(-8261, 7406, 176), Vector(-9560, 13454, 176), Vector(-10934, 11674, 176), Vector(-15126, 9391, 176), Vector(-14203, 9631, 176), Vector(-15058, 10070, 176), Vector(-13420, 8462, 176), Vector(-12914, 7593, 176), Vector(-12746, 8765, 176),
		Vector(-12078, 10398, 176), Vector(-9014, 12779, 176), Vector(-8188, 14005, 176), Vector(-8219, 15018, 176), Vector(-13265, 13791, 176), Vector(-12023, 12248, 176), Vector(-10655, 12364, 176), Vector(-11879, 13450, 176), Vector(-9053, 7502, 176), Vector(-9863, 14598, 176), Vector(-15187, 10750, 176),
		Vector(-10011, 11134, 176), Vector(-12455, 12086, 176), Vector(-12840, 8120, 176), Vector(-7344, 10928, 176), Vector(-7964, 9864, 176), Vector(-7272, 9952, 176), Vector(-7276, 10224, 176), Vector(-9152, 9920, 176), Vector(-8031, 11438, 176), Vector(-8240, 10366, 176), Vector(-10735, 7510, 176),
		Vector(-14507, 11423, 176), Vector(-14137, 7968, 176), Vector(-14980, 8266, 176), Vector(-11898, 9805, 176), Vector(-10293, 9021, 176), Vector(-10804, 9399, 176), Vector(-9915, 10054, 176), Vector(-7904, 8043, 176), Vector(-9025, 8521, 176), Vector(-8156, 12528, 176), Vector(-11544, 11400, 176),
	},

	PillarField = { mins = Vector(-15360, 12300, -40), maxs = Vector(-12400, 15960, 400) },

	Cues = { "steps", "stepone", "knock", "whisper", "rats", "tile", "door", "tick", "rumble", "flashlight", "breath", "arrive", "contact", "lastlook", "guide", "snap", "flicker", "left", "pumpkin", "fall", "released", "dip", "lockdim", "echo", "silence" },

	Aggression = { WindowDays = 3 },

	Personas = {
		frank = {
			material = "backrooms/frank",
			size = 104,
			chase = "backrooms/frank_chase.wav",
		},
		treatment = {
			material = "backrooms/treatment",
			size = 104,
			chase = "backrooms/treatment_chase.wav",
		},
	},
}

function MutinyBackrooms.InBounds(pos)
	local areas = MutinyBackrooms.Config.Areas
	for i = 1, #areas do
		local b = areas[i]
		if pos.x >= b.mins.x and pos.x <= b.maxs.x and pos.y >= b.mins.y and pos.y <= b.maxs.y and pos.z >= b.mins.z and pos.z <= b.maxs.z then
			return true
		end
	end
	return false
end

