-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/challenges/config/challenges_config.lua

local C = {}

C.Timezone = os.date("%z")

C.Types = {
    ["Daily"] = 2,
    ["Weekly"] = 3,
    ["Monthly"] = 3
}

C.EventSlots = {
    ["Daily"] = 1,
    ["Weekly"] = 1,
    ["Monthly"] = 1
}

C.TypeColors = {
    ["Daily"] = Color(3, 228, 52),
    ["Weekly"] = Color(0, 202, 216),
    ["Monthly"] = Color(204, 0, 187)
}

C.ResetTime = 6

C.WeeklyReset = 1

C.MonthlyReset = 1

C.ResetDelay = 0.05

C.SaveInterval = 60

C.TextCommands = {
    ["!challenges"] = true,
    ["!challenge"] = true
}

C.ChatPrefix = "{red MUTINY Challenges |}"

C.ChatPrefixColor = Color(255, 85, 85)

Challenges.Config = C
