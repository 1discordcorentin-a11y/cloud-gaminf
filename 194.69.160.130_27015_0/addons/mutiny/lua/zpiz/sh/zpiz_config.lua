-- oink.industries
-- lua source: addons/mutiny/lua/zpiz/sh/zpiz_config.lua
zpiz = zpiz || {}
zpiz.config = zpiz.config || {}

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

zpiz.config.Debug = false

zpiz.config.selectedLanguage = "en"

zpiz.config.AdminRanks = {
    ["superadmin"] = true,
    ["owner"] = true,
    ["developer"] = true,
}

zpiz.config.Currency = "$"

zpiz.config.Damage = {
    ["zpiz_fridge"] = -1,
    ["zpiz_oven"] = -1,
    ["zpiz_opensign"] = -1
}

zpiz.config.UseHungermod = false

zpiz.config.HealthCap = true

zpiz.config.EquipmentSharing = true

zpiz.config.JobRestriction = {
    ["Pizza Chef"] = true,
}

zpiz.config.RevenueSpawn = true

zpiz.config.Ingredients = {
    [1] = {
        id = "dough",
        Name = "Dough",
        Model = "models/zerochain/props_pizza/zpiz_pizzadough.mdl",
        Icon = Material("materials/zerochain/zpizmak/ui/icons/zpizmak_dough.png", "smooth"),
        Desc = "The Dough",
        Price = 15
    },
    [2] = {
        id = "tomato",
        Name = "Tomato Sauce",
        Model = "models/zerochain/props_pizza/zpizmak_ingredient_tomato.mdl",
        Icon = Material("materials/zerochain/zpizmak/ui/icons/zpizmak_tomato.png", "smooth"),
        Desc = "The Base Sauce",
        Price = 10,
        iColor = Color(200, 0, 0)
    },
    [3] = {
        id = "cheese",
        Name = "Cheese",
        Model = "models/zerochain/props_pizza/zpizmak_ingredient_cheese.mdl",
        Icon = Material("materials/zerochain/zpizmak/ui/icons/zpizmak_cheese.png", "smooth"),
        Desc = "Some smelly Cheese",
        Price = 15,
        iColor = Color(252, 223, 118)
    },
    [4] = {
        id = "spinat",
        Name = "Spinat",
        Model = "models/zerochain/props_pizza/zpizmak_ingredient_spinat.mdl",
        Icon = Material("materials/zerochain/zpizmak/ui/icons/zpizmak_spinat.png", "smooth"),
        Desc = "Could be spinach, idk",
        Price = 15,
        iColor = Color(139, 164, 60)
    },
    [5] = {
        id = "salami",
        Name = "Salami",
        Model = "models/zerochain/props_pizza/zpizmak_ingredient_salami.mdl",
        Icon = Material("materials/zerochain/zpizmak/ui/icons/zpizmak_salami.png", "smooth"),
        Desc = "Lets say its Salami, mkay",
        Price = 75,
        iColor = Color(131, 23, 29)
    },
    [6] = {
        id = "olives",
        Name = "Olives",
        Model = "models/zerochain/props_pizza/zpizmak_ingredient_olives.mdl",
        Icon = Material("materials/zerochain/zpizmak/ui/icons/zpizmak_olive.png", "smooth"),
        Desc = "Some fresh Olives!",
        Price = 10,
        iColor = Color(156, 155, 34)
    },
    [7] = {
        id = "eggplant",
        Name = "Eggplant",
        Model = "models/zerochain/props_pizza/zpizmak_ingredient_eggplant.mdl",
        Icon = Material("materials/zerochain/zpizmak/ui/icons/zpizmak_eggplant.png", "smooth"),
        Desc = "Dont really looks like an Egg",
        Price = 80,
        iColor = Color(90, 14, 94)
    },
    [8] = {
        id = "chilli",
        Name = "Chilli",
        Model = "models/zerochain/props_pizza/zpizmak_ingredient_chilli.mdl",
        Icon = Material("materials/zerochain/zpizmak/ui/icons/zpizmak_chilli.png", "smooth"),
        Desc = "So Hot!",
        Price = 75,
        iColor = Color(255, 57, 57)
    },
    [9] = {
        id = "pickle",
        Name = "Pickle",
        Model = "models/zerochain/props_pizza/zpizmak_ingredient_pickle.mdl",
        Icon = Material("materials/zerochain/zpizmak/ui/icons/zpizmak_pickle.png", "smooth"),
        Desc = "Its a Pickle!",
        Price = 25,
        iColor = Color(25, 31, 19)
    },
    [10] = {
        id = "shroom",
        Name = "Mushroom",
        Model = "models/zerochain/props_pizza/zpizmak_ingredient_mushroom.mdl",
        Icon = Material("materials/zerochain/zpizmak/ui/icons/zpizmak_mushroom.png", "smooth"),
        Desc = "Dat Fungus",
        Price = 15,
        iColor = Color(249, 220, 178)
    },
    [11] = {
        id = "pineapple",
        Name = "Pineapple",
        Model = "models/zerochain/props_pizza/zpizmak_ingredient_pineapple.mdl",
        Icon = Material("materials/zerochain/zpizmak/ui/icons/zpizmak_pineapple.png", "smooth"),
        Desc = "Gay",
        Price = 80,
        iColor = Color(238, 175, 74)
    },
    [12] = {
        id = "egg",
        Name = "Egg",
        Model = "models/props_phx/misc/egg.mdl",
        Icon = Material("materials/zerochain/zpizmak/ui/icons/zpizmak_egg.png", "smooth"),
        Desc = "A Egg",
        Price = 50,
        iColor = Color(229, 229, 229)
    },
    [13] = {
        id = "bacon",
        Name = "Bacon",
        Model = "models/zerochain/props_pizza/zpizmak_ingredient_bacon.mdl",
        Icon = Material("materials/zerochain/zpizmak/ui/icons/zpizmak_bacon.png", "smooth"),
        Desc = "Bacon! Bacon! Bacon!",
        Price = 75,
        iColor = Color(118, 29, 33)
    }
}

zpiz.config.Ingredient = {

    Limit = 10,

    Despawn = 60
}

zpiz.config.Pizzas = {
    [1] = {

        Name = "Magarita",

        Recipe = {
            tomato = 1,
            cheese = 1
        },

        BakeTime = 10,

        Model = "models/zerochain/props_pizza/zpiz_pizza.mdl",

        Desc = "A basic Pizza!",

        Price = 1000,

        PizzaTop = Material("materials/zerochain/zpizmak/ui/pizzas/pizza_magarita.png", "smooth"),

        SpawnChance = 50,

        ConsumHealth = 5,

        HealthCap = 100
    },
    [2] = {
        Name = "Spinat Pizza",
        Recipe = {
            tomato = 1,
            cheese = 1,
            spinat = 2
        },
        BakeTime = 15,
        Model = "models/zerochain/props_pizza/zpiz_pizza.mdl",
        Desc = "A really Green Pizza!",
        Price = 16500,
        PizzaTop = Material("materials/zerochain/zpizmak/ui/pizzas/pizza_spinat.png", "smooth"),
        SpawnChance = 25,
        ConsumHealth = 15,
        HealthCap = 100
    },
    [3] = {
        Name = "Salami Pizza",
        Recipe = {
            tomato = 1,
            cheese = 1,
            salami = 2
        },
        BakeTime = 15,
        Model = "models/zerochain/props_pizza/zpiz_pizza.mdl",
        Desc = "A Donkey Pizza!",
        Price = 20500,
        PizzaTop = Material("materials/zerochain/zpizmak/ui/pizzas/pizza_salami.png", "smooth"),
        SpawnChance = 10,
        ConsumHealth = 15,
        HealthCap = 100
    },
    [4] = {
        Name = "Olive Pizza",
        Recipe = {
            tomato = 1,
            cheese = 1,
            olives = 3
        },
        BakeTime = 20,
        Model = "models/zerochain/props_pizza/zpiz_pizza.mdl",
        Desc = "A Italiano Pizza!",
        Price = 12000,
        PizzaTop = Material("materials/zerochain/zpizmak/ui/pizzas/pizza_olivia.png", "smooth"),
        SpawnChance = 10,
        ConsumHealth = 15,
        HealthCap = 100
    },
    [5] = {
        Name = "Grande Pizza",
        Recipe = {
            tomato = 1,
            cheese = 1,
            salami = 1,
            olives = 1,
            eggplant = 1,
            spinat = 1,
            pickle = 1
        },
        BakeTime = 120,
        Model = "models/zerochain/props_pizza/zpiz_pizza.mdl",
        Desc = "A Big Pizza!",
        Price = 33000,
        PizzaTop = Material("materials/zerochain/zpizmak/ui/pizzas/pizza_grande.png", "smooth"),
        SpawnChance = 5,
        ConsumHealth = 60,
        HealthCap = 200
    },
    [6] = {
        Name = "Bacon Pizza",
        Recipe = {
            tomato = 1,
            cheese = 1,
            bacon = 2
        },
        BakeTime = 25,
        Model = "models/zerochain/props_pizza/zpiz_pizza.mdl",
        Desc = "Bacon!",
        Price = 19000,
        PizzaTop = Material("materials/zerochain/zpizmak/ui/pizzas/pizza_bacon.png", "smooth"),
        SpawnChance = 10,
        ConsumHealth = 15,
        HealthCap = 100
    },
    [7] = {
        Name = "Egg Pizza",
        Recipe = {
            tomato = 1,
            cheese = 1,
            egg = 1,
            chilli = 1,
            bacon = 1
        },
        BakeTime = 25,
        Model = "models/zerochain/props_pizza/zpiz_pizza.mdl",
        Desc = "Eggs and more Eggs.",
        Price = 22000,
        PizzaTop = Material("materials/zerochain/zpizmak/ui/pizzas/pizza_egg.png", "smooth"),
        SpawnChance = 10,
        ConsumHealth = 15,
        HealthCap = 100
    },
    [8] = {
        Name = "Mushroom Pizza",
        Recipe = {
            tomato = 1,
            cheese = 1,
            spinat = 1,
            chilli = 1,
            shroom = 1
        },
        BakeTime = 25,
        Model = "models/zerochain/props_pizza/zpiz_pizza.mdl",
        Desc = "Dont gets you High.",
        Price = 20000,
        PizzaTop = Material("materials/zerochain/zpizmak/ui/pizzas/pizza_mushroom.png", "smooth"),
        SpawnChance = 10,
        ConsumHealth = 15,
        HealthCap = 100
    },
    [9] = {
        Name = "Hawai Pizza",
        Recipe = {
            tomato = 1,
            cheese = 2,
            pineapple = 1
        },
        BakeTime = 30,
        Model = "models/zerochain/props_pizza/zpiz_pizza.mdl",
        Desc = "Tropical Taste!",
        Price = 20000,
        PizzaTop = Material("materials/zerochain/zpizmak/ui/pizzas/pizza_hawai.png", "smooth"),
        SpawnChance = 10,
        ConsumHealth = 15,
        HealthCap = 100
    },
    [10] = {
        Name = "Cheese Pizza",
        Recipe = {
            tomato = 1,
            cheese = 3
        },
        BakeTime = 30,
        Model = "models/zerochain/props_pizza/zpiz_pizza.mdl",
        Desc = "A cheese Pizza!",
        Price = 12000,
        PizzaTop = Material("materials/zerochain/zpizmak/ui/pizzas/pizza_cheese.png", "smooth"),
        SpawnChance = 10,
        ConsumHealth = 5,
        HealthCap = 100
    }
    }

zpiz.config.PizzaBurnTime = 15

zpiz.config.Customers = {
    [1] = {
        Model = "models/Humans/Group01/male_07.mdl",
        SitAnim = {"silo_sit"},
        ServAnim = {"cheer1", "cheer2"}
    },
    [2] = {
        Model = "models/Humans/Group01/male_08.mdl",
        SitAnim = {"sitchair1", "silo_sit"},
        ServAnim = {"cheer1", "cheer2"}
    },
    [3] = {
        Model = "models/Humans/Group01/male_09.mdl",
        SitAnim = {"silo_sit"},
        ServAnim = {"cheer1", "cheer2"}
    },
    [4] = {
        Model = "models/Humans/Group01/Female_01.mdl",
        SitAnim = {"sitchair1", "silo_sit"},
        ServAnim = {"cheer1", "heal"}
    },
    [5] = {
        Model = "models/Humans/Group01/Female_02.mdl",
        SitAnim = {"sitchair1", "silo_sit"},
        ServAnim = {"cheer1", "heal"}
    },
    [6] = {
        Model = "models/Humans/Group01/Female_03.mdl",
        SitAnim = {"sitchair1", "silo_sit"},
        ServAnim = {"cheer1", "heal"}
    },
    [7] = {
        Model = "models/Humans/Group01/Male_01.mdl",
        SitAnim = {"silo_sit"},
        ServAnim = {"cheer1", "cheer2"}
    },
    [8] = {
        Model = "models/alyx.mdl",
        SitAnim = {"d1_t03_sit_bed"},
        ServAnim = {"cheer1", "heal"}
    },
    [9] = {
        Model = "models/gman_high.mdl",
        SitAnim = {"silo_sit"},
        ServAnim = {"tiefidget", "lintpick"}
    },
    [10] = {
        Model = "models/Kleiner.mdl",
        SitAnim = {"silo_sit"},
        ServAnim = {"heal"}
    }
}

zpiz.config.Customer_BurnedPizzaPenalty = 0.2

zpiz.config.Customer_RespawnRate = 2

zpiz.config.Customer_Limit = 12

zpiz.config.Customer_ExtraWaitTime = 100

