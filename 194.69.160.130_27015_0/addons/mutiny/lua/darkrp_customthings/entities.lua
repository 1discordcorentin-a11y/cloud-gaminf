-- oink.industries
-- lua source: addons/mutiny/lua/darkrp_customthings/entities.lua
DarkRP.createCategory{

    name = "Cigarette Factory",

    categorises = "entities",

    startExpanded = true,

    color = Color(0, 107, 0, 255),

    canSee = function(ply) return table.HasValue({TEAM_CIG}, ply:Team()) end,

    sortOrder = 20,

  }

  DarkRP.createEntity("Cigarette Machine", {

   ent = "cf_cigarette_machine",

   model = "models/cigarette_factory/cf_machine.mdl",

   price = 1000,

   max = 3,

   cmd = "cigmachine",

   category = "Cigarette Factory",

    allowed = {TEAM_CIG}

  })

  DarkRP.createEntity("Cigarette Paper", {

   ent = "cf_roll_paper",

   model = "models/cigarette_factory/cf_rollpaper.mdl",

   price = 200,

   max = 6,

   cmd = "cigpaper",

   category = "Cigarette Factory",

   allowed = {TEAM_CIG}

  })

  DarkRP.createEntity("Cigarette Tobacco", {

   ent = "cf_tobacco_pack",

   model = "models/cigarette_factory/cf_tobacco_pack.mdl",

   price = 300,

   max = 6,

   cmd = "cigtobacco",

   category = "Cigarette Factory",

   allowed = {TEAM_CIG}

  })

  DarkRP.createEntity("Machine Upgrade", {

   ent = "cf_engine_upgrade",

   model = "models/maxofs2d/thruster_propeller.mdl",

   price = 10000,

   max = 1,

   cmd = "cigmachineupgrade",

   category = "Cigarette Factory",

   allowed = {TEAM_CIG}

  })

  DarkRP.createEntity("Storage Upgrade", {

   ent = "cf_storage_upgrade",

   model = "models/thrusters/jetpack.mdl",

   price = 12500,

   max = 1,

   cmd = "cigstorageupgrade",

   category = "Cigarette Factory",

   allowed = {TEAM_CIG}

  })

  DarkRP.createEntity("Delivery Box", {

   ent = "cf_delievery_box",

   model = "models/props_junk/cardboard_box003a.mdl",

   price = 1000,

   max = 4,

   cmd = "cigdeliverybox",

   category = "Cigarette Factory",

   allowed = {TEAM_CIG}

  })

      DarkRP.createEntity("Cauldron", {
        ent = "wizardry_cauldron",
        model = "models/livaco/wizardry/livaco_cauldron.mdl",
        price = 2500,
        max = 2,
        cmd = "buycauldron",
        category = "Wizardry",
        allowed = {TEAM_WIZARD}
    })

    DarkRP.createEntity("Recipe Book", {
        ent = "wizardry_recipebook",
        model = "models/livaco/wizardry/livaco_book.mdl",
        price = 50,
        max = 1,
        cmd = "buyrecipebook",
        category = "Wizardry",
        allowed = {TEAM_WIZARD}
    })

  DarkRP.createEntity("Lean Barrel", {
      ent = "lean_barrel",
      model = "models/freeman/codeine_barrel.mdl",
      price = 5000,
      max = 2,
      cmd = "buyleanbarrel",
      category = "Lean Production",
      allowed = {TEAM_LEAN}
  })

  DarkRP.createEntity("Lean Crate", {
      ent = "lean_crate",
      model = "models/freeman/codeine_crate.mdl",
      price = 7500,
      max = 4,
      cmd = "buyleancrate",
      category = "Lean Production",
      allowed = {TEAM_LEAN}
  })

  DarkRP.createEntity("Small Lean Box", {
      ent = "lean_smallcrate",
      model = "models/props_junk/cardboard_box001a.mdl",
      price = 2500,
      max = 4,
      cmd = "buyleancratesmall",
      category = "Lean Production",
      allowed = {TEAM_LEAN}
  })

  DarkRP.createEntity("Lean Cup", {
      ent = "lean_cup",
      model = "models/freeman/codeine_cup.mdl",
      price = 500,
      max = 5,
      cmd = "buyleancup",
      category = "Lean Production",
      allowed = {TEAM_LEAN}
  })

  DarkRP.createEntity("Gun Shelves", {
      ent = "elite_gun_shelf",
      model = "models/sterling/eliteshelves_shelf.mdl",
      price = 5000,
      max = 2,
     category = "Gun Shelves",
      cmd = "buygunshelve",
      allowed = {TEAM_GUN, TEAM_HEAVYGUN, TEAM_BMD}
  })

                        DarkRP.createEntity("RPG-7 Ammo", {
    ent = "m9k_ammo_rockets",
    model = "models/items/combine_rifle_ammo01.mdl",
    price = 25000000,
    max = 2,
   category = "Special Rounds",
    cmd = "buyrpggammo",
    allowed = {TEAM_HEAVYGUN, TEAM_BMD}
})
DarkRP.createEntity("40MM Ammo", {
    ent = "m9k_ammo_40mm",
    model = "models/items/combine_rifle_ammo01.mdl",
    price = 25000000,
    max = 2,
   category = "Special Rounds",
    cmd = "buy40mmammo",
    allowed = {TEAM_HEAVYGUN, TEAM_BMD}
})

      DarkRP.createEntity("Poker Table", {
    ent = "ent_poker_game",
    model = "models/props/de_tides/restaurant_table.mdl",
    price = 5000,
    max = 2,
   category = "Casino",
    cmd = "buypoker2",
    customCheck = function(ply) return (ply:getDarkRPVar("CasinoTablesPoker"))  end,

})

  DarkRP.createEntity("Poker Table", {
    ent = "ent_poker_game",
    model = "models/props/de_tides/restaurant_table.mdl",
    price = 5000,
    max = 2,
   category = "Casino",
   allowed = {TEAM_CASINO},
    cmd = "buypoker",

})

    DarkRP.createEntity("Double or Nothing", {
      ent = "double_or_nothing",
      model = "models/bluesdoubleornothing/slots_1.mdl",
      price = 10000,
      max = 2,
     category = "Casino",
      cmd = "buydoubleornothing",
      customCheck = function(ply) return (ply:getDarkRPVar("Casino"))  end,

  })

  DarkRP.createEntity("Red Sushi", {
      ent = "redsushi_slot",
      model = "models/redsushi/machine.mdl",
      price = 5000,
      max = 2,
     category = "Casino",
      cmd = "buybluesushi",
      customCheck = function(ply) return (ply:getDarkRPVar("Casino"))  end,

  })

 DarkRP.createEntity("Chess Table", {
      ent = "ent_chess_board",
      model = "models/props_phx/games/chess/board.mdl",
      price = 10000,
      max = 1,
     category = "Casino",
      cmd = "buychess",
    customCheck = function(ply) return (ply:getDarkRPVar("CasinoChess"))  end,

  })

   DarkRP.createEntity("Checkers Table", {
      ent = "ent_draughts_board",
      model = "models/props_phx/games/chess/board.mdl",
      price = 10000,
      max = 1,
     category = "Casino",
      cmd = "buycheckers",
      customCheck = function(ply) return (ply:getDarkRPVar("CasinoChess"))  end,
  })

   DarkRP.createEntity("Chess Table", {
      ent = "ent_chess_board",
      model = "models/props_phx/games/chess/board.mdl",
      price = 10000,
      max = 1,
     category = "Casino",
     allowed = {TEAM_CASINO},
      cmd = "buychess2",
  })

   DarkRP.createEntity("Checkers Table", {
      ent = "ent_draughts_board",
      model = "models/props_phx/games/chess/board.mdl",
      price = 10000,
      max = 1,
     category = "Casino",
     allowed = {TEAM_CASINO},
      cmd = "buycheckers2",

  })

  DarkRP.createEntity("Double or Nothing", {
      ent = "double_or_nothing",
      model = "models/bluesdoubleornothing/slots_1.mdl",
      price = 10000,
      max = 2,
     category = "Casino",
     allowed = {TEAM_CASINO},
      cmd = "buydoubleornothing2",

  })

  DarkRP.createEntity("Casino Computer", {
    ent = "casino_computer",
    model = "models/props_lab/monitor02.mdl",
    price = 10000,
    max = 2,
   category = "Casino",
   allowed = {TEAM_CASINO},
    cmd = "buycasinocomputer2",

})

DarkRP.createEntity("Casino Computer", {
    ent = "casino_computer",
    model = "models/props_lab/monitor02.mdl",
    price = 10000,
    max = 2,
   category = "Casino",
    cmd = "buycasinocomputer",
    customCheck = function(ply) return (ply:getDarkRPVar("CasinoComputer"))  end,

})

DarkRP.createEntity("Roulette Table", {
    ent = "pcasino_roulette_table",
    model = "models/freeman/owain_roulette_table.mdl",
    price = 5000,
    max = 3,
   category = "Casino",
    cmd = "buyroul",
    customCheck = function(ply) return (ply:getDarkRPVar("CasinoTables"))  end,

})

DarkRP.createEntity("Blackjack Table", {
    ent = "pcasino_blackjack_table",
    model = "models/freeman/owain_blackjack_table.mdl",
    price = 5000,
    max = 3,
   category = "Casino",
    cmd = "buyblack",
    customCheck = function(ply) return (ply:getDarkRPVar("CasinoTables"))  end,

})

  DarkRP.createEntity("Red Sushi", {
      ent = "redsushi_slot",
      model = "models/redsushi/machine.mdl",
      price = 5000,
      max = 2,
     category = "Casino",
     allowed = {TEAM_CASINO},
      cmd = "buybluesushi2",

  })

  DarkRP.createEntity("Wheel of Luck", {
    ent = "wheel_of_luck",
    model = "models/zerochain/props_casino/wheelofluck/wheelofluck_01.mdl",
    price = 5000,
    max = 2,
   category = "Casino",
    cmd = "buywheel",
    customCheck = function(ply) return (ply:getDarkRPVar("Casino"))  end,

})

DarkRP.createEntity("Wheel of Luck", {
    ent = "wheel_of_luck",
    model = "models/zerochain/props_casino/wheelofluck/wheelofluck_01.mdl",
    price = 5000,
    max = 2,
   category = "Casino",
   allowed = {TEAM_CASINO},
    cmd = "buywheel2",

})

DarkRP.createEntity("Web Slots Cabinet", {
    ent = "mutiny_cabinet",
    model = MutinyCabinets and MutinyCabinets.Config and MutinyCabinets.Config.Model or "models/mutiny/cabinet/cabinet_v3.mdl",
    price = 25000,
    max = 4,
    category = "Casino",
    cmd = "buymutinycabinet",
    customCheck = function(ply)
        return MutinyCabinets and MutinyCabinets.CanOwn and MutinyCabinets.CanOwn(ply) or false
    end,
    CustomCheckFailMsg = "Become a Casino Owner or use a custom job with Casino (Web Slots).",
})

DarkRP.createEntity("High Roller Wheel Slot", {
    ent = "pcasino_wheel_slot_machine",
    model = "models/freeman/owain_slotmachine_wheel.mdl",
    price = 25000,
    max = 2,
    category = "Casino",
    cmd = "buypcwheelslot",
    customCheck = function(ply) return (ply:getDarkRPVar("Casino")) end,
})

DarkRP.createEntity("High Roller Wheel Slot", {
    ent = "pcasino_wheel_slot_machine",
    model = "models/freeman/owain_slotmachine_wheel.mdl",
    price = 25000,
    max = 2,
    category = "Casino",
    allowed = {TEAM_CASINO},
    cmd = "buypcwheelslot2",
})

  DarkRP.createEntity("Roulette Table", {
    ent = "pcasino_roulette_table",
    model = "models/freeman/owain_roulette_table.mdl",
    price = 5000,
    max = 3,
   category = "Casino",
   allowed = {TEAM_CASINO},
    cmd = "buyroul2",

})

DarkRP.createEntity("Blackjack Table", {
    ent = "pcasino_blackjack_table",
    model = "models/freeman/owain_blackjack_table.mdl",
    price = 5000,
    max = 3,
   category = "Casino",
   allowed = {TEAM_CASINO},
    cmd = "buyblack2",

})

  DarkRP.createEntity("Media Player", {
      ent = "mediaplayer_tv",
      model = "models/gmod_tower/suitetv_large.mdl",
      price = 1000,
      max = 1,
     category = "Music",
      cmd = "buytvs"
  })

  DarkRP.createEntity("Banker Rack", {
      ent = "sprinter_rack",
      model = "models/stromic/rack.mdl",
      price = 10000,
      max = 1,
     category = "Printers",
     allowed = {TEAM_BANKER},
      cmd = "buybankerrack"
  })

  DarkRP.createEntity("Piano", {
      ent = "gmt_instrument_piano",
      model = "models/fishy/furniture/piano.mdl",
      price = 1000,
      max = 1,
     category = "Music",
      cmd = "buypiano",
      allowed = {TEAM_STREETPERF}
  })

  DarkRP.createEntity("Damage Dummy", {
    ent = "dummy",
    model = "models/props/cs_militia/haybale_target_02.mdl",
    price = 1000,
    max = 4,
   category = "Gun Dealer Tools",
    cmd = "buydummy",
    allowed = {TEAM_GUN, TEAM_HEAVYGUN, TEAM_BMD}
})

  DarkRP.createEntity("Radio", {
      ent = "ldt_boombox",
      model = "models/ldt_radio/radio/boombox.mdl",
      price = 1000,
      max = 1,
     category = "Music",
      cmd = "buyradioo",
      customCheck = function(ply) return (( ply:getDarkRPVar("Casino")) or (team.GetName(ply:Team() == "Casino Owner")) or (team.GetName(ply:Team() == "Street Performer")))  end,
  })

  DarkRP.createEntity("Alcohol", {
      ent = "durgz_alcohol",
      model = "models/drug_mod/alcohol_can.mdl",
      price = 3500,
      max = 2,
     category = "Drugs",
      cmd = "buyalc",
      allowed = {TEAM_DRUGDEALER}
  })

  DarkRP.createEntity("Aspirin", {
      ent = "durgz_aspirin",
      model = "models/jaanus/aspbtl.mdl",
      price = 2500,
      max = 2,
     category = "Drugs",
      cmd = "buyasp",
      allowed = {TEAM_DRUGDEALER}
  })

  DarkRP.createEntity("Cigarette", {
      ent = "durgz_cigarette",
      model = "models/boxopencigshib.mdl",
      price = 1500,
      max = 2,
     category = "Drugs",
      cmd = "buycig",
      allowed = {TEAM_DRUGDEALER}
  })

  DarkRP.createEntity("Cocaine", {
      ent = "durgz_cocaine",
      model = "models/cocn.mdl",
      price = 5500,
      max = 2,
     category = "Drugs",
      cmd = "buycoc",
      allowed = {TEAM_DRUGDEALER}
  })

  DarkRP.createEntity("Heroin", {
      ent = "durgz_heroine",
      model = "models/katharsmodels/syringe_out/syringe_out.mdl",
      price = 4500,
      max = 2,
     category = "Drugs",
      cmd = "buyheorin",
      allowed = {TEAM_DRUGDEALER}
  })

  DarkRP.createEntity("LSD", {
      ent = "durgz_lsd",
      model = "models/smile/smile.mdl",
      price = 6500,
      max = 2,
     category = "Drugs",
      cmd = "buylsd",
      allowed = {TEAM_DRUGDEALER}
  })

  DarkRP.createEntity("Meth", {
      ent = "durgz_meth",
      model = "models/katharsmodels/contraband/metasync/blue_sky.mdl",
      price = 7500,
      max = 2,
     category = "Drugs",
      cmd = "buymeth",
      allowed = {TEAM_DRUGDEALER}
  })

  DarkRP.createEntity("Mushroom", {
      ent = "durgz_mushroom",
      model = "models/ipha/mushroom_small.mdl",
      price = 6500,
      max = 2,
     category = "Drugs",
      cmd = "buymush",
      allowed = {TEAM_DRUGDEALER}
  })

  DarkRP.createEntity("Weed", {
      ent = "durgz_weed",
      model = "models/katharsmodels/contraband/zak_wiet/zak_wiet.mdl",
      price = 5000,
      max = 2,
     category = "Drugs",
      cmd = "buyweweds",
      allowed = {TEAM_DRUGDEALER}
  })

  DarkRP.createEntity("Tip Jar", {
    ent = "darkrp_tip_jar",
    model = "models/props_lab/jar01a.mdl",
    price = 0,
    max = 1,
   category = "Miscellaneous",
    cmd = "buytipjar"
})

      DarkRP.createEntity("Controller", {
          ent = "zbf_controller",
          model = "models/zerochain/props_clickfarm/zcf_controller.mdl",
          price = 1000,
          max = 1,
          cmd = "buy_zbf_controller",
          allowed = {
              TEAM_ZBF_MINER,
              TEAM_ZBF_HACKER,
              TEAM_ZBF_NEUROHACKER,
              TEAM_ZBF_SCAMMER,
              },
          category = "Bot Equipment",
      })

      DarkRP.createEntity("Bot Rack", {
          ent = "zbf_rack",
          model = "models/zerochain/props_clickfarm/zcf_rack.mdl",
          price = 1000,
          max = 1,
          cmd = "buy_zbf_rack",
          allowed = {
              TEAM_ZBF_MINER,
              TEAM_ZBF_HACKER,
              TEAM_ZBF_NEUROHACKER,
              TEAM_ZBF_SCAMMER,

          },
          category = "Bot Equipment",
      })

      DarkRP.createEntity("Controller", {
        ent = "zbf_controller",
        model = "models/zerochain/props_clickfarm/zcf_controller.mdl",
        price = 1000,
        max = 1,
        cmd = "buy_zbf_controller2",
        category = "Bot Equipment",
        customCheck = function(ply) return (ply:getDarkRPVar("Scammer") or ply:getDarkRPVar("CryptoMiner"))  end,
    })

    DarkRP.createEntity("Bot Rack", {
        ent = "zbf_rack",
        model = "models/zerochain/props_clickfarm/zcf_rack.mdl",
        price = 1000,
        max = 1,
        cmd = "buy_zbf_rack2",
        category = "Bot Equipment",
        customCheck = function(ply) return (ply:getDarkRPVar("Scammer") or ply:getDarkRPVar("CryptoMiner"))  end,
    })

    DarkRP.createEntity("Controller", {
        ent = "zbf_controller",
        model = "models/zerochain/props_clickfarm/zcf_controller.mdl",
        price = 1000,
        max = 1,
        cmd = "buy_zbf_controller3",
        category = "Bot Equipment",
        customCheck = function(ply) return ply:getDarkRPVar("CyberDefender") or (TEAM_TSF_O and ply:Team() == TEAM_TSF_O) or (TEAM_TSF_B and ply:Team() == TEAM_TSF_B) or (TEAM_TSF_C and ply:Team() == TEAM_TSF_C) end,
    })

    DarkRP.createEntity("Bot Rack", {
        ent = "zbf_rack",
        model = "models/zerochain/props_clickfarm/zcf_rack.mdl",
        price = 1000,
        max = 1,
        cmd = "buy_zbf_rack3",
        category = "Bot Equipment",
        customCheck = function(ply) return ply:getDarkRPVar("CyberDefender") or (TEAM_TSF_O and ply:Team() == TEAM_TSF_O) or (TEAM_TSF_B and ply:Team() == TEAM_TSF_B) or (TEAM_TSF_C and ply:Team() == TEAM_TSF_C) end,
    })

    DarkRP.createEntity("Firework Maker", {
        ent = "zcm_crackermachine",
        model = "models/zerochain/props_crackermaker/zcm_base.mdl",
        price = 5000,
        max = 1,
        cmd = "buyzcm_crackermachinecc",
        customCheck = function(ply) return (ply:getDarkRPVar("Fireworks"))  end,
        category = "Illegal Firework Maker"
    })

    DarkRP.createEntity("BlackPowder", {
        ent = "zcm_blackpowder",
        model = "models/zerochain/props_crackermaker/zcm_blackpowder.mdl",
        price = 1000,
        max = 3,
        cmd = "buyzcm_blackpowdercc",
        customCheck = function(ply) return (ply:getDarkRPVar("Fireworks"))  end,
        category = "Illegal Firework Maker"
    })

    DarkRP.createEntity("Paper", {
        ent = "zcm_paperroll",
        model = "models/zerochain/props_crackermaker/zcm_paper.mdl",
        price = 1000,
        max = 3,
        cmd = "buyzcm_paperrollcc",
        customCheck = function(ply) return (ply:getDarkRPVar("Fireworks"))  end,
        category = "Illegal Firework Maker"
    })

    DarkRP.createEntity("Box", {
        ent = "zcm_box",
        model = "models/zerochain/props_crackermaker/zcm_box.mdl",
        price = 100,
        max = 3,
        cmd = "buyzcm_boxcc",
        customCheck = function(ply) return (ply:getDarkRPVar("Fireworks"))  end,
        category = "Illegal Firework Maker"
    })

