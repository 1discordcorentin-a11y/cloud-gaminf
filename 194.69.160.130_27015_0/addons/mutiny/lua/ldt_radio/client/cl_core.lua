-- oink.industries
-- lua source: addons/mutiny/lua/ldt_radio/client/cl_core.lua

local IsValid = IsValid

LDT_Radio.NotificationPanel = nil

function LDT_Radio.NewStation(url, country, index, ent)
    net.Start("LDT_Radio_RadioInfo")
		net.WriteEntity(ent)
		net.WriteString(url)
		net.WriteString(country)
		net.WriteUInt(index, 16)
	net.SendToServer()
end

function LDT_Radio.SetDisabled(disabled)
    LDT_Radio.RadiosDisabled = disabled and true or false
    if not disabled then return end

    local list = LDT_Radio.RadiosNearYour
    if not list then return end

    for i = #list, 1, -1 do
        local v = list[i]
        if IsValid(v.Station) then v.Station:Stop() end
        if IsValid(v.Ent) then
            v.Ent.g_station = nil
            v.Ent.turningOnMusic = false
        end
        table.remove(list, i)
    end

    timer.Stop("LDT_Radio.CreateParticles")
end

local function ShowNotification(text)
    if IsValid(LDT_Radio.NotificationPanel) then return end
    LDT_Radio.NotificationPanel = vgui.Create( "DPanel" )
    LDT_Radio.NotificationPanel:SetPos(LDT_Radio.GetWidth(1919.9), LDT_Radio.GetHeight(300))
    LDT_Radio.NotificationPanel:SetSize(LDT_Radio.GetWidth(300), LDT_Radio.GetHeight(50) )
    LDT_Radio.NotificationPanel:SetMouseInputEnabled(false)
    local ActivatedAnim = false
    LDT_Radio.NotificationPanel.Paint = function(me, w, h)
        draw.RoundedBox( 0, 0, 0, w, h, LDT_Radio.Config.GreyThird )
        local length = draw.SimpleText(text,"WorkSans30", w*0.07, h*0.475, LDT_Radio.Config.White, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        if length > 265 and not ActivatedAnim then
            ActivatedAnim = true
            LDT_Radio.NotificationPanel:SetWide(length+35)
            LDT_Radio.NotificationPanel:MoveTo(LDT_Radio.GetWidth(1920-(length+35)), LDT_Radio.GetHeight(300), 0.3, 0, -1, function(_,self)
                LDT_Radio.NotificationPanel:MoveTo(LDT_Radio.GetWidth(1920), LDT_Radio.GetHeight(300), 0.3, 3, -1, function(_,self)
                    self:Remove()
                end)
            end)
        elseif length < 270 and not ActivatedAnim then
            ActivatedAnim = true
            LDT_Radio.NotificationPanel:MoveTo(LDT_Radio.GetWidth(1920-300), LDT_Radio.GetHeight(300), 0.3, 0, -1, function(_,self)
                LDT_Radio.NotificationPanel:MoveTo(LDT_Radio.GetWidth(1920), LDT_Radio.GetHeight(300), 0.3, 3, -1, function(_,self)
                    self:Remove()
                end)
            end)
        end
    end

    LDT_Radio.NotificationPanel.accentBar = vgui.Create( "DPanel",LDT_Radio.NotificationPanel )
    LDT_Radio.NotificationPanel.accentBar:Dock(LEFT)
    LDT_Radio.NotificationPanel.accentBar:SetWide(LDT_Radio.GetWidth(10))
    LDT_Radio.NotificationPanel.accentBar.Paint = function(me, w, h)
        draw.RoundedBox( 0, 0, 0, w, h, LDT_Radio.Config.Blue )
    end
end

net.Receive("LDT_Radio_ShowVehicleNotification", function()
    ShowNotification(string.Replace(LDT_Radio.GetLanguange("NotificationText"),"[KEY]",string.upper(input.GetKeyName( LDT_Radio.Config.OpenCarRadioButton ))))
end)

net.Receive("LDT_Radio_SendFavouriteRadios",function()
    local tableSize = net.ReadUInt(16)
    for i = 1, tableSize do
        local country = net.ReadString()
        local index = net.ReadUInt(10)
        LDT_Radio.FavouriteRadios[i] = {country,index}
    end

end)

hook.Add( "OnPlayerChat", "LDT_Radio.DisableEnableRadios", function( ply, strText, bTeam, bDead )
    if LDT_Radio.LocalPly == nil then
        LDT_Radio.LocalPly = LocalPlayer()
    end
    if ply != LDT_Radio.LocalPly then return end

	strText = string.lower( strText )

	if strText == string.lower("!"..LDT_Radio.Config.DisableCommand) or strText == string.lower("/"..LDT_Radio.Config.DisableCommand) then
        LDT_Radio.SetDisabled(true)
        LDT_Radio.LocalPly:ChatPrint(MutinyChat.Format("Radio",  "{blue MUTINY: } Radio's {red Disabled}" ))
        return true
    end

    if strText == string.lower("!"..LDT_Radio.Config.EnableCommand) or strText == string.lower("/"..LDT_Radio.Config.EnableCommand) then
        LDT_Radio.SetDisabled(false)
        LDT_Radio.LocalPly:ChatPrint(MutinyChat.Format("Radio",  "{blue MUTINY: } Radio's {green Enabled}" ))
        return true
    end
end )

