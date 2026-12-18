-- oink.industries
-- lua source: addons/mutiny/lua/zclib/data/sh_data.lua

zclib = zclib or {}
zclib.Data = zclib.Data or {}

zclib.Data.Entrys = zclib.Data.Entrys or {}

function zclib.Data.RebuildListIDs(id)
    local entry = zclib.Data.Entrys[id]
    local list = {}
    for k, v in pairs(entry.Get()) do
        if v == nil then continue end
        local uniqueid = v.uniqueid or zclib.util.GenerateUniqueID("xxxxxxxxxx")

        if istable(v) and v.uniqueid == nil then
            v.uniqueid = uniqueid
        end

        list[uniqueid] = k
    end
    entry.ListIDs = table.Copy(list)
    entry.OnIDListRebuild(list)
    zclib.Debug("zclib.Data.RebuildListIDs " .. entry.script .. " " .. id )
end

if CLIENT then

    function zclib.Data.UpdateConfig(id)
        local entry = zclib.Data.Entrys[id]

        local e_String = util.TableToJSON(entry.Get())
        local e_Compressed = util.Compress(e_String)
        net.Start("zclib_Data_Update")
        net.WriteUInt(#e_Compressed,16)
        net.WriteData(e_Compressed,#e_Compressed)
        net.WriteString(id)
        net.SendToServer()

        zclib.Debug("zclib.Data.UpdateConfig " .. entry.script .. " " .. id .. " " .. tostring(LocalPlayer()))
    end

    net.Receive("zclib_Data_Update", function(len)
        zclib.Debug_Net("zclib_Data_Update", len)

        local dataLength = net.ReadUInt(16)
        local dataDecompressed = util.Decompress(net.ReadData(dataLength))
        local config = util.JSONToTable(dataDecompressed)
        local id = net.ReadString()

        local entry = zclib.Data.Entrys[id]
        if entry == nil then
            zclib.Debug("zclib_Data_Update for " .. id .. " failed!")
            return
        end
		zclib.Debug("zclib_Data_Update " .. entry.script .. " " .. id .. " " .. tostring(LocalPlayer()) .. "[" .. (len / 8) .. " Bytes]")

        entry.OnReceived(config)

        zclib.Data.RebuildListIDs(id)
    end)

    for k,v in pairs(zclib.Data.Entrys) do
        zclib.Data.RebuildListIDs(k)
    end
else

    timer.Simple(2,function()
        zclib.Print("Setting up Data Entrys")
        for k,v in pairs(zclib.Data.Entrys) do

            if file.Exists(v.path, "DATA") then
                local config = file.Read(v.path,"DATA")
                if config then

                    config = util.JSONToTable(config)

                    zclib.Print(v.script .. " " .. k .. " - Data Config loaded!")

                    v.OnLoaded(config)

                    zclib.Data.UpdateConfig(k)
                end
            end

            zclib.Data.RebuildListIDs(k)
        end
    end)

    local F = MutinyNet.Field
    MutinyNet.Receive("zclib_Data_Update", { F.Data(65535, 16), F.String(128) }, function(ply, data, id)
        if zclib.Player.Timeout(nil,ply) == true then
            return
        end

        local dataDecompressed = util.Decompress(data, 16777216)
        local config = dataDecompressed and util.JSONToTable(dataDecompressed)
        if not istable(config) or zclib.Data.Entrys[id] == nil then
            MutinyNet.Reject(ply, "zclib_Data_Update", "payload", id)
            return
        end

        zclib.Data.Save(ply,id,config)
    end, { rate = 2, burst = 5, auth = function(p) return zclib.Player.IsAdmin(p) end })

    function zclib.Data.Save(ply,id,config)
        local entry = zclib.Data.Entrys[id]

        entry._cachedPayload = nil

        zclib.Debug("zclib_Data_Update " .. entry.script .. " " .. id .. " " .. tostring(ply))

        entry.OnReceived(config)

		if entry.OnPreSave then config = entry.OnPreSave(config) end

        file.Write(entry.path, util.TableToJSON(config,true))

        zclib.Data.RebuildListIDs(id)

        zclib.Data.UpdateConfig(id)
    end

	function zclib.Data.Remove(ply,id)
		if zclib.Player.IsAdmin(ply) == false then
			return
		end

		local entry = zclib.Data.Entrys[id]

		file.Delete(entry.path)
	end

    function zclib.Data.UpdateConfig(id)
        local entry = zclib.Data.Entrys[id]
        entry._cachedPayload = nil
        local e_String = util.TableToJSON(entry.Get())
        local e_Compressed = util.Compress(e_String)
        net.Start("zclib_Data_Update")
        net.WriteUInt(#e_Compressed,16)
        net.WriteData(e_Compressed,#e_Compressed)
        net.WriteString(id)
        net.Broadcast()

        entry.OnSend()
        zclib.Debug("zclib.Data.UpdateConfig " .. entry.script .. " " .. id)
    end

    function zclib.Data.Send(id,ply)
        local entry = zclib.Data.Entrys[id]
        if entry == nil then
            zclib.Debug("zclib.Data.Send Entry not found! " .. id .. tostring(ply))
            return
        end
        local data = entry.Get()
        if data == nil then
            zclib.Debug("zclib.Data.Send Data not found! " .. id .. tostring(ply))
            return
        end

        local e_Compressed = entry._cachedPayload
        if e_Compressed == nil then
            local e_String = util.TableToJSON(data)
            e_Compressed = util.Compress(e_String)
            entry._cachedPayload = e_Compressed
        end
        net.Start("zclib_Data_Update")
        net.WriteUInt(#e_Compressed,16)
        net.WriteData(e_Compressed,#e_Compressed)
        net.WriteString(id)
        net.Send(ply)

        entry.OnSend()

        zclib.Debug("zclib.Data.Send " .. entry.script .. " " .. id .. " " .. tostring(ply))
    end
end

function zclib.Data.Setup(id,script,path,Get,OnLoaded,OnSend,OnReceived,OnIDListRebuild,OnPreSave)
    zclib.Debug("zclib.Data.Setup " .. script .. " " .. id)
    zclib.Data.Entrys[id] = {

        Get = Get,

        script = script,

        path = path,

        OnLoaded = OnLoaded,

        OnSend = OnSend,

        OnReceived = OnReceived,

        OnIDListRebuild = OnIDListRebuild,

		OnPreSave = OnPreSave,
    }
end

