-- oink.industries
-- lua source: addons/mutiny/lua/plinko/lang/main.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

Plinko.Lang = {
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
                        "title": "Plinko",
                        "betAmount": "Bet Amount",
                        "rows": "Rows",
                        "risk": "Risk Level",
                        "low": "Low",
                        "medium": "Medium",
                        "high": "High",
                        "dropBall": "Drop Ball",
                        "autoDrop": "Auto Drop",
                        "stopAuto": "Stop Auto",
                        "multiplier": "x:multiplier:",
                        "potentialWin": "Potential Win: :amount:",
                        "minBet": "Min: :amount:",
                        "maxBet": "Max: :amount:",
                        "ballsDropped": "Balls: :count:",
                        "totalWagered": "Wagered: :amount:",
                        "totalWon": "Won: :amount:",
                        "profit": "Profit: :amount:"
                    },
                    "history": {
                        "title": "Game History",
                        "won": "WON",
                        "lost": "LOST",
                        "rows": ":count: rows",
                        "risk": ":risk: risk",
                        "multiplier": "x:mult:",
                        "slot": "Slot :slot:"
                    },
                    "leaderboard": {
                        "title": "Top Players",
                        "profit": "Profit",
                        "games": "Games",
                        "winRate": "Win Rate",
                        "bestMultiplier": "Best: x:mult:",
                        "totalBalls": "Total Balls: :count:"
                    },
                    "notifications": {
                        "ballDropped": "Ball dropped!",
                        "won": "Won :amount: at x:multiplier:!",
                        "lost": "Lost :amount:!",
                        "cantAfford": "You can't afford this bet!",
                        "invalidBet": "Invalid bet amount!",
                        "bigWin": "BIG WIN! :amount: at x:multiplier:!"
                    }
                }
            }
        }
    ]]
}
