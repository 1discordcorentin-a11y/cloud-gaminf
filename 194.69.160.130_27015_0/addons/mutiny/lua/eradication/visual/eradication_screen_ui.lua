-- oink.industries
-- lua source: addons/mutiny/lua/eradication/visual/eradication_screen_ui.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local CREATED, UPDATED, CLOSED = 1, 2, 3

if not Eradication.Status then Eradication.Status = Eradication.States.IDLE end

local scr_w, scr_h = ScrW(), ScrH()
local MESSAGE = Eradication.Language

Eradication.Status = Eradication.States.IDLE

Eradication.Colors = {

    background = Color( 26, 29, 34 ),
    header = Color( 31, 34, 39, 220 ),
    border = Color( 31, 34, 39, 220 ),
    list = Color( 36, 39, 45, 220 ),
    dark_list = Color( 32, 36, 45 ),
    ui_green = Color( 76, 209, 55, 200 ),
    ui_red = Color( 231, 76, 60 ),

    white = Color( 255, 255, 255 ),
    dark_red = Color( 205, 45, 45 ),
    orange = Color( 238, 90, 36 ),
    dark_purple = Color( 31, 39, 64 ),
    green = Color( 26, 184, 110 ),
    blue = Color( 0, 151, 230 ),
    gold = Color( 255, 185, 0 ),
    silver = Color( 173, 168, 162 ),
    bronze = Color( 154, 93, 48 ),
    black = Color( 0, 0, 0 ),
    download_green = Color( 31, 255, 42, 150 )
}

Eradication.Materials = {
    SKULL = Material( "eradication_skull.png" ),
    CIRCLE = Material( "eradication_circle.png" ),
    CIRCLE_LARGE = Material( "eradication_circle_large.png" ),
    GUN = Material( "eradication_gun.png" ),
    LOOT = Material( "eradication_loot.png" ),
    REWARDS = Material( "eradication_rewards.png" ),
    INVITE = Material( "eradication_invite.png" ),
    BACK = Material( "eradication_back.png" ),
    CROWN = Material( "eradication_crown.png" ),
    HEALTH = Material( "eradication_heart.png" ),
    ARMOR = Material( "eradication_armor.png" ),
    KICK = Material( "eradication_kick.png" ),
    HEX = Material( "eradication_hex.png" ),
    LOCK = Material( "eradication_lock.png" ),
    BOUNTY_SKULL = Material( "eradication_bounty_skull.png" )
}

function Eradication.ReceiveStatus()
    local code = net.ReadInt(4)
    local time_pack = net.ReadTable()
    local initiatorName = net.ReadString()

    Eradication.Wait_Start, Eradication.Wait_Length = time_pack.Wait_Start, time_pack.Wait_Length
    Eradication.Purge_Start, Eradication.Purge_Length = time_pack.Purge_Start, time_pack.Purge_Length
    Eradication.Idle_Start, Eradication.Idle_Length = time_pack.Idle_Start, time_pack.Idle_Length
    Eradication.Status = code
    Eradication.InitiatorName = initiatorName

    if code == Eradication.States.IDLE then
        if IsValid(Eradication.Banner) then
            Eradication.Banner:Remove()
        end
    elseif code == Eradication.States.WAITING or code == Eradication.States.ACTIVE then
        Eradication.PurgeNew()
    end
end
net.Receive("Eradication.Purge.Status", Eradication.ReceiveStatus)

function Eradication.DrawActive()
end

Eradication.LocalParty = {}
Eradication.Objects = Eradication.Objects or {}

function Eradication.DeleteHeaders()
    for k, v in pairs( Eradication.Objects ) do
        if IsValid( v ) then v:Remove() end
    end
end

function Eradication.HandleParty()
    local self = LocalPlayer()
    local code, tbl, owner = net.ReadInt( 4 ), net.ReadTable(), net.ReadEntity()
    Eradication.Party = tbl
    local members = Eradication.Party[ owner:SteamID() ] and Eradication.Party[ owner:SteamID() ].members or {}
    if code == CLOSED then
        for k, v in pairs( members ) do
            if v == self then
                Eradication.UserInParty = false
                Eradication.DeleteHeaders()
                Eradication.LocalParty = nil
            end
        end
        Eradication.Party[ owner:SteamID() ] = nil
    else
        if table.HasValue( members, self ) then
            Eradication.LocalParty = Eradication.Party[ owner:SteamID() ]
            Eradication.CreatePartyHeaders( owner )
        end
    end
end
net.Receive( "Eradication.Party.Update", Eradication.HandleParty )

function Eradication.HandleLeave()
    Eradication.DeleteHeaders()
    local leaver = net.ReadEntity()
    if leaver == LocalPlayer() then
        Eradication.UserInParty = false
        Eradication.LocalParty = nil
    else
        table.RemoveByValue( Eradication.LocalParty.members, leaver )
        Eradication.CreatePartyHeaders( Eradication.LocalParty.root )
    end
end
net.Receive( "Eradication.Handle.Leave", Eradication.HandleLeave )

function Eradication.ConfirmJoin()
    Eradication.UserInParty = true
end
net.Receive( "Eradication.Party.Join", Eradication.ConfirmJoin )

function Eradication.RenderHalos()
    local self = LocalPlayer()
    if not Eradication.LocalParty or not Eradication.LocalParty.members then return end

    local temp_table = table.Copy( Eradication.LocalParty.members )
    table.RemoveByValue( temp_table, self )
    halo.Add( temp_table, Eradication.Colors.download_green, 2, 2, 1, true, true )
end
hook.Add( "PreDrawHalos", "Eradication.DrawHalos", Eradication.RenderHalos )

local function ApplyRosterLayout()
    local state = MutinyHUD.Get( "eradication.roster" )
    local scale = state and state.scale or 1
    local tx = state and state.tx or 0
    local ty = state and state.ty or 0
    local hidden = state and state.hidden or false

    for k, frame in pairs( Eradication.Objects ) do
        if IsValid( frame ) and frame.MutinyBaseW then
            frame:SetVisible( not hidden )
            frame:SetAlpha(255 * MutinyHUD.Opacity("eradication.roster"))
            frame:SetSize( math.Round( frame.MutinyBaseW * scale ), math.Round( frame.MutinyBaseH * scale ) )
            frame:SetPos( frame.MutinyBaseX * scale + tx, frame.MutinyBaseY * scale + ty )

            local icon = frame.MutinyAvatar
            if IsValid( icon ) then
                icon:SetSize( math.Round( icon.MutinyBaseW * scale ), math.Round( icon.MutinyBaseH * scale ) )
                icon:SetPos( math.Round( icon.MutinyBaseX * scale ), math.Round( icon.MutinyBaseY * scale ) )
            end
        end
    end
end

MutinyHUD.Bind( "eradication.roster", ApplyRosterLayout )

function Eradication.CreatePartyHeaders( owner )
    if not Eradication.LocalParty then return end
    local ss = ScrH() / 1080
    for k, v in pairs( Eradication.LocalParty.members ) do
        local party_box_x, party_box_y = scr_w * 0.01, 0
        local party_box_y_pos = ( k * scr_h * 0.075 ) - scr_h * 0.06
        local party_box_w, party_box_h = math.Round(280 * ss), math.Round(80 * ss)
        local font = surface.SetFont( "Eradication.Font.17" )
        local text_w, text_h = surface.GetTextSize( v:Nick() )

        local party_frame = vgui.Create( "DFrame" )
        party_frame:SetSize( party_box_w, party_box_h )
        party_frame:SetDraggable( false )
        party_frame:SetPos( party_box_x, party_box_y_pos )
        party_frame:ShowCloseButton( false )
        party_frame:SetVisible( true )
        party_frame:SetTitle( "" )

        party_frame.MutinyBaseX, party_frame.MutinyBaseY = party_box_x, party_box_y_pos
        party_frame.MutinyBaseW, party_frame.MutinyBaseH = party_box_w, party_box_h

        local bar_x = party_box_y + scr_h * 0.066
        party_frame.Paint = function( me, w, h )
            local health, armor, name = v:Health() or 0, v:Armor() or 0, v:Nick() or "Unknown"
            Eradication.DrawRoundedBox( 4 * ss, 0, 0, w, h, Eradication.Colors.background )
            Eradication.DrawText( name, "Eradication.Font.17", party_box_y + scr_h * 0.065, scr_h * 0.0125, Eradication.Colors.light_red, TEXT_ALIGN_LEFT )
            Eradication.DrawRoundedBox( 4 * ss, bar_x, scr_h * 0.033, scr_w * 0.1, scr_h * 0.0122, Eradication.Colors.list )
            Eradication.DrawRoundedBox( 4 * ss, bar_x, scr_h * 0.033, ( ( health > 100 and 100 or health ) * scr_w * 0.1 / 100 ), scr_h * 0.0122, Eradication.Colors.dark_red )
            Eradication.DrawRoundedBox( 4 * ss, bar_x, scr_h * 0.05, scr_w * 0.1, scr_h * 0.0122, Eradication.Colors.list )
            Eradication.DrawRoundedBox( 4 * ss, bar_x, scr_h * 0.05, ( ( armor > 100 and 100 or armor ) * scr_w * 0.1 / 100 ), scr_h * 0.0122, Eradication.Colors.blue )

            Eradication.DrawText( ( health < 0 and 0 or health ) .. "%", "Eradication.Font.14", ( party_box_y + scr_h * 0.065 ) + scr_w * 0.1 / 2, scr_h * 0.031, Eradication.Colors.white )
            Eradication.DrawText( ( armor < 0 and 0 or armor ) .. "%", "Eradication.Font.14", ( party_box_y + scr_h * 0.065 ) + scr_w * 0.1 / 2, scr_h * 0.048, Eradication.Colors.white )
            if owner == v then
                Eradication.DrawTexture( Eradication.Materials.CROWN,  party_box_y + scr_h * 0.069 + text_w, scr_h * 0.015, 16 * ss, 16 * ss, Eradication.Colors.white )
            end
        end

        local icon = vgui.Create( "AvatarImage", party_frame )
        local icon_x, icon_y = math.Round(scr_w * 0.006), math.Round(( party_frame:GetTall() / 2 ) - 48 * ss / 2)
        local icon_size = math.Round(52 * ss)
        icon:SetPos( icon_x, icon_y )
        icon:SetSize( icon_size, icon_size )
        icon:SetPlayer( v, 52 )

        icon.MutinyBaseX, icon.MutinyBaseY = icon_x, icon_y
        icon.MutinyBaseW, icon.MutinyBaseH = icon_size, icon_size
        party_frame.MutinyAvatar = icon

        table.insert( Eradication.Objects, party_frame )
    end

    ApplyRosterLayout()
end

local pingTime, lastPos = 0, nil
local time = 5
function Eradication.PulseBounty( target )
    local self = LocalPlayer()
    local ss = ScrH() / 1080
    local flash = Color( 164 + math.abs( math.sin( CurTime() * 2 ) * 91 ), 30, 30, 220 )
    pingTime = pingTime or CurTime() + time
    lastPos = lastPos or target:GetPos()
    local pos = ( lastPos + Vector(0,0,80) ):ToScreen()
    if CurTime() > pingTime then
        pingTime = CurTime() + time
        lastPos = target:GetPos()
    end
    if self:GetPos():Distance( target:GetPos() ) < 400 then
        local newPos = ( target:GetPos() + Vector( 0,0,80 ) ):ToScreen()
        Eradication.DrawTexture( Eradication.Materials.GUN, newPos.x - 16 * ss, newPos.y, 32 * ss, 32 * ss, flash )
    else
        surface.SetAlphaMultiplier( ( pingTime - CurTime() ) / time )
        Eradication.DrawTexture( Eradication.Materials.GUN, pos.x - 16 * ss, pos.y, 32 * ss, 32 * ss, Eradication.Colors.ui_red )
        surface.SetAlphaMultiplier( 1 )
    end
end

function Eradication.DrawScreenUI()

    if MutinyComp and MutinyComp.MatchActive then return end

    if GANGTURF and GANGTURF.IsLocalPlayerInInstance and GANGTURF:IsLocalPlayerInInstance() then return end

    local self = LocalPlayer()
    for k, v in pairs( Eradication.Bounties ) do
        if IsValid( v.bounty ) and v.isBounty then
            if v == self then continue end
            Eradication.PulseBounty( v.bounty )
        end
    end
end
hook.Add( "HUDPaint", "Erdaication.Screen.UI", Eradication.DrawScreenUI )

net.Receive( "Eradication.Send.Bounty", function()
    local tbl = net.ReadTable()
    table.sort( tbl, function( a, b )
        return a.killstreak > b.killstreak
    end )
    table.insert( Eradication.Bounties, tbl )
end )

net.Receive( "Eradication.Destroy.Bounty", function()
    Eradication.Bounties = net.ReadTable()
end )

