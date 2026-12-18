-- oink.industries
-- lua source: addons/mutiny/lua/dice/lang/main.lua
local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")
local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

Dice.Lang = {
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
                        "title": "Dice",
                        "betAmount": "Bet Amount",
                        "rollOver": "Roll Over",
                        "rollUnder": "Roll Under",
                        "target": "Target",
                        "multiplier": "Multiplier",
                        "winChance": "Win Chance",
                        "profitOnWin": "Profit on Win",
                        "roll": "Roll",
                        "result": "Result"
                    },
                    "history": {
                        "title": "Game History",
                        "won": "WON",
                        "lost": "LOST",
                        "target": "Target: :target:",
                        "roll": "Roll: :roll:",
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
                        "won": "You won :amount: at x:mult:!",
                        "lost": "You lost! Rolled :roll:",
                        "cantAfford": "You can't afford this bet!",
                        "invalidBet": "Please enter a valid bet amount!",
                        "bigWin": ":player: won :amount: at x:mult: on Dice!"
                    }
                }
            }
        }
    ]]
}

