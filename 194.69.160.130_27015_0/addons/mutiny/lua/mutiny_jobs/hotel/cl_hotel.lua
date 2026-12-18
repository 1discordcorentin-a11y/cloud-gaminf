-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/hotel/cl_hotel.lua
local EntMeta = FindMetaTable("Entity")
local EntGetPos = EntMeta.GetPos
local IsValid = IsValid
local LocalPlayer = LocalPlayer
local pairs = pairs
local ipairs = ipairs
local ScrW, ScrH = ScrW, ScrH

local fontsReady = false

local function EnsureFonts()
    if fontsReady then return end
    fontsReady = true
    XeninUI:CreateFont("Hotel.Title", 28)
    XeninUI:CreateFont("Hotel.Subtitle", 20)
    XeninUI:CreateFont("Hotel.Room", 18)
    XeninUI:CreateFont("Hotel.Info", 16)
    XeninUI:CreateFont("Hotel.Label", 14)
    XeninUI:CreateFont("Hotel.Button", 16)
    XeninUI:CreateFont("Hotel.Price", 22)
end

local HotelRooms = {}
local HotelRentals = {}
local SelectedRoom = nil
local SelectedPlayer = nil

net.Receive("OpenHotelManagerUI", function()
    if IsValid(HotelFrame) then HotelFrame:Remove() end

    net.Start("OpenHotelManagerUI")
    net.SendToServer()
end)

net.Receive("HotelSendRoomData", function()
    EnsureFonts()
    HotelRooms = net.ReadTable()
    HotelRentals = net.ReadTable()

    if IsValid(HotelFrame) then HotelFrame:Remove() end

    HotelFrame = vgui.Create("XeninUI.Frame")
    HotelFrame:SetSize(ScrW() * 0.75, ScrH() * 0.8)
    HotelFrame:Center()
    HotelFrame:SetTitle("Hotel Management System")
    HotelFrame:MakePopup()

    local sidebar = HotelFrame:Add("XeninUI.SidebarV2")
    sidebar:Dock(LEFT)
    sidebar:SetBody(HotelFrame)
    sidebar:SetWide(200)

    HotelFrame.RoomsPanel = CreateRoomsPanel(HotelFrame)
    HotelFrame.TenantsPanel = CreateTenantsPanel(HotelFrame)
    HotelFrame.ControlsPanel = CreateControlsPanel(HotelFrame)

    sidebar:CreatePanel("Room Status", "View all rooms", HotelFrame.RoomsPanel, "dhGTf20")
    sidebar:CreatePanel("Tenants", "Manage tenants", HotelFrame.TenantsPanel, "rFFulJK")
    sidebar:CreatePanel("Rent Control", "Send rent requests", HotelFrame.ControlsPanel, "PFRyItg")

    sidebar:SetActive(1)

    UpdateRoomsList()
    UpdateControlsRooms()
    UpdateControlsPlayers()
    UpdateTenantsList()
end)

function CreateRoomsPanel(parent)
    local panel = vgui.Create("XeninUI.Panel", parent)

    local title = panel:Add("DLabel")
    title:SetText("Room Status Overview")
    title:SetFont("Hotel.Title")
    title:SetTextColor(Color(220, 220, 220))
    title:Dock(TOP)
    title:DockMargin(20, 20, 20, 10)
    title:SetTall(35)

    local infoBar = panel:Add("XeninUI.Panel")
    infoBar:Dock(TOP)
    infoBar:SetTall(60)
    infoBar:DockMargin(20, 10, 20, 10)
    infoBar.Paint = function(s, w, h)
        XeninUI:DrawRoundedBox(8, 0, 0, w, h, XeninUI.Theme.Navbar)

        local occupied = 0
        local available = 0
        local totalRevenue = 0

        for roomID, room in pairs(HotelRooms) do
            if HotelRentals[roomID] then
                occupied = occupied + 1
                totalRevenue = totalRevenue + (HotelRentals[roomID].price or 0)
            else
                available = available + 1
            end
        end

        draw.SimpleText("Available: " .. available, "Hotel.Info", 20, h/2, Color(100, 255, 100), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText("Occupied: " .. occupied, "Hotel.Info", w/2, h/2, Color(255, 165, 0), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText("Revenue/10min: " .. DarkRP.formatMoney(totalRevenue), "Hotel.Info", w - 20, h/2, Color(100, 200, 255), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end

    panel.RoomsScroll = panel:Add("XeninUI.Scrollpanel.Wyvern")
    panel.RoomsScroll:Dock(FILL)
    panel.RoomsScroll:DockMargin(20, 10, 20, 20)

    panel.UpdateRooms = function()
        UpdateRoomsList()
    end

    return panel
end

function UpdateRoomsList()
    if !IsValid(HotelFrame) then return end
    local panel = HotelFrame.RoomsPanel
    if !panel or !IsValid(panel.RoomsScroll) then return end

    panel.RoomsScroll:Clear()

    local sorted = {}
    for roomID, room in pairs(HotelRooms) do
        table.insert(sorted, {id = roomID, room = room})
    end
    table.sort(sorted, function(a, b) return a.room.Name < b.room.Name end)

    for _, data in ipairs(sorted) do
        local roomID = data.id
        local room = data.room
        local isOccupied = HotelRentals[roomID] != nil

        local roomCard = panel.RoomsScroll:Add("XeninUI.Panel")
        roomCard:Dock(TOP)
        roomCard:DockMargin(0, 0, 8, 10)
        roomCard:SetTall(100)

        roomCard.Paint = function(s, w, h)
            local bgColor = isOccupied and Color(60, 30, 30) or Color(30, 60, 30)
            XeninUI:DrawRoundedBox(8, 0, 0, w, h, bgColor)

            if s:IsHovered() then
                XeninUI:DrawRoundedBox(8, 1, 1, w-2, h-2, ColorAlpha(XeninUI.Theme.Accent, 20))
            end

            local statusColor = isOccupied and Color(255, 100, 100) or Color(100, 255, 100)
            surface.SetDrawColor(statusColor)
            surface.DrawRect(0, 0, 8, h)
        end

        local roomName = roomCard:Add("DLabel")
        roomName:SetText(room.Name)
        roomName:SetFont("Hotel.Room")
        roomName:SetTextColor(Color(220, 220, 220))
        roomName:SetPos(20, 10)
        roomName:SizeToContents()

        local priceLabel = roomCard:Add("DLabel")
        priceLabel:SetText("Base Price: " .. DarkRP.formatMoney(room.Price))
        priceLabel:SetFont("Hotel.Info")
        priceLabel:SetTextColor(Color(180, 180, 180))
        priceLabel:SetPos(20, 35)
        priceLabel:SizeToContents()

        if isOccupied then
            local rental = HotelRentals[roomID]
            local tenant = player.GetBySteamID(rental.tenant)
            local tenantName = IsValid(tenant) and tenant:Nick() or "Unknown"

            local tenantLabel = roomCard:Add("DLabel")
            tenantLabel:SetText("Tenant: " .. tenantName)
            tenantLabel:SetFont("Hotel.Info")
            tenantLabel:SetTextColor(Color(255, 165, 0))
            tenantLabel:SetPos(20, 55)
            tenantLabel:SizeToContents()

            local rentLabel = roomCard:Add("DLabel")
            rentLabel:SetText("Rent: " .. DarkRP.formatMoney(rental.price) .. "/10min")
            rentLabel:SetFont("Hotel.Info")
            rentLabel:SetTextColor(Color(100, 255, 100))
            rentLabel:SetPos(20, 75)
            rentLabel:SizeToContents()
        else
            local availLabel = roomCard:Add("DLabel")
            availLabel:SetText("AVAILABLE")
            availLabel:SetFont("Hotel.Info")
            availLabel:SetTextColor(Color(100, 255, 100))
            availLabel:SetPos(20, 55)
            availLabel:SizeToContents()
        end
    end

    if table.Count(HotelRooms) == 0 then
        local noRooms = panel.RoomsScroll:Add("XeninUI.Panel")
        noRooms:Dock(TOP)
        noRooms:SetTall(100)
        noRooms.Paint = function(s, w, h)
            draw.SimpleText("No rooms configured", "Hotel.Subtitle", w/2, h/2, Color(150, 150, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end
end

function CreateControlsPanel(parent)
    local panel = vgui.Create("XeninUI.Panel", parent)

    local title = panel:Add("DLabel")
    title:SetText("Send Rental Request")
    title:SetFont("Hotel.Title")
    title:SetTextColor(Color(220, 220, 220))
    title:Dock(TOP)
    title:DockMargin(20, 20, 20, 10)
    title:SetTall(35)

    local scrollPanel = panel:Add("XeninUI.Scrollpanel.Wyvern")
    scrollPanel:Dock(FILL)
    scrollPanel:DockMargin(20, 10, 20, 20)

    local selectionContainer = scrollPanel:Add("Panel")
    selectionContainer:Dock(TOP)
    selectionContainer:SetTall(300)
    selectionContainer:DockMargin(0, 0, 16, 10)

    local roomsContainer = selectionContainer:Add("XeninUI.Panel")
    roomsContainer:Dock(LEFT)
    roomsContainer:SetWide((selectionContainer:GetWide() / 2) - 5)
    roomsContainer.Paint = function(s, w, h)
        XeninUI:DrawRoundedBox(8, 0, 0, w, h, XeninUI.Theme.Navbar)
    end

    local roomsTitle = roomsContainer:Add("DLabel")
    roomsTitle:SetText("Available Rooms")
    roomsTitle:SetFont("Hotel.Subtitle")
    roomsTitle:SetTextColor(Color(220, 220, 220))
    roomsTitle:Dock(TOP)
    roomsTitle:DockMargin(16, 16, 16, 8)
    roomsTitle:SetTall(25)

    panel.RoomsScroll = roomsContainer:Add("XeninUI.Scrollpanel.Wyvern")
    panel.RoomsScroll:Dock(FILL)
    panel.RoomsScroll:DockMargin(12, 8, 12, 12)

    local playersContainer = selectionContainer:Add("XeninUI.Panel")
    playersContainer:Dock(RIGHT)
    playersContainer:SetWide((selectionContainer:GetWide() / 2) - 5)
    playersContainer.Paint = function(s, w, h)
        XeninUI:DrawRoundedBox(8, 0, 0, w, h, XeninUI.Theme.Navbar)
    end

    local playersTitle = playersContainer:Add("DLabel")
    playersTitle:SetText("Nearby Players")
    playersTitle:SetFont("Hotel.Subtitle")
    playersTitle:SetTextColor(Color(220, 220, 220))
    playersTitle:Dock(TOP)
    playersTitle:DockMargin(16, 16, 16, 8)
    playersTitle:SetTall(25)

    panel.PlayersScroll = playersContainer:Add("XeninUI.Scrollpanel.Wyvern")
    panel.PlayersScroll:Dock(FILL)
    panel.PlayersScroll:DockMargin(12, 8, 12, 12)

    selectionContainer.PerformLayout = function(s)
        local w = s:GetWide()
        roomsContainer:SetWide((w / 2) - 5)
        playersContainer:SetWide((w / 2) - 5)
    end

    local controlsContainer = scrollPanel:Add("XeninUI.Panel")
    controlsContainer:Dock(TOP)
    controlsContainer:SetTall(200)
    controlsContainer:DockMargin(0, 0, 16, 10)
    controlsContainer.Paint = function(s, w, h)
        XeninUI:DrawRoundedBox(8, 0, 0, w, h, XeninUI.Theme.Navbar)
    end

    panel.SelectedInfo = controlsContainer:Add("XeninUI.Panel")
    panel.SelectedInfo:Dock(TOP)
    panel.SelectedInfo:SetTall(50)
    panel.SelectedInfo:DockMargin(16, 16, 16, 8)
    panel.SelectedInfo.Paint = function(s, w, h)
        XeninUI:DrawRoundedBox(6, 0, 0, w, h, XeninUI.Theme.Background)

        local roomText = "No room selected"
        local playerText = "No player selected"

        if SelectedRoom and HotelRooms[SelectedRoom] then
            roomText = HotelRooms[SelectedRoom].Name
        end

        if IsValid(SelectedPlayer) then
            playerText = SelectedPlayer:Nick()
        end

        draw.SimpleText(roomText, "Hotel.Info", 20, h/2, SelectedRoom and Color(100, 255, 100) or Color(150, 150, 150), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(playerText, "Hotel.Info", w - 20, h/2, SelectedPlayer and Color(100, 255, 100) or Color(150, 150, 150), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end

    local priceLabel = controlsContainer:Add("DLabel")
    priceLabel:SetText("Rental Price (per 10 minutes):")
    priceLabel:SetFont("Hotel.Info")
    priceLabel:SetTextColor(Color(200, 200, 200))
    priceLabel:Dock(TOP)
    priceLabel:DockMargin(16, 8, 16, 4)
    priceLabel:SetTall(20)

    panel.PriceEntry = controlsContainer:Add("XeninUI.TextEntry")
    panel.PriceEntry:Dock(TOP)
    panel.PriceEntry:DockMargin(16, 0, 16, 12)
    panel.PriceEntry:SetTall(36)
    panel.PriceEntry:SetFont("Hotel.Price")
    panel.PriceEntry:SetPlaceholder(DarkRP.formatMoney(100) .. " - " .. DarkRP.formatMoney(1000000))
    panel.PriceEntry.textentry:SetNumeric(true)

    local sendButton = controlsContainer:Add("XeninUI.ButtonV2")
    sendButton:Dock(TOP)
    sendButton:DockMargin(16, 0, 16, 20)
    sendButton:SetTall(44)
    sendButton:SetText("Send Rental Request")
    sendButton:SetFont("Hotel.Button")
    sendButton:SetRoundness(6)
    sendButton:SetSolidColor(XeninUI.Theme.Green)
    sendButton:SetHoverColor(Color(39, 174, 96))
    sendButton.DoClick = function()
        SendRentalRequest()
    end

    return panel
end

function UpdateControlsRooms()
    if !IsValid(HotelFrame) then return end
    local panel = HotelFrame.ControlsPanel
    if !panel or !IsValid(panel.RoomsScroll) then return end

    panel.RoomsScroll:Clear()

    local hasAvailable = false
    for roomID, room in pairs(HotelRooms) do
        if not HotelRentals[roomID] then
            hasAvailable = true

            local roomCard = panel.RoomsScroll:Add("XeninUI.Panel")
            roomCard:Dock(TOP)
            roomCard:DockMargin(0, 0, 8, 8)
            roomCard:SetTall(70)
            roomCard.Paint = function(s, w, h)
                local bgColor = XeninUI.Theme.Background
                if SelectedRoom == roomID then
                    bgColor = ColorAlpha(XeninUI.Theme.Green, 40)
                end
                XeninUI:DrawRoundedBox(6, 0, 0, w, h, bgColor)

                if s:IsHovered() then
                    XeninUI:DrawRoundedBox(6, 1, 1, w-2, h-2, ColorAlpha(XeninUI.Theme.Accent, 20))
                end
            end

            local nameLabel = roomCard:Add("DLabel")
            nameLabel:SetText(room.Name)
            nameLabel:SetFont("Hotel.Info")
            nameLabel:SetTextColor(Color(220, 220, 220))
            nameLabel:SetPos(12, 15)
            nameLabel:SizeToContents()

            local priceLabel = roomCard:Add("DLabel")
            priceLabel:SetText("Base: " .. DarkRP.formatMoney(room.Price))
            priceLabel:SetFont("Hotel.Label")
            priceLabel:SetTextColor(Color(150, 150, 150))
            priceLabel:SetPos(12, 38)
            priceLabel:SizeToContents()

            roomCard.DoClick = function()
                SelectedRoom = roomID
                if IsValid(panel.SelectedInfo) then
                    panel.SelectedInfo:InvalidateLayout()
                end
                surface.PlaySound("ui/buttonclick.wav")
            end

            local btn = roomCard:Add("DButton")
            btn:Dock(FILL)
            btn:SetText("")
            btn.Paint = function() end
            btn.DoClick = roomCard.DoClick
        end
    end

    if not hasAvailable then
        local noRooms = panel.RoomsScroll:Add("XeninUI.Panel")
        noRooms:Dock(TOP)
        noRooms:SetTall(100)
        noRooms.Paint = function(s, w, h)
            draw.SimpleText("No available rooms", "Hotel.Label", w/2, h/2, Color(150, 150, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end
end

function UpdateControlsPlayers()
    if !IsValid(HotelFrame) then return end
    local panel = HotelFrame.ControlsPanel
    if !panel or !IsValid(panel.PlayersScroll) then return end

    panel.PlayersScroll:Clear()

    local hasPlayers = false
    for _, ply in pairs(player.GetAll()) do
        if ply ~= LocalPlayer() and EntGetPos(LocalPlayer()):Distance(EntGetPos(ply)) <= 600 then
            local hasRoom = false
            for _, rental in pairs(HotelRentals) do
                if rental.tenant == ply:SteamID() then
                    hasRoom = true
                    break
                end
            end

            if not hasRoom then
                hasPlayers = true

                local playerCard = panel.PlayersScroll:Add("XeninUI.Panel")
                playerCard:Dock(TOP)
                playerCard:DockMargin(0, 0, 8, 8)
                playerCard:SetTall(70)
                playerCard.Paint = function(s, w, h)
                    local bgColor = XeninUI.Theme.Background
                    if SelectedPlayer == ply then
                        bgColor = ColorAlpha(XeninUI.Theme.Green, 40)
                    end
                    XeninUI:DrawRoundedBox(6, 0, 0, w, h, bgColor)

                    if s:IsHovered() then
                        XeninUI:DrawRoundedBox(6, 1, 1, w-2, h-2, ColorAlpha(XeninUI.Theme.Accent, 20))
                    end
                end

                local avatar = playerCard:Add("XeninUI.Avatar")
                avatar:SetPos(8, 11)
                avatar:SetSize(48, 48)
                avatar:SetVertices(90)
                avatar:SetPlayer(ply, 64)

                local nameLabel = playerCard:Add("DLabel")
                nameLabel:SetText(ply:Nick())
                nameLabel:SetFont("Hotel.Info")
                nameLabel:SetTextColor(Color(220, 220, 220))
                nameLabel:SetPos(68, 15)
                nameLabel:SizeToContents()

                local distLabel = playerCard:Add("DLabel")
                distLabel:SetText(math.Round(EntGetPos(LocalPlayer()):Distance(EntGetPos(ply))) .. " units")
                distLabel:SetFont("Hotel.Label")
                distLabel:SetTextColor(Color(150, 150, 150))
                distLabel:SetPos(68, 38)
                distLabel:SizeToContents()

                playerCard.DoClick = function()
                    SelectedPlayer = ply
                    if IsValid(panel.SelectedInfo) then
                        panel.SelectedInfo:InvalidateLayout()
                    end
                    surface.PlaySound("ui/buttonclick.wav")
                end

                local btn = playerCard:Add("DButton")
                btn:Dock(FILL)
                btn:SetText("")
                btn.Paint = function() end
                btn.DoClick = playerCard.DoClick
            end
        end
    end

    if not hasPlayers then
        local noPlayers = panel.PlayersScroll:Add("XeninUI.Panel")
        noPlayers:Dock(TOP)
        noPlayers:SetTall(100)
        noPlayers.Paint = function(s, w, h)
            draw.SimpleText("No eligible players nearby", "Hotel.Label", w/2, h/2, Color(150, 150, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end
end

function CreateTenantsPanel(parent)
    local panel = vgui.Create("XeninUI.Panel", parent)

    local title = panel:Add("DLabel")
    title:SetText("Current Tenants")
    title:SetFont("Hotel.Title")
    title:SetTextColor(Color(220, 220, 220))
    title:Dock(TOP)
    title:DockMargin(20, 20, 20, 10)
    title:SetTall(35)

    panel.TenantsScroll = panel:Add("XeninUI.Scrollpanel.Wyvern")
    panel.TenantsScroll:Dock(FILL)
    panel.TenantsScroll:DockMargin(20, 10, 20, 20)

    panel.UpdateTenants = function()
        UpdateTenantsList()
    end

    return panel
end

function UpdateTenantsList()
    if !IsValid(HotelFrame) then return end
    local panel = HotelFrame.TenantsPanel
    if !panel or !IsValid(panel.TenantsScroll) then return end

    panel.TenantsScroll:Clear()

    for roomID, rental in pairs(HotelRentals) do
        local room = HotelRooms[roomID]
        if room then
            local tenantCard = panel.TenantsScroll:Add("XeninUI.Panel")
            tenantCard:Dock(TOP)
            tenantCard:DockMargin(0, 0, 8, 10)
            tenantCard:SetTall(90)
            tenantCard.Paint = function(s, w, h)
                XeninUI:DrawRoundedBox(8, 0, 0, w, h, XeninUI.Theme.Navbar)

                surface.SetDrawColor(Color(100, 255, 100))
                surface.DrawRect(0, 0, 8, h)
            end

            local tenant = player.GetBySteamID(rental.tenant)

            local avatar = tenantCard:Add("XeninUI.Avatar")
            avatar:SetPos(16, 11)
            avatar:SetSize(68, 68)
            avatar:SetVertices(90)
            if IsValid(tenant) then
                avatar:SetPlayer(tenant, 128)
            else
                avatar.avatar:SetSteamID(rental.tenant, 128)
            end

            local roomLabel = tenantCard:Add("DLabel")
            roomLabel:SetText(room.Name)
            roomLabel:SetFont("Hotel.Room")
            roomLabel:SetTextColor(Color(220, 220, 220))
            roomLabel:SetPos(100, 12)
            roomLabel:SizeToContents()

            local tenantName = IsValid(tenant) and tenant:Nick() or "Offline"
            local tenantLabel = tenantCard:Add("DLabel")
            tenantLabel:SetText(tenantName)
            tenantLabel:SetFont("Hotel.Info")
            tenantLabel:SetTextColor(Color(180, 180, 180))
            tenantLabel:SetPos(100, 36)
            tenantLabel:SizeToContents()

            local rentLabel = tenantCard:Add("DLabel")
            rentLabel:SetText(DarkRP.formatMoney(rental.price) .. " per 10 minutes")
            rentLabel:SetFont("Hotel.Info")
            rentLabel:SetTextColor(Color(100, 255, 100))
            rentLabel:SetPos(100, 58)
            rentLabel:SizeToContents()

            local timeRented = os.time() - rental.startTime
            local hoursRented = math.floor(timeRented / 3600)
            local minutesRented = math.floor((timeRented % 3600) / 60)

            local durationLabel = tenantCard:Add("DLabel")
            durationLabel:SetText(hoursRented .. "h " .. minutesRented .. "m")
            durationLabel:SetFont("Hotel.Info")
            durationLabel:SetTextColor(Color(150, 150, 150))

            tenantCard.PerformLayout = function(s, w, h)
                durationLabel:SetPos(w - 100, 36)
                durationLabel:SizeToContents()
            end
        end
    end

    if table.Count(HotelRentals) == 0 then
        local noTenants = panel.TenantsScroll:Add("XeninUI.Panel")
        noTenants:Dock(TOP)
        noTenants:SetTall(100)
        noTenants.Paint = function(s, w, h)
            draw.SimpleText("No current tenants", "Hotel.Subtitle", w/2, h/2, Color(150, 150, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end
end

function SendRentalRequest()
    if not SelectedRoom then
        XeninUI:Notify("Please select a room!", NOTIFY_ERROR, 4, XeninUI.Theme.Red)
        return
    end
    if not IsValid(SelectedPlayer) then
        XeninUI:Notify("Please select a player!", NOTIFY_ERROR, 4, XeninUI.Theme.Red)
        return
    end
    if HotelRentals[SelectedRoom] then
        XeninUI:Notify("This room is already occupied!", NOTIFY_ERROR, 4, XeninUI.Theme.Red)
        return
    end

    local panel = HotelFrame.ControlsPanel
    if !panel or !IsValid(panel.PriceEntry) then return end

    local price = tonumber(panel.PriceEntry:GetText())
    if not price or price < 100 or price > 1000000 then
        XeninUI:Notify("Price must be between " .. DarkRP.formatMoney(100) .. " and " .. DarkRP.formatMoney(1000000) .. "!", NOTIFY_ERROR, 4, XeninUI.Theme.Red)
        return
    end

    net.Start("HotelSendRentalRequest")
    net.WritePlayer(SelectedPlayer)
    net.WriteInt(SelectedRoom, 8)
    net.WriteInt(price, 32)
    net.SendToServer()

    panel.PriceEntry:SetText("")
    SelectedRoom = nil
    SelectedPlayer = nil
    UpdateControlsRooms()
    UpdateControlsPlayers()
    if IsValid(panel.SelectedInfo) then
        panel.SelectedInfo:InvalidateLayout()
    end
end

net.Receive("HotelUpdateRoomStatus", function()
    HotelRentals = net.ReadTable()
    UpdateRoomsList()
    UpdateControlsRooms()
    UpdateControlsPlayers()
    UpdateTenantsList()
end)

net.Receive("HotelRentalRequestReceived", function()
    EnsureFonts()
    local roomName = net.ReadString()
    local price = net.ReadInt(32)
    local ownerName = net.ReadString()

    local popup = vgui.Create("XeninUI.Frame")
    popup:SetSize(450, 400)
    popup:SetTitle("Hotel Rental Offer")
    popup:Center()
    popup:MakePopup()

    local container = popup:Add("XeninUI.Panel")
    container:Dock(FILL)
    container:DockMargin(20, 20, 20, 20)

    local contentPanel = container:Add("XeninUI.Panel")
    contentPanel:Dock(FILL)
    contentPanel:DockMargin(0, 0, 0, 60)
    contentPanel.Paint = function(s, w, h)
        XeninUI:DrawRoundedBox(8, 0, 0, w, h, XeninUI.Theme.Navbar)

        draw.SimpleText(ownerName .. " offers you:", "Hotel.Info", w/2, 30, Color(220, 220, 220), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText(roomName, "Hotel.Room", w/2, 60, Color(100, 200, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        local boxWidth = w - 60
        local boxHeight = 80
        local boxX = (w - boxWidth) / 2
        local boxY = 100

        XeninUI:DrawRoundedBox(6, boxX, boxY, boxWidth, boxHeight, XeninUI.Theme.Background)
        draw.SimpleText(DarkRP.formatMoney(price), "Hotel.Price", w/2, boxY + 30, Color(100, 255, 100), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText("per 10 minutes", "Hotel.Label", w/2, boxY + 55, Color(150, 150, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    local buttonContainer = container:Add("Panel")
    buttonContainer:Dock(BOTTOM)
    buttonContainer:SetTall(45)

    local acceptBtn = buttonContainer:Add("XeninUI.ButtonV2")
    acceptBtn:Dock(LEFT)
    acceptBtn:SetWide(180)
    acceptBtn:DockMargin(0, 0, 10, 0)
    acceptBtn:SetText("Accept")
    acceptBtn:SetFont("Hotel.Button")
    acceptBtn:SetRoundness(6)
    acceptBtn:SetSolidColor(XeninUI.Theme.Green)
    acceptBtn:SetHoverColor(Color(39, 174, 96))
    acceptBtn.DoClick = function()
        net.Start("HotelRentalRequestResponse")
        net.WriteBool(true)
        net.SendToServer()
        popup:Remove()
    end

    local declineBtn = buttonContainer:Add("XeninUI.ButtonV2")
    declineBtn:Dock(RIGHT)
    declineBtn:SetWide(180)
    declineBtn:SetText("Decline")
    declineBtn:SetFont("Hotel.Button")
    declineBtn:SetRoundness(6)
    declineBtn:SetSolidColor(XeninUI.Theme.Red)
    declineBtn:SetHoverColor(Color(231, 76, 60))
    declineBtn.DoClick = function()
        net.Start("HotelRentalRequestResponse")
        net.WriteBool(false)
        net.SendToServer()
        popup:Remove()
    end

    timer.Simple(60, function()
        if IsValid(popup) then
            popup:Remove()
        end
    end)
end)

net.Receive("HotelTenantEndRental", function()
    EnsureFonts()
    local roomName = net.ReadString()

    local popup = vgui.Create("XeninUI.Frame")
    popup:SetSize(500, 380)
    popup:SetTitle("End Hotel Rental")
    popup:Center()
    popup:MakePopup()

    local container = popup:Add("XeninUI.Panel")
    container:Dock(FILL)
    container:DockMargin(20, 20, 20, 20)

    local contentPanel = container:Add("XeninUI.Panel")
    contentPanel:Dock(FILL)
    contentPanel:DockMargin(0, 0, 0, 60)
    contentPanel.Paint = function(s, w, h)
        XeninUI:DrawRoundedBox(8, 0, 0, w, h, XeninUI.Theme.Navbar)

        draw.SimpleText("End rental of " .. roomName .. "?", "Hotel.Room", w/2, 30, Color(220, 220, 220), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        surface.SetDrawColor(255, 100, 100, 100)
        surface.DrawRect(20, 60, w - 40, 2)

        draw.SimpleText("WARNING", "Hotel.Subtitle", w/2, 85, Color(255, 100, 100), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        draw.SimpleText("This action will:", "Hotel.Info", w/2, 115, Color(200, 200, 200), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText("Delete ALL your props and entities", "Hotel.Label", w/2, 140, Color(255, 150, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText("Remove your door access", "Hotel.Label", w/2, 160, Color(255, 150, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText("Respawn you at spawn", "Hotel.Label", w/2, 180, Color(255, 150, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        surface.SetDrawColor(255, 100, 100, 100)
        surface.DrawRect(20, 210, w - 40, 2)

        draw.SimpleText("This action cannot be undone!", "Hotel.Info", w/2, 235, Color(255, 100, 100), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    local buttonContainer = container:Add("Panel")
    buttonContainer:Dock(BOTTOM)
    buttonContainer:SetTall(45)

    local confirmBtn = buttonContainer:Add("XeninUI.ButtonV2")
    confirmBtn:Dock(LEFT)
    confirmBtn:SetWide(200)
    confirmBtn:DockMargin(0, 0, 10, 0)
    confirmBtn:SetText("Yes, End Rental")
    confirmBtn:SetFont("Hotel.Button")
    confirmBtn:SetRoundness(6)
    confirmBtn:SetSolidColor(XeninUI.Theme.Red)
    confirmBtn:SetHoverColor(Color(200, 50, 50))
    confirmBtn.DoClick = function()
        net.Start("HotelTenantConfirmEndRental")
        net.SendToServer()
        popup:Remove()
    end

    local cancelBtn = buttonContainer:Add("XeninUI.ButtonV2")
    cancelBtn:Dock(RIGHT)
    cancelBtn:SetWide(200)
    cancelBtn:SetText("Cancel")
    cancelBtn:SetFont("Hotel.Button")
    cancelBtn:SetRoundness(6)
    cancelBtn:SetSolidColor(XeninUI.Theme.Primary)
    cancelBtn:SetHoverColor(Color(100, 100, 100))
    cancelBtn.DoClick = function()
        popup:Remove()
    end
end)

net.Receive("HotelRentWarning", function()
    EnsureFonts()
    local roomName = net.ReadString()
    local price = net.ReadInt(32)

    local popup = vgui.Create("XeninUI.Frame")
    popup:SetSize(500, 320)
    popup:SetTitle("RENT WARNING")
    popup:Center()
    popup:MakePopup()

    local container = popup:Add("XeninUI.Panel")
    container:Dock(FILL)
    container:DockMargin(20, 20, 20, 20)
    container.Paint = function(s, w, h)
        XeninUI:DrawRoundedBox(8, 0, 0, w, h, XeninUI.Theme.Navbar)

        surface.SetDrawColor(255, 100, 100)
        surface.DrawRect(0, 0, w, 5)

        draw.SimpleText("PAYMENT FAILED", "Hotel.Subtitle", w/2, 30, Color(255, 100, 100), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        surface.SetDrawColor(255, 100, 100, 100)
        surface.DrawRect(20, 55, w - 40, 2)

        draw.SimpleText("You failed to pay rent for:", "Hotel.Info", w/2, 80, Color(220, 220, 220), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText(roomName, "Hotel.Room", w/2, 105, Color(100, 200, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        XeninUI:DrawRoundedBox(6, w/2 - 100, 135, 200, 45, XeninUI.Theme.Background)
        draw.SimpleText("Amount Due: " .. DarkRP.formatMoney(price), "Hotel.Info", w/2, 157, Color(255, 100, 100), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        surface.SetDrawColor(255, 165, 0, 100)
        surface.DrawRect(20, 195, w - 40, 2)

        draw.SimpleText("You have 10 minutes to get the money", "Hotel.Info", w/2, 215, Color(255, 165, 0), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText("or you will be EVICTED!", "Hotel.Subtitle", w/2, 240, Color(255, 100, 100), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    local okButton = container:Add("XeninUI.ButtonV2")
    okButton:Dock(BOTTOM)
    okButton:SetTall(40)
    okButton:DockMargin(container:GetWide()/4, 10, container:GetWide()/4, 0)
    okButton:SetText("I Understand")
    okButton:SetFont("Hotel.Button")
    okButton:SetRoundness(6)
    okButton:SetSolidColor(XeninUI.Theme.Red)
    okButton:SetHoverColor(Color(200, 50, 50))
    okButton.DoClick = function()
        popup:Remove()
    end

    surface.PlaySound("buttons/button10.wav")

    timer.Simple(30, function()
        if IsValid(popup) then
            popup:Remove()
        end
    end)
end)

