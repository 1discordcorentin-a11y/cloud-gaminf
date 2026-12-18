-- oink.industries
-- lua source: addons/mutiny/lua/zmlab2/minigame/games/sh_quicktime.lua
local Game = {}

function Game:OnStart(Machine,ply)
end

function Game:Interface(Machine,ply)

	local window = vgui.Create("DFrame")
	window:SetSize(600 * zclib.wM, 200 * zclib.hM)
    window:Center()
    window:SetPos((ScrW() / 2) - 300 * zclib.wM,(ScrH() / 2) + 150 * zclib.wM)
    window:MakePopup()
    window:ShowCloseButton(false)
    window:SetTitle("")
    window:SetDraggable(true)
    window:SetSizable(false)

    window:DockMargin(0, 0, 0, 0)
    window:DockPadding( 10 * zclib.wM,10 * zclib.wM,10 * zclib.wM,10 * zclib.wM)

	window.Paint = function(s, w, h)
		surface.SetDrawColor(zmlab2.colors[ "blue02" ])
		surface.SetMaterial(zclib.Materials.Get("item_bg"))
		surface.DrawTexturedRect(0 * zclib.wM, 0 * zclib.hM, w, h)
		draw.SimpleText(zmlab2.language[ "SPACE" ], zclib.GetFont("zclib_font_big"), w / 2, 35, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		zclib.util.DrawOutlinedBox(0 * zclib.wM, 0 * zclib.hM, w, h, 2, color_white)
	end

    window.PlayMusic = true

    local difficulty = 1
    if Machine.GetMethType then
        local dat = zmlab2.config.MethTypes[Machine:GetMethType()]
        difficulty = dat.difficulty
    end

	local MiniGame_Time = zmlab2.MiniGame.Data(Machine)[1]

    local safe_pos = (1 / 10) * MiniGame_Time

    local safe_size = 1 - ((1 / 10) * difficulty)

    local game_time = 1.5

    local safe_start = game_time * safe_pos
    local safe_mul = 0.1 + (0.1 * safe_size)
    local safe_end = safe_start + (game_time * safe_mul)

    local MainContainer = vgui.Create("DPanel", window)
    MainContainer:Dock(FILL)
    MainContainer:DockMargin(5,50,5,5)
    MainContainer.Paint = function(s, w, h)

        local max_length = w-10

        local safe_length = max_length * safe_mul

        local diff = CurTime() - MainContainer.CreationTime
        local pointer_pos = (max_length / game_time) * diff
        pointer_pos = math.Clamp(pointer_pos, 0, max_length)

        local CanWin = false
        if diff >= safe_start and diff < safe_end then
            CanWin = true
        end

        draw.RoundedBox(0, 0, 0, w, h, zclib.colors["black_a100"])

        draw.RoundedBox(0, 5, 5, w-10, h-10, zmlab2.colors["red02"])

        draw.RoundedBox(0, (max_length / game_time) * safe_start, 5 , safe_length, h - 10, zmlab2.colors["green03"])

        if CanWin then draw.RoundedBox(0, (max_length / game_time) * safe_start, 5, safe_length, h - 10, zmlab2.colors["white02"]) end

        draw.RoundedBox(0, 3 + pointer_pos, 5,6, h - 10, color_black)

        surface.SetDrawColor(color_white)
        surface.SetMaterial(zclib.Materials.Get("errorgame_overlay"))
        surface.DrawTexturedRect(0 * zclib.wM, 0 * zclib.hM, w,h)
    end
    MainContainer.CreationTime = CurTime()
    MainContainer.DidAction = false
    MainContainer.Think = function(s)

        if MainContainer.DidAction == false then

            local f_WinArea = game_time * safe_mul

            local f_WinTime = game_time * safe_pos

            local f_CurTime = CurTime() - MainContainer.CreationTime

            local result = false
            if f_CurTime >= f_WinTime and f_CurTime < (f_WinTime + f_WinArea) then
                result = true
            end

            if input.IsKeyDown(KEY_SPACE) == true or f_CurTime > game_time then

                MainContainer.DidAction = true

				zmlab2.MiniGame.Input(Machine)
				zmlab2.MiniGame.Finish(self.GameID,Machine,result)

				window.PlayMusic = false
			    if window.Sound and window.Sound:IsPlaying() == true then
			        window.Sound:Stop()
			    end
				window:Remove()
            end
        end

        if window.PlayMusic == true then
            if window.Sound == nil then
                window.Sound = CreateSound(Machine, "zmlab2_errorgame_loop")
            else
                if window.Sound:IsPlaying() == false then
                    window.Sound:Play()
                    window.Sound:ChangeVolume(1, 1)
                end
            end
        end
    end
end

function Game:OnFinish(Machine,ply,DidWin)
end

zmlab2.MiniGame.Register("quicktime",Game)

