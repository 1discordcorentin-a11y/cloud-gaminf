-- oink.industries
-- lua source: addons/mutiny/lua/titlestore_core/dermas/cl_adminui.lua
local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local EntGetAngles = EntMeta.GetAngles
local EntAlive = EntMeta.Alive
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer

local function strTrim(str, max)
    surface.SetFont("titlestore25")
    local w, h = surface.GetTextSize(str)
    local charw, charh = surface.GetTextSize("a")

    if w > max then
        local maxlen = math.floor((max) / charw)
        local _ = str
        str = string.sub(str, maxlen - 5)

        return string.gsub(_, str, "") .. "....."
    else
        return str
    end
end

net.Receive("ts_adminderma", function()
    local ply = LocalPlayer()

    if ply.titleIsPreview == nil then
        ply.titleIsPreview = false
    end

    if ply.titleIsPreview then

        if hook.GetTable()["CalcView"]["TitleStore_PreviewTitle" .. LocalPlayer():EntIndex()] ~= nil then
            hook.Remove("CalcView", "TitleStore_PreviewTitle" .. LocalPlayer():EntIndex())
        end

        if hook.GetTable()["PostPlayerDraw"]["TitleStore_DrawPreviewTitle" .. LocalPlayer():EntIndex()] ~= nil then
            hook.Remove("PostPlayerDraw", "TitleStore_DrawPreviewTitle" .. LocalPlayer():EntIndex())
        end

        ply.titleIsPreview = false
    else

        ply.titleIsPreview = true
        local lerppos = EntGetPos(ply)
        local lerpangle = EntGetAngles(ply)
        local selectedTitle = {{}, nil}
        local borderColor = Color(24, 65, 100, 255)
        local white = Color(255, 255, 255)
        local green = Color(100, 200, 100)
        local red = Color(200, 100, 100)
        local bgColor = Color(22, 22, 22, 248)
        local bgColor2 = Color(22, 22, 22, 208)
        local bgColorL = Color(29, 29, 29, 148)
        local ladderColor = Color(27, 27, 27, 148)
        local invis = Color(0, 0, 0, 0)
        local modalOpen = false
        local usertitles = {}
        local steamid = LocalPlayer():SteamID64()
        usertitles[steamid] = net.ReadTable()
        local frame = vgui.Create("DFrame")
        frame:SetSize(ScrW(), ScrH())
        frame:SetTitle("")
        frame:SetVisible(true)
        frame:ShowCloseButton(false)
        frame:MakePopup()
        frame:Center()

        frame.Paint = function(self, w, h)
            draw.RoundedBox(0, 0, 0, w, h, invis)
        end

        frame.titles = vgui.Create("DPanel", frame)
        frame.titles:SetPos(frame:GetWide() / 3 * 2, ScrH() / 10)
        frame.titles:SetSize(frame:GetWide() / 3, ScrH() / 10 * 8)

        frame.titles.Paint = function(self, w, h)
            draw.RoundedBox(0, 0, 0, w, h, bgColor)
            draw.SimpleText(TitleStore.Core.Translation["Title"], "titlestore25", 10, 25, white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText(TitleStore.Core.Translation["Animation"], "titlestore25", w / 2, 25, white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end

        local function loadTitles(steamid)
            if frame.titles.titleslist ~= nil then
                frame.titles.titleslist:Remove()
            end

            frame.titles.titleslist = vgui.Create("DScrollPanel", frame.titles)
            frame.titles.titleslist:SetPos(0, 50)
            frame.titles.titleslist:SetSize(frame.titles:GetWide() + 25, frame.titles:GetTall() - 100)

            frame.titles.titleslist.Paint = function(self, w, h)
                draw.RoundedBox(0, 0, 0, w, h, bgColorL)

                if #usertitles[steamid] == 0 then
                    draw.SimpleText(TitleStore.Core.Translation["NoTitles"], "titlestore30", w / 2, 50, white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                end
            end

            if usertitles[steamid] == nil then return end

            for k, v in pairs(usertitles[steamid]) do
                local title = frame.titles.titleslist:Add("DPanel")
                title:SetSize(frame.titles.titleslist:GetWide(), 60)
                title:Dock(TOP)
                local titleColor = v.Color

                title.Paint = function(self, w, h)
                    if k % 2 == 0 then
                        draw.RoundedBox(0, 0, 0, w, h, ladderColor)
                    end

                    draw.SimpleText(strTrim(v.Title, w / 2 + 20), "titlestore25", 10, h / 2, white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                    draw.SimpleText(v.Animation, "titlestore25", w / 2, h / 2, white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                end

                title:SetSize(frame.titles:GetWide(), 40)
                title.select = vgui.Create("DButton", title)
                title.select:SetPos(title:GetWide() - 100, title:GetTall() / 8)
                title.select:SetSize(100, title:GetTall() - title:GetTall() / 4)

                title.select.DoClick = function()
                    selectedTitle = {v, k}
                end

                title.select:SetText("")

                title.select.Paint = function(self, w, h)
                    if k == selectedTitle[2] then
                        draw.SimpleText("SELECTED", "titlestore25", w / 2, h / 2, borderColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                    else
                        draw.SimpleText("SELECT", "titlestore25", w / 2, h / 2, white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                    end
                end
            end
        end

        loadTitles(LocalPlayer():SteamID64())
        frame.adminbuttons = vgui.Create("DPanel", frame)
        frame.adminbuttons:SetPos(0, 0)
        frame.adminbuttons:SetSize(frame:GetWide(), 50)

        frame.adminbuttons.Paint = function(self, w, h)
            draw.RoundedBox(0, 0, 0, w, h, bgColor)
            draw.RoundedBox(0, 0, 48, w, 2, borderColor)
        end

        frame.adminbuttons.steamid = vgui.Create("DComboBox", frame.adminbuttons)
        frame.adminbuttons.steamid:SetPos(10, frame.adminbuttons:GetTall() / 2 - draw.GetFontHeight("titlestore25") / 2)
        frame.adminbuttons.steamid:SetSize(frame.adminbuttons:GetWide() / 10, draw.GetFontHeight("titlestore25"))

        frame.adminbuttons.steamid.OnSelect = function(panel, index, value)
            frame.adminbuttons.steamid:SetValue(value)
            local nick, id = frame.adminbuttons.steamid:GetSelected()
            steamid = id
            currentTitle = {}

            if usertitles[id] == nil then
                net.Start("ts_adminrequestuser")
                net.WriteString(id)
                net.SendToServer()
            else
                loadTitles(id)
            end

            net.Receive("ts_adminsenduser", function()
                usertitles[id] = net.ReadTable()
                loadTitles(id)
            end)
        end

        frame.adminbuttons.steamid.Paint = function(self, w, h)
            draw.RoundedBox(0, 0, 0, w, h, white)
        end

        frame.adminbuttons.steamid:SetTextColor(bgColor)

        for k, v in pairs(player.GetHumans()) do
            frame.adminbuttons.steamid:AddChoice(v:Nick(), v:SteamID64())

            if usertitles[v:SteamID64()] then
            else
                usertitles[v:SteamID64()] = nil
            end
        end

        frame.adminbuttons.steamid:SetValue(ply:Nick(), ply:SteamID64())

        frame.adminbuttons.remove = vgui.Create("DButton", frame.adminbuttons)
        frame.adminbuttons.remove:SetSize(frame.adminbuttons:GetWide() / 10, 40)
        frame.adminbuttons.remove:SetPos(10 + frame.adminbuttons:GetWide() / 10, 5)
        frame.adminbuttons.remove:SetText("")

        frame.adminbuttons.remove.Paint = function(self, w, h)
            if self:IsHovered() then
                draw.SimpleText(string.upper(TitleStore.Core.Translation["Remove"]), "titlestore25", w / 2, h / 2, borderColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            else
                draw.SimpleText(string.upper(TitleStore.Core.Translation["Remove"]), "titlestore25", w / 2, h / 2, white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
        end

        frame.adminbuttons.remove.DoClick = function()
            if #selectedTitle == 1 then
                MutinyChat.AddText("Titles", TitleStore.Config.PrefixColor, TitleStore.Config.Prefix .. ": ", white, "No title selected.")
                notification.AddLegacy(TitleStore.Core.Translation["NoTitleSelected"], NOTIFY_HINT, 2)

                return
            end

            if modalOpen then return end
            modalOpen = true
            frame.adminbuttons.remove.modal = vgui.Create("DFrame", frame)
            frame.adminbuttons.remove.modal:SetSize(ScrW() / 1.5 / 2, ScrH() * 0.2)
            frame.adminbuttons.remove.modal:SetPos(ScrW() / 6, ScrH() / 2 - ScrH() * 0.1)
            frame.adminbuttons.remove.modal:SetTitle("")
            frame.adminbuttons.remove.modal:ShowCloseButton(false)

            frame.adminbuttons.remove.modal.Paint = function(self, w, h)
                draw.RoundedBox(0, 0, 0, w, h, bgColor)
                draw.SimpleText(TitleStore.Core.Translation["RemoveUserTitle"], "titlestore25", 10, 10, white, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
            end

            frame.adminbuttons.remove.modal.no = vgui.Create("DButton", frame.adminbuttons.remove.modal)
            frame.adminbuttons.remove.modal.no:SetPos(frame.adminbuttons.remove.modal:GetWide() - 100, frame.adminbuttons.remove.modal:GetTall() - 50)
            frame.adminbuttons.remove.modal.no:SetSize(100, 50)
            frame.adminbuttons.remove.modal.no:SetText("")

            frame.adminbuttons.remove.modal.no.Paint = function(self, w, h)
                draw.SimpleText(string.upper(TitleStore.Core.Translation["No"]), "titlestore25", w / 2, h / 2, red, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end

            frame.adminbuttons.remove.modal.no.DoClick = function()
                modalOpen = false
                frame.adminbuttons.remove.modal:Remove()
            end

            frame.adminbuttons.remove.modal.yes = vgui.Create("DButton", frame.adminbuttons.remove.modal)
            frame.adminbuttons.remove.modal.yes:SetPos(frame.adminbuttons.remove.modal:GetWide() - 200, frame.adminbuttons.remove.modal:GetTall() - 50)
            frame.adminbuttons.remove.modal.yes:SetSize(100, 50)
            frame.adminbuttons.remove.modal.yes:SetText("")

            frame.adminbuttons.remove.modal.yes.Paint = function(self, w, h)
                draw.SimpleText(string.upper(TitleStore.Core.Translation["Yes"]), "titlestore25", w / 2, h / 2, green, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end

            local modalSheet = 1

            frame.adminbuttons.remove.modal.yes.DoClick = function()
                modalOpen = false
                frame.adminbuttons.remove.modal:Remove()
                net.Start("ts_adminremovetitle")
                net.WriteInt(selectedTitle[1].rowid, 32)
                net.WriteString(steamid)
                net.SendToServer()
                MutinyChat.AddText("Titles", TitleStore.Config.PrefixColor, TitleStore.Config.Prefix .. ": ", white, TitleStore.Core.Translation["RemovedUserTitle"])
                notification.AddLegacy(TitleStore.Core.Translation["RemovedUserTitle"], NOTIFY_HINT, 2)
                selectedTitle[2] = nil

                for k, v in pairs(usertitles[steamid]) do
                    if v.rowid == selectedTitle[1].rowid then
                        usertitles[steamid][k] = nil
                    end
                end

                loadTitles(steamid)
            end

            frame.adminbuttons.remove.modal.OnRemove = function()
                modalOpen = false
            end

            frame.adminbuttons.remove.modal:MoveToFront()
        end

        frame.adminbuttons.addtitle = vgui.Create("DButton", frame.adminbuttons)
        frame.adminbuttons.addtitle:SetSize(frame.adminbuttons:GetWide() / 10, 40)
        frame.adminbuttons.addtitle:SetPos(10 + frame.adminbuttons:GetWide() / 10 * 2, 5)
        frame.adminbuttons.addtitle:SetText("")

        frame.adminbuttons.addtitle.Paint = function(self, w, h)
            if self:IsHovered() then
                draw.SimpleText(string.upper(TitleStore.Core.Translation["Add"]), "titlestore25", w / 2, h / 2, borderColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            else
                draw.SimpleText(string.upper(TitleStore.Core.Translation["Add"]), "titlestore25", w / 2, h / 2, white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
        end

        frame.adminbuttons.addtitle.DoClick = function()
            if modalOpen then return end
            modalOpen = true
            frame.titles:SetVisible(false)
            local addtitleModalSizeH = 0.3
            local addtitleModalSizeW = 3

            if ScrH() < 800 then
                addtitleModalSizeH = 0.4
            end

            if ScrW() < 1280 then
                addtitleModalSizeW = 2.5
            end

            frame.adminbuttons.addtitle.modalframe = vgui.Create("DFrame", frame)
            frame.adminbuttons.addtitle.modalframe:SetSize(ScrW() / 1.2 / addtitleModalSizeW, ScrH() * addtitleModalSizeH)
            frame.adminbuttons.addtitle.modalframe:SetPos(ScrW() / 2 - (ScrW() / 1.2 / addtitleModalSizeW) / 2, ScrH() / 2 - ScrH() * addtitleModalSizeH / 2)
            frame.adminbuttons.addtitle.modalframe:SetTitle("")
            frame.adminbuttons.addtitle.modalframe:ShowCloseButton(false)

            frame.adminbuttons.addtitle.modalframe.Paint = function(self, w, h)
                draw.RoundedBox(0, 0, 0, w, h, bgColor2)
                draw.RoundedBox(0, 0, 0, w, h, bgColorL)
                draw.RoundedBox(0, 0, h - 50, w, 50, bgColorL)
            end

            frame.adminbuttons.addtitle.modalframe.tabs = vgui.Create("DPropertySheet", frame.adminbuttons.addtitle.modalframe)
            frame.adminbuttons.addtitle.modalframe.tabs:SetSize(frame.adminbuttons.addtitle.modalframe:GetWide(), frame.adminbuttons.addtitle.modalframe:GetTall() - 50)
            frame.adminbuttons.addtitle.modalframe.tabs:SetPos(0, -25)
            frame.adminbuttons.addtitle.modalframe.tabs.Paint = function(self, w, h) return end
            frame.adminbuttons.addtitle.modalframe.tabs.titlesanims = vgui.Create("DPanel", frame.adminbuttons.addtitle.modalframe.tabs)
            frame.adminbuttons.addtitle.modalframe.tabs.titlesanims:SetSize(frame.adminbuttons.addtitle.modalframe.tabs:GetWide(), frame.adminbuttons.addtitle.modalframe.tabs:GetTall())
            frame.adminbuttons.addtitle.modalframe.tabs.titlesanims:SetPos(0, 0)

            frame.adminbuttons.addtitle.modalframe.tabs.titlesanims.Paint = function(self, w, h)
                draw.SimpleText(TitleStore.Core.Translation["Title"].."/"..TitleStore.Core.Translation["Animation"], "titlestore25", 10, 25, white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end

            frame.adminbuttons.addtitle.modalframe.tabs:GetChildren()[1]:Hide()
            frame.adminbuttons.addtitle.modalframe.tabs.titletxt = vgui.Create("DTextEntry", frame.adminbuttons.addtitle.modalframe.tabs.titlesanims)
            frame.adminbuttons.addtitle.modalframe.tabs.titletxt:SetPos(10, 10 + draw.GetFontHeight("titlestore25") * 2)
            frame.adminbuttons.addtitle.modalframe.tabs.titletxt:SetSize(frame.adminbuttons.addtitle.modalframe.tabs:GetWide() - 20, 30)

            frame.adminbuttons.addtitle.modalframe.tabs.titletxt.OnEnter = function(self)
                local CustomTitle = self:GetText()
            end

            frame.adminbuttons.addtitle.modalframe.tabs.titletxt.Paint = function(self, w, h)
                draw.RoundedBox(0, 0, 0, w, h, bgColor2)
                self:DrawTextEntryText(white, white, white)
            end

            frame.adminbuttons.addtitle.modalframe.tabs.titleanim = vgui.Create("DComboBox", frame.adminbuttons.addtitle.modalframe.tabs.titlesanims)
            frame.adminbuttons.addtitle.modalframe.tabs.titleanim:SetPos(10, 50 + draw.GetFontHeight("titlestore25") * 2)
            frame.adminbuttons.addtitle.modalframe.tabs.titleanim:SetSize(frame.adminbuttons.addtitle.modalframe.tabs:GetWide() - 20, 30)
            frame.adminbuttons.addtitle.modalframe.tabs.titleanim:SetTextColor(white)

            frame.adminbuttons.addtitle.modalframe.tabs.titleanim.OnSelect = function(panel, index, value)
                frame.adminbuttons.addtitle.modalframe.tabs.titleanim:SetValue(value)
            end

            frame.adminbuttons.addtitle.modalframe.tabs.titleanim.Paint = function(self, w, h)
                draw.RoundedBox(0, 0, 0, w, h, bgColor2)
            end

            for k, v in pairs(TitleStore.Config.Animations) do
                frame.adminbuttons.addtitle.modalframe.tabs.titleanim:AddChoice(k)
            end

            frame.adminbuttons.addtitle.modalframe.tabs.titleanim:SetValue(TitleStore.Core.Translation["None"])
            frame.adminbuttons.addtitle.modalframe.tabs:AddSheet(TitleStore.Core.Translation["Title"].."/"..TitleStore.Core.Translation["Animation"], frame.adminbuttons.addtitle.modalframe.tabs.titlesanims, "icon16/cross.png")
            frame.adminbuttons.addtitle.modalframe.tabs.switches = vgui.Create("DPanel", frame.adminbuttons.addtitle.modalframe.tabs)
            frame.adminbuttons.addtitle.modalframe.tabs.switches:SetSize(frame.adminbuttons.addtitle.modalframe.tabs:GetWide(), frame.adminbuttons.addtitle.modalframe.tabs:GetTall())
            frame.adminbuttons.addtitle.modalframe.tabs.switches:SetPos(0, 0)

            frame.adminbuttons.addtitle.modalframe.tabs.switches.Paint = function(self, w, h)
                draw.SimpleText(TitleStore.Core.Translation["Rainbow"].."/"..TitleStore.Core.Translation["Spin"], "titlestore25", 10, 25, white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                draw.SimpleText(TitleStore.Core.Translation["Rainbow"], "titlestore25", w * 0.15, 80, white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                draw.SimpleText(TitleStore.Core.Translation["Spin"], "titlestore25", w - w * 0.15 - frame.adminbuttons.addtitle.modalframe.tabs:GetWide() * 0.2, 80, white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end

            frame.adminbuttons.addtitle.modalframe.tabs.rainbowswitch = vgui.Create("olib_titlestore_button_toggle", frame.adminbuttons.addtitle.modalframe.tabs.switches)
            frame.adminbuttons.addtitle.modalframe.tabs.rainbowswitch:SetPos(frame.adminbuttons.addtitle.modalframe.tabs:GetWide() * 0.15, 80 + draw.GetFontHeight("titlestore25"))

            frame.adminbuttons.addtitle.modalframe.tabs.rainbowswitch.DoClick = function(self)
                self:Toggle()
            end

            frame.adminbuttons.addtitle.modalframe.tabs.rainbowswitch.whitecolor = white
            frame.adminbuttons.addtitle.modalframe.tabs.rainbowswitch.bgcolor = bgColor2
            frame.adminbuttons.addtitle.modalframe.tabs.rainbowswitch.buttonbgcolor = borderColor
            frame.adminbuttons.addtitle.modalframe.tabs.spinswitch = vgui.Create("olib_titlestore_button_toggle", frame.adminbuttons.addtitle.modalframe.tabs.switches)
            frame.adminbuttons.addtitle.modalframe.tabs.spinswitch:SetPos(frame.adminbuttons.addtitle.modalframe.tabs:GetWide() - frame.adminbuttons.addtitle.modalframe.tabs:GetWide() * 0.2 - frame.adminbuttons.addtitle.modalframe.tabs:GetWide() * 0.15 - 10, 80 + draw.GetFontHeight("titlestore25"))

            frame.adminbuttons.addtitle.modalframe.tabs.spinswitch.DoClick = function(self)
                self:Toggle()
            end

            frame.adminbuttons.addtitle.modalframe.tabs.spinswitch.whitecolor = white
            frame.adminbuttons.addtitle.modalframe.tabs.spinswitch.bgcolor = bgColor2
            frame.adminbuttons.addtitle.modalframe.tabs.spinswitch.buttonbgcolor = borderColor
            frame.adminbuttons.addtitle.modalframe.tabs:AddSheet("Switches", frame.adminbuttons.addtitle.modalframe.tabs.switches, "icon16/cross.png")
            frame.adminbuttons.addtitle.modalframe.tabs.fontcolor = vgui.Create("DPanel", frame.adminbuttons.addtitle.modalframe.tabs)
            frame.adminbuttons.addtitle.modalframe.tabs.fontcolor:SetSize(frame.adminbuttons.addtitle.modalframe.tabs:GetWide(), frame.adminbuttons.addtitle.modalframe.tabs:GetTall())
            frame.adminbuttons.addtitle.modalframe.tabs.fontcolor:SetPos(0, 0)

            frame.adminbuttons.addtitle.modalframe.tabs.fontcolor.Paint = function(self, w, h)
                draw.SimpleText(TitleStore.Core.Translation["Font"].."/"..TitleStore.Core.Translation["Color"], "titlestore25", 10, 25, white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

                return
            end

            frame.adminbuttons.addtitle.modalframe.tabs.titlefont = vgui.Create("DComboBox", frame.adminbuttons.addtitle.modalframe.tabs.fontcolor)
            frame.adminbuttons.addtitle.modalframe.tabs.titlefont:SetPos(10, 10 + draw.GetFontHeight("titlestore25") * 2)
            frame.adminbuttons.addtitle.modalframe.tabs.titlefont:SetSize(frame.adminbuttons.addtitle.modalframe.tabs:GetWide() - 20, 30)
            frame.adminbuttons.addtitle.modalframe.tabs.titlefont:SetValue(TitleStore.Core.Translation["Font"])
            frame.adminbuttons.addtitle.modalframe.tabs.titlefont:SetTextColor(white)

            frame.adminbuttons.addtitle.modalframe.tabs.titlefont.OnSelect = function(panel, index, value)
                if TitleStore.Config.Fonts[value] then
                    frame.adminbuttons.addtitle.modalframe.tabs.titlefont:SetValue(value)
                end
            end

            frame.adminbuttons.addtitle.modalframe.tabs.titlefont.Paint = function(self, w, h)
                draw.RoundedBox(0, 0, 0, w, h, bgColor2)
            end

            frame.adminbuttons.addtitle.modalframe.tabs.titlefont:AddChoice(TitleStore.Config.DefaultTitleFont)

            for k, v in pairs(TitleStore.Config.Fonts) do
                frame.adminbuttons.addtitle.modalframe.tabs.titlefont:AddChoice(k)
            end

            frame.adminbuttons.addtitle.modalframe.tabs.titlefont:SetValue(TitleStore.Config.DefaultTitleFont)
            frame.adminbuttons.addtitle.modalframe.tabs.colorpicker = vgui.Create("DColorMixer", frame.adminbuttons.addtitle.modalframe.tabs.fontcolor)
            frame.adminbuttons.addtitle.modalframe.tabs.colorpicker:SetPos(10, 55 + draw.GetFontHeight("titlestore25") * 2)
            frame.adminbuttons.addtitle.modalframe.tabs.colorpicker:SetSize(frame.adminbuttons.addtitle.modalframe.tabs:GetWide() - 20, frame.adminbuttons.addtitle.modalframe.tabs:GetTall() - 105 + draw.GetFontHeight("titlestore25") * 2)
            frame.adminbuttons.addtitle.modalframe.tabs.colorpicker:SetPalette(false)
            frame.adminbuttons.addtitle.modalframe.tabs.colorpicker:SetAlphaBar(false)

            frame.adminbuttons.addtitle.modalframe.tabs:AddSheet("Extras", frame.adminbuttons.addtitle.modalframe.tabs.fontcolor, "icon16/cross.png")
            frame.adminbuttons.addtitle.modalframe.tabs.no = vgui.Create("DButton", frame.adminbuttons.addtitle.modalframe)
            frame.adminbuttons.addtitle.modalframe.tabs.no:SetPos(frame.adminbuttons.addtitle.modalframe:GetWide() - 100, frame.adminbuttons.addtitle.modalframe:GetTall() - 50)
            frame.adminbuttons.addtitle.modalframe.tabs.no:SetSize(100, 50)
            frame.adminbuttons.addtitle.modalframe.tabs.no:SetText("")

            frame.adminbuttons.addtitle.modalframe.tabs.no.Paint = function(self, w, h)
                draw.SimpleText(string.upper(TitleStore.Core.Translation["Cancel"]), "titlestore25", w / 2, h / 2, red, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end

            frame.adminbuttons.addtitle.modalframe.tabs.no.DoClick = function()
                modalOpen = false
                frame.adminbuttons.addtitle.modalframe:Remove()
            end

            local modalSheet = 1
            frame.adminbuttons.addtitle.modalframe.tabs.prev = vgui.Create("DButton", frame.adminbuttons.addtitle.modalframe)
            frame.adminbuttons.addtitle.modalframe.tabs.prev:SetPos(frame.adminbuttons.addtitle.modalframe:GetWide() - 300, frame.adminbuttons.addtitle.modalframe:GetTall() - 50)
            frame.adminbuttons.addtitle.modalframe.tabs.prev:SetSize(100, 50)
            frame.adminbuttons.addtitle.modalframe.tabs.prev:SetText("")

            frame.adminbuttons.addtitle.modalframe.tabs.prev.Paint = function(self, w, h)
                if modalSheet == 1 then
                    draw.SimpleText(string.upper(TitleStore.Core.Translation["Previous"]), "titlestore25", w / 2, h / 2, red, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                else
                    draw.SimpleText(string.upper(TitleStore.Core.Translation["Previous"]), "titlestore25", w / 2, h / 2, white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                end
            end

            frame.adminbuttons.addtitle.modalframe.tabs.prev.DoClick = function()
                if modalSheet == 1 then
                    modalSheet = 1
                else
                    modalSheet = modalSheet - 1
                end

                frame.adminbuttons.addtitle.modalframe.tabs:SetActiveTab(frame.adminbuttons.addtitle.modalframe.tabs:GetItems()[modalSheet]["Tab"])
            end

            frame.adminbuttons.addtitle.modalframe.tabs.next = vgui.Create("DButton", frame.adminbuttons.addtitle.modalframe)
            frame.adminbuttons.addtitle.modalframe.tabs.next:SetPos(frame.adminbuttons.addtitle.modalframe:GetWide() - 200, frame.adminbuttons.addtitle.modalframe:GetTall() - 50)
            frame.adminbuttons.addtitle.modalframe.tabs.next:SetSize(100, 50)
            frame.adminbuttons.addtitle.modalframe.tabs.next:SetText("")

            frame.adminbuttons.addtitle.modalframe.tabs.next.Paint = function(self, w, h)
                if frame.adminbuttons.addtitle.modalframe.tabs:GetActiveTab() == frame.adminbuttons.addtitle.modalframe.tabs:GetItems()[3]["Tab"] then
                    draw.SimpleText(string.upper(TitleStore.Core.Translation["Add"]), "titlestore25", w / 2, h / 2, green, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                else
                    draw.SimpleText(string.upper(TitleStore.Core.Translation["Next"]), "titlestore25", w / 2, h / 2, white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                end
            end
            local currentAdded = {}
            frame.adminbuttons.addtitle.modalframe.tabs.next.DoClick = function()
                if modalSheet == 3 then
                    modalSheet = 1
                    net.Start("ts_adminaddtitle")
                    net.WriteTable({frame.adminbuttons.addtitle.modalframe.tabs.titletxt:GetValue(), frame.adminbuttons.addtitle.modalframe.tabs.titleanim:GetValue(), frame.adminbuttons.addtitle.modalframe.tabs.rainbowswitch:GetToggle(), frame.adminbuttons.addtitle.modalframe.tabs.spinswitch:GetToggle(), frame.adminbuttons.addtitle.modalframe.tabs.colorpicker:GetColor(), frame.adminbuttons.addtitle.modalframe.tabs.titlefont:GetValue()})
                    net.WriteString(steamid)
                    net.SendToServer()
                    modalOpen = false

                    currentAdded = {
                        ["Title"] = frame.adminbuttons.addtitle.modalframe.tabs.titletxt:GetValue(),
                        ["Animation"] = frame.adminbuttons.addtitle.modalframe.tabs.titleanim:GetValue(),
                        ["Rainbow"] = frame.adminbuttons.addtitle.modalframe.tabs.rainbowswitch:GetToggle(),
                        ["Spinning"] = frame.adminbuttons.addtitle.modalframe.tabs.spinswitch:GetToggle(),
                        ["Color"] = frame.adminbuttons.addtitle.modalframe.tabs.colorpicker:GetColor(),
                        ["Font"] = frame.adminbuttons.addtitle.modalframe.tabs.titlefont:GetValue(),
                        ["Refund"] = 0
                    }

                    frame.adminbuttons.addtitle.modalframe:Remove()

                    net.Receive("ts_adminaddtitlereturn", function()

                            usertitles[steamid][#usertitles[steamid] + 1] = currentAdded

                            usertitles[steamid][#usertitles[steamid]]["rowid"] = net.ReadInt(32)
                            loadTitles(steamid)

                    end)
                else
                    if modalSheet == 1 then
                        if string.len(frame.adminbuttons.addtitle.modalframe.tabs.titletxt:GetValue()) < 1 then
                            MutinyChat.AddText("Titles", TitleStore.Config.PrefixColor, TitleStore.Config.Prefix .. ": ", white, TitleStore.Core.Translation["NeedToApplyTitle"])
                            notification.AddLegacy(TitleStore.Core.Translation["NeedToApplyTitle"], NOTIFY_HINT, 2)

                            return
                        end
                    end

                    modalSheet = modalSheet + 1
                end

                frame.adminbuttons.addtitle.modalframe.tabs:SetActiveTab(frame.adminbuttons.addtitle.modalframe.tabs:GetItems()[modalSheet]["Tab"])
            end

            frame.adminbuttons.addtitle.modalframe.tabs.OnRemove = function()
                modalOpen = false
                frame.titles:SetVisible(true)
            end

            frame.adminbuttons.addtitle.modalframe.tabs:MoveToFront()
        end

        frame.close = vgui.Create("DButton", frame.titles)
        frame.close:SetPos(frame.titles:GetWide() - 100, frame.titles:GetTall() - 50)
        frame.close:SetSize(100, 50)
        frame.close:SetText("")

        frame.close.Paint = function(self, w, h)
            draw.SimpleText(string.upper(TitleStore.Core.Translation["Close"]), "titlestore25", w / 2, h / 2, white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end

        frame.close.DoClick = function()
            if not modalOpen then
                frame:Close()

                if hook.GetTable()["CalcView"]["TitleStore_PreviewTitle" .. LocalPlayer():EntIndex()] ~= nil then
                    hook.Remove("CalcView", "TitleStore_PreviewTitle" .. LocalPlayer():EntIndex())
                end

                if hook.GetTable()["PostPlayerDraw"]["TitleStore_DrawPreviewTitle" .. LocalPlayer():EntIndex()] ~= nil then
                    hook.Remove("PostPlayerDraw", "TitleStore_DrawPreviewTitle" .. LocalPlayer():EntIndex())
                end

                ply.titleIsPreview = false
            end
        end

        hook.Add("CalcView", "TitleStore_PreviewTitle" .. LocalPlayer():EntIndex(), function(ply, pos, angles, fov)
            local view = {}
            lerppos = LerpVector(6 * FrameTime(), lerppos, EntGetPos(ply) - (Angle(0, EntGetAngles(ply).y, 0):Forward() * 70 + Angle(0, EntGetAngles(ply).y, 0):Right() * -23 - Angle(0, EntGetAngles(ply).y, 0):Up() * 70.97958))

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

        hook.Add("PostPlayerDraw", "TitleStore_DrawPreviewTitle" .. LocalPlayer():EntIndex(), function(ply)

            if (not IsValid(ply)) then return end
            if (not EntAlive(ply)) then return end
            if ply ~= LocalPlayer() then return end
            if EntGetPos(LocalPlayer()):Distance(EntGetPos(ply)) > 750 then return end
            local pos
            local offset = Vector(0, 0, 14 + TitleStore.Config.Height)

            if ply:LookupBone("ValveBiped.Bip01_Head1") ~= nil then
                pos = ply:GetBonePosition(ply:LookupBone("ValveBiped.Bip01_Head1")) + offset
            else
                pos = EntGetPos(ply) + Vector(0, 0, 75 + TitleStore.Config.Height)
            end

            if selectedTitle[2] ~= nil then
                TitleStore.Animations.Table[selectedTitle[1].Animation or "None"](LocalPlayer(), selectedTitle[1].Title or TitleStore.Core.Translation["SelectTitle"], selectedTitle[1].Color or white, tobool(selectedTitle[1].Spinning) or false, tobool(selectedTitle[1].Rainbow) or false, selectedTitle[1].Font or TitleStore.Config.DefaultTitleFont)
            else
                TitleStore.Animations.Table["None"](LocalPlayer(), TitleStore.Core.Translation["SelectTitle"], white, false, false, TitleStore.Config.DefaultTitleFont)
            end
        end)
    end
end)
