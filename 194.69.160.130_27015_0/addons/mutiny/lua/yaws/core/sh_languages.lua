-- oink.industries
-- lua source: addons/mutiny/lua/yaws/core/sh_languages.lua
local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

YAWS.Language.Languages = YAWS.Language.Languages or {}

if(CLIENT) then
    YAWS.Language.PreparedJobs = {}

    function YAWS.Language.GetTranslation(key)
        return YAWS.Language.Languages.English[key]
    end

    function YAWS.Language.GetTranslationSafe(key)
        local english = YAWS.Language.Languages.English
        if(!english) then return "" end

        return english[key]
    end
    function YAWS.Language.GetFormattedTranslation(key, ...)
        return string.format(YAWS.Language.GetTranslation(key), unpack({...}))
    end

    hook.Add("yaws.config.clientready", "yaws.language.clientisready", function()
        if(!YAWS.Language.PreparedJobs) then return end

        if(#YAWS.Language.PreparedJobs <= 0) then
            YAWS.Language.PreparedJobs = nil
            return
        end

        for _, job in pairs(YAWS.Language.PreparedJobs) do
            if(job.raw) then
                YAWS.Language.SendRawMessage(job.message)
                continue
            end

            YAWS.Language.SendMessage(job.key, unpack(job.options))
        end
        YAWS.Language.PreparedJobs = nil
    end)

    function YAWS.Language.SendMessage(key, ...)
        if(!YAWS.Config.ClientReady) then
            YAWS.Language.PreparedJobs[#YAWS.Language.PreparedJobs + 1] = {
                key = key,
                options = {...}
            }
            return
        end

        local col = YAWS.Config.GetValue("prefix_color")
        chat.AddText(Color(col.r, col.g, col.b), YAWS.Config.GetValue("prefix"), " ", YAWS.Config.GetValue("chat_color"), YAWS.Language.GetFormattedTranslation(key, unpack({...})))
    end
    function YAWS.Language.SendRawMessage(message)
        if(!YAWS.Config.ClientReady) then
            YAWS.Language.PreparedJobs[#YAWS.Language.PreparedJobs + 1] = {
                raw = true,
                message = message
            }
            return
        end

        local col = YAWS.Config.GetValue("prefix_color")
        chat.AddText(Color(col.r, col.g, col.b), YAWS.Config.GetValue("prefix"), " ", YAWS.Config.GetValue("chat_color"), message)
    end

    net.Receive("yaws.language.sendmessage", function(len)
        YAWS.Core.PayloadDebug("yaws.language.sendmessage", len)
        local key = net.ReadString()

        local args = {}
        local hasArgs = net.ReadBool()
        if(hasArgs) then
            local length = net.ReadUInt(16)
            local data = net.ReadData(length)

            args = util.JSONToTable(util.Decompress(data))
        end

        YAWS.Language.SendMessage(key, unpack(args))
    end)
    net.Receive("yaws.language.sendrawmessage", function(len)
        YAWS.Core.PayloadDebug("yaws.language.sendrawmessage", len)
        YAWS.Language.SendRawMessage(net.ReadString())
    end)
else
    util.AddNetworkString("yaws.language.sendmessage")
    util.AddNetworkString("yaws.language.sendrawmessage")

    function YAWS.Language.SendMessage(ply, key, ...)
        net.Start("yaws.language.sendmessage")
        net.WriteString(key)

        local args = {...}
        if(#args > 0) then
            net.WriteBool(true)

            local data = util.Compress(util.TableToJSON(args))

            net.WriteUInt(#data, 16)
            net.WriteData(data)
        else
            net.WriteBool(false)
        end
        net.Send(ply)
    end
    function YAWS.Language.SendRawMessage(ply, message)
        net.Start("yaws.language.sendrawmessage")
        net.WriteString(message)
        net.Send(ply)
    end
end

