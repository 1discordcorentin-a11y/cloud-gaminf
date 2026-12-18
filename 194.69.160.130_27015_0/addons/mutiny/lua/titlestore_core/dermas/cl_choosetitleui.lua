-- oink.industries
-- lua source: addons/mutiny/lua/titlestore_core/dermas/cl_choosetitleui.lua
local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local EntGetAngles = EntMeta.GetAngles
local EntAlive = EntMeta.Alive
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer

net.Receive("ts_choosetitlederma", function()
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
        local titlemaxs = net.ReadInt(32)
        local currentselected = 1
        local loadedtitles = {}
        local modalopen = false
        if titlemaxs == 0 then titlemaxs = 1 end
        net.Receive("ts_sendtitledata", function()
            loadedtitles[currentselected] = net.ReadTable()
        end)

        local borderColor = Color(24, 65, 100, 255)
        local bgColor = Color(20, 20, 20, 248)
        local white = Color(255, 255, 255, 255)
        local red = Color(200, 100, 100)
        local green = Color(100,200,100)
        local settingscol = Color(30,30,30,250)
        local frame = vgui.Create("DFrame")
        frame:SetPos(0, 0)
        frame:SetSize(ScrW(), 50)

        frame.OnClose = function()
            if hook.GetTable()["CalcView"]["TitleStore_PreviewTitle" .. LocalPlayer():EntIndex()] ~= nil then
                hook.Remove("CalcView", "TitleStore_PreviewTitle" .. LocalPlayer():EntIndex())
            end

            if hook.GetTable()["PostPlayerDraw"]["TitleStore_DrawPreviewTitle" .. LocalPlayer():EntIndex()] ~= nil then
                hook.Remove("PostPlayerDraw", "TitleStore_DrawPreviewTitle" .. LocalPlayer():EntIndex())
            end

            ply.titleIsPreview = false
        end

        frame:MakePopup()

        frame.Paint = function(self, w, h)
            draw.RoundedBox(0, 0, 0, w, h, bgColor)
            TitleStore.Core.BlurFunc(frame, 0.1)
            draw.RoundedBox(0, 0, 47, w, 3, borderColor)
            draw.SimpleText(currentselected, "titlestore30", 47, h / 2, white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

            if #loadedtitles == 0 then
                draw.SimpleText(TitleStore.Core.Translation["NoTitlesOwned"], "titlestore30", 100, h / 2, white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end
        end

        frame:SetDraggable(false)
        frame:SetTitle("")
        frame:ShowCloseButton(false)
        frame.leftarrow = vgui.Create("DButton", frame)
        frame.leftarrow:SetPos(5, 5)
        frame.leftarrow:SetSize(40, 40)

        frame.leftarrow.Paint = function(self, w, h)
            if self:IsHovered() then
                draw.SimpleText("<", "titlestore30", w / 2, h / 2, borderColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            else
                draw.SimpleText("<", "titlestore30", w / 2, h / 2, white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
        end

        frame.leftarrow:SetText("")

        frame.leftarrow.DoClick = function()
            currentselected = currentselected - 1

            if currentselected < 1 then
                currentselected = titlemaxs
            end

            if loadedtitles[currentselected] == nil then
                net.Start("ts_requesttitledata")
                net.WriteInt(currentselected, 32)
                net.SendToServer()
            else
            end
        end

        frame.rightarrow = vgui.Create("DButton", frame)
        frame.rightarrow:SetPos(50, 5)
        frame.rightarrow:SetSize(40, 40)

        frame.rightarrow.Paint = function(self, w, h)
            if self:IsHovered() then
                draw.SimpleText(">", "titlestore30", w / 2, h / 2, borderColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            else
                draw.SimpleText(">", "titlestore30", w / 2, h / 2, white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
        end

        frame.rightarrow:SetText("")

        frame.rightarrow.DoClick = function()
            currentselected = currentselected + 1

            if currentselected > titlemaxs then
                currentselected = 1
            end

            if loadedtitles[currentselected] == nil then
                net.Start("ts_requesttitledata")
                net.WriteInt(currentselected, 32)
                net.SendToServer()
            else
            end
        end

        net.Start("ts_requesttitledata")
        net.WriteInt(1, 32)
        net.SendToServer()

        local settingsPopupOpen = false
        frame.settingsbutton = vgui.Create("DButton", frame)
        frame.settingsbutton:SetSize(100, 40)
        frame.settingsbutton:SetPos(frame:GetWide() - 340, 5)
        frame.settingsbutton:SetText("")

        frame.settingsbutton.Paint = function(self, w, h)
            if self:IsHovered() then
                draw.SimpleText(string.upper(TitleStore.Core.Translation["Settings"]), "titlestore25", w / 2, h / 2, borderColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            else
                draw.SimpleText(string.upper(TitleStore.Core.Translation["Settings"]), "titlestore25", w / 2, h / 2, white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
        end

        local settingsframe

        frame.settingsbutton.DoClick = function(self, w, h)
            if not settingsPopupOpen then
                settingsPopupOpen = true
                settingsframe = vgui.Create("DFrame")
                settingsframe:SetSize(550, 600)
                settingsframe:SetPos(frame:GetWide() - 290 - 275, 60)
                settingsframe:ShowCloseButton(false)
                settingsframe:SetTitle("")
                settingsframe:SetDraggable(false)

                settingsframe.OnClose = function()
                    settingsPopupOpen = false
                end

                settingsframe.Paint = function(self, w, h)

                    surface.SetDrawColor(settingscol)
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
                            y = 600
                        },
                        {
                            x = 0,
                            y = 600
                        },
                        {
                            x = 0,
                            y = 20
                        }
                    })
                end

                settingsframe.scrollpanel = vgui.Create("DScrollPanel", settingsframe)
                settingsframe.scrollpanel:SetSize(500, 500)
                settingsframe.scrollpanel:SetPos(25, 45)
                settingsframe.scrollpanel.Paint = function(s, w, h) end
                settingsframe.scrollpanel.sheet = vgui.Create("DIconLayout", settingsframe.scrollpanel)
                settingsframe.scrollpanel.sheet:SetSize(settingsframe.scrollpanel:GetWide(), settingsframe.scrollpanel:GetTall())

                settingsframe.scrollpanel.sheet.enabletitle = vgui.Create("DPanel", settingsframe.scrollpanel.sheet)
                settingsframe.scrollpanel.sheet.enabletitle:SetSize(settingsframe.scrollpanel.sheet:GetWide(), 75)

                settingsframe.scrollpanel.sheet.enabletitle.Paint = function(s, w, h)
                    draw.SimpleText(string.upper(TitleStore.Core.Translation["TitleEnabled"]), "titlestore25", 5, 5, white)
                    draw.SimpleText(TitleStore.Core.Translation["TitleEnabledDesc"], "titlestore15", 5, 5 + draw.GetFontHeight("titlestore25"), white)
                end

                settingsframe.scrollpanel.sheet.enabletitle.button = vgui.Create("olib_titlestore_button_toggle", settingsframe.scrollpanel.sheet.enabletitle)
                settingsframe.scrollpanel.sheet.enabletitle.button:SetPos(settingsframe.scrollpanel:GetWide() - 100, 5 + (draw.GetFontHeight("titlestore25") + draw.GetFontHeight("titlestore15")) / 2 - 11)
                settingsframe.scrollpanel.sheet.enabletitle.button:SetToggle(true)

                settingsframe.scrollpanel.sheet.enabletitle.button.DoClick = function(self)
                    self:SetToggle(not self:GetToggle())
                    TitleStore.Core.ClientsideConfig["titleenabled"] = self:GetToggle()
                    net.Start("ts_toggletitle")
                    net.WriteBool(TitleStore.Core.ClientsideConfig["titleenabled"])
                    net.SendToServer()
                end

                settingsframe.scrollpanel.sheet:Add(settingsframe.scrollpanel.sheet.enabletitle)
                settingsframe.scrollpanel.sheet.enabletitle.button:SetToggle(TitleStore.Core.ClientsideConfig["titleenabled"])
                settingsframe.scrollpanel.sheet.enabletitles = vgui.Create("DPanel", settingsframe.scrollpanel.sheet)
                settingsframe.scrollpanel.sheet.enabletitles:SetSize(settingsframe.scrollpanel.sheet:GetWide(), 75)

                settingsframe.scrollpanel.sheet.enabletitles.Paint = function(s, w, h)
                    draw.SimpleText(string.upper(TitleStore.Core.Translation["OthersTitlesVisible"]), "titlestore25", 5, 5, white)
                    draw.SimpleText(TitleStore.Core.Translation["OthersTitlesVisibleDesc"], "titlestore15", 5, 5 + draw.GetFontHeight("titlestore25"), white)
                end

                settingsframe.scrollpanel.sheet.enabletitles.button = vgui.Create("olib_titlestore_button_toggle", settingsframe.scrollpanel.sheet.enabletitles)
                settingsframe.scrollpanel.sheet.enabletitles.button:SetPos(settingsframe.scrollpanel:GetWide() - 100, 5 + (draw.GetFontHeight("titlestore25") + draw.GetFontHeight("titlestore15")) / 2 - 11)
                settingsframe.scrollpanel.sheet.enabletitles.button:SetToggle(true)

                settingsframe.scrollpanel.sheet.enabletitles.button.DoClick = function(self)
                    self:SetToggle(not self:GetToggle())
                    TitleStore.Core.ClientsideConfig["otherstitleenabled"] = self:GetToggle()
                end

                settingsframe.scrollpanel.sheet:Add(settingsframe.scrollpanel.sheet.enabletitles)
                settingsframe.scrollpanel.sheet.enabletitles.button:SetToggle(TitleStore.Core.ClientsideConfig["otherstitleenabled"])
                settingsframe.scrollpanel.sheet.enableanims = vgui.Create("DPanel", settingsframe.scrollpanel.sheet)
                settingsframe.scrollpanel.sheet.enableanims:SetSize(settingsframe.scrollpanel.sheet:GetWide(), 75)

                settingsframe.scrollpanel.sheet.enableanims.Paint = function(s, w, h)
                    draw.SimpleText(TitleStore.Core.Translation["OthersAnimationsVisible"], "titlestore25", 5, 5, white)
                    draw.SimpleText(TitleStore.Core.Translation["OthersAnimationsVisibleDesc"], "titlestore15", 5, 5 + draw.GetFontHeight("titlestore25"), white)
                end

                settingsframe.scrollpanel.sheet.enableanims.button = vgui.Create("olib_titlestore_button_toggle", settingsframe.scrollpanel.sheet.enableanims)
                settingsframe.scrollpanel.sheet.enableanims.button:SetPos(settingsframe.scrollpanel:GetWide() - 100, 5 + (draw.GetFontHeight("titlestore25") + draw.GetFontHeight("titlestore15")) / 2 - 11)
                settingsframe.scrollpanel.sheet.enableanims.button:SetToggle(true)

                settingsframe.scrollpanel.sheet.enableanims.button.DoClick = function(self)
                    self:SetToggle(not self:GetToggle())
                    TitleStore.Core.ClientsideConfig["animationsenabled"] = self:GetToggle()
                end

                settingsframe.scrollpanel.sheet:Add(settingsframe.scrollpanel.sheet.enableanims)
                settingsframe.scrollpanel.sheet.enableanims.button:SetToggle(TitleStore.Core.ClientsideConfig["animationsenabled"])
                settingsframe.scrollpanel.sheet.seeowntitle = vgui.Create("DPanel", settingsframe.scrollpanel.sheet)
                settingsframe.scrollpanel.sheet.seeowntitle:SetSize(settingsframe.scrollpanel.sheet:GetWide(), 75)

                settingsframe.scrollpanel.sheet.seeowntitle.Paint = function(s, w, h)
                    draw.SimpleText(string.upper(TitleStore.Core.Translation["OwnedTitleVisible"]), "titlestore25", 5, 5, white)
                    draw.SimpleText(TitleStore.Core.Translation["OwnedTitleVisibleDesc"], "titlestore15", 5, 5 + draw.GetFontHeight("titlestore25"), white)
                end

                settingsframe.scrollpanel.sheet.seeowntitle.button = vgui.Create("olib_titlestore_button_toggle", settingsframe.scrollpanel.sheet.seeowntitle)
                settingsframe.scrollpanel.sheet.seeowntitle.button:SetPos(settingsframe.scrollpanel:GetWide() - 100, 5 + (draw.GetFontHeight("titlestore25") + draw.GetFontHeight("titlestore15")) / 2 - 11)
                settingsframe.scrollpanel.sheet.seeowntitle.button:SetToggle(true)

                settingsframe.scrollpanel.sheet.seeowntitle.button.DoClick = function(self)
                    self:SetToggle(not self:GetToggle())
                    TitleStore.Core.ClientsideConfig["owntitlevisible"] = self:GetToggle()
                end

                settingsframe.scrollpanel.sheet.seeowntitle.button:SetToggle(TitleStore.Core.ClientsideConfig["owntitlevisible"])
                settingsframe.scrollpanel.sheet.titleviewdistance = vgui.Create("DPanel", settingsframe.scrollpanel.sheet)
                settingsframe.scrollpanel.sheet.titleviewdistance:SetSize(settingsframe.scrollpanel.sheet:GetWide(), 75)

                settingsframe.scrollpanel.sheet.titleviewdistance.Paint = function(s, w, h)
                    draw.SimpleText(string.upper(TitleStore.Core.Translation["TitlesRange"]), "titlestore25", 5, 5, white)
                    draw.SimpleText(TitleStore.Core.Translation["TitlesRangeDesc"], "titlestore15", 5, 5 + draw.GetFontHeight("titlestore25"), white)
                end

                settingsframe.scrollpanel.sheet.titleviewdistance.titledistance = vgui.Create("DNumSlider", settingsframe.scrollpanel.sheet.titleviewdistance)
                settingsframe.scrollpanel.sheet.titleviewdistance.titledistance:SetPos(settingsframe.scrollpanel:GetWide() - 180, 5 + (draw.GetFontHeight("titlestore25") + draw.GetFontHeight("titlestore15")) / 2 - 8)
                settingsframe.scrollpanel.sheet.titleviewdistance.titledistance:SetSize(150, 16)
                settingsframe.scrollpanel.sheet.titleviewdistance.titledistance:SetText("")
                settingsframe.scrollpanel.sheet.titleviewdistance.titledistance:SetMin(0)
                settingsframe.scrollpanel.sheet.titleviewdistance.titledistance:SetMax(999)
                settingsframe.scrollpanel.sheet.titleviewdistance.titledistance:SetDecimals(0)

                settingsframe.scrollpanel.sheet.titleviewdistance.titledistance.Slider.Paint = function(self, w, h)
                    draw.RoundedBox(7, 0, 0, w, h, bgColor)
                end

                settingsframe.scrollpanel.sheet.titleviewdistance.titledistance_lerp = -7.5
                settingsframe.scrollpanel.sheet.titleviewdistance.titledistance_lerpto = 0
                settingsframe.scrollpanel.sheet.titleviewdistance.titledistance_circlelerp = 10
                settingsframe.scrollpanel.sheet.titleviewdistance.titledistance_circlelerpto = 0

                settingsframe.scrollpanel.sheet.titleviewdistance.titledistance.Slider.Knob.Paint = function(self, w, h)
                    draw.RoundedBox(0, 0, -3, w, h + 6, borderColor)
                    settingsframe.scrollpanel.sheet.titleviewdistance.titledistance_lerpto = -7.5
                    settingsframe.scrollpanel.sheet.titleviewdistance.titledistance_circlelerpto = 13

                    if settingsframe.scrollpanel.sheet.titleviewdistance.titledistance:IsEditing() then
                        settingsframe.scrollpanel.sheet.titleviewdistance.titledistance_lerpto = 35
                        settingsframe.scrollpanel.sheet.titleviewdistance.titledistance_circlelerpto = 20
                    end

                    settingsframe.scrollpanel.sheet.titleviewdistance.titledistance_lerp = Lerp(FrameTime() * 30, settingsframe.scrollpanel.sheet.titleviewdistance.titledistance_lerp, settingsframe.scrollpanel.sheet.titleviewdistance.titledistance_lerpto)
                    settingsframe.scrollpanel.sheet.titleviewdistance.titledistance_circlelerp = Lerp(FrameTime() * 30, settingsframe.scrollpanel.sheet.titleviewdistance.titledistance_circlelerp, settingsframe.scrollpanel.sheet.titleviewdistance.titledistance_circlelerpto)
                    surface.SetDrawColor(borderColor)
                    draw.NoTexture()
                    TitleStore.Core.drawCircle(w / 2, -settingsframe.scrollpanel.sheet.titleviewdistance.titledistance_lerp, settingsframe.scrollpanel.sheet.titleviewdistance.titledistance_circlelerpto)

                    if settingsframe.scrollpanel.sheet.titleviewdistance.titledistance_lerp > 10 then
                        draw.SimpleText(tostring(math.Round(settingsframe.scrollpanel.sheet.titleviewdistance.titledistance:GetValue())), "titlestore25", w / 2, -settingsframe.scrollpanel.sheet.titleviewdistance.titledistance_lerp, white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                    else
                        draw.SimpleText(tostring(math.Round(settingsframe.scrollpanel.sheet.titleviewdistance.titledistance:GetValue())), "titlestore15", w / 2, -settingsframe.scrollpanel.sheet.titleviewdistance.titledistance_lerp, white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                    end
                end

                settingsframe.scrollpanel.sheet.titleviewdistance.titledistance:SetText("")
                settingsframe.scrollpanel.sheet.titleviewdistance.titledistance.Label:Dock(NODOCK)
                settingsframe.scrollpanel.sheet.titleviewdistance.titledistance.Label:SetSize(0, 0)
                settingsframe.scrollpanel.sheet.titleviewdistance.titledistance.Label:SetParent(purchasemenu)
                settingsframe.scrollpanel.sheet.titleviewdistance.titledistance.Wang:SetSize(0, 0)
                settingsframe.scrollpanel.sheet.titleviewdistance.titledistance.TextArea:SetSize(0, 0)

                settingsframe.scrollpanel.sheet.titleviewdistance.titledistance.OnValueChanged = function(self, num)
                    TitleStore.Core.ClientsideConfig["titlesrange"] = math.Round(num, 0)
                end

                settingsframe.scrollpanel.sheet.titleviewdistance.titledistance:SetValue(tonumber(TitleStore.Core.ClientsideConfig["titlesrange"]))
                settingsframe.scrollpanel.sheet:Add(settingsframe.scrollpanel.sheet.seeowntitle)
                settingsframe.closebutton = vgui.Create("DButton", settingsframe)
                settingsframe.closebutton:SetSize(120, 50)
                settingsframe.closebutton:SetPos(settingsframe:GetWide() / 2 - 60, settingsframe:GetTall() - 50)
                settingsframe.closebutton:SetText("")

                settingsframe.closebutton.Paint = function(self, w, h)
                    if self:IsHovered() then
                        draw.SimpleText(string.upper(TitleStore.Core.Translation["Save"]), "titlestore25", w / 2, 23, borderColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                    else
                        draw.SimpleText(string.upper(TitleStore.Core.Translation["Save"]), "titlestore25", w / 2, h / 2, white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                    end
                end

                settingsframe.closebutton.DoClick = function(self)
                    settingsframe:Remove()
                    settingsPopupOpen = false
                    sql.Query("UPDATE titlestore_clientside_settings SET value = "..sql.SQLStr(TitleStore.Core.ClientsideConfig["titleenabled"]).." WHERE setting = 'titleenabled'")
                    sql.Query("UPDATE titlestore_clientside_settings SET value = "..sql.SQLStr(TitleStore.Core.ClientsideConfig["otherstitleenabled"]).." WHERE setting = 'otherstitleenabled'")
                    sql.Query("UPDATE titlestore_clientside_settings SET value = "..sql.SQLStr(TitleStore.Core.ClientsideConfig["animationsenabled"]).." WHERE setting = 'animationsenabled'")
                    sql.Query("UPDATE titlestore_clientside_settings SET value = "..sql.SQLStr(TitleStore.Core.ClientsideConfig["owntitlevisible"]).." WHERE setting = 'owntitlevisible'")
                    sql.Query("UPDATE titlestore_clientside_settings SET value = "..sql.SQLStr(TitleStore.Core.ClientsideConfig["titlesrange"]).." WHERE setting = 'titlesrange'")
                end
            else
                settingsPopupOpen = false
                settingsframe:Remove()
            end
        end

        frame.closebutton = vgui.Create("DButton", frame)
        frame.closebutton:SetPos(ScrW() - 110, 5)
        frame.closebutton:SetSize(100, 40)

        frame.closebutton.Paint = function(self, w, h)
            if self:IsHovered() then
                draw.SimpleText(string.upper(TitleStore.Core.Translation["Close"]), "titlestore25", w / 2, h / 2, borderColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            else
                draw.SimpleText(string.upper(TitleStore.Core.Translation["Close"]), "titlestore25", w / 2, h / 2, white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
        end

        frame.closebutton:SetText("")

        frame.closebutton.DoClick = function()
            frame:Remove()

            if hook.GetTable()["CalcView"]["TitleStore_PreviewTitle" .. LocalPlayer():EntIndex()] ~= nil then
                hook.Remove("CalcView", "TitleStore_PreviewTitle" .. LocalPlayer():EntIndex())
            end

            if hook.GetTable()["PostDrawOpaqueRenderables"]["TitleStore_DrawPreviewTitle" .. LocalPlayer():EntIndex()] ~= nil then
                hook.Remove("PostDrawOpaqueRenderables", "TitleStore_DrawPreviewTitle" .. LocalPlayer():EntIndex())
            end

            ply.titleIsPreview = false

            if settingsPopupOpen then
                settingsPopupOpen = false
                settingsframe:Remove()
            end
        end

        frame.selectbutton = vgui.Create("DButton", frame)
        frame.selectbutton:SetPos(ScrW() - 220, 5)
        frame.selectbutton:SetSize(100, 40)

        frame.selectbutton.Paint = function(self, w, h)
            if #loadedtitles == 0 then
                draw.SimpleText(string.upper(TitleStore.Core.Translation["Select"]), "titlestore25", w / 2, h / 2, red, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            else
                if self:IsHovered() then
                    draw.SimpleText(string.upper(TitleStore.Core.Translation["Select"]), "titlestore25", w / 2, h / 2, borderColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                else
                    draw.SimpleText(string.upper(TitleStore.Core.Translation["Select"]), "titlestore25", w / 2, h / 2, white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                end
            end
        end

        frame.selectbutton:SetText("")

        frame.selectbutton.DoClick = function()
            if #loadedtitles == 0 then
                MutinyChat.AddText("Titles", TitleStore.Config.PrefixColor, TitleStore.Config.Prefix .. ": ", white, TitleStore.Core.Translation["NoTitleToSelect"])
                notification.AddLegacy(TitleStore.Core.Translation["NoTitleToSelect"], NOTIFY_HINT, 2)
            else
                net.Start("ts_choosetitle")
                net.WriteInt(tonumber(loadedtitles[currentselected].rowid), 32)
                net.SendToServer()
            end
        end

        hook.Add("CalcView", "TitleStore_PreviewTitle" .. LocalPlayer():EntIndex(), function(ply, pos, angles, fov)
            local view = {}
            lerppos = LerpVector(6 * FrameTime(), lerppos, EntGetPos(ply) - (Angle(0, EntGetAngles(ply).y, 0):Forward() * 70 + Angle(0, EntGetAngles(ply).y, 0):Right() * -13 - Angle(0, EntGetAngles(ply).y, 0):Up() * 70.97958))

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

        hook.Add("PostDrawOpaqueRenderables", "TitleStore_DrawPreviewTitle" .. LocalPlayer():EntIndex(), function()

            ply = LocalPlayer()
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

            if #loadedtitles == 0 then
                TitleStore.Animations.Table["None"](LocalPlayer(), "Select Title", white, false, false, "Arial")
            else
                if loadedtitles[currentselected] ~= nil then
                    TitleStore.Animations.Table[loadedtitles[currentselected].Animation or "None"](LocalPlayer(), loadedtitles[currentselected].Title or TitleStore.Core.Translation["SelectTitle"], loadedtitles[currentselected].Color or white, tobool(loadedtitles[currentselected].Spinning) or false, tobool(loadedtitles[currentselected].Rainbow) or false, loadedtitles[currentselected].Font or "Arial")
                end
            end
        end)
    end
end)
