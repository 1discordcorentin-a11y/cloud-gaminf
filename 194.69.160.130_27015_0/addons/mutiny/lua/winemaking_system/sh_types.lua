-- oink.industries
-- lua source: addons/mutiny/lua/winemaking_system/sh_types.lua
Winemaking.WineVariety[ 1 ] = {
    name = "Red Wine",
    sellPrice = 7000,
    alcoholVol = 18
}
Winemaking.WineVariety[ 2 ] = {
    name = "White Wine",
    sellPrice = 3500,
    alcoholVol = 18
}
Winemaking.WineVariety[ 3 ] = {
    name = "Rose Wine",
    sellPrice = 1750,
    alcoholVol = 15
}

Winemaking.GrapeVariety[ 1 ] = {
    name = "Merlot",
    wineVariety = 1,
    color = Color( 108, 54, 87 ),
    growTime = { 20, 60 },
    lifeTime = { 30, 45 },
    restTime = { 5, 10 },
    fruitAmount = { 1, 8 },
    weight = 350
}
Winemaking.GrapeVariety[ 2 ] = {
    name = "Pinot noir",
    wineVariety = 1,
    color = Color( 100, 70, 175 ),
    growTime = { 20, 60 },
    lifeTime = { 30, 45 },
    restTime = { 10, 30 },
    weight = 300
}
Winemaking.GrapeVariety[ 3 ] = {
    name = "Cabernet",
    wineVariety = 1,
    color = Color( 105, 94, 206 ),
    growTime = { 20, 60 },
    lifeTime = { 30, 45 },
    restTime = { 10, 30 },
    weight = 400
}
Winemaking.GrapeVariety[ 4 ] = {
    name = "Chardonnay",
    wineVariety = 2,
    color = Color( 209, 235, 125 ),
    growTime = { 20, 60 },
    lifeTime = { 30, 45 },
    restTime = { 10, 30 },
    weight = 450
}
Winemaking.GrapeVariety[ 5 ] = {
    name = "Sauvignon",
    wineVariety = 2,
    color = Color( 185, 219, 75 ),
    growTime = { 20, 60 },
    lifeTime = { 30, 45 },
    restTime = { 10, 30 },
    weight = 460
}
Winemaking.GrapeVariety[ 6 ] = {
    name = "Sauvagnin",
    wineVariety = 3,
    color = Color( 203, 221, 124 ),
    growTime = { 20, 30 },
    lifeTime = { 30, 120 },
    restTime = { 10, 20 },
    weight = 500
}

Winemaking.Item[ 1 ] = { name = "Bucket", price = 80, limit = 1 }
Winemaking.Item[ 2 ] = { name = "Bottle", price = 2, limit = 12 }
Winemaking.Item[ 3 ] = { name = "Container", price = 12, limit = 6 }
Winemaking.Item[ 4 ] = { name = "Press", price = 170, limit = 2 }
Winemaking.Item[ 5 ] = { name = "Tank", price = 290, limit = 2 }
Winemaking.Item[ 6 ] = { name = "Barrel", price = 45, limit = 6 }

