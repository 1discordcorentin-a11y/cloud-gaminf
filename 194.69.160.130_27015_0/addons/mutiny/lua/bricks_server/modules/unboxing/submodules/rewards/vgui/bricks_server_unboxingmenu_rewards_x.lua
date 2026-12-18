-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/submodules/rewards/vgui/bricks_server_unboxingmenu_rewards_x.lua
local LocalPlayer = LocalPlayer

local PANEL = {}

local function Scale(n, mn, mx) return BRICKS_SERVER.Func.XScale(n, mn, mx) end

function PANEL:Init()

end

function PANEL:FillPanel()
    self.panelTall = ScrH()*0.65-40

    self.header = vgui.Create("XeninUI.Panel", self)
    self.header:Dock(TOP)
    self.header:DockMargin(Scale(15), Scale(15), Scale(15), 0)
    self.header:SetTall(self.panelTall * .2)
    self.header.Paint = function(s, w, h)
        draw.RoundedBox(0, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(2))
    end

    self.topHeaderH = Scale(35)
    self.spacing = 2
    self.backWidth = (self.panelWide-50-10-(6*self.spacing))/7

    self.slotWidth = self.backWidth-20
    self.slotTall = self.slotWidth*1.2

    local dayNames = { BRICKS_SERVER.Func.L( "monday" ), BRICKS_SERVER.Func.L( "tuesday" ), BRICKS_SERVER.Func.L( "wednesday" ), BRICKS_SERVER.Func.L( "thursday" ), BRICKS_SERVER.Func.L( "friday" ), BRICKS_SERVER.Func.L( "saturday" ), BRICKS_SERVER.Func.L( "sunday" ) }

    self.content = vgui.Create( "XeninUI.Panel", self )
    self.content:Dock( FILL )
    self.content:DockMargin( Scale(25), Scale(25), Scale(25), Scale(25) )
    self.content.days = {}

    local dayWidth = self.content:GetWide()/7

    for i = 1, 7 do
        local dayPanel = vgui.Create( "XeninUI.Panel", self.content )
        dayPanel:Dock( LEFT )
        dayPanel:DockMargin( 0, 0, (i != 7 and self.spacing or 0), 0 )
        dayPanel:SetWide( self.slotWidth + Scale(20) )
        dayPanel.name = dayNames[i]

        dayPanel.header = vgui.Create("XeninUI.Panel", dayPanel)
        dayPanel.header:Dock(TOP)
        dayPanel.header:SetTall(Scale(65))
        dayPanel.header.Paint = function(s, w, h)
            draw.RoundedBoxEx(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(3), true, true, false, false)
            draw.SimpleText(dayPanel.name, "BRS_X_Unboxing_20", w/2, h/2, BRICKS_SERVER.Func.GetTheme(6, 75), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end

        dayPanel.items = vgui.Create("XeninUI.ScrollPanel", dayPanel)
        dayPanel.items:Dock(FILL)
        dayPanel.items:DockPadding(2, 2, 2, 0)
        dayPanel.items.Paint = function(s,w,h)
            draw.RoundedBoxEx(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(2), false, false, true, true)
        end

        self.content.days[i] = dayPanel
    end

    self:Refresh()

    hook.Add( "BRS.Hooks.FillUnboxingRewardsClaimed", self, function()
        self:Refresh()
    end )

    hook.Add( "BRS.Hooks.ConfigReceived", self, function()
        self:Refresh()
    end )
end

function PANEL:Refresh()
    local mostItems = 0
    for k, v in pairs( BRICKS_SERVER.CONFIG.UNBOXING.Rewards ) do
        mostItems = math.max( mostItems, table.Count( v ) )
    end

    local daysInMonth = { 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31 }

    local dateTable = os.date( "*t" )
    local weekDay =  (dateTable.wday-1 >= 1 and dateTable.wday-1) or 7

    local todayClaimed = LocalPlayer():GetUnboxingRewardsTodayClaimed()
    local claimedTable = LocalPlayer():GetUnboxingRewardsClaimed()

    for day, panel in pairs( self.content.days ) do
        local isClaimed = false

        if (day == weekDay) then
            isClaimed = todayClaimed

            panel.header.Paint = function(s, w, h)
                draw.RoundedBoxEx(4, 0, 0, w, h, BRICKS_SERVER.DEVCONFIG.BaseThemes.DarkGreen, true, true, false, false)
                draw.SimpleText(panel.name, "BRS_X_Unboxing_20", w/2, h/2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
        elseif( day < weekDay ) then
            local month = dateTable.month
            local day = dateTable.day-(weekDay-day)

            if( day <= 0 ) then
                month = dateTable.month-1
                day = (daysInMonth[month] or 0)-day
            end

            local monthTable = (claimedTable[dateTable.year] or {})[month] or {}

            isClaimed = monthTable[day]
        end

        local item = 1
        for k, v in pairs( BRICKS_SERVER.CONFIG.UNBOXING.Rewards[day] or {} ) do
            local slotBack = panel.items:Add("bricks_server_unboxingmenu_itemslot_x")
            slotBack:SetPos(Scale(10), ((self.slotWidth*1.2 + Scale(10)) * (item - 1) + Scale(10)))
            slotBack:SetSize( self.slotWidth, self.slotWidth*1.2 )
            slotBack:FillPanel( k, v )
            slotBack:SetAlwaysHovered(day == weekDay and not todayClaimed)

            item = item + 1
        end
    end

    self.header:Clear()

    self.header.text = vgui.Create("DPanel", self.header)
    self.header.text:Dock(LEFT)
    self.header.text:DockMargin(Scale(10), Scale(10), Scale(10), Scale(10))
    self.header.text:SetWide(self.panelTall)
    self.header.text.Paint = function(s, w, h)
        if( LocalPlayer():GetUnboxingRewardsTodayClaimed() ) then
            draw.SimpleText( BRICKS_SERVER.Func.L( "unboxingRewardsClaimedMsg" ), "BRS_X_Unboxing_20", Scale(25), h/2, BRICKS_SERVER.Func.GetTheme( 6, 75 ), 0, TEXT_ALIGN_CENTER )
        else
            draw.SimpleText( BRICKS_SERVER.Func.L( "unboxingRewardsUnClaimed" ), "BRS_X_Unboxing_20", Scale(25), h/2, BRICKS_SERVER.Func.GetTheme( 6, 75 ), 0, TEXT_ALIGN_CENTER )
        end
    end

    surface.SetFont( "BRS_X_Unboxing_20" )
    local text = not todayClaimed and BRICKS_SERVER.Func.L( "unboxingClaim" ) or BRICKS_SERVER.Func.L( "unboxingClaimed" )
    local textX, textY = surface.GetTextSize( text )
    local totalContentW = Scale(16)+Scale(5)+textX

    self.header.claim = vgui.Create("DButton", self.header)
    self.header.claim:Dock(RIGHT)
    self.header.claim:DockMargin(Scale(10), Scale(10), Scale(10), Scale(10))
    self.header.claim:SetWide(self.panelTall * .5)
    self.header.claim:SetText("")
    local alpha = 0
    local tickMat = Material( "bricks_server/unboxing_tick.png" )
    self.header.claim.Paint = function( self2, w, h )
        local buttonColor, downColor = BRICKS_SERVER.DEVCONFIG.BaseThemes.Green, BRICKS_SERVER.DEVCONFIG.BaseThemes.DarkGreen
        if( todayClaimed ) then
            buttonColor, downColor = BRICKS_SERVER.Func.GetTheme( 1 ), BRICKS_SERVER.Func.GetTheme( 0 )
        end

        if( not self2:IsDown() and self2:IsHovered() ) then
            alpha = math.Clamp( alpha+10, 0, 255 )
        else
            alpha = math.Clamp( alpha-10, 0, 255 )
        end

        draw.RoundedBox( 4, 0, 0, w, h, buttonColor )

        surface.SetAlphaMultiplier( alpha/255 )
        draw.RoundedBox( 4, 0, 0, w, h, downColor )
        surface.SetAlphaMultiplier( 1 )

        BRICKS_SERVER.Func.DrawClickCircle( self2, w, h, downColor, 8 )

        surface.SetDrawColor( BRICKS_SERVER.Func.GetTheme( 6 ) )
        surface.SetMaterial( tickMat )
        local iconSize = Scale(16)
        surface.DrawTexturedRect( (w/2)-(totalContentW/2), (h/2)-(iconSize/2), iconSize, iconSize )

        draw.SimpleText( text, "BRS_X_Unboxing_20", (w/2)-(totalContentW/2)+iconSize+Scale(5), h/2-Scale(1), BRICKS_SERVER.Func.GetTheme( 6 ), 0, TEXT_ALIGN_CENTER )
    end
    self.header.claim.DoClick = function()
        if( LocalPlayer():GetUnboxingRewardsTodayClaimed() ) then return end

        net.Start( "BRS.Net.ClaimUnboxingRewards" )
        net.SendToServer()
    end
end

function PANEL:Paint( w, h )

end

vgui.Register( "bricks_server_unboxingmenu_rewards_x", PANEL, "DPanel" )
