-- oink.industries
-- lua source: addons/mutiny/lua/mines/lang/main.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

Mines.Lang = {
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
                        "title": "Mines",
                        "betAmount": "Bet Amount",
                        "mineCount": "Number of Mines",
                        "startGame": "Start Game",
                        "cashOut": "Cash Out",
                        "newGame": "New Game",
                        "currentMultiplier": "Multiplier: x:multiplier:",
                        "potentialWin": "Potential Win: :amount:",
                        "tilesRevealed": "Tiles: :revealed:/:total:",
                        "gameOver": "Game Over",
                        "youWon": "You Won :amount:!",
                        "youLost": "You Lost!",
                        "minBet": "Min: :amount:",
                        "maxBet": "Max: :amount:",
                        "mines": ":count: mines",
                        "safeTiles": ":count: safe tiles",
                        "nextMultiplier": "Next: x:multiplier:"
                    },
                    "history": {
                        "title": "Game History",
                        "won": "WON",
                        "lost": "LOST",
                        "mines": ":count: mines",
                        "tiles": ":count: tiles",
                        "multiplier": "x:mult:"
                    },
                    "leaderboard": {
                        "title": "Top Players",
                        "profit": "Profit",
                        "games": "Games",
                        "winRate": "Win Rate",
                        "bestMultiplier": "Best: x:mult:",
                        "mostTiles": "Most Tiles: :count:"
                    },
                    "notifications": {
                        "betPlaced": "Game started with :mines: mines!",
                        "tileSafe": "Safe! Multiplier: x:mult:",
                        "hitMine": "You hit a mine!",
                        "cashedOut": "Cashed out at x:mult: for :amount:!",
                        "cantAfford": "You can't afford this bet!",
                        "invalidMines": "Invalid number of mines!",
                        "gameWon": "All safe tiles revealed! Won :amount:!"
                    }
                }
            }
        }
    ]]
}
