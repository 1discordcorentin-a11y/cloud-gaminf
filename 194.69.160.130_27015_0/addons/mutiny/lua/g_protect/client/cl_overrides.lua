-- oink.industries
-- lua source: addons/mutiny/lua/g_protect/client/cl_overrides.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local custom_for_all_tabs = CreateConVar( "wire_tool_menu_custom_menu_for_all_tabs", 0, {FCVAR_ARCHIVE} )

local function toolDisabledForPlayer(lp, name)
    local cvar = GetConVar("toolmode_allow_" .. name)
    if !cvar then return false end
    if !cvar:GetBool() then return true end

    return !hook.Run("CanTool", lp, { Entity = game.GetWorld() }, name, lp:GetTool(name), 4)
end

local updateToolMenu = function()
    if !gProtect.config.HideToolsInSpawnMenu then return end

    local lp = LocalPlayer()

    if !IsValid(lp) or !gProtect or !gProtect.LoadedModules or !gProtect.LoadedModules["toolgunsettings"] then return end

    local perms = gProtect.LoadedModules["toolgunsettings"]
    local usergroup = lp:GetUserGroup()
    local groupToolsRestrictions = perms["groupToolRestrictions"][usergroup]

    if !IsValid(g_SpawnMenu) then return end

    local wiremodCustomTabs = custom_for_all_tabs:GetBool()

    local toolMenu = g_SpawnMenu:GetToolMenu()
    local toolsTab = toolMenu and toolMenu.ToolPanels and toolMenu.ToolPanels[1]
    if !IsValid(toolsTab) or !toolsTab.List then return end

    local tabCanvas = toolsTab.List:GetChildren()[1]
    if !IsValid(tabCanvas) then return end

    local wireTabCanvas
    if wiremodCustomTabs then
        local firstChild = tabCanvas:GetChildren()[1]
        wireTabCanvas = IsValid(firstChild) and firstChild:GetChildren()[4]
        if !IsValid(wireTabCanvas) then return end
    end

    for _, tab in ipairs((wireTabCanvas or tabCanvas):GetChildren()) do
        local visibleTabs = 0
        local wireTab = wiremodCustomTabs and tab:GetChildren()[3]

        if wireTab then tab = wireTab end

        for _, tool in ipairs(tab:GetChildren()) do
            if !tool.Name then continue end

            local blockedByGroups = groupToolsRestrictions and groupToolsRestrictions.list and (tobool(groupToolsRestrictions.list[tool.Name]) == (groupToolsRestrictions.isBlacklist or false))
            local isBlocked = (perms["restrictTools"][tool.Name] and !perms["bypassGroups"][usergroup]) or blockedByGroups or toolDisabledForPlayer(lp, tool.Name)

            tool:SetVisible(!isBlocked)

            if !isBlocked then
                visibleTabs = visibleTabs + 1
            end
        end

        if !wireTab then
            tab:SetVisible(visibleTabs > 0)
        else
            wireTab:GetParent():SetVisible(visibleTabs > 0)
            wireTab:InvalidateLayout(true)
        end

        tab:InvalidateLayout(true)
    end

    tabCanvas:InvalidateLayout(true)
end

hook.Add("gP:ConfigUpdated", "gP:FilterTools", function(moduleName)
    if moduleName == "toolgunsettings" then
        updateToolMenu()
    end
end)

hook.Add("OnSpawnMenuOpen", "gP:FilterTools", function()
    timer.Simple(0, function() updateToolMenu() end)
end)
