-- oink.industries
-- lua source: addons/mutiny/lua/zgo2/npc/sh_dropzone.lua
zgo2 = zgo2 or {}
zgo2.DropZone = zgo2.DropZone or {}
zgo2.DropZone.List = zgo2.DropZone.List or {}

if SERVER then
    file.CreateDir("zgo2")

    concommand.Add("zgo2_DropZone_remove", function(ply, cmd, args)
        if zclib.Player.IsAdmin(ply) then
            zclib.Zone.Remove("zgo2_drop_zone")
			zclib.Notify(ply, "Removed all dropzones for rp_downtown_tits_v2!", 0)
        end
    end)
end

zclib.Zone.Setup("zgo2_drop_zone",{
    script = "Zero´s GrowOP 2",

    path =  "zgo2/rp_downtown_tits_v2_dropzones.txt",

    GetData = function() return zgo2.DropZone.List end,

    Load = function(data)
        zgo2.DropZone.List = data
        zgo2.Print("Updated DropZones!")
    end,

    Remove = function()
        zgo2.DropZone.List = {}
    end,

    ToolName = "zgo2_dropzone",

    DrawZone = function(zoneID, zoneData)
        draw.SimpleText("DropZone", zclib.GetFont("zclib_font_medium"), 0, 0, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end,

    BaseHeight = 50,

    ExtraHeight = 25,

    FillZone = true,

	WriteZ = false,
})

function zgo2.DropZone.Overlap(pos)
    return zclib.Zone.CheckAll("zgo2_drop_zone",pos)
end

if CLIENT then

    function zgo2.DropZone.HighlightZone(zoneid)
        zclib.Zone.DrawSingle("zgo2_drop_zone",zoneid)
    end
end

function zgo2.DropZone.GetFree()
	local list = {}
	for k,v in pairs(zgo2.DropZone.List) do
		if not IsValid(v.User) then
			table.insert(list,k)
		end
	end
	return list[math.random(#list)]
end

