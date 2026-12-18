-- oink.industries
-- lua source: addons/mutiny/lua/titlestore_core/dermas/cl_storeui.lua
local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local EntGetAngles = EntMeta.GetAngles
local EntAlive = EntMeta.Alive
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer

local function canAfford(amount,ply)
    local afford
    if TitleStore.Config.Basewars then
        afford = (ply:GetMoney() >= amount)
    else
        afford = ply:canAfford(amount)
    end
    return afford
end

net.Receive("ts_derma", function()
    local CurrentTitle = nil
    local CurrentAnim = nil
    local CurrentTitleP = 0
    local CurrentAnimP = 0
    local CurrentPrice = 0
    local CurrentRainbow = 0
    local CurrentSpin = 0
    local CurrentFontP = 0
    local borderColor = Color(24, 65, 100, 255)
    local white = Color(255, 255, 255)
    local green = Color(100, 200, 100)
    local red = Color(200, 100, 100)
    local bgColor = Color(0, 0, 0, 252)
    local black = Color(0,0,0)

    local frame = vgui.Create("DFrame")
    frame:SetSize(ScrW() * 0.65, ScrH() * 0.65)
    frame:SetTitle("")
    frame:SetVisible(true)
    frame:ShowCloseButton(false)
    frame:MakePopup()
    frame:Center()

    frame.Paint = function(self, w, h)
        draw.RoundedBox(0, 0, 0, w, h, bgColor)
        TitleStore.Core.BlurFunc(frame, 1)
        draw.RoundedBox(0, 2, 50, w - 4, 2, borderColor)
        draw.SimpleText(TitleStore.Config.UIText, "titlestore40", w / 2, 25, white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    local shell = vgui.Create("DPanel", frame)
    shell:SetSize(frame:GetWide() - 10, frame:GetTall() - 65)
    shell:SetPos(5, 60)
    shell.Paint = function() end
    local titles = vgui.Create("DPanel", shell)
    titles:SetPos(15, 35)
    titles:SetSize(shell:GetWide() / 3 - 30, shell:GetTall() - 90)

    titles.Paint = function(self, w, h)
        draw.RoundedBox(0, 10, 30, w - 20, 2, borderColor)
        draw.SimpleText(string.upper(TitleStore.Core.Translation["Title"]), "titlestore30", 10, 30, white, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
    end

    titles.scroll = vgui.Create("DScrollPanel", titles)
    titles.scroll:SetPos(0, 35)
    titles.scroll:SetSize(titles:GetWide() + 15, titles:GetTall() - 35)

    if TitleStore.Config.CustomTags then
        if TitleStore.Config.CustomTitleTop then
            local custom = titles.scroll:Add("DPanel")
            custom:SetSize(titles.scroll:GetWide(), 60)
            custom:Dock(TOP)

            custom.Paint = function(self, w, h)
                draw.SimpleText(TitleStore.Core.Translation["CustomTitle"], "titlestore25", 10, h / 2, white, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
                local access = true

                if TitleStore.Config.CustomTitleCheck(ply) and canAfford(TitleStore.Config.CustomPrice + CurrentAnimP,LocalPlayer()) then
                    draw.SimpleText(TitleStore.Core.FormatMoney(TitleStore.Config.CustomPrice), "titlestore25", 10, h / 2, green, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
                else
                    draw.SimpleText(TitleStore.Core.FormatMoney(TitleStore.Config.CustomPrice), "titlestore25", 10, h / 2, red, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
                end
            end

            custom.button = vgui.Create("DButton", custom)
            custom.button:SetPos(custom:GetWide() - 135, 5)
            custom.button:SetSize(120, 60 - draw.GetFontHeight("titlestore25") / 2)
            custom.button:SetText("")

            custom.button.Paint = function(self, w, h)
                if self:IsHovered() then
                    draw.SimpleText(string.upper(TitleStore.Core.Translation["Select"]), "titlestore25", w / 2, h / 2, borderColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                else
                    draw.SimpleText(string.upper(TitleStore.Core.Translation["Select"]), "titlestore25", w / 2, h / 2, white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                end
            end

            custom.button.DoClick = function()
                if TitleStore.Config.CustomTitleCheck(ply) and canAfford(TitleStore.Config.CustomPrice + CurrentAnimP + CurrentSpin + CurrentRainbow + CurrentFontP,LocalPlayer()) then
                    local cframe = vgui.Create("DFrame")
                    cframe:SetSize(400, 60)
                    cframe:SetTitle("")
                    cframe:SetVisible(true)
                    cframe:MakePopup()
                    cframe:Center()

                    cframe.Paint = function(self, w, h)
                        draw.RoundedBox(0, 0, 0, w, h, bgColor)
                        draw.RoundedBox(0, 0, 25, w, 2, borderColor)
                    end

                    local entry = vgui.Create("DTextEntry", cframe)
                    entry:SetPos(5, 30)
                    entry:SetSize(cframe:GetWide() - 10, 25)
                    entry:SetText("i love cats")

                    entry.OnEnter = function(self)
                        if TitleStore.Config.Titles[entry:GetText()] then
                            if TitleStore.Config.Titles[entry:GetText()].customCheck then
                                if not TitleStore.Config.Titles[entry:GetText()].customCheck(LocalPlayer()) then
                                    MutinyChat.AddText("Titles", TitleStore.Config.PrefixColor, TitleStore.Config.Prefix .. ": ", white, TitleStore.Core.Translation["TitleNoAccess"])
                                    notification.AddLegacy(string.format(TitleStore.Core.Translation["TitleNoAccess"],entry:GetText()), NOTIFY_HINT, 2)

                                    return
                                end
                            end
                        end

                        if string.len(self:GetText()) > TitleStore.Config.CustomLimit then
                            MutinyChat.AddText("Titles", TitleStore.Config.PrefixColor, TitleStore.Config.Prefix .. ": ", white, string.format(TitleStore.Core.Translation["CharLimit"],TitleStore.Config.CustomLimit))
                            notification.AddLegacy(string.format(TitleStore.Core.Translation["CharLimit"],TitleStore.Config.CustomLimit), NOTIFY_HINT, 2)
                        end

                        local CustomTitle = self:GetText()
                        CurrentTitle = entry:GetText()
                        CurrentTitleP = TitleStore.Config.CustomPrice
                        CurrentPrice = CurrentTitleP + CurrentAnimP + CurrentSpin + CurrentRainbow + CurrentFontP
                        cframe:Close()
                    end
                end
            end
        end
    end

    local titleList = {}
    for k,v in pairs(TitleStore.Config.Titles) do
        table.insert(titleList,{k,v})
    end

    if TitleStore.Config.TitleAnimSort == "price" then
        table.sort(titleList,function(a,b) return a[2].price < b[2].price end)
    elseif TitleStore.Config.TitleAnimSort == "alpha" then
        table.sort(titleList,function(a,b) return a[1] < b[1] end)
    end

    for k, v in pairs(titleList) do
        if v[2].customCheck then
            if not v[2].customCheck(LocalPlayer()) then continue end
        end

        local title = titles.scroll:Add("DPanel")
        title:SetSize(titles.scroll:GetWide(), 60)
        title:Dock(TOP)

        title.Paint = function(self, w, h)
            draw.SimpleText(v[1], "titlestore25", 10, h / 2, white, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
            local access = true

            if v.customCheck then
                access = v.customCheck(LocalPlayer())
            end

            if canAfford(v[2].price + CurrentAnimP + CurrentRainbow + CurrentSpin + CurrentFontP,LocalPlayer()) and access then
                draw.SimpleText(TitleStore.Core.FormatMoney(v[2].price), "titlestore25", 10, h / 2, green, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
            else
                draw.SimpleText(TitleStore.Core.FormatMoney(v[2].price), "titlestore25", 10, h / 2, red, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
            end
        end

        title.button = vgui.Create("DButton", title)
        title.button:SetPos(title:GetWide() - 135, 5)
        title.button:SetSize(120, 60 - draw.GetFontHeight("titlestore25") / 2)
        title.button:SetText("")

        title.button.Paint = function(self, w, h)
            if CurrentTitle == k then
                draw.SimpleText(string.upper(TitleStore.Core.Translation["Select"]), "titlestore25", w / 2, h / 2, borderColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

                return
            end

            if self:IsHovered() then
                draw.SimpleText(string.upper(TitleStore.Core.Translation["Select"]), "titlestore25", w / 2, h / 2, borderColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            else
                draw.SimpleText(string.upper(TitleStore.Core.Translation["Select"]), "titlestore25", w / 2, h / 2, white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
        end

        title.button.DoClick = function()
            if not canAfford(v[2].price + CurrentAnimP + CurrentSpin + CurrentRainbow + CurrentFontP,LocalPlayer()) then return end
            CurrentTitleP = v[2].price
            CurrentPrice = CurrentTitleP + CurrentAnimP + CurrentSpin + CurrentRainbow + CurrentFontP

            if v.customCheck then
                if not v.customCheck(LocalPlayer()) then return end
            end

            CurrentTitle = v[1]
        end
    end

    if TitleStore.Config.CustomTags then
        if not TitleStore.Config.CustomTitleTop then
            local custom = titles.scroll:Add("DPanel")
            custom:SetSize(titles.scroll:GetWide(), 60)
            custom:Dock(TOP)

            custom.Paint = function(self, w, h)
                draw.SimpleText(TitleStore.Core.Translation["CustomTitle"], "titlestore25", 10, h / 2, white, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
                local access = true

                if (TitleStore.Config.CustomTitleCheck(ply)) and canAfford(TitleStore.Config.CustomPrice + CurrentAnimP,LocalPlayer()) then
                    draw.SimpleText(TitleStore.Core.FormatMoney(TitleStore.Config.CustomPrice), "titlestore25", 10, h / 2, green, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
                else
                    draw.SimpleText(TitleStore.Core.FormatMoney(TitleStore.Config.CustomPrice), "titlestore25", 10, h / 2, red, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
                end
            end

            custom.button = vgui.Create("DButton", custom)
            custom.button:SetPos(custom:GetWide() - 135, 5)
            custom.button:SetSize(120, 60 - draw.GetFontHeight("titlestore25") / 2)
            custom.button:SetText("")

            custom.button.Paint = function(self, w, h)
                if self:IsHovered() then
                    draw.SimpleText(string.upper(TitleStore.Core.Translation["Select"]), "titlestore25", w / 2, h / 2, borderColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                else
                    draw.SimpleText(string.upper(TitleStore.Core.Translation["Select"]), "titlestore25", w / 2, h / 2, white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                end
            end

            custom.button.DoClick = function()
                if TitleStore.Config.CustomTitleCheck(ply) and canAfford(TitleStore.Config.CustomPrice + CurrentAnimP + CurrentSpin + CurrentRainbow + CurrentFontP,LocalPlayer()) then
                    local cframe = vgui.Create("DFrame")
                    cframe:SetSize(400, 60)
                    cframe:SetTitle("")
                    cframe:SetVisible(true)
                    cframe:MakePopup()
                    cframe:Center()

                    cframe.Paint = function(self, w, h)
                        draw.RoundedBox(0, 0, 0, w, h, bgColor)
                        draw.RoundedBox(0, 0, 25, w, 2, borderColor)
                    end

                    local entry = vgui.Create("DTextEntry", cframe)
                    entry:SetPos(5, 30)
                    entry:SetSize(cframe:GetWide() - 10, 25)
                    entry:SetText("i love cats")

                    entry.OnEnter = function(self)
                        if TitleStore.Config.Titles[entry:GetText()] then
                            if TitleStore.Config.Titles[entry:GetText()].customCheck then
                                if not TitleStore.Config.Titles[entry:GetText()].customCheck(LocalPlayer()) then
                                    MutinyChat.AddText("Titles", TitleStore.Config.PrefixColor, TitleStore.Config.Prefix .. ": ", white, TitleStore.Core.Translation["TitleNoAccess"])
                                    notification.AddLegacy(string.format(TitleStore.Core.Translation["TitleNoAccess"],entry:GetText()), NOTIFY_HINT, 2)

                                    return
                                end
                            end
                        end

                        if string.len(self:GetText()) > TitleStore.Config.CustomLimit then
                            MutinyChat.AddText("Titles", TitleStore.Config.PrefixColor, TitleStore.Config.Prefix .. ": ", white, string.format(TitleStore.Core.Translation["CharLimit"],TitleStore.Config.CustomLimit))
                            notification.AddLegacy(string.format(TitleStore.Core.Translation["CharLimit"],TitleStore.Config.CustomLimit), NOTIFY_HINT, 2)
                        end

                        local CustomTitle = self:GetText()
                        CurrentTitle = entry:GetText()
                        CurrentTitleP = TitleStore.Config.CustomPrice
                        CurrentPrice = CurrentTitleP + CurrentAnimP + CurrentSpin + CurrentRainbow + CurrentFontP
                        cframe:Close()
                    end
                end
            end
        end
    end

    local animations = vgui.Create("DPanel", shell)
    animations:SetPos(shell:GetWide() / 3 * 2 - 15, 35)
    animations:SetSize(shell:GetWide() / 3, shell:GetTall() - 90)

    animations.Paint = function(self, w, h)
        draw.RoundedBox(0, 10, 30, w - 20, 2, borderColor)
        draw.SimpleText(string.upper(TitleStore.Core.Translation["Animation"]), "titlestore30", 10, 30, white, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
    end

    animations.scroll = vgui.Create("DScrollPanel", animations)
    animations.scroll:SetPos(0, 35)
    animations.scroll:SetSize(animations:GetWide() + 15, animations:GetTall() - 35)

    local animList = {}
    for k,v in pairs(TitleStore.Config.Animations) do
        table.insert(animList,{k,v})
    end

    if TitleStore.Config.TitleAnimSort == "price" then
        table.sort(animList,function(a,b) return a[2].price < b[2].price end)
    elseif TitleStore.Config.TitleAnimSort == "alpha" then
        table.sort(animList,function(a,b) return a[1] < b[1] end)
    end

    for k, v in pairs(animList) do
        if v[2].customCheck then
            if not v[2].customCheck(LocalPlayer()) then continue end
        end

        local animation = animations.scroll:Add("DPanel")
        animation:SetSize(animations.scroll:GetWide(), 60)
        animation:Dock(TOP)

        animation.Paint = function(self, w, h)
            draw.SimpleText(v[1], "titlestore25", 10, h / 2, white, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
            local access = true

            if canAfford(v[2].price + CurrentTitleP + CurrentAnimP + CurrentSpin + CurrentRainbow + CurrentFontP,LocalPlayer()) and access then
                draw.SimpleText(TitleStore.Core.FormatMoney(v[2].price), "titlestore25", 10, h / 2, green, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
            else
                draw.SimpleText(TitleStore.Core.FormatMoney(v[2].price), "titlestore25", 10, h / 2, red, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
            end
        end

        animation.button = vgui.Create("DButton", animation)
        animation.button:SetPos(animation:GetWide() - 135, 5)
        animation.button:SetSize(120, 60 - draw.GetFontHeight("titlestore25") / 2)
        animation.button:SetText("")

        animation.button.Paint = function(self, w, h)
            if CurrentAnim == v[1] then
                draw.SimpleText(string.upper(TitleStore.Core.Translation["Select"]), "titlestore25", w / 2, h / 2, borderColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

                return
            end

            if self:IsHovered() then
                draw.SimpleText(string.upper(TitleStore.Core.Translation["Select"]), "titlestore25", w / 2, h / 2, borderColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            else
                draw.SimpleText(string.upper(TitleStore.Core.Translation["Select"]), "titlestore25", w / 2, h / 2, white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
        end

        animation.button.DoClick = function()
            if not canAfford(v[2].price + CurrentTitleP + CurrentSpin + CurrentRainbow + CurrentFontP,LocalPlayer()) then return end
            CurrentAnimP = v[2].price
            CurrentPrice = CurrentTitleP + CurrentAnimP + CurrentSpin + CurrentRainbow + CurrentFontP

            if v[2].customCheck then
                if not v[2].customCheck(LocalPlayer()) then return end
            end

            CurrentAnim = v[1]
        end
    end

    if TitleStore.Config.TitlesButton then
        local titlesButton = vgui.Create("DButton",frame)
        titlesButton:SetSize(120,60-draw.GetFontHeight("titlestore25")/2)
        titlesButton:SetPos(shell:GetWide()-120,0)
        titlesButton:SetText("")
        titlesButton.Paint = function(self,w,h)
            if self:IsHovered() then
                draw.SimpleText(string.upper(TitleStore.Core.Translation["SelectTitle"]),"titlestore25",w/2,h/2,borderColor,TEXT_ALIGN_CENTER,TEXT_ALIGN_CENTER)
            else
                draw.SimpleText(string.upper(TitleStore.Core.Translation["SelectTitle"]),"titlestore25",w/2,h/2,white,TEXT_ALIGN_CENTER,TEXT_ALIGN_CENTER)
            end
        end
        titlesButton.DoClick = function()
            frame:Close()
            net.Start("ts_requestchoosetitlederma")
            net.SendToServer()
            MutinyChat.AddText("Titles", TitleStore.Config.PrefixColor, TitleStore.Config.Prefix .. ": ", white, TitleStore.Core.Translation["NotifyTitlesCommand"])
        end
    end

    local preview = vgui.Create("DPanel", shell)
    preview:SetPos((shell:GetWide()) / 3, 35)
    preview:SetSize(shell:GetWide() / 3 - 30, shell:GetTall())

    preview.Paint = function(self, w, h)
        draw.RoundedBox(0, 10, 30, w - 19, 2, borderColor)
        draw.SimpleText(string.upper(TitleStore.Core.Translation["Info"]), "titlestore30", w / 2, 30, white, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)
    end

    preview.scroll = vgui.Create("DScrollPanel", preview)
    preview.scroll:SetPos(0, 35)
    preview.scroll:SetSize(preview:GetWide() + 15, preview:GetTall() - 35)
    preview.scroll.title = preview.scroll:Add("DPanel")
    preview.scroll.title:SetSize(preview.scroll:GetWide(), 70)
    preview.scroll.title:Dock(TOP)

    preview.scroll.title.Paint = function(self, w, h)
        draw.SimpleText(TitleStore.Core.Translation["SelectedTitle"], "titlestore25", w / 2 - 15, h / 2, white, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)

        if not CurrentTitle then
            draw.SimpleText(TitleStore.Core.Translation["NoTitleSelected"], "titlestore25", w / 2 - 15, h / 2, red, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
        else
            draw.SimpleText(CurrentTitle, "titlestore25", w / 2 - 15, h / 2, borderColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
        end
    end

    preview.scroll.animation = preview.scroll:Add("DPanel")
    preview.scroll.animation:SetSize(preview.scroll:GetWide(), 70)
    preview.scroll.animation:Dock(TOP)

    preview.scroll.animation.Paint = function(self, w, h)
        draw.SimpleText(TitleStore.Core.Translation["SelectedAnimation"], "titlestore25", w / 2 - 15, h / 2, white, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)

        if not CurrentAnim then
            draw.SimpleText(TitleStore.Core.Translation["NoAnimationSelected"], "titlestore25", w / 2 - 15, h / 2, red, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
        else
            draw.SimpleText(CurrentAnim, "titlestore25", w / 2 - 15, h / 2, borderColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
        end
    end

    preview.scroll.buttons = preview.scroll:Add("DPanel")
    preview.scroll.buttons:SetSize(preview.scroll:GetWide(), 70)
    preview.scroll.buttons:Dock(TOP)
    preview.scroll.buttons:SetText("")
    preview.scroll.buttons.Paint = function(self, w, h) end
    preview.scroll.buttons.buy = vgui.Create("DButton", shell)
    preview.scroll.buttons.buy:SetPos(titles:GetWide() + 10 + (preview.scroll.buttons:GetWide() / 2 + 20), shell:GetTall() - 60)
    preview.scroll.buttons.buy:SetSize(preview.scroll.buttons:GetWide() / 2 - 20, 60)
    preview.scroll.buttons.buy:SetText("")

    preview.scroll.buttons.buy.Paint = function(self, w, h)
        if self:IsHovered() then
            draw.SimpleText(string.upper(TitleStore.Core.Translation["Preview"]), "titlestore25", w / 2, h / 2, borderColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        else
            draw.SimpleText(string.upper(TitleStore.Core.Translation["Preview"]), "titlestore25", w / 2, h / 2, white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end

    end

    local modalOpen = false

    preview.scroll.buttons.buy.DoClick = function()
        local rainbowEnabled, spinEnabled, fontChosen, colorChosen = false, false, TitleStore.Config.DefaultTitleFont, black

        if CurrentTitle then
        else
            MutinyChat.AddText("Titles", TitleStore.Config.PrefixColor, TitleStore.Config.Prefix .. ": ", white, TitleStore.Core.Translation["SelectATitle"])
            notification.AddLegacy(TitleStore.Core.Translation["SelectATitle"], NOTIFY_HINT, 2)

            return
        end

        if CurrentAnim then
        else
            MutinyChat.AddText("Titles", TitleStore.Config.PrefixColor, TitleStore.Config.Prefix .. ": ", white, TitleStore.Core.Translation["SelectAnAnimation"])
            notification.AddLegacy(TitleStore.Core.Translation["SelectAnAnimation"], NOTIFY_HINT, 2)

            return
        end

        if not modalOpen then
            frame:SetVisible(false)
            modalOpen = true
            local purchasemodal = vgui.Create("DFrame")
            purchasemodal:SetSize(ScrW(), 50)
            purchasemodal:SetTitle("")
            purchasemodal:SetVisible(true)
            purchasemodal:ShowCloseButton(false)
            purchasemodal:SetMouseInputEnabled(true)
            purchasemodal:MakePopup()
            purchasemodal:SetPos(0, 0)
            purchasemodal:MoveToFront()
            purchasemodal:SetDraggable(false)

            purchasemodal.Paint = function(self, w, h)
                draw.RoundedBox(0, 0, 0, w, h, bgColor)
                TitleStore.Core.BlurFunc(purchasemodal, 0.1)
                draw.RoundedBox(0, 0, 47, w, 3, borderColor)
                draw.SimpleText(string.upper(TitleStore.Core.Translation["ConfirmPurchase"].."  -  " .. TitleStore.Core.FormatMoney(CurrentPrice)), "titlestore30", 25, 23, white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end

            purchasemodal.OnRemove = function()
                modalOpen = false
                hook.Remove("CalcView", "TitleStore_PreviewTitle")
                hook.Remove("PostPlayerDraw", "TitleStore_DrawPreviewTitle")
                frame:SetVisible(true)
                LocalPlayer().titleIsPreview = false
            end

            local modifyPopupOpen = false
            local modifybutton = vgui.Create("DButton", purchasemodal)
            modifybutton:SetSize(120, 50)
            modifybutton:SetPos(purchasemodal:GetWide() - 360, 0)
            modifybutton:SetText("")

            modifybutton.Paint = function(self, w, h)
                if self:IsHovered() then
                    draw.SimpleText(string.upper(TitleStore.Core.Translation["Modify"]), "titlestore25", w / 2, 23, borderColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                else
                    draw.SimpleText(string.upper(TitleStore.Core.Translation["Modify"]), "titlestore25", w / 2, 23, white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                end
            end

            local modifyframe

            modifybutton.DoClick = function(self, w, h)
                if not modifyPopupOpen then
                    modifyPopupOpen = true
                    modifyframe = vgui.Create("DFrame")
                    local ecs, why = modifybutton:GetPos()
                    modifyframe:SetSize(550, 360)
                    modifyframe:SetPos(ecs + 60 - 275, 60)
                    modifyframe:ShowCloseButton(false)
                    modifyframe:SetTitle("")
                    modifyframe:SetDraggable(false)

                    modifyframe.OnClose = function()
                        modifyPopupOpen = false
                    end

                    local spinswitch = vgui.Create("olib_titlestore_button_toggle", modifyframe)
                    spinswitch:SetPos(40, 100)

                    spinswitch.DoClick = function(self)
                        if not TitleStore.Config.SpinCustomCheck(LocalPlayer()) then
                            MutinyChat.AddText("Titles", TitleStore.Config.PrefixColor, TitleStore.Config.Prefix .. ": ", white, TitleStore.Core.Translation["NoAccess"])
                            notification.AddLegacy(TitleStore.Core.Translation["NoAccess"], NOTIFY_HINT, 2)

                            return
                        end

                        if not self:GetToggle() then
                            if canAfford(CurrentPrice + TitleStore.Config.SpinPrice,LocalPlayer()) then
                                self:Toggle()
                                CurrentSpin = TitleStore.Config.SpinPrice
                                CurrentPrice = CurrentTitleP + CurrentAnimP + CurrentSpin + CurrentRainbow + CurrentFontP
                            else
                                MutinyChat.AddText("Titles", TitleStore.Config.PrefixColor, TitleStore.Config.Prefix .. ": ", white, TitleStore.Core.Translation["CannotAfford"])
                                notification.AddLegacy(TitleStore.Core.Translation["CannotAfford"], NOTIFY_HINT, 2)
                            end
                        else
                            CurrentSpin = 0
                            CurrentPrice = CurrentTitleP + CurrentAnimP + CurrentSpin + CurrentRainbow + CurrentFontP
                            self:SetToggle(false)
                        end

                        spinEnabled = self:GetToggle()
                    end

                    if CurrentSpin > 0 then
                        spinswitch:SetToggle(true)
                    end

                    local rainbowswitch = vgui.Create("olib_titlestore_button_toggle", modifyframe)
                    rainbowswitch:SetPos(40, 140 + draw.GetFontHeight("titlestore25"))

                    rainbowswitch.DoClick = function(self)
                        if not self:GetToggle() then
                            if not TitleStore.Config.RainbowCustomCheck(LocalPlayer()) then
                                MutinyChat.AddText("Titles", TitleStore.Config.PrefixColor, TitleStore.Config.Prefix .. ": ", white, TitleStore.Core.Translation["NoAccess"])
                                notification.AddLegacy(TitleStore.Core.Translation["NoAccess"], NOTIFY_HINT, 2)

                                return
                            end

                            if canAfford(CurrentPrice + TitleStore.Config.RainbowPrice,LocalPlayer()) then
                                self:Toggle()
                                CurrentRainbow = TitleStore.Config.RainbowPrice
                                CurrentPrice = CurrentTitleP + CurrentAnimP + CurrentSpin + CurrentRainbow + CurrentFontP
                            else
                                MutinyChat.AddText("Titles", TitleStore.Config.PrefixColor, TitleStore.Config.Prefix .. ": ", white, TitleStore.Core.Translation["CannotAfford"])
                                notification.AddLegacy(TitleStore.Core.Translation["CannotAfford"], NOTIFY_HINT, 2)
                            end
                        else
                            CurrentRainbow = 0
                            CurrentPrice = CurrentTitleP + CurrentAnimP + CurrentSpin + CurrentRainbow + CurrentFontP
                            self:SetToggle(false)
                        end

                        rainbowEnabled = self:GetToggle()
                    end

                    if CurrentRainbow > 0 then
                        rainbowswitch:SetToggle(true)
                    end

                    local fontsDropdown = vgui.Create("DComboBox", modifyframe)
                    fontsDropdown:SetPos(40, 182 + draw.GetFontHeight("titlestore25") * 2)
                    fontsDropdown:SetSize(100, 20)
                    fontsDropdown:SetValue(TitleStore.Core.Translation["Font"])

                    fontsDropdown.OnSelect = function(panel, index, value)
                        if TitleStore.Config.Fonts[value] then
                            fontsDropdown:SetValue(value)

                            if canAfford(CurrentPrice + TitleStore.Config.Fonts[value].price,LocalPlayer()) then
                                CurrentFontP = TitleStore.Config.Fonts[value].price
                                CurrentPrice = CurrentTitleP + CurrentAnimP + CurrentRainbow + CurrentSpin + CurrentFontP
                                fontChosen = value
                            else
                                CurrentFontP = 0
                                CurrentPrice = CurrentTitleP + CurrentAnimP + CurrentRainbow + CurrentSpin + CurrentFontP
                                fontsDropdown:SetValue(TitleStore.Config.DefaultTitleFont)
                            end
                        else
                            CurrentFontP = 0
                            CurrentPrice = CurrentTitleP + CurrentAnimP + CurrentRainbow + CurrentSpin + CurrentFontP
                        end
                    end

                    fontsDropdown.Paint = function(self, w, h)
                        draw.RoundedBox(0, 0, 0, w, h, borderColor)
                    end

                    fontsDropdown:AddChoice(TitleStore.Config.DefaultTitleFont)

                    for k, v in pairs(TitleStore.Config.Fonts) do
                        if not v.customCheck then
                            fontsDropdown:AddChoice(k)
                        elseif v.customCheck(LocalPlayer()) then
                            fontsDropdown:AddChoice(k)
                        end
                    end

                    fontsDropdown:SetValue(TitleStore.Config.DefaultTitleFont)
                    local color_r = vgui.Create("DNumSlider", modifyframe)
                    color_r:SetPos(modifyframe:GetWide() - 265, 130)
                    color_r:SetSize(250, 15)
                    color_r:SetText("")
                    color_r:SetMin(0)
                    color_r:SetMax(255)
                    color_r:SetDecimals(0)

                    color_r.Slider.Paint = function(self, w, h)
                        draw.RoundedBox(7, 0, 0, w, h, borderColor)
                    end

                    local color_r_lerp = -7.5
                    local color_r_lerpto
                    local color_r_circlelerp = 10
                    local color_r_circlelerpto

                    color_r.Slider.Knob.Paint = function(self, w, h)
                        draw.RoundedBox(0, 0, -3, w, h + 6, borderColor)
                        color_r_lerpto = -7.5
                        color_r_circlelerpto = 13

                        if color_r:IsEditing() then
                            color_r_lerpto = 35
                            color_r_circlelerpto = 20
                        end

                        color_r_lerp = Lerp(FrameTime() * 30, color_r_lerp, color_r_lerpto)
                        color_r_circlelerp = Lerp(FrameTime() * 30, color_r_circlelerp, color_r_circlelerpto)
                        surface.SetDrawColor(borderColor)
                        draw.NoTexture()
                        TitleStore.Core.drawCircle(w / 2, -color_r_lerp, color_r_circlelerpto)

                        if color_r_lerp > 10 then
                            surface.SetDrawColor(Color(color_r:GetValue(), 0, 0))
                            draw.NoTexture()
                            TitleStore.Core.drawCircle(w / 2, -color_r_lerp, color_r_circlelerpto - 2)
                            draw.SimpleText(tostring(math.Round(color_r:GetValue())), "titlestore25", w / 2, -color_r_lerp, white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                        else
                            draw.SimpleText("R", "titlestore15", w / 2, -color_r_lerp, white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                        end
                    end

                    color_r:SetText("")
                    color_r.Label:Dock(NODOCK)
                    color_r.Label:SetSize(0, 0)
                    color_r.Label:SetParent(purchasemenu)
                    color_r.Wang:SetSize(0, 0)
                    color_r.TextArea:SetSize(0, 0)

                    color_r.OnValueChanged = function(self, num)
                        colorChosen = Color(color_r:GetValue(), colorChosen.g, colorChosen.b)
                    end

                    local color_g = vgui.Create("DNumSlider", modifyframe)
                    color_g:SetPos(modifyframe:GetWide() - 265, 170)
                    color_g:SetSize(250, 15)
                    color_g:SetText("")
                    color_g:SetMin(0)
                    color_g:SetMax(255)
                    color_g:SetDecimals(0)

                    color_g.Slider.Paint = function(self, w, h)
                        draw.RoundedBox(7, 0, 0, w, h, borderColor)
                    end

                    local color_g_lerp = -7.5
                    local color_g_lerpto
                    local color_g_circlelerp = 10
                    local color_g_circlelerpto

                    color_g.Slider.Knob.Paint = function(self, w, h)
                        draw.RoundedBox(0, 0, -3, w, h + 6, borderColor)
                        color_g_lerpto = -7.5
                        color_g_circlelerpto = 13

                        if color_g:IsEditing() then
                            color_g_lerpto = 35
                            color_g_circlelerpto = 20
                        end

                        color_g_lerp = Lerp(FrameTime() * 30, color_g_lerp, color_g_lerpto)
                        color_g_circlelerp = Lerp(FrameTime() * 30, color_g_circlelerp, color_g_circlelerpto)
                        surface.SetDrawColor(borderColor)
                        draw.NoTexture()
                        TitleStore.Core.drawCircle(w / 2, -color_g_lerp, color_g_circlelerp)

                        if color_g_lerp > 10 then
                            surface.SetDrawColor(Color(0, color_g:GetValue(), 0))
                            draw.NoTexture()
                            TitleStore.Core.drawCircle(w / 2, -color_g_lerp, color_g_circlelerpto - 2)
                            draw.SimpleText(tostring(math.Round(color_g:GetValue())), "titlestore25", w / 2, -color_g_lerp, white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                        else
                            draw.SimpleText("G", "titlestore15", w / 2, -color_g_lerp, white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                        end
                    end

                    color_g:SetText("")
                    color_g.Label:Dock(NODOCK)
                    color_g.Label:SetSize(0, 0)
                    color_g.Label:SetParent(purchasemenu)
                    color_g.Wang:SetSize(0, 0)
                    color_g.TextArea:SetSize(0, 0)

                    color_g.OnValueChanged = function(self, num)
                        colorChosen = Color(colorChosen.r, color_g:GetValue(), colorChosen.b)
                    end

                    local color_b = vgui.Create("DNumSlider", modifyframe)
                    color_b:SetPos(modifyframe:GetWide() - 265, 210)
                    color_b:SetSize(250, 15)
                    color_b:SetText("")
                    color_b:SetMin(0)
                    color_b:SetMax(255)
                    color_b:SetDecimals(0)

                    color_b.Slider.Paint = function(self, w, h)
                        draw.RoundedBox(7, 0, 0, w, h, borderColor)
                    end
                    local color_b_lerp = -7.5
                    local color_b_lerpto
                    local color_b_circlelerp = 10
                    local color_b_circlelerpto

                    color_b.Slider.Knob.Paint = function(self, w, h)
                        draw.RoundedBox(0, 0, -3, w, h + 6, borderColor)
                        color_b_lerpto = -7.5
                        color_b_circlelerpto = 13

                        if color_b:IsEditing() then
                            color_b_lerpto = 35
                            color_b_circlelerpto = 20
                        end

                        color_b_lerp = Lerp(FrameTime() * 30, color_b_lerp, color_b_lerpto)
                        color_b_circlelerp = Lerp(FrameTime() * 30, color_b_circlelerp, color_b_circlelerpto)
                        surface.SetDrawColor(borderColor)
                        draw.NoTexture()
                        TitleStore.Core.drawCircle(w / 2, -color_b_lerp, color_b_circlelerp)

                        if color_b_lerp > 10 then
                            surface.SetDrawColor(Color(0, 0, color_b:GetValue()))
                            draw.NoTexture()
                            TitleStore.Core.drawCircle(w / 2, -color_b_lerp, color_b_circlelerpto - 2)
                            draw.SimpleText(tostring(math.Round(color_b:GetValue())), "titlestore25", w / 2, -color_b_lerp, white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                        else
                            draw.SimpleText("B", "titlestore15", w / 2, -color_b_lerp, white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                        end
                    end

                    color_b:SetText("")
                    color_b.Label:Dock(NODOCK)
                    color_b.Label:SetSize(0, 0)
                    color_b.Label:SetParent(purchasemenu)
                    color_b.Wang:SetSize(0, 0)
                    color_b.TextArea:SetSize(0, 0)

                    color_b.OnValueChanged = function(self, num)
                        colorChosen = Color(colorChosen.r, colorChosen.g, color_b:GetValue())
                    end

                    modifyframe.Paint = function(self, w, h)

                        surface.SetDrawColor(bgColor)
                        draw.NoTexture()

                        surface.DrawPoly({
                            {
                                x = 255,
                                y = 20
                            },
                            {
                                x = 275,
                                y = 5
                            },
                            {
                                x = 295,
                                y = 20
                            },
                            {
                                x = 550,
                                y = 20
                            },
                            {
                                x = 550,
                                y = 360
                            },
                            {
                                x = 0,
                                y = 360
                            },
                            {
                                x = 0,
                                y = 20
                            }
                        })

                        local pricetext

                        if TitleStore.Config.Fonts[fontsDropdown:GetValue()] then
                            pricetext = TitleStore.Config.Fonts[fontsDropdown:GetValue()].price
                        else
                            pricetext = 0
                        end

                        if pricetext == 0 then
                            pricetext = string.upper(TitleStore.Core.Translation["Free"])
                        else
                            pricetext = TitleStore.Core.FormatMoney(pricetext)
                        end

                        draw.SimpleText(string.upper(TitleStore.Core.Translation["Font"]), "titlestore25", 40, 182 + draw.GetFontHeight("titlestore25"), white, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
                        draw.SimpleText(pricetext, "titlestore25", 150, 182 + draw.GetFontHeight("titlestore25") * 1.75 + 4, white, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

                        local spintext

                        if TitleStore.Config.SpinPrice == 0 then
                            spintext = TitleStore.Core.Translation["Font"]
                        else
                            spintext = TitleStore.Core.FormatMoney(TitleStore.Config.SpinPrice)
                        end

                        draw.SimpleText(string.upper(TitleStore.Core.Translation["Spin"]), "titlestore25", 40, 100 - draw.GetFontHeight("titlestore25"), white, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
                        draw.SimpleText(spintext, "titlestore25", 115, 98, white, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

                        local rainbowtext

                        if TitleStore.Config.RainbowPrice == 0 then
                            rainbowtext = string.upper(TitleStore.Core.Translation["Free"])
                        else
                            rainbowtext = TitleStore.Core.FormatMoney(TitleStore.Config.RainbowPrice)
                        end

                        draw.SimpleText(string.upper(TitleStore.Core.Translation["Rainbow"]), "titlestore25", 40, 140, white, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
                        draw.SimpleText(rainbowtext, "titlestore25", 115, 138 + draw.GetFontHeight("titlestore25"), white, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

                        draw.SimpleText(string.upper(TitleStore.Core.Translation["Color"]), "titlestore25", w - 260, 140 - draw.GetFontHeight("titlestore25") * 2, white, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
                    end
                else
                    modifyPopupOpen = false
                    modifyframe:Remove()
                end
            end

            local buybutton = vgui.Create("DButton", purchasemodal)
            buybutton:SetSize(120, 50)
            buybutton:SetPos(purchasemodal:GetWide() - 240, 0)
            buybutton:SetText("")

            buybutton.Paint = function(self, w, h)
                if self:IsHovered() then
                    draw.SimpleText(string.upper(TitleStore.Core.Translation["Purchase"]), "titlestore25", w / 2, 23, borderColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                else
                    draw.SimpleText(string.upper(TitleStore.Core.Translation["Purchase"]), "titlestore25", w / 2, 23, white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                end
            end

            local closebuttonpm = vgui.Create("DButton", purchasemodal)
            closebuttonpm:SetPos(purchasemodal:GetWide() - 120, 0)
            closebuttonpm:SetSize(120, 50)

            closebuttonpm.Paint = function(self, w, h)
                if self:IsHovered() then
                    draw.SimpleText(string.upper(TitleStore.Core.Translation["Close"]), "titlestore25", w / 2, 23, borderColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                else
                    draw.SimpleText(string.upper(TitleStore.Core.Translation["Close"]), "titlestore25", w / 2, 23, white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                end
            end

            closebuttonpm:SetText("")

            closebuttonpm.DoClick = function()
                purchasemodal:Remove()
                LocalPlayer().titleIsPreview = false
            end

            purchasemodal.OnRemove = function()
                if modifyPopupOpen then
                    modifyPopupOpen = false
                    modifyframe:Remove()
                end

                LocalPlayer().titleIsPreview = false
                frame:Show()
                LocalPlayer().titleIsPreview = false
                hook.Remove("CalcView", "TitleStore_PreviewTitle")
                hook.Remove("PostDrawOpaqueRenderables", "TitleStore_DrawPreviewTitle")
                modalOpen = false
            end

            buybutton.DoClick = function(self)
                frame:SetVisible(true)
                purchasemodal:Remove()

                if CurrentTitle then
                else
                    MutinyChat.AddText("Titles", TitleStore.Config.PrefixColor, TitleStore.Config.Prefix .. ": ", white, TitleStore.Core.Translation["NoTitleSelected"])
                    notification.AddLegacy(TitleStore.Core.Translation["NoTitleSelected"], NOTIFY_HINT, 2)

                    return
                end

                if CurrentAnim then
                else
                    MutinyChat.AddText("Titles", TitleStore.Config.PrefixColor, TitleStore.Config.Prefix .. ": ", white, TitleStore.Core.Translation["NoAnimationSelected"])
                    notification.AddLegacy(TitleStore.Core.Translation["NoAnimationSelected"], NOTIFY_HINT, 2)

                    return
                end

                if not canAfford(CurrentPrice,LocalPlayer()) then
                    MutinyChat.AddText("Titles", TitleStore.Config.PrefixColor, TitleStore.Config.Prefix .. ": ", white, TitleStore.Core.Translation["CannotAfford"])
                    notification.AddLegacy(TitleStore.Core.Translation["CannotAfford"], NOTIFY_HINT, 2)

                    return
                end

                if CurrentTitle and TitleStore.Config.Animations[CurrentAnim] and canAfford(CurrentPrice,LocalPlayer()) then
                    net.Start("ts_buytitle")
                    net.WriteTable({CurrentTitle, CurrentAnim, colorChosen, spinEnabled, rainbowEnabled, fontChosen})
                    net.SendToServer()
                    LocalPlayer().titleIsPreview = false
                    hook.Remove("CalcView", "TitleStore_PreviewTitle")
                    hook.Remove("PostPlayerDraw", "TitleStore_DrawPreviewTitle")
                    frame:Remove()
                end
            end

            local lerppos = EntGetPos(LocalPlayer()) + Vector(0, 0, 100) + LocalPlayer():GetRight() * -20
            local lerpangle = EntGetAngles(LocalPlayer())
            LocalPlayer().titleIsPreview = true

            hook.Add("CalcView", "TitleStore_PreviewTitle", function(ply, pos, angles, fov)
                local view = {}
                lerppos = LerpVector(3 * FrameTime(), lerppos, EntGetPos(ply) - (Angle(0, EntGetAngles(ply).y, 0):Forward() * 100 + Angle(0, EntGetAngles(ply).y, 0):Right() * -20 - Angle(0, EntGetAngles(ply).y, 0):Up() * 77.97958))

                local tr = util.TraceLine({
                    start = LocalPlayer():EyePos(),
                    endpos = lerppos,
                    filter = function(ent)
                        if (ent:GetClass() == "prop_physics") then return true end
                    end
                })

                if tr.Hit then
                    lerppos = LerpVector(0.99, LocalPlayer():EyePos(), tr.HitPos)
                end

                view.origin = lerppos
                lerpangle = LerpAngle(FrameTime() * 8, lerpangle, Angle(0, EntGetAngles(ply).y, 0))
                view.angles = lerpangle
                view.fov = fov
                view.drawviewer = true

                return view
            end)

            hook.Add("PostDrawOpaqueRenderables", "TitleStore_DrawPreviewTitle", function()
                ply = LocalPlayer()

                if (not IsValid(ply)) then return end
                if (not EntAlive(ply)) then return end
                if EntGetPos(LocalPlayer()):Distance(EntGetPos(ply)) > 750 then return end
                local PlyColor = ply:GetNWVector("TitleStore_Color")
                TitleStore.Animations.Table[CurrentAnim or "None"](LocalPlayer(), CurrentTitle or TitleStore.Core.Translation["SelectTitle"], colorChosen, spinEnabled, rainbowEnabled, fontChosen)
            end)
        end
    end

    preview.scroll.buttons.close = vgui.Create("DButton", shell)
    preview.scroll.buttons.close:SetPos(titles:GetWide() + 10, shell:GetTall() - 60)
    preview.scroll.buttons.close:SetSize(preview.scroll.buttons:GetWide() / 2 - 20, 60)
    preview.scroll.buttons.close:SetText("")

    preview.scroll.buttons.close.Paint = function(self, w, h)
        if self:IsHovered() then
            draw.SimpleText(string.upper(TitleStore.Core.Translation["Close"]), "titlestore25", w / 2, h / 2, borderColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        else
            draw.SimpleText(string.upper(TitleStore.Core.Translation["Close"]), "titlestore25", w / 2, h / 2, white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end

    preview.scroll.buttons.close.DoClick = function()
        if not modalOpen then
            frame:Close()
        end
    end
end)
