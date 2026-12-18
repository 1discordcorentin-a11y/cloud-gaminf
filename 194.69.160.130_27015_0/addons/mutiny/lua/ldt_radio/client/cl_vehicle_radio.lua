-- oink.industries
-- lua source: addons/mutiny/lua/ldt_radio/client/cl_vehicle_radio.lua
local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer

function LDT_Radio.PlayVehicleRadio(veh)
    if LDT_Radio.RadiosDisabled or LDT_Radio.Config.DisableCarRadio then veh.turningOnMusic = false return end
    LDT_Radio.StopLocalVehicleRadio(veh)

	sound.PlayURL ( veh.RadioInfoURL, "3d", function( station )
		if IsValid( station ) and IsValid( veh ) and not IsValid(veh.g_station) then
			station:SetPos( EntGetPos(veh) )
			station:SetVolume(veh.RadioInfoVolume or 1)
			station:Play()
			veh.turningOnMusic = false

		    local temptable = {}
			temptable["Station"] = station
			temptable["Ent"] = veh
			table.insert(LDT_Radio.RadiosNearYour, temptable)

			veh.g_station = station
		end
	end )
end

function LDT_Radio.StopLocalVehicleRadio(ent)
    if IsValid(ent.g_station) then
		for key, value in pairs(LDT_Radio.RadiosNearYour) do
			if value["Ent"] == ent then
				value["Station"]:Stop()
				ent.g_station = nil
				table.RemoveByValue(LDT_Radio.RadiosNearYour, value)
			end
		end
	end
end

function LDT_Radio.StopVehicleRadio(ent)
    if IsValid(ent.g_station) then
		net.Start("LDT_Radio_RadioInfo")
			net.WriteEntity(ent)
			net.WriteString("")
			net.WriteString("")
			net.WriteUInt(1, 16)
		net.SendToServer()
	end
end

net.Receive("LDT_Radio_RadioVehicleInfo", function()
    local veh = net.ReadEntity()
    if not IsValid(veh) then return end

    veh.RadioInfoURL = net.ReadString()
    veh.RadioInfoCountry = net.ReadString()
    veh.RadioInfoRadioIndex = net.ReadUInt(16)

    if VecDistToSqr(EntGetPos(LocalPlayer()), EntGetPos(veh)) > LDT_Radio.Config.RadioMusicDistance then return end

    if veh.RadioInfoURL != "" and not IsValid(veh.g_station) then
        veh.turningOnMusic = true
        LDT_Radio.PlayVehicleRadio(veh)
    elseif IsValid(veh.g_station) and veh.RadioInfoURL != veh.g_station:GetFileName() then
        veh.turningOnMusic = true
        LDT_Radio.PlayVehicleRadio(veh)
    elseif IsValid(veh.g_station) and veh.RadioInfoURL != "" then
        LDT_Radio.StopLocalVehicleRadio(veh)
    end
end)

net.Receive("LDT_Radio_RadioVehicleInfoBulk", function()
    for i = 1, net.ReadUInt(16) do
        local veh = net.ReadEntity()

        if IsValid(veh) then
            veh.RadioInfoURL = net.ReadString()
            veh.RadioInfoCountry = net.ReadString()
            veh.RadioInfoRadioIndex = net.ReadUInt(16)
            veh.RadioInfoVolume = math.Round(net.ReadFloat(), 1)

            function veh:RadioThinkFunc()
                if LDT_Radio.RadiosDisabled then return end

                local entPos = EntGetPos(self)
                if VecDistToSqr(EntGetPos(LocalPlayer()), entPos) < LDT_Radio.Config.RadioMusicDistance and self.RadioInfoURL != "" and self.RadioInfoURL != nil and not IsValid(self.g_station) and not self.turningOnMusic then
                    self.turningOnMusic = true
                    LDT_Radio.PlayVehicleRadio(self)
                elseif VecDistToSqr(EntGetPos(LocalPlayer()), entPos) > LDT_Radio.Config.RadioMusicDistance and IsValid(self.g_station) then
                    LDT_Radio.StopLocalVehicleRadio(self)
                end

                if not IsValid(self.g_station) then return end
                self.g_station:SetPos(entPos)
            end

            hook.Add( "Think" , veh, veh.RadioThinkFunc )
        end
    end
end)

net.Receive("LDT_Radio_RadioVehicleVolumeChanged", function()
    local veh = net.ReadEntity()
    if not IsValid(veh) then return end

    veh.RadioInfoVolume = math.Round(net.ReadFloat(), 1)
    if IsValid(veh.g_station) then
        veh.g_station:SetVolume(veh.RadioInfoVolume)
    end
end)

hook.Add( "InitPostEntity", "LDT_Radio.GetExistingVehiclesAndRadios", function()
	net.Start("LDT_Radio_GetRadioVehicleInfoBulk")
    net.SendToServer()
end )

hook.Add( "EntityRemoved", "LDT_Radio.RemoveVehicleRadio", function( ent )

    timer.Simple( 0, function()
        local veh = LDT_Radio.GetVehicle(ent)
        if IsValid(veh) then return end

        for k, v in pairs(LDT_Radio.RadiosNearYour) do
            if not IsValid(v["Ent"]) then
                v["Station"]:Stop()
                table.RemoveByValue(LDT_Radio.RadiosNearYour, v)
            end
        end
	end)
end )

hook.Add( "OnEntityCreated", "LDT_Radio.CreateRadioThink", function( ent )

    timer.Simple(0.1,function()
        if not IsValid(ent) then return end

        local veh = LDT_Radio.GetVehicle(ent)
        if not IsValid(veh) then return end

        function veh:RadioThinkFunc()
            if LDT_Radio.RadiosDisabled then return end

            local entPos = EntGetPos(self)
            if VecDistToSqr(EntGetPos(LocalPlayer()), entPos) < LDT_Radio.Config.RadioMusicDistance and self.RadioInfoURL != "" and self.RadioInfoURL != nil and not IsValid(self.g_station) and not self.turningOnMusic then
                self.turningOnMusic = true
                LDT_Radio.PlayVehicleRadio(self)
            elseif VecDistToSqr(EntGetPos(LocalPlayer()), entPos) > LDT_Radio.Config.RadioMusicDistance and IsValid(self.g_station) then
                LDT_Radio.StopLocalVehicleRadio(self)
            end

            if not IsValid(self.g_station) then return end
            self.g_station:SetPos(entPos)
        end

        hook.Add( "Think" , veh, veh.RadioThinkFunc )
    end)
end )
