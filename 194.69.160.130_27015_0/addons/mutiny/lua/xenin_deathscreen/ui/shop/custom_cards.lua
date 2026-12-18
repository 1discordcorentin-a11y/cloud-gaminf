-- oink.industries
-- lua source: addons/mutiny/lua/xenin_deathscreen/ui/shop/custom_cards.lua
local CC = XeninDS.CustomCards
local LocalPlayer = LocalPlayer

XeninUI:CreateFont("XeninDS.CustomCard.Title", 24)
XeninUI:CreateFont("XeninDS.CustomCard.Name", 21)
XeninUI:CreateFont("XeninDS.CustomCard.Label", 17)
XeninUI:CreateFont("XeninDS.CustomCard.Small", 15)

local PANEL = {}

local function previewRect(w, h)
    local width = w
    local height = width / 4
    if height > h then
        height = h
        width = height * 4
    end
    return (w - width) / 2, (h - height) / 2, width, height
end

local function drawBanner(mat, x, y, w, h)
    if not mat or mat:IsError() then return end
    surface.SetMaterial(mat)
    surface.SetDrawColor(255, 255, 255)
    surface.DrawTexturedRect(x, y, w, h)
end

function PANEL:Init()
    self:DockMargin(16, 16, 16, 16)

    self.TopBar = self:Add("DPanel")
    self.TopBar:Dock(TOP)
    self.TopBar:SetTall(64)
    self.TopBar:DockMargin(0, 0, 0, 10)
    self.TopBar.Paint = function(pnl, w, h)
        XeninUI:DrawRoundedBox(8, 0, 0, w, h, XeninUI.Theme.Primary)
        XeninUI:DrawShadowText("Deathcard Tokens: " .. (CC.balance or 0), "XeninDS.CustomCard.Title", 16, h / 2 - 11, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER, 1, 150)
        draw.SimpleText("Buy tokens in-game, then upload at " .. (CC.WEB_DISPLAY or "cards.mty.gg"), "XeninDS.CustomCard.Small", 16, h / 2 + 13, Color(180, 180, 180), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    self.RefreshBtn = self.TopBar:Add("XeninUI.ButtonV2")
    self.RefreshBtn:Dock(RIGHT)
    self.RefreshBtn:SetWide(120)
    self.RefreshBtn:DockMargin(8, 12, 12, 12)
    self.RefreshBtn:SetText("Refresh")
    self.RefreshBtn.DoClick = function() CC:Request() end

    self.UploadBtn = self.TopBar:Add("XeninUI.ButtonV2")
    self.UploadBtn:Dock(RIGHT)
    self.UploadBtn:SetWide(200)
    self.UploadBtn:DockMargin(8, 12, 0, 12)
    self.UploadBtn:SetText("Upload at Website")
    self.UploadBtn:SetSolidColor(XeninUI.Theme.Green)
    self.UploadBtn.DoClick = function() gui.OpenURL(CC.WEB_URL) end

    self.Scroll = self:Add("XeninUI.Scrollpanel.Wyvern")
    self.Scroll:Dock(FILL)

    self:Build()

    hook.Add("XeninDS.CC.Updated", self, function() if IsValid(self) then self:Build() end end)
    CC:Request()
end

function PANEL:OnRemove()
    hook.Remove("XeninDS.CC.Updated", self)
end

function PANEL:PostInit() self:Build() end

function PANEL:Build()
    if not IsValid(self.Scroll) then return end
    self.Scroll:Clear()

    local mine = CC.mine or {}
    if #mine == 0 then
        local empty = self.Scroll:Add("DPanel")
        empty:Dock(TOP)
        empty:SetTall(200)
        empty.Paint = function(pnl, w, h)
            XeninUI:DrawRoundedBox(8, 0, 0, w, h, XeninUI.Theme.Primary)
            draw.SimpleText("You have no custom cards yet.", "XeninDS.CustomCard.Label", w / 2, h / 2 - 14, Color(210, 210, 210), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText("Click 'Upload at Website' to spend tokens and create one.", "XeninDS.CustomCard.Small", w / 2, h / 2 + 12, Color(150, 150, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        return
    end

    for _, info in ipairs(mine) do
        self:AddTile(CC:RegisterClient(info), info)
    end
end

function PANEL:AddTile(def, info)
    local controller = LocalPlayer():XeninDeathscreen()

    local tile = self.Scroll:Add("DPanel")
    tile:Dock(TOP)
    tile:SetTall(132)
    tile:DockMargin(0, 0, 0, 10)

    local prev = tile:Add("DPanel")
    prev:Dock(LEFT)
    prev:DockMargin(12, 12, 14, 12)
    prev.PerformLayout = function(pnl, w, h)
        if IsValid(pnl.Animated) then
            local x, y, iw, ih = previewRect(w, h)
            pnl.Animated:SetPos(x, y)
            pnl.Animated:SetSize(iw, ih)
        end
    end
    prev.Paint = function(pnl, w, h)
        local x, y, iw, ih = previewRect(w, h)
        XeninUI:Mask(function()
            XeninUI:DrawRoundedBox(6, x, y, iw, ih, Color(15, 15, 15))
        end, function()
            if pnl.mat then
                drawBanner(pnl.mat, x, y, iw, ih)
            elseif not def.animated then
                draw.SimpleText("Loading…", "XeninDS.CustomCard.Small", w / 2, h / 2, Color(150, 150, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
        end)
    end

    tile.Paint = function(pnl, w, h)
        XeninUI:DrawRoundedBox(8, 0, 0, w, h, XeninUI.Theme.Primary)
        if controller:getEquipped() == def.card_id then
            XeninUI:DrawRoundedBox(8, 0, 0, 4, h, XeninUI.Theme.Green)
        end
    end
    tile.PerformLayout = function(pnl, w, h)
        if IsValid(prev) then prev:SetWide(math.Clamp(w * 0.42, 240, 400)) end
    end

    CC:Prepare(def, function(ok)
        if not ok or not IsValid(prev) then return end
        if def.animated and def.animatedSrc then
            local a = prev:Add("XeninUI.AnimatedTexture")
            a:SetMouseInputEnabled(false)
            a:SetImages(def.animatedSrc)
            a:SetTimes(def.times.normal, def.times.idle)
            a:PostInit()
            local oldPaint = a.Paint
            a.Paint = function(p, w, h)
                XeninUI:Mask(function()
                    XeninUI:DrawRoundedBox(6, 0, 0, w, h, color_white)
                end, function()
                    oldPaint(p, w, h)
                end)
            end
            prev.Animated = a
            prev:InvalidateLayout(true)
        else
            prev.mat = def.material
        end
    end)

    local right = tile:Add("DPanel")
    right:Dock(FILL)
    right:DockMargin(0, 10, 12, 10)
    right.Paint = function() end

    local btnRow = right:Add("DPanel")
    btnRow:Dock(BOTTOM)
    btnRow:SetTall(30)
    btnRow.Paint = function() end

    local textPanel = right:Add("DPanel")
    textPanel:Dock(FILL)
    textPanel:DockMargin(0, 0, 0, 8)
    textPanel.Paint = function(pnl, w, h)
        XeninUI:DrawShadowText(def.name, "XeninDS.CustomCard.Name", 2, 0, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP, 1, 150)
        local typeStr = def.animated and "Animated GIF" or "Still image"
        draw.SimpleText(typeStr, "XeninDS.CustomCard.Small", 2, 27, def.animated and XeninUI.Theme.Accent or Color(150, 180, 220), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        local sharedN = info.shared and #info.shared or 0
        local sharedStr = info.owner and ("Shared with " .. sharedN .. "/" .. CC.MAX_SHARED) or "Shared with you"
        draw.SimpleText(sharedStr, "XeninDS.CustomCard.Small", 2, 46, Color(160, 160, 160), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    end

    local function mkBtn(text, col, wide, click)
        local b = btnRow:Add("XeninUI.ButtonV2")
        b:Dock(LEFT)
        b:DockMargin(0, 0, 8, 0)
        b:SetWide(wide)
        b:SetFont("XeninDS.CustomCard.Label")
        b:SetText(text)
        if col then b:SetSolidColor(col) end
        b.DoClick = click
        return b
    end

    mkBtn("Equip", XeninUI.Theme.Green, 92, function()
        controller:equipCard(def.card_id)
        CC:Equip(def.card_id)
        XeninUI:Notify("Card equipped!", XeninUI.Theme.Green, 3)
    end)

    if info.owner then
        mkBtn("Manage people", XeninUI.Theme.Blue, 146, function()
            self:OpenShareManager(def, info)
        end)
        mkBtn("Delete", XeninUI.Theme.Red, 92, function()
            XeninUI:SimpleQuery("Delete card", "Delete \"" .. def.name .. "\"? Spent tokens are not refunded.", "Delete", function()
                CC:Delete(def.card_id)
            end, "Cancel")
        end)
    else
        mkBtn("Report", XeninUI.Theme.Red, 104, function()
            CC:Report(def.card_id)
            XeninUI:Notify("Reported to staff.", XeninUI.Theme.Red, 3)
        end)
    end

    if (LocalPlayer():IsSuperAdmin() or LocalPlayer():IsAdmin()) and not info.owner then
        mkBtn("Remove (admin)", XeninUI.Theme.Red, 150, function()
            XeninUI:SimpleQuery("Admin remove", "Remove this card for everyone?", "Remove", function()
                CC:AdminDelete(def.card_id)
                timer.Simple(0.5, function() CC:Request() end)
            end, "Cancel")
        end)
    end
end

function PANEL:OpenShareManager(def, info)
    CC._nameCache = CC._nameCache or {}

    local frame = vgui.Create("XeninUI.Frame")
    frame:SetSize(440, 460)
    frame:Center()
    local shortName = #def.name > 18 and (string.sub(def.name, 1, 18) .. "…") or def.name
    frame:SetTitle("Share \"" .. shortName .. "\"")
    frame:MakePopup()

    local function refresh()
        local cur
        for _, c in ipairs(CC.mine or {}) do if c.card_id == def.card_id then cur = c break end end
        return cur and cur.shared or {}
    end

    local searchText = ""

    local search = frame:Add("XeninUI.TextEntry")
    search:Dock(TOP)
    search:DockMargin(12, 12, 12, 0)
    search:SetTall(30)
    search:SetPlaceholder("Search players…")
    search:SetIcon(XeninUI.Materials.Search, true)
    search.textentry:SetUpdateOnType(true)

    local list = frame:Add("XeninUI.Scrollpanel.Wyvern")
    list:Dock(FILL)
    list:DockMargin(12, 8, 12, 8)

    local addBar = frame:Add("DPanel")
    addBar:Dock(BOTTOM)
    addBar:SetTall(50)
    addBar:DockMargin(12, 0, 12, 12)
    addBar.Paint = function() end

    local entry = addBar:Add("XeninUI.TextEntry")
    entry:Dock(FILL)
    entry:DockMargin(0, 6, 8, 6)
    entry:SetPlaceholder("SteamID64 (76561198...)")

    local addBtn = addBar:Add("XeninUI.ButtonV2")
    addBtn:Dock(RIGHT)
    addBtn:SetWide(90)
    addBtn:DockMargin(0, 6, 0, 6)
    addBtn:SetText("Add")
    addBtn:SetSolidColor(XeninUI.Theme.Green)

    local function rebuildList()
        list:Clear()
        local shared = refresh()

        local header = list:Add("DLabel")
        header:Dock(TOP)
        header:SetTall(26)
        header:SetText("Currently shared (" .. #shared .. "/" .. CC.MAX_SHARED .. "):")
        header:SetFont("XeninDS.CustomCard.Small")
        header:SetTextColor(color_white)

        for _, sid in ipairs(shared) do
            local row = list:Add("DPanel")
            row:Dock(TOP)
            row:SetTall(32)
            row:DockMargin(0, 4, 0, 0)

            if not IsValid(player.GetBySteamID64(sid)) and not CC._nameCache[sid] then
                steamworks.RequestPlayerInfo(sid, function(name)
                    if name and name ~= "" then CC._nameCache[sid] = name end
                end)
            end

            row.Paint = function(pnl, w, h)
                XeninUI:DrawRoundedBox(6, 0, 0, w, h, XeninUI.Theme.Navbar)
                local p = player.GetBySteamID64(sid)
                local nm = (IsValid(p) and p:Nick()) or CC._nameCache[sid] or sid
                draw.SimpleText(nm, "XeninDS.CustomCard.Small", 8, h / 2, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end

            local rem = row:Add("XeninUI.ButtonV2")
            rem:Dock(RIGHT)
            rem:SetWide(80)
            rem:DockMargin(4, 4, 4, 4)
            rem:SetFont("XeninDS.CustomCard.Small")
            rem:SetText("Remove")
            rem:SetSolidColor(XeninUI.Theme.Red)
            rem.DoClick = function() CC:ShareAction(def.card_id, "remove", sid) end
        end

        local pl = list:Add("DLabel")
        pl:Dock(TOP)
        pl:SetTall(26)
        pl:DockMargin(0, 12, 0, 0)
        pl:SetText("Quick add — online players:")
        pl:SetFont("XeninDS.CustomCard.Small")
        pl:SetTextColor(color_white)

        local sharedSet = {}
        for _, s in ipairs(shared) do sharedSet[s] = true end

        local players = {}
        for _, p in ipairs(player.GetAll()) do
            if not IsValid(p) then continue end
            local sid = p:SteamID64()
            if sid == def.owner or sharedSet[sid] then continue end
            if searchText ~= "" and not (string.find(string.lower(p:Nick()), searchText, 1, true) or string.find(sid, searchText, 1, true)) then continue end
            players[#players + 1] = p
        end
        table.sort(players, function(a, b) return string.lower(a:Nick()) < string.lower(b:Nick()) end)

        if #players == 0 then
            local none = list:Add("DLabel")
            none:Dock(TOP)
            none:SetTall(28)
            none:DockMargin(0, 4, 0, 0)
            none:SetText(searchText ~= "" and "No players match your search." or "No other players online.")
            none:SetFont("XeninDS.CustomCard.Small")
            none:SetTextColor(Color(150, 150, 150))
        end

        for _, p in ipairs(players) do
            local sid = p:SteamID64()
            local row = list:Add("DButton")
            row:Dock(TOP)
            row:SetTall(30)
            row:DockMargin(0, 4, 0, 0)
            row:SetText("")
            row.Paint = function(pnl, w, h)
                XeninUI:DrawRoundedBox(6, 0, 0, w, h, pnl:IsHovered() and XeninUI.Theme.Accent or XeninUI.Theme.Navbar)
                draw.SimpleText(p:Nick(), "XeninDS.CustomCard.Small", 8, h / 2, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end
            row.DoClick = function()
                if #refresh() >= CC.MAX_SHARED then XeninUI:Notify("Limit of " .. CC.MAX_SHARED .. " reached.", XeninUI.Theme.Red, 3) return end
                CC:ShareAction(def.card_id, "add", sid)
                XeninUI:Notify("Sharing card with " .. p:Nick() .. "…", XeninUI.Theme.Green, 3)
            end
        end
    end

    local function doSearch()
        searchText = string.lower(string.Trim(search.textentry:GetValue() or ""))
        XeninUI:Debounce("XeninDS.CC.PlayerSearch", 0.2, function()
            if IsValid(frame) then rebuildList() end
        end)
    end
    search.textentry.OnValueChange = doSearch
    search.OnValueChange = doSearch

    local function doAdd()
        local sid = string.Trim(entry:GetText())
        if sid == "" then return end
        if not CC:IsValidSID(sid) then XeninUI:Notify("Enter a valid SteamID64.", XeninUI.Theme.Red, 3) return end
        if #refresh() >= CC.MAX_SHARED then XeninUI:Notify("Limit of " .. CC.MAX_SHARED .. " reached.", XeninUI.Theme.Red, 3) return end
        CC:ShareAction(def.card_id, "add", sid)
        XeninUI:Notify("Sharing card with player…", XeninUI.Theme.Green, 3)
        entry:SetText("")
    end
    addBtn.DoClick = doAdd
    entry.OnValueChange = doAdd

    rebuildList()
    hook.Add("XeninDS.CC.Updated", frame, function() if IsValid(frame) then rebuildList() end end)
    frame.OnRemove = function() hook.Remove("XeninDS.CC.Updated", frame) end
end

vgui.Register("XeninDS.Shop.CustomCards", PANEL, "Panel")

