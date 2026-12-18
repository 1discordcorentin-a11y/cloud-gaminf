-- oink.industries
-- lua source: addons/mutiny/lua/sam/modules/bots.lua
sam.command.new("bot")
    :SetPermission("bot", "admin")
    :SetCategory("Utility")
    :Help("Adds bots to the server.")

    :AddArg("number", { hint = "amount", optional = true, default = 0, round = true })

    :OnExecute(function(ply, amount)

        local str = "{A} " .. (amount > 0 and "added {V} bot(s) to the server" or "filled the server with bots")
        amount = (amount > 0 and amount or (game.MaxPlayers() - #player.GetAll()))

        for i = 1, amount do
            RunConsoleCommand("bot")
        end

        print(amount)

        sam.player.send_message(nil, str, {
            A = ply, V = amount
        })

    end)
:End()

sam.command.new("kickbots")
    :SetPermission("kickbots", "admin")
    :SetCategory("Utility")
    :Help("Kicks all bots from the server.")

    :OnExecute(function(ply)

        local bots = player.GetBots()
        local amount = #bots

        for i = 1, amount do
            bots[i]:Kick("Kicked by " .. ply:Name())
        end

        sam.player.send_message(nil, "{A} kicked {V} bots from the server", {
            A = ply, V = amount
        })

    end)
:End()
