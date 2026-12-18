-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/zevent/leaderboard/sh_leaderboard.lua

zpn = zpn or {}
zpn.config = zpn.config or {}
zpn.Leaderboard = zpn.Leaderboard or {}

zpn.config.Leaderboard = {

    Name = "Candy Leaderboard",

    Title = "Top 3 win Spooky Pet Eggs, ranks 4 to 10 win Spooky Cases",

    TopCount = 25,

    RequestInterval = 5,

    SaveInterval = 30,

    RefreshInterval = 10,

    NameLength = 24,

    GrantRetry = 5,

    Commands = { "/candytop", "!candytop" },

    TopFile = "zpn/candy_earned.txt",

    PaidFile = "zpn/candy_earned_paid.txt",

    Prizes = {
        [1] = { case = 69879, amount = 3, label = "Spooky Pet Egg" },
        [2] = { case = 69879, amount = 2, label = "Spooky Pet Egg" },
        [3] = { case = 69879, amount = 1, label = "Spooky Pet Egg" },
        [4] = { case = 7501, amount = 2, label = "Spooky Case" },
        [5] = { case = 7501, amount = 2, label = "Spooky Case" },
        [6] = { case = 7501, amount = 2, label = "Spooky Case" },
        [7] = { case = 7501, amount = 2, label = "Spooky Case" },
        [8] = { case = 7501, amount = 2, label = "Spooky Case" },
        [9] = { case = 7501, amount = 2, label = "Spooky Case" },
        [10] = { case = 7501, amount = 2, label = "Spooky Case" },
    },
}

