-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_npcs/henri/cl_dialogue.lua
local ACCENT = Color(176, 52, 88)
local ACCENT_LIGHT = Color(226, 96, 132)

MutinyUI.Dialogue.Theme("henri", {
	title = "HENRI DUVAL",
	name = "HENRI DUVAL",
	subtitle = "The old vigneron. Wine, memory, and free lessons.",
	model = "models/Humans/Group02/male_07.mdl",
	prefix = "mhenri",
	fonts = { { "title", 17 }, { "name", 13 }, { "line", 9 }, { "resp", 7.5 }, { "small", 6, "Nexa Light" } },
	speechTall = 196,
	dimLabel = "heard",
	accent = function() return ACCENT end,
	light = function() return ACCENT_LIGHT end,
})

