-- oink.industries
-- lua source: addons/mutiny/lua/chicken/lang/main.lua
local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")
local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

Chicken.Lang = {
    english = [[
        {
            "phrases": {
                "ui": {
                    "tabs": {
                        "game": "Game",
                        "history": "History",
                        "leaderboard": "Leaderboard"
                    },
                    "game": {
                        "title": "Chicken",
                        "betAmount": "Bet Amount",
                        "difficulty": "Difficulty",
                        "easy": "Easy",
                        "medium": "Medium",
                        "hard": "Hard",
                        "daredevil": "Daredevil",
                        "play": "Play",
                        "step": "Step",
                        "cashout": "Cash Out",
                        "currentMult": "Current Multiplier",
                        "nextMult": "Next Multiplier",
                        "lane": "Lane",
                        "profitOnCashout": "Profit on Cash Out"
                    },
                    "history": {
                        "title": "Game History",
                        "won": "WON",
                        "lost": "LOST",
                        "lanes": "Lanes: :lanes:",
                        "multiplier": "x:mult:"
                    },
                    "leaderboard": {
                        "title": "Top Players",
                        "profit": "Profit",
                        "games": "Games",
                        "winRate": "Win Rate",
                        "bestMultiplier": "Best: x:mult:"
                    },
                    "notifications": {
                        "won": "You cashed out :amount: at x:mult:!",
                        "lost": "Splat! You got hit on lane :lane:",
                        "cantAfford": "You can't afford this bet!",
                        "invalidBet": "Please enter a valid bet amount!",
                        "bigWin": ":player: cashed out :amount: at x:mult: on Chicken!"
                    }
                }
            }
        }
    ]]
}

