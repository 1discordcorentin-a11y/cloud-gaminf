-- oink.industries
-- lua source: addons/mutiny/lua/eradication/eradication_language.lua

    local PlyMeta = FindMetaTable("Player")
    local EntMeta = FindMetaTable("Entity")

    local IsValid = IsValid
    local CurTime = CurTime
    local pairs = pairs
    local ipairs = ipairs

    Eradication.Language = {
        WAIT_INTERFACE = {
            HEADER = "Warning",
            FOOTER = "The Purge will start soon."
        },
        HELP_UI = {
            HEADER = "Purge Basics",
            GUN_ICON_HEADER = "What to expect",
            GUN_ICON_DESCRIPTION = "While the Purge is active, all forms of killing will become legal. You are able to team up with your friends before the Purge starts, simply type !purgeparty to be united with your friends. Parties are temporary for each Purge session; meaning they will disband once the Purge is over.",
            ACHIEVEMENT_ICON_HEADER = "Purge Achievements",
            ACHIEVEMENT_ICON_DESCRIPTION = "Achievements are temporary, meaning that they will reset each Purge session. However, completeing them will provide you with Permanent Points. Press F6 to view the Leadboards, compete to finish with the most score to win even more rewards!",
            REWARDS_ICON_HEADER = "Purge Rewards",
            REWARDS_ICON_DESCRIPTION = "Killing people during the Purge will increase your Points, which can be used for various rewards in the Purge Store. Weapons from this store are temporary, however your Points are permanent."

        },
        ACTIVE_INTERFACE = {
            HEADER = "The Purge is active!"
        },
        CHAT_MESSAGES = {
            INFORMATIVE = "The Purge will begin shortly, for tips and information type !purge.",
            START = "The Purge has now begun, prepare yourself.",
            END =  "The Purge is now over. The top player for that Purge was: %s (Score: %s)",
            MY_SCORE = "Your score this Purge: %s.",
            NOT_ACTIVE = "Sorry, but the Purge isn't active right now. You'll be able to preform this action when it's active.",
            WINNER_MESSAGE = "You have finished in first place, you have been rewarded with %s %s.",
            NO_WINNER_MESSAGE = "The Purge has ended. Nobody finished first place that session.",
            PREVENT_DROP = "Sorry, you can not drop this weapon while the Purge is active."
        },
        LEADERBOARD = {
            HEADER = "Purge Leaderboard",
            RANK_HEADER = "Rank",
            NAME_HEADER = "Name",
            ACHIEVEMENTS_HEADER = "Achievements",
            PURGE_HEADER = "Purge Kills",
            POINTS_HEADER = "Points",
            TASK_COMPLETE = "Congratulations, you have completed the task (%s)! You have earned %i Purge Points as a reward."
        },
        PARTY = {
            NO_PARTY_INVITE = "You do not have an active Party invite, it may have expired.",
            PARTY_DISBANDED = "This Party has been disbanded, feel free to create your own Party.",
            OWNER_INFORM = "%s has joined the Party.",
            TARGET_INFORM = "You have joined %s's Party.",
            ERROR_IN_PARTY = "Error, you are already the owner of a party. You can not make another one.",
            PARTY_CREATED = "Your party has been created successfully.",
            USER_IN_PARTY = "This user is currently in a party. You can not invite them.",
            ACTIVE_INVITE = "This user already has an active Party invite, please try again later.",
            PARTY_FULL = "Your Party is already full. You can not invite another person.",
            INVITED_TARGET = "You have invited %s to your party.",
            INFORM_TARGET_INVITE = "%s has invited you to their party. Type /accept or /deny. Expires in %i seconds.",
            PARTY_INVITE_EXPIRED = "Party invite has expired.",
            PARTY_INACTIVE = "This user does not own a Party anymore. You can not join them.",
            ALREADY_IN_PARTY = "You are already in this Party.",
            USER_OFFLINE = "This user is currently offline.",
            OWNER_USER_KICKED = "You have kicked %s from the Party.",
            TARGET_USER_KICKED = "You have been kicked from the Party",
            USER_NOT_IN_PARTY = "This user is no longer in this Party.",
            PARTY_LOCKED = "This Party is invite only. Only the owner may invite you directly.",
            ON_PURGE_END = "As the Purge has now finished, your Party has been dispanded.",
            USER_LEFT_PARTY = "%s has left the Party.",

            GO_BACK = "Go Back",
            SERVER_EMPTY =  "Uh oh, there doesn't seem to be anyone to invite. :(",
            PARTY_EMPTY = "Uh oh, your Party is empty. Invite someone!",
            PARTY_INVITE_ONLY = "Party Invite Only",
            PARTY_CREATED_HEADER = "Your Party has been created",
            PARTY_INFORMATION_HEADER = "Party Information",
            LISTING_HEADER = "Listing ID: ",
            STATUS_HEADER = "Status: ",
            CONNECTED_USERS = "Connected Users: ",
            PURGE_HEADER = "Purge Party",
            NOT_IN_PARTY = "You are not currently in a Party",
            INFO_STRING = "Parties are only active during the Purge, allowing you to team up with friends. You will be able to see your team-mates through walls and take advantage of having friendly fire disabled.\n\nParties will be Disbanded once the Purge has ended.",
        },
        STORE = {
            NOT_ENOUGH_FUNDS = "You can not afford this item.",
            ITEM_IN_INVENTORY = "You already have this item in your Inventory.",
            ITEM_BOUGHT = "You have bought 1 x %s for %s Points. You now have %s Points left.",
            STORE_HEADER = "Purge Store",
            STORE_BALANCE = "Current Balance: %s Points",
            STORE_SUBHEADER = "Left Click to Buy"
        },
        BOUNTIES = {
            BOUNTY_ACTIVE = "%s has become a Bounty. Kill them for a reward.",
            ERROR_SAME_VICTIM = "As you previously killed this person, your Bounty has not increased.",
            PERSONAL_BOUNTY_KILLED = "You have killed %s for their Bounty and have been rewarded with $%s.",
            GLOBAL_BOUNTY_KILLED = "%s has been shut down. Their Bounty (worth $%s) is no longer up for grabs."
        }
    }
