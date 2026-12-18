-- oink.industries
-- lua source: addons/mutiny/lua/crash/lang/main.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

Crash.Lang = {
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
                        "title": "Crash Game",
                        "multiplier": "x:multiplier:",
                        "crashed": "CRASHED @ x:multiplier:",
                        "waiting": "Waiting for next round...",
                        "starting": "Starting in :seconds:",
                        "inProgress": "Round in progress",
                        "placeBet": "Place Bet",
                        "cashOut": "CASH OUT",
                        "cashedOut": "CASHED OUT @ x:multiplier:",
                        "betAmount": "Bet Amount",
                        "minBet": "Min: :amount:",
                        "maxBet": "Max: :amount:",
                        "totalBets": "Total Bets: :amount:",
                        "yourBet": "Your Bet: :amount:",
                        "potentialWin": "Potential Win: :amount:",
                        "roundId": "Round #:id:",
                        "nextRound": "Next Round",
                        "players": "Players: :count:",
                        "bets": "Bets",
                        "status": {
                            "waiting": "WAITING",
                            "active": "ACTIVE",
                            "pending": "PENDING",
                            "won": "WON",
                            "lost": "LOST",
                            "cashedOut": "CASHED OUT"
                        }
                    },
                    "history": {
                        "title": "Last :rounds: rounds",
                        "roundNumber": "Round #:number:",
                        "crashedAt": "Crashed at x:multiplier:",
                        "won": "WON",
                        "lost": "LOST",
                        "didNotPlay": "DID NOT PLAY"
                    },
                    "leaderboard": {
                        "title": "Top Players",
                        "profit": "Profit",
                        "wins": "Wins",
                        "losses": "Losses",
                        "totalBet": "Total Bet",
                        "totalWon": "Total Won"
                    },
                    "notifications": {
                        "betPlaced": "Bet placed: :amount:",
                        "cashedOut": "Cashed out at x:multiplier: for :amount:",
                        "crashed": "Game crashed at x:multiplier:",
                        "cantAfford": "You can't afford this bet!",
                        "minBet": "Minimum bet is :amount:",
                        "maxBet": "Maximum bet is :amount:",
                        "alreadyBetting": "You already have a bet placed!",
                        "gameInProgress": "Game already in progress!",
                        "invalidAmount": "Please enter a valid amount!"
                    }
                },
                "chat": {
                    "gameStarting": "Crash game starting in :seconds: seconds!",
                    "gameCrashed": "Game crashed at x:multiplier:!",
                    "playerWon": ":player: cashed out at x:multiplier: and won :amount:!",
                    "bigWin": ":player: just won :amount: at x:multiplier:!"
                }
            }
        }
    ]]
}
