-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_casino/jackpot/sh_config.lua
JACKPOT = JACKPOT or {}
JACKPOT.Config = {
    StartDelay = 30,
    TimeExtension = 10,
    SignificantChange = 0.1,
    TimeThreshold = 10,

    MinBet = 1000,
    MaxBet = 0,
    MaxPlayers = 20,

    SpinDuration = 15,
    WheelSegments = 360,
    InitialSpinSpeed = 12000,

    Colors = {
        Primary = Color(25, 25, 30),
        Secondary = Color(35, 35, 42),
        Accent = Color(109, 77, 213),
        AccentDark = Color(158, 53, 210),
        Gold = Color(255, 215, 0),
        Green = Color(46, 204, 113),
        Red = Color(231, 76, 60),
        Text = Color(255, 255, 255),
        TextDark = Color(180, 180, 180)
    }
}

function JACKPOT.AmountLimit(currency)
    return currency == "credits" and 1000000000000000 or 9007199254740991
end

function JACKPOT.ValidAmount(amount, currency)
    return type(amount) == "number" and amount == amount and amount > 0
        and amount <= JACKPOT.AmountLimit(currency) and amount == math.floor(amount)
end

