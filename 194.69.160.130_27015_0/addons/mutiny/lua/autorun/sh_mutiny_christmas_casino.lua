-- oink.industries
-- lua source: addons/mutiny/lua/autorun/sh_mutiny_christmas_casino.lua
local function flag()
    if SERVER then pcall(SetGlobal2Bool,"Mutiny.ChristmasCasino",true) end
end
if SERVER then
    AddCSLuaFile()
    for _,path in ipairs({"sh_games","cl_identity","cl_document","cl_web"}) do
        AddCSLuaFile("mutiny_casino/christmascasino/"..path..".lua")
    end
    flag()
end

local started=false
local function loadGames()
    if started or not UnifiedGambling or not UnifiedGambling.FinishedLoading then return end
    if SERVER and not (Aviamasters and Aviamasters.Physics) then return end
    if CLIENT and not GetGlobal2Bool("Mutiny.ChristmasCasino",false) then return end
    local config=include("mutiny_casino/christmascasino/sh_games.lua")
    if not config then return end
    local install=SERVER and MutinyHacksaw.Install or include("mutiny_casino/christmascasino/cl_web.lua")
    if not isfunction(install) then return end
    local priorButtons={}
    if CLIENT then
        local ui=UnifiedGambling.UI
        if not ui or not ui.VectorIcons then return end
        local frame=UnifiedGambling.Frame
        if IsValid(frame) and IsValid(frame.Sidebar) then
            for _,button in ipairs(frame.Sidebar.Sidebar or {}) do
                if IsValid(button) and config[button.GameId] and not ui.HasVectorIcon(button.GameId) then priorButtons[button.GameId]=button end
            end
        end
        include("mutiny_casino/christmascasino/cl_identity.lua")(ui)
    end
    started=true
    if SERVER and not MutinySlotCredits then include("mutiny_casino/dragonshoard/sv_slot_credits.lua") end
    local server=SERVER and include("mutiny_casino/christmascasino/sv_games.lua")
    for _,id in ipairs({"legiftgrabber","planesxmas"}) do
        local c=config[id]
        if SERVER then
            for key,value in pairs(server[id]) do c[key]=value end
            local reward=UnifiedGambling.RewardConfig
            if reward then
                reward.ModeEdges[id]=id=="planesxmas" and {base=.029} or table.Copy(reward.ModeEdges.lefisherman)
                reward.Evidence[id]="wallet-verified provider demo rounds"
            end
            local slot=_G[c.net] or {}
            _G[c.net]=slot
            install(slot,c)
        else
            install(c)
            local games=UnifiedGambling.Config.Games
            local exists=false
            for _,g in ipairs(games) do if g.id==id then g.icon=nil exists=true break end end
            if not exists then games[#games+1]={id=id,name=c.title,desc=c.desc,color=c.color,enabled=true} end
            local ui=UnifiedGambling.UI
            ui.MaxWinX=ui.MaxWinX or {}
            ui.MaxWinX[id]=c.maxWinX
            local frame=UnifiedGambling.Frame
            if IsValid(frame) and frame.RefreshHostedGameTab then
                local b=frame:RefreshHostedGameTab(id)
                if IsValid(b) and b==priorButtons[id] then frame:OverrideIconForGame(b,id) end
                local s=frame.Sidebar
                local entry=IsValid(b) and s.Panels[b.Id]
                if entry and IsValid(entry.instance) and entry.instance.webBuildOnOpen~=vgui.GetControlTable("UnifiedGambling.Game."..c.net).ChristmasWebBuild then
                    entry.instance:Remove()
                    entry.instance=nil
                    if s.Active==b.Id then s:SetActive(b.Id) end
                end
            end
        end
    end
end
local function retry()
    if SERVER or started then return end
    timer.Create("ChristmasCasino.Client",2,30,function()
        loadGames()
        if started then timer.Remove("ChristmasCasino.Client") end
    end)
end
hook.Add("UnifiedGambling.FinishedLoading","ChristmasCasino.Games",loadGames)
hook.Add("Aviamasters.FinishedLoading","ChristmasCasino.Flights",loadGames)
hook.Add("InitPostEntity","ChristmasCasino.Client",function() flag() loadGames() retry() end)
loadGames()
retry()

