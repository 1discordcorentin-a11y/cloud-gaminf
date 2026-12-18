-- oink.industries
-- lua source: gamemodes/darkrp/gamemode/modules/base/cl_interface.lua
DarkRP.PLAYER.isInRoom = DarkRP.stub{
    name = "isInRoom",
    description = "Whether the player is in the same room as the LocalPlayer.",
    parameters = {},
    returns = {
        {
            name = "inRoom",
            description = "Whether the player is in the same room.",
            type = "boolean"
        }
    },
    metatable = DarkRP.PLAYER
}

DarkRP.deLocalise = DarkRP.stub{
    name = "deLocalise",
    description = "Makes sure the string will not be localised when drawn or printed.",
    parameters = {
        {
            name = "text",
            description = "The text to delocalise.",
            type = "string",
            optional = false
        }
    },
    returns = {
        {
            name = "text",
            description = "The delocalised text.",
            type = "string"
        }
    },
    metatable = DarkRP
}

DarkRP.textWrap = DarkRP.stub{
    name = "textWrap",
    description = "Wrap a text around when reaching a certain width.",
    parameters = {
        {
            name = "text",
            description = "The text to wrap.",
            type = "string",
            optional = false
        },
        {
            name = "font",
            description = "The font of the text.",
            type = "string",
            optional = false
        },
        {
            name = "width",
            description = "The maximum width in pixels.",
            type = "number",
            optional = false
        }
    },
    returns = {
        {
            name = "text",
            description = "The wrapped string.",
            type = "string"
        }
    },
    metatable = DarkRP
}

DarkRP.setPreferredJobModel = DarkRP.stub{
    name = "setPreferredJobModel",
    description = "Set the model preferred by the player (if the job allows multiple models).",
    parameters = {
        {
            name = "teamNr",
            description = "The team number of the job.",
            type = "number",
            optional = false
        },
        {
            name = "model",
            description = "The preferred model for the job.",
            type = "string",
            optional = false
        }
    },
    returns = {
    },
    metatable = DarkRP
}

DarkRP.getPreferredJobModel = DarkRP.stub{
    name = "getPreferredJobModel",
    description = "Get the model preferred by the player (if the job allows multiple models).",
    parameters = {
        {
            name = "teamNr",
            description = "The team number of the job.",
            type = "number",
            optional = false
        }
    },
    returns = {
        {
            name = "model",
            description = "The preferred model for the job.",
            type = "string"
        }
    },
    metatable = DarkRP
}

DarkRP.hookStub{
    name = "teamChanged",
    description = "When your team is changed.",
    deprecated = "Use the OnPlayerChangedTeam hook instead.",
    parameters = {
        {
            name = "before",
            description = "The team before the change.",
            type = "number"
        },
        {
            name = "after",
            description = "The team after the change.",
            type = "number"
        }
    },
    returns = {

    }
}

net.Receive("GiveMoneyConfirm", function()
    local targetPly = net.ReadEntity()
    local amount = net.ReadInt(32)
    local taxAmount = math.floor(amount * 0.1)
    local afterTaxAmount = amount - taxAmount
    
    XeninUI:SimpleQuery(
        "Confirm Money Transfer", 
        "Are you sure you want to give " .. targetPly:Nick() .. " " .. DarkRP.formatMoney(amount) .. "?\n\n",  
        "Confirm", 
        function()
            net.Start("GiveMoneyConfirm_Response")
            net.WriteBool(true)
            net.WriteEntity(targetPly)
            net.WriteInt(amount, 32)
            net.SendToServer()
        end, 
        "Cancel", 
        function()
            net.Start("GiveMoneyConfirm_Response")
            net.WriteBool(false)
            net.WriteEntity(targetPly)
            net.WriteInt(amount, 32)
            net.SendToServer()
        end
    )
end)

net.Receive("DropMoneyConfirm", function()
    local amount = net.ReadInt(32)
    local taxAmount = math.floor(amount * 0.1)
    local afterTaxAmount = amount - taxAmount
    
    XeninUI:SimpleQuery(
        "Confirm Money Drop", 
        "Are you sure you want to drop " .. DarkRP.formatMoney(amount) .. "?\n\n",
        "Confirm", 
        function()
            net.Start("DropMoneyConfirm_Response")
            net.WriteBool(true)
            net.WriteInt(amount, 32)
            net.SendToServer()
        end, 
        "Cancel", 
        function()
            net.Start("DropMoneyConfirm_Response")
            net.WriteBool(false)
            net.WriteInt(amount, 32)
            net.SendToServer()
        end
    )
end)
