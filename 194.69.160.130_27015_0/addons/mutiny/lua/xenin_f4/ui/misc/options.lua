-- oink.industries
-- lua source: addons/mutiny/lua/xenin_f4/ui/misc/options.lua
local S = MutinyUI.M

local PANEL = {}

function PANEL:Init()
    self:Dock(FILL)
    self:DockPadding(S(16), S(16), S(16), S(16))

    self.Tabs = self:Add("XeninUI.Navbar")
    self.Tabs:Dock(TOP)
    self.Tabs:SetTall(S(56))
    self.Tabs:DockMargin(0, 0, 0, S(8))
    self.Tabs:SetBody(self)
    self.Tabs.padding = S(40)
    self.Tabs.minSize = S(80)
    self.Tabs.startHeight = S(56)
    self.Tabs.line:SetTall(S(2))
    self.Tabs.font = "F4Menu.Sort"

    self.Tabs:AddTab("Settings", "F4Menu.Options.Settings")
    self.Tabs:AddTab("Keybinds", "F4Menu.Options.Keybinds")

    self.Tabs:SetActive("Settings")

    self.Tabs.Paint = function(pnl, w, h)
        XeninUI:DrawRoundedBoxEx(6, 0, 0, w, h, XeninUI.Theme.Primary, true, true, true, true)

        local line = S(1)
        surface.SetDrawColor(XeninUI.Theme.Navbar)
        surface.DrawRect(0, h - line, w, line)
    end
end

vgui.Register("F4Menu.Options", PANEL, "Panel")

local SETTINGS = {}

function SETTINGS:Init()
    self:Dock(FILL)
    self:DockPadding(0, S(16), 0, S(16))

    self.ScrollPanel = self:Add("XeninUI.Scrollpanel.Wyvern")
    self.ScrollPanel:Dock(FILL)
    self.ScrollPanel:DockMargin(0, 0, 0, 0)
    self.ScrollPanel.VBar:SetWide(S(8))

    self:InitCategories()
end

function SETTINGS:InitCategories()
    local categories = {
        {
            name = "Display",
            options = {
                {
                    label = "Enable Ownership HUD",
                    default = playerHoptions and playerHoptions["ownerhud"] or false,
                    onChange = function(state)
                        if UpdatePlayerOption then
                            UpdatePlayerOption("ownerhud", state)
                        end
                    end
                },
                {
                    label = "Keep cooldown timers visible",
                    default = playerHoptions and playerHoptions["timers"] or false,
                    onChange = function(state)
                        if UpdatePlayerOption then
                            UpdatePlayerOption("timers", state)
                        end
                    end
                },
                {
                    label = "Show my own gun tracers",
                    default = playerHoptions and playerHoptions["owntracers"] or false,
                    onChange = function(state)
                        if UpdatePlayerOption then
                            UpdatePlayerOption("owntracers", state)
                        end
                    end
                },
                {
                    label = "Enable Snow Effects",
                    convar = "snowflakes_enabled",
                    default = true
                }
            }
        },
        {
            name = "Audio",
            options = {
                {
                    label = "Enable Radios",
                    default = playerHoptions and playerHoptions["radios"] or false,
                    onChange = function(state)
                        if UpdatePlayerOption then
                            UpdatePlayerOption("radios", state)
                        end
                        if LDT_Radio then
                            LDT_Radio.RadiosDisabled = not state
                            if not state and LDT_Radio.RadiosNearYour then
                                for key, value in ipairs(LDT_Radio.RadiosNearYour) do
                                    if value["Station"] then
                                        value["Station"]:Stop()
                                    end
                                    table.RemoveByValue(LDT_Radio.RadiosNearYour, value)
                                end
                            end
                        end
                    end
                }
            }
        },
        {
            name = "Default Spawn Weapons",
            options = {
                {
                    label = "Job Guns (Spawn with the guns a job gives you?)",
                    default = playerHoptions and playerHoptions["jobweapons"] or false,
                    onChange = function(state)
                        if UpdatePlayerOption then
                            UpdatePlayerOption("jobweapons", state)
                        end
                    end
                },
                {
                    label = "Gravgun",
                    default = playerHoptions and playerHoptions["gravgun"] or false,
                    onChange = function(state)
                        if UpdatePlayerOption then
                            UpdatePlayerOption("gravgun", state)
                        end
                    end
                },
                {
                    label = "Fists",
                    default = playerHoptions and playerHoptions["fists"] or false,
                    onChange = function(state)
                        if UpdatePlayerOption then
                            UpdatePlayerOption("fists", state)
                        end
                    end
                },
                {
                    label = "Camera",
                    default = playerHoptions and playerHoptions["camera"] or false,
                    onChange = function(state)
                        if UpdatePlayerOption then
                            UpdatePlayerOption("camera", state)
                        end
                    end
                }
            }
        }
    }

    for _, category in ipairs(categories) do
        self:AddCategory(category)
    end

    self:AddUnboxAlertCategory()
end

function SETTINGS:AddUnboxAlertCategory()
    if self.UnboxAlertAdded then return end

    local funcReady = BRICKS_SERVER and BRICKS_SERVER.UNBOXING and BRICKS_SERVER.UNBOXING.Func and BRICKS_SERVER.UNBOXING.Func.GetAlertConVarName
    local config = BS_ConfigCopyTable or BRICKS_SERVER.CONFIG
    local rarities = config and config.GENERAL and config.GENERAL.Rarities

    if not (funcReady and rarities) then
        hook.Add("BRS.Hooks.ConfigReceived", self, function(pnl)
            if IsValid(pnl) then pnl:AddUnboxAlertCategory() end
        end)
        return
    end

    local options = {}
    for i = 1, #rarities do
        local rarity = rarities[i]
        local rarityName = rarity and rarity[1]
        if not rarityName then continue end

        BRICKS_SERVER.UNBOXING.Func.GetAlertConVar(rarityName)

        local color
        if BRICKS_SERVER.Func and BRICKS_SERVER.Func.GetRarityColor then
            local c = BRICKS_SERVER.Func.GetRarityColor(BRICKS_SERVER.Func.GetRarityInfo(rarityName))
            if c then color = Color(c.r, c.g, c.b) end
        end

        options[#options + 1] = {
            label = rarityName,
            convar = BRICKS_SERVER.UNBOXING.Func.GetAlertConVarName(rarityName),
            color = color,
            default = true
        }
    end

    if #options == 0 then return end

    self.UnboxAlertAdded = true
    hook.Remove("BRS.Hooks.ConfigReceived", self)
    self:AddCategory({ name = "Unbox Chat Alerts", options = options })
end

function SETTINGS:AddCategory(category)
    local catPanel = self.ScrollPanel:Add("F4Menu.Category")
    catPanel:Dock(TOP)
    catPanel:DockMargin(S(8), 0, S(8), S(8))

    catPanel:SetName(category.name)
    catPanel:SetFont("F4Menu.Category.Title")
    catPanel:SetTopColor(XeninUI.Theme.Navbar)
    catPanel:SetTopColorHover(XeninUI.Theme.Primary)
    catPanel:SetTopColorActive(Color(56, 56, 56))
    catPanel:SetExpanded(true)

    for _, option in ipairs(category.options) do
        self:AddOption(catPanel.Layout, option)
    end

    catPanel.Layout:InvalidateLayout(true)
    catPanel:InvalidateLayout(true)
end

function SETTINGS:AddOption(parent, option)
    local optionPanel = parent:Add("DPanel")
    optionPanel:Dock(TOP)
    optionPanel:DockMargin(S(8), S(4), S(8), S(4))
    optionPanel:SetTall(S(36))
    optionPanel.Paint = nil

    local checkbox = optionPanel:Add("XeninUI.CheckboxV2")
    checkbox:Dock(LEFT)
    local box = F4Menu:CheckboxSize(S(36) - S(6) * 2)
    checkbox:SetWide(box)
    checkbox:DockMargin(S(12), math.floor((S(36) - box) / 2), S(12), math.ceil((S(36) - box) / 2))

    local label = optionPanel:Add("DLabel")
    label:Dock(FILL)
    label:SetText(option.label)
    label:SetFont("F4Menu.Sort")
    label:SetTextColor(option.color or Color(255, 255, 255))
    label:SetWrap(false)
    label:SetContentAlignment(4)

    if option.convar then
        if not ConVarExists(option.convar) then
            CreateClientConVar(option.convar, option.default and "1" or "0", true, true)
        end

        local convar = GetConVar(option.convar)
        checkbox:SetState(convar:GetBool())

        checkbox.OnStateChanged = function(pnl, state)
            RunConsoleCommand(option.convar, state and "1" or "0")
        end
    elseif option.onChange then
        checkbox:SetState(option.default or false)
        checkbox.OnStateChanged = function(pnl, state)
            option.onChange(state)
        end
    else
        checkbox:SetState(false)
    end
end

vgui.Register("F4Menu.Options.Settings", SETTINGS, "Panel")

local KEYBINDS = {}

F4Menu:CreateFont("F4Menu.Keybinds.Title", 20)
F4Menu:CreateFont("F4Menu.Keybinds.Item", 14)
F4Menu:CreateFont("F4Menu.Keybinds.Key", 12)
F4Menu:CreateFont("F4Menu.Keybinds.Button", 11)

function KEYBINDS:Init()
    self:DockPadding(S(16), S(16), S(16), S(16))

    self.Title = self:Add("DLabel")
    self.Title:Dock(TOP)
    self.Title:SetTall(S(35))
    self.Title:SetText("Manage Keybinds")
    self.Title:SetFont("F4Menu.Keybinds.Title")
    self.Title:SetTextColor(color_white)
    self.Title:SetContentAlignment(5)

    self.Desc = self:Add("DLabel")
    self.Desc:Dock(TOP)
    self.Desc:DockMargin(0, 0, 0, S(16))
    self.Desc:SetTall(S(25))
    self.Desc:SetText("View and manage all your item keybinds")
    self.Desc:SetFont("F4Menu.Keybinds.Key")
    self.Desc:SetTextColor(Color(180, 180, 180))
    self.Desc:SetContentAlignment(5)
    self.Desc:SetWrap(true)
    self.Desc:SetAutoStretchVertical(true)

    self.Scroll = self:Add("XeninUI.Scrollpanel.Wyvern")
    self.Scroll:Dock(FILL)
    self.Scroll.VBar:SetWide(S(8))

    self:RefreshBinds()
end

function KEYBINDS:RefreshBinds()
    self.Scroll:Clear()

    local binds = F4Menu.KeybindManager:GetAllBinds()
    local hasBinds = false

    for itemId, keyCode in pairs(binds) do
        hasBinds = true

        local itemType, itemName = string.match(itemId, "^(.+):(.+)$")
        if itemType and itemName then
            self:AddBindRow(itemType, itemName, keyCode)
        end
    end

    if not hasBinds then
        local noBinds = self.Scroll:Add("DLabel")
        noBinds:Dock(TOP)
        noBinds:SetTall(S(50))
        noBinds:SetText("No keybinds set. Use the keyboard icon on items to set keybinds.")
        noBinds:SetFont("F4Menu.Keybinds.Item")
        noBinds:SetTextColor(Color(150, 150, 150))
        noBinds:SetContentAlignment(5)
    end
end

function KEYBINDS:AddBindRow(itemType, itemName, keyCode)
    local row = self.Scroll:Add("DPanel")
    row:Dock(TOP)
    row:DockMargin(0, 0, S(8), S(6))
    row:SetTall(S(45))
    row.Paint = function(pnl, w, h)
        XeninUI:DrawRoundedBox(6, 0, 0, w, h, XeninUI.Theme.Primary)
    end

    local name = row:Add("DLabel")
    name:Dock(LEFT)
    name:DockMargin(S(16), 0, 0, 0)
    name:SetWide(S(280))
    name:SetText(itemName .. " (" .. itemType .. ")")
    name:SetFont("F4Menu.Keybinds.Item")
    name:SetTextColor(Color(220, 220, 220))
    name:SetContentAlignment(4)

    local key = row:Add("DPanel")
    key:Dock(LEFT)
    key:DockMargin(S(16), S(8), 0, S(8))
    key:SetWide(S(90))
    key.Paint = function(pnl, w, h)
        XeninUI:DrawRoundedBox(4, 0, 0, w, h, XeninUI.Theme.Navbar)
        draw.SimpleText(input.GetKeyName(keyCode), "F4Menu.Keybinds.Key", w/2, h/2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    local edit = row:Add("XeninUI.ButtonV2")
    edit:Dock(RIGHT)
    edit:DockMargin(0, S(8), S(8), S(8))
    edit:SetWide(S(70))
    edit:SetText("Edit")
    edit:SetFont("F4Menu.Keybinds.Button")
    edit:SetRoundness(6)
    edit.DoClick = function()
        local popup = vgui.Create("F4Menu.KeybindPopup")
        popup:SetItem(itemName, itemType)
        popup.OnConfirm = function(newKey)
            if newKey then
                local itemId = itemType .. ":" .. itemName
                F4Menu.KeybindManager:SetBind(itemId, newKey)
            else
                local itemId = itemType .. ":" .. itemName
                F4Menu.KeybindManager:RemoveBind(itemId)
            end
            self:RefreshBinds()
        end
    end

    local remove = row:Add("XeninUI.ButtonV2")
    remove:Dock(RIGHT)
    remove:DockMargin(0, S(8), S(8), S(8))
    remove:SetWide(S(70))
    remove:SetText("Remove")
    remove:SetFont("F4Menu.Keybinds.Button")
    remove:SetRoundness(6)
    remove:SetColor(XeninUI.Theme.Red)
    remove.DoClick = function()
        local itemId = itemType .. ":" .. itemName
        F4Menu.KeybindManager:RemoveBind(itemId)
        self:RefreshBinds()
    end
end

function KEYBINDS:OnSwitchedTo()
    self:RefreshBinds()
end

vgui.Register("F4Menu.Options.Keybinds", KEYBINDS, "Panel")
