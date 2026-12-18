-- oink.industries
-- lua source: addons/mutiny/lua/titlestore_core/config/sh_config.lua
TitleStore.Config = TitleStore.Config or {}

    TitleStore.Config.UseMySQL = false

    TitleStore.Config.Basewars = false

    TitleStore.Config.TransferSQLCommand = "titlestoretransfer"

    TitleStore.Config.Font = "Calibri"

    TitleStore.Config.PrefixColor = Color(255, 255, 0)

    TitleStore.Config.Prefix = "[Title Store]"

    TitleStore.Config.NormalText = false

    TitleStore.Config.NPCFont = "Arial"
    TitleStore.Config.NPCColor = Color(250, 250, 250)
    TitleStore.Config.NPCSpin = false
    TitleStore.Config.NPCRainbow = true
    TitleStore.Config.NPCAnimation = "Random"

    TitleStore.Config.NPCText = "Title Store"

    TitleStore.Config.NPCModel = "models/Humans/Group01/male_07.mdl"

    TitleStore.Config.TitleMenu = "titles"

    TitleStore.Config.UIText = "TITLE STORE"

    TitleStore.Config.Height = 20

    TitleStore.Config.NoHeadHeight = 1

    TitleStore.Config.AdminMenu = "titlesadmin"

    TitleStore.Config.AdminMenuRanks = {
        ["superadmin"] = true,
        ["admin"] = true
    }

    TitleStore.Config.StaffWarnings = true

    TitleStore.Config.SeeStaffWarning = function(ply) return ULib.ucl.query(ply, seeasayAccess) end

    TitleStore.Config.SaveNPCsCommand = "titlestoresave"

    TitleStore.Config.TitlesButton = true

    TitleStore.Config.TitleAnimSort = "price"

    TitleStore.Config.CustomTitleTop = false

    TitleStore.Config.CustomTags = true

    TitleStore.Config.CustomPrice = 10000000

    TitleStore.Config.CustomLimit = 25

    TitleStore.Config.SpinPrice = 2500000

    TitleStore.Config.SpinCustomCheck = function(ply) return true end

    TitleStore.Config.RainbowPrice = 25000000

    TitleStore.Config.RainbowCustomCheck = function(ply) return true end

    TitleStore.Config.RefundPercentage = 0.75

    TitleStore.Config.CustomTitleCheck = function(ply) return true end

        TitleStore.Config.Titles = {
            ["God"] = {
                price = 10000000
            },
            ["The Boss"] = {
                price = 10000000
            },
            ["Pimp"] = {
                price = 4500000
            },
            ["Legend"] = {
                price = 2000000
            },
            ["Aids"] = {
                price = 1500000
            },
            ["Gangster"] = {
                price = 1500000
            },
            ["Squad"] = {
                price = 4500000
            },
            ["Unloved"] = {
                price = 500000
            },
            ["Pro Coder"] = {
                price = 300000
            },
            ["EGirl"] = {
                price = 100000
            }
        }

    TitleStore.Config.Animations = {
        ["None"] = {
            price = 0
        },
        ["Bouncing"] = {
            price = 60000
        },
        ["Wave"] = {
            price = 60000
        },
        ["Wiggle"] = {
            price = 20000
        },
        ["TypeWriter"] = {
            price = 50000
        },
        ["Rotate Left-Right"] = {
            price = 20000
        },
        ["Glitch"] = {
            price = 50000
        },
        ["Spiral"] = {
            price = 100000
        },
        ["Halo"] = {
            price = 100000
        },
        ["Orbit"] = {
            price = 100000
        },
        ["Pulsing"] = {
            price = 100000
        }
    }

    TitleStore.Config.DefaultTitleFont = "Arial"

    TitleStore.Config.Fonts = {
        ["Verdana Bold"] = {
            price = 20000
        },
        ["Verdana"] = {
            price = 60000,
            customCheck = function(ply) return table.HasValue({"Owner"}, ply:GetUserGroup()) end
        },
        ["HL2cross"] = {
            price = 60000
        },
        ["Courier New"] = {
            price = 50000
        },
        ["Tahoma"] = {
            price = 50000,
            customCheck = function(ply) return false end
        }
    }


