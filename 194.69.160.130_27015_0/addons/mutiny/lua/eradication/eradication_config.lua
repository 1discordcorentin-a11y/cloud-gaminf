-- oink.industries
-- lua source: addons/mutiny/lua/eradication/eradication_config.lua

    local PlyMeta = FindMetaTable("Player")
    local EntMeta = FindMetaTable("Entity")

    local IsValid = IsValid
    local CurTime = CurTime
    local pairs = pairs
    local ipairs = ipairs

    local Config = Eradication.Settings

    Config.Purge_Wait_Time = 60 * 90
    Config.Purge_Run_Time = 60 * 5
    Config.Warning_Time = 53
    Config.Minimum_Player_Count = 5

    Config.Enable_Sound = true
    Config.Start_Sound = "eradication_purge_start.mp3"
    Config.End_Sound = "eradication_purge_end.mp3"

    Config.Help_Command = "!purge"
    Config.Party_Command = "!purgeparty"
    Config.Store_Command = "!purgestore"
    Config.Party_Accept_Command = "/accept"
    Config.Party_Decline_Command = "/deny"
    Config.Leaderboard_Key = KEY_F7

    Config.Party_Invtie_Expire = 25
    Config.Max_Party_Slots = 5

    Config.Enable_Bounties = true
    Config.Kills_For_Bounty = 3

    Config.Bounty_Worth_Increase = 25000
    Config.Bounty_Max_Worth = 5000
    Config.Winner_Reward = 500000
    Config.Enable_Money = true

    Config.Enable_NPC = false
    Config.NPC_Model = "models/Humans/Group03/male_02.mdl"

    Config.NPC_Position = Vector( 446.847137, -1085.462158, -190.968750 )
    Config.NPC_Angles = Angle( 0.440006, 88.339821, 0.000000 )

    Config.Temporary_Score_Per_Kill = 400
    Config.Permanent_Score_Per_Kill = 0

    Config.Chat_Prefix = "[MUTINY PURGE]: "
    Config.Chat_Prefix_Color = Color( 200, 0, 0 )
    Config.Chat_Text_Color = Color( 255, 255, 255 )


