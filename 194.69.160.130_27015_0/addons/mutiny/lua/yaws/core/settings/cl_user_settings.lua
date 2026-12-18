-- oink.industries
-- lua source: addons/mutiny/lua/yaws/core/settings/cl_user_settings.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

YAWS.UserSettings.Settings = YAWS.UserSettings.Settings or {
    dark_mode = {
        name = "user_settings_darkmode_name",
        desc = "user_settings_darkmode_desc",
        default = false,
        value = nil,
        type = "boolean",
        category = "interface"
    },
    blur_background = {
        name = "user_settings_blur_name",
        desc = "user_settings_blur_desc",
        default = false,
        value = nil,
        type = "boolean",
        category = "interface"
    },
    switch_icons = {
        name = "user_settings_switchicons_name",
        desc = "user_settings_switchicons_desc",
        default = true,
        value = nil,
        type = "boolean",
        category = "accessibility"
    },
    colorblind_text = {
        name = "user_settings_colorblindtxt_name",
        desc = "user_settings_colorblindtxt_desc",
        default = false,
        value = nil,
        type = "boolean",
        category = "accessibility"
    },
    table_view = {
        name = "user_settings_tableview_name",
        desc = "user_settings_tableview_desc",
        default = false,
        value = nil,
        type = "boolean",
        category = "interface"
    },
    disable_fades = {
        name = "user_settings_disablefade_name",
        desc = "user_settings_disablefade_desc",
        default = false,
        value = nil,
        type = "boolean",
        category = "interface"
    },
    disable_ui_anims = {
        name = "user_settings_disableanim_name",
        desc = "user_settings_disableanim_desc",
        default = false,
        value = nil,
        type = "boolean",
        category = "interface"
    },
}

YAWS.UserSettings.SettingOrder = {
    [1] = {
        "dark_mode",
        "blur_background",
        "disable_fades",
        "disable_ui_anims",
        "table_view"
    },
    [2] = {
        "switch_icons",
        "colorblind_text"
    },
}

hook.Add("yaws.core.initalize", "yaws.usersettings.client", function()
    if(!sql.TableExists("yaws_settings")) then
        local create = sql.Query("CREATE TABLE `yaws_settings`(`key` VARCHAR(255) PRIMARY KEY, `value` VARCHAR(255));")

        if(create == false) then
            YAWS.Core.LogError("Something went wrong creating the client-based settings table. This will (most likely) cause errors. Try re-joining the game, if that doesn't work then tell the server developers to create a ticket on gmodstore.")
            YAWS.Core.LogError("Not continuing to fetch settings. Using default values.")
            return
        end
    end

    local q = sql.Query("SELECT * FROM `yaws_settings`;")
    if(q != nil) then
        if(q == false) then
            YAWS.Core.LogError("Something went wrong creating the client-based settings table. This will (most likely) cause errors. Try re-joining the game, if that doesn't work then tell the server developers to create a ticket on gmodstore.")
                YAWS.Core.LogError("Not continuing to fetch settings. Using default values.")

            return
        end

        for k,v in ipairs(q) do
            if(!YAWS.UserSettings.Settings[v.key]) then continue end

            local type = YAWS.UserSettings.Settings[v.key].type
            if(YAWS.UserSettings.Settings[v.key].type_override) then
                type = YAWS.UserSettings.Settings[v.key].type_override
            end

            local value = YAWS.Core.StorableToLua(v.value, type)
            if(YAWS.UserSettings.Settings[v.key].default == value) then
                sql.Query("DELETE FROM `yaws_settings` WHERE `key` = " .. sql.SQLStr(k) .. ";")
                continue
            end

            YAWS.UserSettings.Settings[v.key].value = value
        end
    end

    YAWS.Core.LogInfo("Successfully loaded client's settings.")
    hook.Run("yaws.usersettings.created")
end)

function YAWS.UserSettings.SetValue(key, val)
    if(YAWS.UserSettings.Settings[key].value == val) then return end

    YAWS.UserSettings.Settings[key].value = val

    local storable = YAWS.Core.LuaToStorable(val)
    sql.Query("REPLACE INTO `yaws_settings`(`key`, `value`) VALUES(" .. sql.SQLStr(key) .. ", " .. sql.SQLStr(storable) .. ");")

    hook.Run("yaws.usersettings.updated", key, val)
end
function YAWS.UserSettings.GetValue(key)
    if(YAWS.UserSettings.Settings[key] == nil) then return end

    if(YAWS.UserSettings.Settings[key].value == nil) then
        return YAWS.UserSettings.Settings[key].default
    end
    return YAWS.UserSettings.Settings[key].value
end
