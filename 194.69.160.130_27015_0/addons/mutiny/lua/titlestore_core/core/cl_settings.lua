-- oink.industries
-- lua source: addons/mutiny/lua/titlestore_core/core/cl_settings.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs
local tonumber = tonumber
local tostring = tostring
local tobool = tobool
local sql = sql
local net = net
local timer = timer
local hook = hook

TitleStore.Core.ClientsideConfig = {}
TitleStore.Core.ClientsideConfig["titleenabled"] = true
TitleStore.Core.ClientsideConfig["otherstitleenabled"] = true
TitleStore.Core.ClientsideConfig["animationsenabled"] = true
TitleStore.Core.ClientsideConfig["owntitlevisible"] = true
TitleStore.Core.ClientsideConfig["titlesrange"] = 350

if not sql.TableExists("titlestore_clientside_settings") then
    sql.Query("CREATE TABLE titlestore_clientside_settings(setting TEXT, value TEXT)")
    print("Creating Table: titlestore_clientside_setting")
    for k,v in pairs(TitleStore.Core.ClientsideConfig) do

        sql.Query("INSERT INTO titlestore_clientside_settings (setting, value) VALUES ("..sql.SQLStr(k)..","..sql.SQLStr(v)..") ")
    end
else
    print("Loading Table: titlestore_clientsidesettingsettings")
end

hook.Add("Initialize", "titlestore_initialclientsidesettings", function()

    local currentsettingsquery = sql.Query("SELECT *,rowid FROM titlestore_clientside_settings") or nil
    local currentsettings = {}

    if currentsettingsquery ~= nil then
        for k,v in pairs(currentsettingsquery) do
            currentsettings[v["setting"]] = v["value"]
        end

            TitleStore.Core.ClientsideConfig["titleenabled"] = tobool(currentsettings["titleenabled"])

            timer.Simple(5, function()
                net.Start("ts_toggletitle")
                net.WriteBool(TitleStore.Core.ClientsideConfig["titleenabled"])
                net.SendToServer()
            end)
            TitleStore.Core.ClientsideConfig["otherstitleenabled"] = tobool(currentsettings["otherstitleenabled"])
            TitleStore.Core.ClientsideConfig["animationsenabled"] = tobool(currentsettings["animationsenabled"])
            TitleStore.Core.ClientsideConfig["owntitlevisible"] = tobool(currentsettings["owntitlevisible"])
            TitleStore.Core.ClientsideConfig["titlesrange"] = currentsettings["titlesrange"]

    else
        if not sql.TableExists("titlestore_clientside_settings") then
            sql.Query("CREATE TABLE titlestore_clientside_settings(setting TEXT, value TEXT)")
            print("Creating Table: titlestore_clientside_setting")
            for k,v in pairs(TitleStore.Core.ClientsideConfig) do
                sql.Query("INSERT INTO titlestore_clientside_settings (setting, value) VALUES ("..sql.SQLStr(K)..","..sql.SQLStr(v)..") ")
            end
        else
            print("Loading Table: titlestore_clientside_settings")
        end
    end
end)

