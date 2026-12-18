-- oink.industries
-- lua source: addons/mutiny/lua/keno/lang/main.lua
local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")
local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

Keno.Lang = {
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
                        "title": "Keno",
                        "betAmount": "Bet Amount",
                        "risk": "Risk",
                        "picks": "Picks",
                        "autoPick": "Auto Pick",
                        "clear": "Clear Table",
                        "play": "Play",
                        "multiplier": "Multiplier"
                    },
                    "history": {
                        "title": "Game History",
                        "won": "WON",
                        "lost": "LOST",
                        "hits": "Hits: :hits:",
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
                        "lost": "No matches this round!",
                        "cantAfford": "You can't afford this bet!",
                        "invalidBet": "Please enter a valid bet amount!",
                        "noPicks": "Pick at least one number!",
                        "bigWin": ":player: won :amount: at x:mult: on Keno!"
                    }
                }
            }
        }
    ]]
}

