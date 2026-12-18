-- oink.industries
-- lua source: addons/mutiny/lua/zrush/oilspot/sh_zone.lua

zrush = zrush or {}
zrush.OilSpotZone = zrush.OilSpotZone or {}
zrush.OilSpotZone.List = zrush.OilSpotZone.List or {}
zrush.OilSpotZone.Oilspots = zrush.OilSpotZone.Oilspots or {}

zclib.Zone.Setup("zrush_oilspot_zone",{
    script = "Zero´s OilRush",

    path =  "zrush/rp_downtown_tits_v2_oilspot_zones.txt",

    GetData = function() return zrush.OilSpotZone.List end,

    Load = function(data)
        zrush.OilSpotZone.List = data
        zrush.Print("Updated Oilspot Zones!")
    end,

    Remove = function()
        zrush.OilSpotZone.List = {}
    end,

    ToolName = "zrush_oilspot_zoner",

    DrawZone = function(zoneID, zoneData)
        draw.SimpleText(zrush.language["OilSpotSpawner"], zclib.GetFont("zclib_font_medium"), 0, 0, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end,

    OnZoneRemoved = function(zone_id, zone_data)
        if zrush.OilSpotZone.Oilspots[zone_id] then
            for _, oilspot in pairs(zrush.OilSpotZone.Oilspots[zone_id]) do
                if IsValid(oilspot) then
                    SafeRemoveEntity(oilspot)
                end
            end
        end
    end,

    FillZone = true,
})

