-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/emotes/sh_catalog.lua
local E = MUTINY_EMOTES
E.Models = {
    "models/player/wiltos/wos_uap_fortnite_1.mdl",
    "models/player/wiltos/wos_uap_fortnite_2.mdl",
    "models/player/wiltos/wos_uap_fortnite_3.mdl",
    "models/player/wiltos/wos_uap_mocap.mdl",
    "models/player/wiltos/wos_uap_other_1.mdl",
    "models/player/wiltos/wos_uap_other_2.mdl",
    "models/player/wiltos/wos_uap_other_3.mdl",
    "models/player/wiltos/wos_uap_tf2.mdl",
}
E.Groups = {
    {name = "Spotlight", case = 804001, scrap = 100},
    {name = "Encore", case = 804005, scrap = 100},
}
E.LegacyCases = {[804002] = 804001, [804003] = 804001, [804004] = 804005, [804006] = 804005, [804007] = 804005, [804008] = 804005}
E.Catalog = {
    {name = "Advanced Math", sequence = "wOS_UAP_Fortnite_advanced_math", group = 1, rarity = "Uncommon", duration = 6.85, loop = true},
    {name = "Balletic", sequence = "wOS_UAP_Fortnite_balletic", group = 1, rarity = "Rare", duration = 4.81667, loop = true},
    {name = "Be Seeing You", sequence = "wOS_UAP_Fortnite_be_seeing_you", group = 1, rarity = "Uncommon", duration = 2.71667, loop = true},
    {name = "Behold", sequence = "wOS_UAP_Fortnite_behold", group = 1, rarity = "Uncommon", duration = 3.98333, loop = true},
    {name = "Best Mates", sequence = "wOS_UAP_Fortnite_best_mates", group = 1, rarity = "Epic", duration = 0.53333, loop = true},
    {name = "Bhangra Boogie", sequence = "wOS_UAP_Fortnite_bhangra_boogie", group = 1, rarity = "Legendary", duration = 10.88333, loop = true},
    {name = "Billy Bounce", sequence = "wOS_UAP_Fortnite_billy_bounce", group = 1, rarity = "Epic", duration = 11.28333, loop = true},
    {name = "Blinding Lights", sequence = "wOS_UAP_Fortnite_blinding_lights", group = 1, rarity = "Glitched", duration = 11.25, loop = true},
    {name = "Bobbin", sequence = "wOS_UAP_Fortnite_bobbin", group = 1, rarity = "Rare", duration = 1.85, loop = true},
    {name = "Bold Stance", sequence = "wOS_UAP_Fortnite_bold_stance", group = 1, rarity = "Uncommon", duration = 3.85, loop = true},
    {name = "Bombastic", sequence = "wOS_UAP_Fortnite_bombastic", group = 1, rarity = "Epic", duration = 3.71667, loop = true},
    {name = "Boneless", sequence = "wOS_UAP_Fortnite_boneless", group = 1, rarity = "Epic", duration = 3.21667, loop = true},
    {name = "Boogie Bomb", sequence = "wOS_UAP_Fortnite_boogie_bomb", group = 1, rarity = "Epic", duration = 7.41667, loop = true},
    {name = "Boogie Down", sequence = "wOS_UAP_Fortnite_boogie_down", group = 1, rarity = "Glitched", duration = 4.45, loop = true},
    {name = "Breakdown", sequence = "wOS_UAP_Fortnite_breakdown", group = 1, rarity = "Legendary", duration = 7.28333, loop = true},
    {name = "Breakin", sequence = "wOS_UAP_Fortnite_breakin", group = 1, rarity = "Legendary", duration = 8.61667, loop = true},
    {name = "Breakneck", sequence = "wOS_UAP_Fortnite_breakneck", group = 1, rarity = "Legendary", duration = 8.31667, loop = true},
    {name = "Breezy", sequence = "wOS_UAP_Fortnite_breezy", group = 1, rarity = "Epic", duration = 10.55, loop = true},
    {name = "Bring It On", sequence = "wOS_UAP_Fortnite_bring_it_on", group = 1, rarity = "Rare", duration = 4.48333, loop = true},
    {name = "Brush Your Shoulders", sequence = "wOS_UAP_Fortnite_brush_your_shoulders", group = 1, rarity = "Uncommon", duration = 3.78333, loop = true},
    {name = "Buckle Up", sequence = "wOS_UAP_Fortnite_buckle_up", group = 1, rarity = "Epic", duration = 5.95, loop = true},
    {name = "Bulletproof", sequence = "wOS_UAP_Fortnite_bulletproof", group = 1, rarity = "Rare", duration = 3.11667, loop = true},
    {name = "Bunny Hop", sequence = "wOS_UAP_Fortnite_bunny_hop", group = 1, rarity = "Epic", duration = 4.31667, loop = true},
    {name = "Burpee", sequence = "wOS_UAP_Fortnite_burpee", group = 1, rarity = "Rare", duration = 4.18333, loop = true},
    {name = "Business Hips", sequence = "wOS_UAP_Fortnite_business_hips", group = 1, rarity = "Epic", duration = 2.05, loop = true},
    {name = "Calculated", sequence = "wOS_UAP_Fortnite_calculated", group = 1, rarity = "Uncommon", duration = 3.55, loop = true},
    {name = "Call Me", sequence = "wOS_UAP_Fortnite_call_me", group = 1, rarity = "Uncommon", duration = 3.28333, loop = true},
    {name = "Cap Kick", sequence = "wOS_UAP_Fortnite_cap_kick", group = 1, rarity = "Rare", duration = 5.78333, loop = true},
    {name = "Cap Kick Fail", sequence = "wOS_UAP_Fortnite_cap_kick_fail", group = 1, rarity = "Uncommon", duration = 4.98333, loop = true},
    {name = "Capoeira", sequence = "wOS_UAP_Fortnite_capoeira", group = 1, rarity = "Legendary", duration = 4.91667, loop = true},
    {name = "Cartwheelin", sequence = "wOS_UAP_Fortnite_cartwheelin", group = 1, rarity = "Legendary", duration = 1.78333, loop = true},
    {name = "Cat Flip", sequence = "wOS_UAP_Fortnite_cat_flip", group = 1, rarity = "Rare", duration = 11.38333, loop = true},
    {name = "Cheer Up", sequence = "wOS_UAP_Fortnite_cheer_up", group = 1, rarity = "Uncommon", duration = 12.71667, loop = true},
    {name = "Chicken", sequence = "wOS_UAP_Fortnite_chicken", group = 1, rarity = "Rare", duration = 3.68333, loop = true},
    {name = "Clean Groove", sequence = "wOS_UAP_Fortnite_clean_groove", group = 1, rarity = "Epic", duration = 7.05, loop = true},
    {name = "Click", sequence = "wOS_UAP_Fortnite_click", group = 1, rarity = "Uncommon", duration = 1.88333, loop = true},
    {name = "Cluck Strut", sequence = "wOS_UAP_Fortnite_cluck_strut", group = 1, rarity = "Rare", duration = 3.25, loop = true},
    {name = "Cmere", sequence = "wOS_UAP_Fortnite_cmere", group = 1, rarity = "Uncommon", duration = 3.65, loop = true},
    {name = "Confused", sequence = "wOS_UAP_Fortnite_confused", group = 1, rarity = "Uncommon", duration = 7.01667, loop = true},
    {name = "Conga", sequence = "wOS_UAP_Fortnite_conga", group = 1, rarity = "Rare", duration = 7.88333, loop = true},
    {name = "Crabby", sequence = "wOS_UAP_Fortnite_crabby", group = 1, rarity = "Epic", duration = 7.71667, loop = true},
    {name = "Crackdown", sequence = "wOS_UAP_Fortnite_crackdown", group = 1, rarity = "Epic", duration = 6.71667, loop = true},
    {name = "Crazy Feet", sequence = "wOS_UAP_Fortnite_crazy_feet", group = 1, rarity = "Epic", duration = 5.08333, loop = true},
    {name = "Crazyboy", sequence = "wOS_UAP_Fortnite_crazyboy", group = 1, rarity = "Epic", duration = 9.25, loop = true},
    {name = "Criss Cross", sequence = "wOS_UAP_Fortnite_criss_cross", group = 1, rarity = "Rare", duration = 2.36667, loop = true},
    {name = "Dab", sequence = "wOS_UAP_Fortnite_dab", group = 1, rarity = "Uncommon", duration = 1.88333, loop = true},
    {name = "Dabstand", sequence = "wOS_UAP_Fortnite_dabstand", group = 1, rarity = "Epic", duration = 2.81667, loop = true},
    {name = "Dance Moves", sequence = "wOS_UAP_Fortnite_dance_moves", group = 1, rarity = "Rare", duration = 6.85, loop = true},
    {name = "Dance Off", sequence = "wOS_UAP_Fortnite_dance_off", group = 1, rarity = "Epic", duration = 10.91667, loop = true},
    {name = "Dance Therapy", sequence = "wOS_UAP_Fortnite_dance_therapy", group = 1, rarity = "Glitched", duration = 8.71667, loop = true},
    {name = "Daydream", sequence = "wOS_UAP_Fortnite_daydream", group = 1, rarity = "Epic", duration = 9.61667, loop = true},
    {name = "Deep Dab", sequence = "wOS_UAP_Fortnite_deep_dab", group = 1, rarity = "Uncommon", duration = 3.21667, loop = true},
    {name = "Deep End", sequence = "wOS_UAP_Fortnite_deep_end", group = 1, rarity = "Epic", duration = 6.18333, loop = true},
    {name = "Denied", sequence = "wOS_UAP_Fortnite_denied", group = 1, rarity = "Uncommon", duration = 2.45, loop = true},
    {name = "Disc Spinner", sequence = "wOS_UAP_Fortnite_disc_spinner", group = 1, rarity = "Legendary", duration = 9.45, loop = true},
    {name = "Disco Fever", sequence = "wOS_UAP_Fortnite_disco_fever", group = 1, rarity = "Epic", duration = 8.93333, loop = true},
    {name = "Distracted", sequence = "wOS_UAP_Fortnite_distracted", group = 1, rarity = "Uncommon", duration = 6.28333, loop = true},
    {name = "Double Up", sequence = "wOS_UAP_Fortnite_double_up", group = 1, rarity = "Epic", duration = 3.81667, loop = true},
    {name = "Dragon Stance", sequence = "wOS_UAP_Fortnite_dragon_stance", group = 1, rarity = "Uncommon", duration = 4.31667, loop = true},
    {name = "Dream Feet", sequence = "wOS_UAP_Fortnite_dream_feet", group = 1, rarity = "Epic", duration = 12.35, loop = true},
    {name = "Droop", sequence = "wOS_UAP_Fortnite_droop", group = 1, rarity = "Rare", duration = 7.45, loop = true},
    {name = "Drop The Bass", sequence = "wOS_UAP_Fortnite_drop_the_bass", group = 1, rarity = "Legendary", duration = 22.61667, loop = true},
    {name = "Drum Major", sequence = "wOS_UAP_Fortnite_drum_major", group = 1, rarity = "Epic", duration = 2.85, loop = true},
    {name = "Dynamic Shuffle", sequence = "wOS_UAP_Fortnite_dynamic_shuffle", group = 1, rarity = "Legendary", duration = 7.55, loop = true},
    {name = "Eagle", sequence = "wOS_UAP_Fortnite_eagle", group = 1, rarity = "Rare", duration = 4.11667, loop = true},
    {name = "Electro Shuffle", sequence = "wOS_UAP_Fortnite_electro_shuffle", group = 1, rarity = "Glitched", duration = 8.48333, loop = true},
    {name = "Electro Swing", sequence = "wOS_UAP_Fortnite_electro_swing", group = 1, rarity = "Epic", duration = 8.05, loop = true},
    {name = "Extraterrestial", sequence = "wOS_UAP_Fortnite_extraterrestial", group = 1, rarity = "Epic", duration = 14.18333, loop = true},
    {name = "Facepalm", sequence = "wOS_UAP_Fortnite_facepalm", group = 1, rarity = "Uncommon", duration = 5.38333, loop = true},
    {name = "Fanciful", sequence = "wOS_UAP_Fortnite_fanciful", group = 1, rarity = "Epic", duration = 3.25, loop = true},
    {name = "Fancy Feet", sequence = "wOS_UAP_Fortnite_fancy_feet", group = 1, rarity = "Epic", duration = 4.23333, loop = true},
    {name = "Fandangle", sequence = "wOS_UAP_Fortnite_fandangle", group = 1, rarity = "Epic", duration = 8.35, loop = true},
    {name = "Feelin Jaunty", sequence = "wOS_UAP_Fortnite_feelin_jaunty", group = 1, rarity = "Epic", duration = 0.9, loop = true},
    {name = "Fierce", sequence = "wOS_UAP_Fortnite_fierce", group = 1, rarity = "Epic", duration = 4.58333, loop = true},
    {name = "Finger Guns", sequence = "wOS_UAP_Fortnite_finger_guns", group = 1, rarity = "Uncommon", duration = 3.25, loop = true},
    {name = "Finger Wag", sequence = "wOS_UAP_Fortnite_finger_wag", group = 1, rarity = "Uncommon", duration = 3.68333, loop = true},
    {name = "Fishin", sequence = "wOS_UAP_Fortnite_fishin", group = 1, rarity = "Epic", duration = 9.91667, loop = true},
    {name = "Fist Pump", sequence = "wOS_UAP_Fortnite_fist_pump", group = 1, rarity = "Uncommon", duration = 3.41667, loop = true},
    {name = "Flamenco", sequence = "wOS_UAP_Fortnite_flamenco", group = 1, rarity = "Epic", duration = 9.05, loop = true},
    {name = "Flapper", sequence = "wOS_UAP_Fortnite_flapper", group = 1, rarity = "Epic", duration = 1.83333, loop = true},
    {name = "Flex On Em", sequence = "wOS_UAP_Fortnite_flex_on_em", group = 1, rarity = "Uncommon", duration = 4.18333, loop = true},
    {name = "Flippin Away", sequence = "wOS_UAP_Fortnite_flippin_away", group = 1, rarity = "Rare", duration = 3.71667, loop = true},
    {name = "Flippin Incredible", sequence = "wOS_UAP_Fortnite_flippin_incredible", group = 1, rarity = "Legendary", duration = 6.81667, loop = true},
    {name = "Flippin Sexy", sequence = "wOS_UAP_Fortnite_flippin_sexy", group = 1, rarity = "Rare", duration = 3.51667, loop = true},
    {name = "Floss", sequence = "wOS_UAP_Fortnite_floss", group = 1, rarity = "Epic", duration = 1.6, loop = true},
    {name = "Flux", sequence = "wOS_UAP_Fortnite_flux", group = 1, rarity = "Epic", duration = 7.78333, loop = true},
    {name = "Free Flow", sequence = "wOS_UAP_Fortnite_free_flow", group = 1, rarity = "Legendary", duration = 7.91667, loop = true},
    {name = "Free Mix", sequence = "wOS_UAP_Fortnite_free_mix", group = 1, rarity = "Epic", duration = 7.98333, loop = true},
    {name = "Freestylin", sequence = "wOS_UAP_Fortnite_freestylin", group = 1, rarity = "Epic", duration = 6.31667, loop = true},
    {name = "Freewheelin", sequence = "wOS_UAP_Fortnite_freewheelin", group = 1, rarity = "Epic", duration = 8.51667, loop = true},
    {name = "Fresh", sequence = "wOS_UAP_Fortnite_fresh", group = 1, rarity = "Glitched", duration = 5.05, loop = true},
    {name = "Fright Funk", sequence = "wOS_UAP_Fortnite_fright_funk", group = 1, rarity = "Glitched", duration = 8.01667, loop = true},
    {name = "Full Tilt", sequence = "wOS_UAP_Fortnite_full_tilt", group = 1, rarity = "Rare", duration = 0.8, loop = true},
    {name = "Gentlemans Dab", sequence = "wOS_UAP_Fortnite_gentlemans_dab", group = 1, rarity = "Uncommon", duration = 4.05, loop = true},
    {name = "Get Funky", sequence = "wOS_UAP_Fortnite_get_funky", group = 1, rarity = "Epic", duration = 8.61667, loop = true},
    {name = "Get Loose", sequence = "wOS_UAP_Fortnite_get_loose", group = 1, rarity = "Rare", duration = 3.91667, loop = true},
    {name = "Glitter", sequence = "wOS_UAP_Fortnite_glitter", group = 1, rarity = "Epic", duration = 10.45, loop = true},
    {name = "Glowsticks", sequence = "wOS_UAP_Fortnite_glowsticks", group = 1, rarity = "Legendary", duration = 10.01667, loop = true},
    {name = "Glyphic", sequence = "wOS_UAP_Fortnite_glyphic", group = 1, rarity = "Legendary", duration = 11.41667, loop = true},
    {name = "Go Go Go", sequence = "wOS_UAP_Fortnite_go_go_go", group = 1, rarity = "Uncommon", duration = 1.25, loop = true},
    {name = "Golf Clap", sequence = "wOS_UAP_Fortnite_golf_clap", group = 1, rarity = "Uncommon", duration = 2.71667, loop = true},
    {name = "Groove Jam", sequence = "wOS_UAP_Fortnite_groove_jam", group = 1, rarity = "Legendary", duration = 9.35, loop = true},
    {name = "Ground Pound", sequence = "wOS_UAP_Fortnite_ground_pound", group = 1, rarity = "Rare", duration = 3.88333, loop = true},
    {name = "Guitar Walk", sequence = "wOS_UAP_Fortnite_guitar_walk", group = 1, rarity = "Epic", duration = 3.25, loop = true},
    {name = "Gun Show", sequence = "wOS_UAP_Fortnite_gun_show", group = 1, rarity = "Uncommon", duration = 8.18333, loop = true},
    {name = "Hand Signals", sequence = "wOS_UAP_Fortnite_hand_signals", group = 1, rarity = "Rare", duration = 9.65, loop = true},
    {name = "Hang Loose", sequence = "wOS_UAP_Fortnite_hang_loose", group = 1, rarity = "Uncommon", duration = 3.85, loop = true},
    {name = "Hang On", sequence = "wOS_UAP_Fortnite_hang_on", group = 1, rarity = "Uncommon", duration = 3.35, loop = true},
    {name = "Harmony", sequence = "wOS_UAP_Fortnite_harmony", group = 1, rarity = "Rare", duration = 3.78333, loop = true},
    {name = "Headbanger", sequence = "wOS_UAP_Fortnite_headbanger", group = 1, rarity = "Rare", duration = 6.95, loop = true},
    {name = "Headbanger Alt", sequence = "wOS_UAP_Fortnite_headbanger_alt", group = 1, rarity = "Rare", duration = 3.11667, loop = true},
    {name = "Hello Friend", sequence = "wOS_UAP_Fortnite_hello_friend", group = 1, rarity = "Uncommon", duration = 3.05, loop = true},
    {name = "Hitchhiker", sequence = "wOS_UAP_Fortnite_hitchhiker", group = 1, rarity = "Epic", duration = 4.05, loop = true},
    {name = "Hoop Master", sequence = "wOS_UAP_Fortnite_hoop_master", group = 1, rarity = "Legendary", duration = 10.28333, loop = true},
    {name = "Hootenanny", sequence = "wOS_UAP_Fortnite_hootenanny", group = 1, rarity = "Epic", duration = 2.55, loop = true},
    {name = "Hot Marat", sequence = "wOS_UAP_Fortnite_hot_marat", group = 1, rarity = "Epic", duration = 4.48333, loop = true},
    {name = "Howl", sequence = "wOS_UAP_Fortnite_howl", group = 1, rarity = "Rare", duration = 5.35, loop = true},
    {name = "Hula", sequence = "wOS_UAP_Fortnite_hula", group = 1, rarity = "Rare", duration = 7.25, loop = true},
    {name = "Hype", sequence = "wOS_UAP_Fortnite_hype", group = 1, rarity = "Epic", duration = 3.58333, loop = true},
    {name = "Idk", sequence = "wOS_UAP_Fortnite_idk", group = 1, rarity = "Uncommon", duration = 4.31667, loop = true},
    {name = "Idle Astro Jack", sequence = "wOS_UAP_Fortnite_idle_astro_jack", group = 1, rarity = "Uncommon", duration = 6.71667, loop = true},
    {name = "Idle Catwoman", sequence = "wOS_UAP_Fortnite_idle_catwoman", group = 1, rarity = "Uncommon", duration = 10.71667, loop = true},
    {name = "Idle Director", sequence = "wOS_UAP_Fortnite_idle_director", group = 1, rarity = "Uncommon", duration = 7.71667, loop = true},
    {name = "Idle Eternal Voyager", sequence = "wOS_UAP_Fortnite_idle_eternal_voyager", group = 1, rarity = "Uncommon", duration = 6.71667, loop = true},
    {name = "Idle Grim Fable", sequence = "wOS_UAP_Fortnite_idle_grim_fable", group = 1, rarity = "Uncommon", duration = 10.71667, loop = true},
    {name = "Idle Ice King", sequence = "wOS_UAP_Fortnite_idle_ice_king", group = 1, rarity = "Uncommon", duration = 10.71667, loop = true},
    {name = "Idle Star Lord", sequence = "wOS_UAP_Fortnite_idle_star_lord", group = 1, rarity = "Uncommon", duration = 13.38333, loop = true},
    {name = "Idle Stratus", sequence = "wOS_UAP_Fortnite_idle_stratus", group = 1, rarity = "Uncommon", duration = 10.71667, loop = true},
    {name = "Idle Tempest", sequence = "wOS_UAP_Fortnite_idle_tempest", group = 1, rarity = "Uncommon", duration = 13.38333, loop = true},
    {name = "Idle The Devourer", sequence = "wOS_UAP_Fortnite_idle_the_devourer", group = 1, rarity = "Uncommon", duration = 10.71667, loop = true},
    {name = "Idle Zero", sequence = "wOS_UAP_Fortnite_idle_zero", group = 1, rarity = "Uncommon", duration = 6.71667, loop = true},
    {name = "Infectious", sequence = "wOS_UAP_Fortnite_infectious", group = 1, rarity = "Epic", duration = 12.01667, loop = true},
    {name = "Infinidab", sequence = "wOS_UAP_Fortnite_infinidab", group = 1, rarity = "Rare", duration = 1.06667, loop = true},
    {name = "Intensity", sequence = "wOS_UAP_Fortnite_intensity", group = 1, rarity = "Legendary", duration = 5.33333, loop = true},
    {name = "Introducing", sequence = "wOS_UAP_Fortnite_introducing", group = 1, rarity = "Uncommon", duration = 7.71667, loop = true},
    {name = "Its Complicated", sequence = "wOS_UAP_Fortnite_its_complicated", group = 1, rarity = "Epic", duration = 7.51667, loop = true},
    {name = "Jamboree", sequence = "wOS_UAP_Fortnite_jamboree", group = 1, rarity = "Epic", duration = 7.18333, loop = true},
    {name = "Jaywalking", sequence = "wOS_UAP_Fortnite_jaywalking", group = 1, rarity = "Epic", duration = 1.33333, loop = true},
    {name = "Jazz Hands", sequence = "wOS_UAP_Fortnite_jazz_hands", group = 1, rarity = "Uncommon", duration = 4.11667, loop = true},
    {name = "Jitterbug", sequence = "wOS_UAP_Fortnite_jitterbug", group = 1, rarity = "Legendary", duration = 8.61667, loop = true},
    {name = "Job Well Done", sequence = "wOS_UAP_Fortnite_job_well_done", group = 1, rarity = "Uncommon", duration = 3.31667, loop = true},
    {name = "Jubilation", sequence = "wOS_UAP_Fortnite_jubilation", group = 1, rarity = "Rare", duration = 2.93333, loop = true},
    {name = "Jump Jets", sequence = "wOS_UAP_Fortnite_jump_jets", group = 1, rarity = "Rare", duration = 4.61667, loop = true},
    {name = "Jumping Jacks", sequence = "wOS_UAP_Fortnite_jumping_jacks", group = 1, rarity = "Rare", duration = 1.78333, loop = true},
    {name = "Keep It Mello", sequence = "wOS_UAP_Fortnite_keep_it_mello", group = 1, rarity = "Legendary", duration = 3.28333, loop = true},
    {name = "Keep It Mello 2", sequence = "wOS_UAP_Fortnite_keep_it_mello_2", group = 1, rarity = "Rare", duration = 2.35, loop = true},
    {name = "Keep It Mello 3", sequence = "wOS_UAP_Fortnite_keep_it_mello_3", group = 1, rarity = "Rare", duration = 1.28333, loop = true},
    {name = "Kiss Kiss", sequence = "wOS_UAP_Fortnite_kiss_kiss", group = 1, rarity = "Uncommon", duration = 2.65, loop = true},
    {name = "Knee Slapper", sequence = "wOS_UAP_Fortnite_knee_slapper", group = 1, rarity = "Epic", duration = 10.45, loop = true},
    {name = "Laid Back Shuffle", sequence = "wOS_UAP_Fortnite_laid_back_shuffle", group = 1, rarity = "Epic", duration = 8.05, loop = true},
    {name = "Laugh It Up", sequence = "wOS_UAP_Fortnite_laugh_it_up", group = 1, rarity = "Rare", duration = 9.18333, loop = true},
    {name = "Lavish", sequence = "wOS_UAP_Fortnite_lavish", group = 1, rarity = "Epic", duration = 4.75, loop = true},
    {name = "Lazer Blast", sequence = "wOS_UAP_Fortnite_lazer_blast", group = 1, rarity = "Legendary", duration = 6.25, loop = true},
    {name = "Lazy Shuffle", sequence = "wOS_UAP_Fortnite_lazy_shuffle", group = 1, rarity = "Epic", duration = 14.71667, loop = true},
    {name = "Leapin", sequence = "wOS_UAP_Fortnite_leapin", group = 1, rarity = "Epic", duration = 5.05, loop = true},
    {name = "Levitate", sequence = "wOS_UAP_Fortnite_levitate", group = 1, rarity = "Rare", duration = 7.18333, loop = true},
    {name = "Living Large", sequence = "wOS_UAP_Fortnite_living_large", group = 1, rarity = "Legendary", duration = 4.16667, loop = true},
    {name = "Llama Conga", sequence = "wOS_UAP_Fortnite_llama_conga", group = 1, rarity = "Rare", duration = 2.58333, loop = true},
    {name = "Lock It Up", sequence = "wOS_UAP_Fortnite_lock_it_up", group = 1, rarity = "Uncommon", duration = 1.85, loop = true},
    {name = "Make It Rain", sequence = "wOS_UAP_Fortnite_make_it_rain", group = 1, rarity = "Rare", duration = 3.71667, loop = true},
    {name = "Marsh Walk", sequence = "wOS_UAP_Fortnite_marsh_walk", group = 1, rarity = "Epic", duration = 10.08333, loop = true},
    {name = "Martial Arts Master", sequence = "wOS_UAP_Fortnite_martial_arts_master", group = 1, rarity = "Rare", duration = 7.38333, loop = true},
    {name = "Mime Time", sequence = "wOS_UAP_Fortnite_mime_time", group = 1, rarity = "Rare", duration = 12.31667, loop = true},
    {name = "Mind Blown", sequence = "wOS_UAP_Fortnite_mind_blown", group = 1, rarity = "Uncommon", duration = 4.15, loop = true},
    {name = "Moon Bounce", sequence = "wOS_UAP_Fortnite_moon_bounce", group = 1, rarity = "Rare", duration = 2.08333, loop = true},
    {name = "My Idol", sequence = "wOS_UAP_Fortnite_my_idol", group = 1, rarity = "Uncommon", duration = 2.78333, loop = true},
    {name = "Nana Nana", sequence = "wOS_UAP_Fortnite_nana_nana", group = 1, rarity = "Rare", duration = 6.25, loop = true},
    {name = "Never Gonna", sequence = "wOS_UAP_Fortnite_never_gonna", group = 1, rarity = "Mythical", duration = 8.48333, loop = true},
    {name = "Ninja Style", sequence = "wOS_UAP_Fortnite_ninja_style", group = 1, rarity = "Mythical", duration = 7.51667, loop = true},
    {name = "No Sweat", sequence = "wOS_UAP_Fortnite_no_sweat", group = 1, rarity = "Rare", duration = 1.6, loop = true},
    {name = "Old School", sequence = "wOS_UAP_Fortnite_old_school", group = 1, rarity = "Epic", duration = 3.91667, loop = true},
    {name = "Orange Justice", sequence = "wOS_UAP_Fortnite_orange_justice", group = 1, rarity = "Glitched", duration = 6.51667, loop = true},
    {name = "Out West", sequence = "wOS_UAP_Fortnite_out_west", group = 1, rarity = "Epic", duration = 6.88333, loop = true},
    {name = "Overdrive", sequence = "wOS_UAP_Fortnite_overdrive", group = 1, rarity = "Legendary", duration = 15.05, loop = true},
    {name = "Party Hips", sequence = "wOS_UAP_Fortnite_party_hips", group = 1, rarity = "Rare", duration = 3.45, loop = true},
    {name = "Paws And Claws", sequence = "wOS_UAP_Fortnite_paws_and_claws", group = 1, rarity = "Rare", duration = 4.4, loop = true},
    {name = "Peace Out", sequence = "wOS_UAP_Fortnite_peace_out", group = 1, rarity = "Uncommon", duration = 5.78333, loop = true},
    {name = "Peely Pulse", sequence = "wOS_UAP_Fortnite_peely_pulse", group = 1, rarity = "Rare", duration = 7.05, loop = true},
    {name = "Phew", sequence = "wOS_UAP_Fortnite_phew", group = 1, rarity = "Uncommon", duration = 3.95, loop = true},
    {name = "Pick It Up", sequence = "wOS_UAP_Fortnite_pick_it_up", group = 1, rarity = "Epic", duration = 3.1, loop = true},
    {name = "Pirouette", sequence = "wOS_UAP_Fortnite_pirouette", group = 1, rarity = "Rare", duration = 7.55, loop = true},
    {name = "Planetary Vibe", sequence = "wOS_UAP_Fortnite_planetary_vibe", group = 1, rarity = "Legendary", duration = 9.91667, loop = true},
    {name = "Point It Out", sequence = "wOS_UAP_Fortnite_point_it_out", group = 1, rarity = "Uncommon", duration = 6.95, loop = true},
    {name = "Poki", sequence = "wOS_UAP_Fortnite_poki", group = 1, rarity = "Mythical", duration = 9.65, loop = true},
    {name = "Pop Lock", sequence = "wOS_UAP_Fortnite_pop_lock", group = 1, rarity = "Legendary", duration = 8.35, loop = true},
    {name = "Power Roar", sequence = "wOS_UAP_Fortnite_power_roar", group = 1, rarity = "Rare", duration = 4.65, loop = true},
    {name = "Prickly Pose", sequence = "wOS_UAP_Fortnite_prickly_pose", group = 1, rarity = "Uncommon", duration = 6.71667, loop = true},
    {name = "Primo Moves", sequence = "wOS_UAP_Fortnite_primo_moves", group = 1, rarity = "Epic", duration = 4.81667, loop = true},
    {name = "Pump It Up", sequence = "wOS_UAP_Fortnite_pump_it_up", group = 1, rarity = "Epic", duration = 12.05, loop = true},
    {name = "Pumpernickel", sequence = "wOS_UAP_Fortnite_pumpernickel", group = 1, rarity = "Epic", duration = 3.55, loop = true},
    {name = "Punched Up", sequence = "wOS_UAP_Fortnite_punched_up", group = 1, rarity = "Rare", duration = 4.45, loop = true},
    {name = "Pure Salt", sequence = "wOS_UAP_Fortnite_pure_salt", group = 1, rarity = "Uncommon", duration = 5.51667, loop = true},
    {name = "Rage Quit", sequence = "wOS_UAP_Fortnite_rage_quit", group = 1, rarity = "Uncommon", duration = 7.71667, loop = true},
    {name = "Rambunctious", sequence = "wOS_UAP_Fortnite_rambunctious", group = 1, rarity = "Legendary", duration = 3.68333, loop = true},
    {name = "Rawr", sequence = "wOS_UAP_Fortnite_rawr", group = 1, rarity = "Rare", duration = 12.78333, loop = true},
    {name = "Reanimated", sequence = "wOS_UAP_Fortnite_reanimated", group = 1, rarity = "Legendary", duration = 4.88333, loop = true},
    {name = "Regal Wave", sequence = "wOS_UAP_Fortnite_regal_wave", group = 1, rarity = "Uncommon", duration = 5.71667, loop = true},
    {name = "Resistance Thumbs Up", sequence = "wOS_UAP_Fortnite_resistance_thumbs_up", group = 1, rarity = "Uncommon", duration = 2.98333, loop = true},
    {name = "Respect", sequence = "wOS_UAP_Fortnite_respect", group = 1, rarity = "Uncommon", duration = 2.55, loop = true},
    {name = "Respect The Peace", sequence = "wOS_UAP_Fortnite_respect_the_peace", group = 1, rarity = "Uncommon", duration = 3.88333, loop = true},
    {name = "Revel", sequence = "wOS_UAP_Fortnite_revel", group = 1, rarity = "Epic", duration = 3.61667, loop = true},
    {name = "Ribbon Dancer", sequence = "wOS_UAP_Fortnite_ribbon_dancer", group = 1, rarity = "Rare", duration = 12.68333, loop = true},
    {name = "Ride The Pony", sequence = "wOS_UAP_Fortnite_ride_the_pony", group = 1, rarity = "Epic", duration = 0.85, loop = true},
    {name = "Rock Out", sequence = "wOS_UAP_Fortnite_rock_out", group = 1, rarity = "Legendary", duration = 10.15, loop = true},
    {name = "Running Man", sequence = "wOS_UAP_Fortnite_running_man", group = 1, rarity = "Rare", duration = 5.65, loop = true},
    {name = "Sad Claps", sequence = "wOS_UAP_Fortnite_sad_claps", group = 1, rarity = "Uncommon", duration = 7.85, loop = true},
    {name = "Salute", sequence = "wOS_UAP_Fortnite_salute", group = 1, rarity = "Uncommon", duration = 2.61667, loop = true},
    {name = "Sasquatchin", sequence = "wOS_UAP_Fortnite_sasquatchin", group = 1, rarity = "Rare", duration = 6.66667, loop = true},
    {name = "Savor The W", sequence = "wOS_UAP_Fortnite_savor_the_w", group = 1, rarity = "Rare", duration = 1.93333, loop = true},
    {name = "Scenario", sequence = "wOS_UAP_Fortnite_scenario", group = 1, rarity = "Glitched", duration = 8.15, loop = true},
    {name = "Secret Hand Shake", sequence = "wOS_UAP_Fortnite_secret_hand_shake", group = 1, rarity = "Uncommon", duration = 5.35, loop = true},
    {name = "Shadow Boxer", sequence = "wOS_UAP_Fortnite_shadow_boxer", group = 1, rarity = "Rare", duration = 6.88333, loop = true},
    {name = "Shadow Spar", sequence = "wOS_UAP_Fortnite_shadow_spar", group = 1, rarity = "Rare", duration = 6.25, loop = true},
    {name = "Shake It Up", sequence = "wOS_UAP_Fortnite_shake_it_up", group = 1, rarity = "Legendary", duration = 8.15, loop = true},
    {name = "Shaolin Sit Up", sequence = "wOS_UAP_Fortnite_shaolin_sit_up", group = 1, rarity = "Rare", duration = 5.08333, loop = true},
    {name = "Sharpshooter", sequence = "wOS_UAP_Fortnite_sharpshooter", group = 1, rarity = "Uncommon", duration = 5.48333, loop = true},
    {name = "Shimmer", sequence = "wOS_UAP_Fortnite_shimmer", group = 1, rarity = "Epic", duration = 7.71667, loop = true},
    {name = "Showstopper", sequence = "wOS_UAP_Fortnite_showstopper", group = 1, rarity = "Epic", duration = 7.41667, loop = true},
    {name = "Side Hustle", sequence = "wOS_UAP_Fortnite_side_hustle", group = 1, rarity = "Epic", duration = 4.9, loop = true},
    {name = "Sign Protest", sequence = "wOS_UAP_Fortnite_sign_protest", group = 1, rarity = "Rare", duration = 5.65, loop = true},
    {name = "Sign Spinner", sequence = "wOS_UAP_Fortnite_sign_spinner", group = 1, rarity = "Legendary", duration = 8.01667, loop = true},
    {name = "Signature Shuffle", sequence = "wOS_UAP_Fortnite_signature_shuffle", group = 1, rarity = "Legendary", duration = 8.05, loop = true},
    {name = "Sizzlin", sequence = "wOS_UAP_Fortnite_sizzlin", group = 1, rarity = "Rare", duration = 14.11667, loop = true},
    {name = "Slap Happy", sequence = "wOS_UAP_Fortnite_slap_happy", group = 1, rarity = "Rare", duration = 12.81667, loop = true},
    {name = "Slick", sequence = "wOS_UAP_Fortnite_slick", group = 1, rarity = "Epic", duration = 14.21667, loop = true},
    {name = "Slitherin", sequence = "wOS_UAP_Fortnite_slitherin", group = 1, rarity = "Epic", duration = 5.41667, loop = true},
    {name = "Slow Clap", sequence = "wOS_UAP_Fortnite_slow_clap", group = 1, rarity = "Uncommon", duration = 3.85, loop = true},
    {name = "Smooth Moves", sequence = "wOS_UAP_Fortnite_smooth_moves", group = 1, rarity = "Legendary", duration = 9.65, loop = true},
    {name = "Snap", sequence = "wOS_UAP_Fortnite_snap", group = 1, rarity = "Uncommon", duration = 1.91667, loop = true},
    {name = "Snoozefest", sequence = "wOS_UAP_Fortnite_snoozefest", group = 1, rarity = "Uncommon", duration = 14.01667, loop = true},
    {name = "So Square", sequence = "wOS_UAP_Fortnite_so_square", group = 1, rarity = "Rare", duration = 4.98333, loop = true},
    {name = "Something Stinks", sequence = "wOS_UAP_Fortnite_something_stinks", group = 1, rarity = "Uncommon", duration = 10.98333, loop = true},
    {name = "Spike It", sequence = "wOS_UAP_Fortnite_spike_it", group = 1, rarity = "Rare", duration = 9.11667, loop = true},
    {name = "Spring Loaded", sequence = "wOS_UAP_Fortnite_spring_loaded", group = 1, rarity = "Rare", duration = 0.5, loop = true},
    {name = "Springy", sequence = "wOS_UAP_Fortnite_springy", group = 1, rarity = "Legendary", duration = 12.01667, loop = true},
    {name = "Sprinkler", sequence = "wOS_UAP_Fortnite_sprinkler", group = 1, rarity = "Rare", duration = 3.75, loop = true},
    {name = "Squat Kick", sequence = "wOS_UAP_Fortnite_squat_kick", group = 1, rarity = "Epic", duration = 11.65, loop = true},
    {name = "Star Power", sequence = "wOS_UAP_Fortnite_star_power", group = 1, rarity = "Legendary", duration = 8.05, loop = true},
    {name = "Statuesque", sequence = "wOS_UAP_Fortnite_statuesque", group = 1, rarity = "Uncommon", duration = 10.05, loop = true},
    {name = "Step It Up", sequence = "wOS_UAP_Fortnite_step_it_up", group = 1, rarity = "Epic", duration = 6.38333, loop = true},
    {name = "Stride", sequence = "wOS_UAP_Fortnite_stride", group = 1, rarity = "Epic", duration = 16.68333, loop = true},
    {name = "Strut", sequence = "wOS_UAP_Fortnite_strut", group = 1, rarity = "Rare", duration = 7.71667, loop = true},
    {name = "Sugar Rush", sequence = "wOS_UAP_Fortnite_sugar_rush", group = 1, rarity = "Legendary", duration = 8.38333, loop = true},
    {name = "Swipe It", sequence = "wOS_UAP_Fortnite_swipe_it", group = 1, rarity = "Epic", duration = 3.51667, loop = true},
    {name = "Switch Step", sequence = "wOS_UAP_Fortnite_switch_step", group = 1, rarity = "Epic", duration = 3.75, loop = true},
    {name = "T Pose", sequence = "wOS_UAP_Fortnite_t_pose", group = 1, rarity = "Uncommon", duration = 12.85, loop = true},
    {name = "Taco Time", sequence = "wOS_UAP_Fortnite_taco_time", group = 1, rarity = "Epic", duration = 6.25, loop = true},
    {name = "Tai Chi", sequence = "wOS_UAP_Fortnite_tai_chi", group = 1, rarity = "Rare", duration = 8.48333, loop = true},
    {name = "Take The L", sequence = "wOS_UAP_Fortnite_take_the_l", group = 1, rarity = "Epic", duration = 0.8, loop = true},
    {name = "Taxi", sequence = "wOS_UAP_Fortnite_taxi", group = 1, rarity = "Uncommon", duration = 9.11667, loop = true},
    {name = "The Renegade", sequence = "wOS_UAP_Fortnite_the_renegade", group = 1, rarity = "Mythical", duration = 12.95, loop = true},
    {name = "The Robot", sequence = "wOS_UAP_Fortnite_the_robot", group = 1, rarity = "Glitched", duration = 9.88333, loop = true},
    {name = "Thumbs Down", sequence = "wOS_UAP_Fortnite_thumbs_down", group = 1, rarity = "Uncommon", duration = 4.98333, loop = true},
    {name = "Thumbs Up", sequence = "wOS_UAP_Fortnite_thumbs_up", group = 1, rarity = "Uncommon", duration = 4.98333, loop = true},
    {name = "Tidy", sequence = "wOS_UAP_Fortnite_tidy", group = 1, rarity = "Epic", duration = 7.8, loop = true},
    {name = "Time Out", sequence = "wOS_UAP_Fortnite_time_out", group = 1, rarity = "Uncommon", duration = 2.58333, loop = true},
    {name = "Tippy Tap", sequence = "wOS_UAP_Fortnite_tippy_tap", group = 1, rarity = "Epic", duration = 6.38333, loop = true},
    {name = "Toosie Slide", sequence = "wOS_UAP_Fortnite_toosie_slide", group = 1, rarity = "Legendary", duration = 5.91667, loop = true},
    {name = "Tra La La", sequence = "wOS_UAP_Fortnite_tra_la_la", group = 1, rarity = "Epic", duration = 1.23333, loop = true},
    {name = "Travis Stage Dance", sequence = "wOS_UAP_Fortnite_travis_stage_dance", group = 1, rarity = "Rare", duration = 6.31667, loop = true},
    {name = "True Heart", sequence = "wOS_UAP_Fortnite_true_heart", group = 1, rarity = "Glitched", duration = 7.68333, loop = true},
    {name = "Tsss", sequence = "wOS_UAP_Fortnite_tsss", group = 1, rarity = "Uncommon", duration = 5.05, loop = true},
    {name = "Turbocharged", sequence = "wOS_UAP_Fortnite_turbocharged", group = 1, rarity = "Rare", duration = 7.05, loop = true},
    {name = "Twist", sequence = "wOS_UAP_Fortnite_twist", group = 1, rarity = "Epic", duration = 11.01667, loop = true},
    {name = "Unification", sequence = "wOS_UAP_Fortnite_unification", group = 1, rarity = "Epic", duration = 7.21667, loop = true},
    {name = "Verve", sequence = "wOS_UAP_Fortnite_verve", group = 1, rarity = "Epic", duration = 8.01667, loop = true},
    {name = "Very Sneaky", sequence = "wOS_UAP_Fortnite_very_sneaky", group = 1, rarity = "Rare", duration = 2.83333, loop = true},
    {name = "Vibin", sequence = "wOS_UAP_Fortnite_vibin", group = 1, rarity = "Epic", duration = 12.05, loop = true},
    {name = "Vivacious", sequence = "wOS_UAP_Fortnite_vivacious", group = 1, rarity = "Epic", duration = 9.48333, loop = true},
    {name = "Waddle Away", sequence = "wOS_UAP_Fortnite_waddle_away", group = 1, rarity = "Rare", duration = 9.05, loop = true},
    {name = "Waterworks", sequence = "wOS_UAP_Fortnite_waterworks", group = 1, rarity = "Uncommon", duration = 9.05, loop = true},
    {name = "Wave", sequence = "wOS_UAP_Fortnite_wave", group = 1, rarity = "Uncommon", duration = 1.88333, loop = true},
    {name = "Wavy T", sequence = "wOS_UAP_Fortnite_wavy_t", group = 1, rarity = "Rare", duration = 2.51667, loop = true},
    {name = "Well Rounded", sequence = "wOS_UAP_Fortnite_well_rounded", group = 1, rarity = "Epic", duration = 8.78333, loop = true},
    {name = "Where Is Matt", sequence = "wOS_UAP_Fortnite_where_is_matt", group = 1, rarity = "Epic", duration = 4.0, loop = true},
    {name = "Whirlwind", sequence = "wOS_UAP_Fortnite_whirlwind", group = 1, rarity = "Legendary", duration = 7.81667, loop = true},
    {name = "Widows Pirouette", sequence = "wOS_UAP_Fortnite_widows_pirouette", group = 1, rarity = "Rare", duration = 4.85, loop = true},
    {name = "Wiggle", sequence = "wOS_UAP_Fortnite_wiggle", group = 1, rarity = "Epic", duration = 3.25, loop = true},
    {name = "Windmill Floss", sequence = "wOS_UAP_Fortnite_windmill_floss", group = 1, rarity = "Legendary", duration = 2.66667, loop = true},
    {name = "Work It", sequence = "wOS_UAP_Fortnite_work_it", group = 1, rarity = "Epic", duration = 7.68333, loop = true},
    {name = "Work It Out", sequence = "wOS_UAP_Fortnite_work_it_out", group = 1, rarity = "Epic", duration = 6.35, loop = true},
    {name = "Worm", sequence = "wOS_UAP_Fortnite_worm", group = 1, rarity = "Legendary", duration = 4.21667, loop = true},
    {name = "Yay", sequence = "wOS_UAP_Fortnite_yay", group = 1, rarity = "Uncommon", duration = 3.25, loop = true},
    {name = "You Are Awesome", sequence = "wOS_UAP_Fortnite_you_are_awesome", group = 1, rarity = "Uncommon", duration = 5.71667, loop = true},
    {name = "Zany", sequence = "wOS_UAP_Fortnite_zany", group = 1, rarity = "Epic", duration = 9.15, loop = true},
    {name = "Zombified Still", sequence = "wOS_UAP_Fortnite_zombified_still", group = 1, rarity = "Rare", duration = 2.08333, loop = true},
    {name = "Breaking", sequence = "wOS_UAP_MoCap_breaking", group = 2, rarity = "Legendary", duration = 11.08333, loop = true},
    {name = "Choreography", sequence = "wOS_UAP_MoCap_choreography", group = 2, rarity = "Legendary", duration = 22.21667, loop = true},
    {name = "Freestyle 1", sequence = "wOS_UAP_MoCap_freestyle_1", group = 2, rarity = "Epic", duration = 12.15, loop = true},
    {name = "Freestyle 2", sequence = "wOS_UAP_MoCap_freestyle_2", group = 2, rarity = "Epic", duration = 19.85, loop = true},
    {name = "Freestyle 3", sequence = "wOS_UAP_MoCap_freestyle_3", group = 2, rarity = "Epic", duration = 12.98333, loop = true},
    {name = "Freestyle 4", sequence = "wOS_UAP_MoCap_freestyle_4", group = 2, rarity = "Epic", duration = 19.36667, loop = true},
    {name = "Freestyle 5", sequence = "wOS_UAP_MoCap_freestyle_5", group = 2, rarity = "Epic", duration = 21.66667, loop = true},
    {name = "Freestyle 6", sequence = "wOS_UAP_MoCap_freestyle_6", group = 2, rarity = "Epic", duration = 20.15, loop = true},
    {name = "Freestyle 7", sequence = "wOS_UAP_MoCap_freestyle_7", group = 2, rarity = "Epic", duration = 18.86667, loop = true},
    {name = "Freestyle 8", sequence = "wOS_UAP_MoCap_freestyle_8", group = 2, rarity = "Epic", duration = 21.68333, loop = true},
    {name = "Freestyle 9", sequence = "wOS_UAP_MoCap_freestyle_9", group = 2, rarity = "Epic", duration = 21.33333, loop = true},
    {name = "Freestyle 10", sequence = "wOS_UAP_MoCap_freestyle_10", group = 2, rarity = "Epic", duration = 20.4, loop = true},
    {name = "Freestyle 11", sequence = "wOS_UAP_MoCap_freestyle_11", group = 2, rarity = "Epic", duration = 16.93333, loop = true},
    {name = "Freestyle 12", sequence = "wOS_UAP_MoCap_freestyle_12", group = 2, rarity = "Epic", duration = 18.93333, loop = true},
    {name = "Freestyle 13", sequence = "wOS_UAP_MoCap_freestyle_13", group = 2, rarity = "Epic", duration = 19.55, loop = true},
    {name = "Freestyle 14", sequence = "wOS_UAP_MoCap_freestyle_14", group = 2, rarity = "Epic", duration = 22.75, loop = true},
    {name = "Freestyle 15", sequence = "wOS_UAP_MoCap_freestyle_15", group = 2, rarity = "Epic", duration = 14.86667, loop = true},
    {name = "Freestyle 16", sequence = "wOS_UAP_MoCap_freestyle_16", group = 2, rarity = "Epic", duration = 15.75, loop = true},
    {name = "Freestyle 17", sequence = "wOS_UAP_MoCap_freestyle_17", group = 2, rarity = "Epic", duration = 21.03333, loop = true},
    {name = "Freestyle 18", sequence = "wOS_UAP_MoCap_freestyle_18", group = 2, rarity = "Epic", duration = 20.73333, loop = true},
    {name = "Freestyle 19", sequence = "wOS_UAP_MoCap_freestyle_19", group = 2, rarity = "Epic", duration = 25.0, loop = true},
    {name = "Hip Hop", sequence = "wOS_UAP_MoCap_hip_hop", group = 2, rarity = "Epic", duration = 9.85, loop = true},
    {name = "House Dance", sequence = "wOS_UAP_MoCap_house_dance", group = 2, rarity = "Epic", duration = 13.63333, loop = true},
    {name = "Locking", sequence = "wOS_UAP_MoCap_locking", group = 2, rarity = "Epic", duration = 9.93333, loop = true},
    {name = "Medusa Intro", sequence = "wOS_UAP_MoCap_medusa_intro", group = 2, rarity = "Rare", duration = 26.13333, loop = true},
    {name = "Popping", sequence = "wOS_UAP_MoCap_popping", group = 2, rarity = "Epic", duration = 9.48333, loop = true},
    {name = "Soft Bounce 1", sequence = "wOS_UAP_MoCap_soft_bounce_1", group = 2, rarity = "Rare", duration = 4.41667, loop = true},
    {name = "Soft Bounce 2", sequence = "wOS_UAP_MoCap_soft_bounce_2", group = 2, rarity = "Rare", duration = 7.15, loop = true},
    {name = "Soft Bounce 3", sequence = "wOS_UAP_MoCap_soft_bounce_3", group = 2, rarity = "Rare", duration = 2.16667, loop = true},
    {name = "Soft Bounce 4", sequence = "wOS_UAP_MoCap_soft_bounce_4", group = 2, rarity = "Rare", duration = 4.11667, loop = true},
    {name = "Soft Bounce 5", sequence = "wOS_UAP_MoCap_soft_bounce_5", group = 2, rarity = "Rare", duration = 2.23333, loop = true},
    {name = "Soft Bounce 6", sequence = "wOS_UAP_MoCap_soft_bounce_6", group = 2, rarity = "Rare", duration = 2.03333, loop = true},
    {name = "Soft Bounce 7", sequence = "wOS_UAP_MoCap_soft_bounce_7", group = 2, rarity = "Rare", duration = 2.13333, loop = true},
    {name = "Soft Bounce 8", sequence = "wOS_UAP_MoCap_soft_bounce_8", group = 2, rarity = "Rare", duration = 1.3, loop = true},
    {name = "Soft Bounce 9", sequence = "wOS_UAP_MoCap_soft_bounce_9", group = 2, rarity = "Rare", duration = 2.13333, loop = true},
    {name = "Soft Bounce 10", sequence = "wOS_UAP_MoCap_soft_bounce_10", group = 2, rarity = "Rare", duration = 4.3, loop = true},
    {name = "Soft Bounce 11", sequence = "wOS_UAP_MoCap_soft_bounce_11", group = 2, rarity = "Rare", duration = 2.15, loop = true},
    {name = "Soft Bounce 12", sequence = "wOS_UAP_MoCap_soft_bounce_12", group = 2, rarity = "Rare", duration = 2.18333, loop = true},
    {name = "Soft Bounce 13", sequence = "wOS_UAP_MoCap_soft_bounce_13", group = 2, rarity = "Rare", duration = 2.06667, loop = true},
    {name = "Soft Bounce 14", sequence = "wOS_UAP_MoCap_soft_bounce_14", group = 2, rarity = "Rare", duration = 2.11667, loop = true},
    {name = "Soft Bounce 15", sequence = "wOS_UAP_MoCap_soft_bounce_15", group = 2, rarity = "Rare", duration = 2.18333, loop = true},
    {name = "Soft Bounce 16", sequence = "wOS_UAP_MoCap_soft_bounce_16", group = 2, rarity = "Rare", duration = 1.05, loop = true},
    {name = "Soft Bounce 17", sequence = "wOS_UAP_MoCap_soft_bounce_17", group = 2, rarity = "Rare", duration = 3.95, loop = true},
    {name = "0 To 100", sequence = "wOS_UAP_Other_0_to_100", group = 2, rarity = "Epic", duration = 6.7, loop = true},
    {name = "Arona Dance", sequence = "wOS_UAP_Other_arona_dance", group = 2, rarity = "Epic", duration = 8.2, loop = true},
    {name = "Badger Dance", sequence = "wOS_UAP_Other_badger_dance", group = 2, rarity = "Rare", duration = 0.35, loop = true},
    {name = "Badger Snake Dance", sequence = "wOS_UAP_Other_badger_snake_dance", group = 2, rarity = "Rare", duration = 0.78333, loop = true},
    {name = "Bubbletop", sequence = "wOS_UAP_Other_bubbletop", group = 2, rarity = "Epic", duration = 10.01667, loop = true},
    {name = "Car Shearer Dance", sequence = "wOS_UAP_Other_car_shearer_dance", group = 2, rarity = "Rare", duration = 15.01667, loop = true},
    {name = "Caramelldansen", sequence = "wOS_UAP_Other_caramelldansen", group = 2, rarity = "Mythical", duration = 1.58333, loop = true},
    {name = "Chika Riley", sequence = "wOS_UAP_Other_chika_riley", group = 2, rarity = "Mythical", duration = 83.31667, loop = true},
    {name = "Club Penguin Dance", sequence = "wOS_UAP_Other_club_penguin_dance", group = 2, rarity = "Epic", duration = 6.78333, loop = true},
    {name = "Dao Ankha Dance", sequence = "wOS_UAP_Other_dao_ankha_dance", group = 2, rarity = "Epic", duration = 1.01667, loop = true},
    {name = "Dao Dr Livesey Walk Back", sequence = "wOS_UAP_Other_dao_dr_livesey_walk_back", group = 2, rarity = "Rare", duration = 1.01667, loop = true},
    {name = "Dao Dr Livesey Walk Front", sequence = "wOS_UAP_Other_dao_dr_livesey_walk_front", group = 2, rarity = "Rare", duration = 1.01667, loop = true},
    {name = "Dao Dr Livesey Walk Mid", sequence = "wOS_UAP_Other_dao_dr_livesey_walk_mid", group = 2, rarity = "Rare", duration = 1.01667, loop = true},
    {name = "Distraction Dance", sequence = "wOS_UAP_Other_distraction_dance", group = 2, rarity = "Epic", duration = 1.78333, loop = true},
    {name = "Francium MMD", sequence = "wOS_UAP_Other_francium_mmd", group = 2, rarity = "Legendary", duration = 40.98333, loop = true},
    {name = "Friday Night", sequence = "wOS_UAP_Other_friday_night", group = 2, rarity = "Epic", duration = 8.61667, loop = true},
    {name = "Gentleman", sequence = "wOS_UAP_Other_gentleman", group = 2, rarity = "Epic", duration = 83.31667, loop = true},
    {name = "Get Down", sequence = "wOS_UAP_Other_get_down", group = 2, rarity = "Epic", duration = 38.01667, loop = true},
    {name = "Head Spin", sequence = "wOS_UAP_Other_head_spin", group = 2, rarity = "Glitched", duration = 19.58333, loop = true},
    {name = "Internet Yamero", sequence = "wOS_UAP_Other_internet_yamero", group = 2, rarity = "Glitched", duration = 1.65, loop = true},
    {name = "Jack O Pose", sequence = "wOS_UAP_Other_jack_o_pose", group = 2, rarity = "Uncommon", duration = 0.1, loop = true},
    {name = "Kakalupa Shuffle Dance 1", sequence = "wOS_UAP_Other_kakalupa_shuffle_dance_1", group = 2, rarity = "Epic", duration = 24.86667, loop = true},
    {name = "Kakalupa Shuffle Dance 2", sequence = "wOS_UAP_Other_kakalupa_shuffle_dance_2", group = 2, rarity = "Epic", duration = 19.53333, loop = true},
    {name = "Kakalupa Shuffle Dance 3", sequence = "wOS_UAP_Other_kakalupa_shuffle_dance_3", group = 2, rarity = "Epic", duration = 24.19444, loop = true},
    {name = "Kakalupa Shuffle Dance 4", sequence = "wOS_UAP_Other_kakalupa_shuffle_dance_4", group = 2, rarity = "Epic", duration = 22.13333, loop = true},
    {name = "Kakalupa Shuffle Dance 5", sequence = "wOS_UAP_Other_kakalupa_shuffle_dance_5", group = 2, rarity = "Epic", duration = 25.55556, loop = true},
    {name = "Kakalupa Shuffle Dance 6", sequence = "wOS_UAP_Other_kakalupa_shuffle_dance_6", group = 2, rarity = "Epic", duration = 22.13333, loop = true},
    {name = "Kakalupa Shuffle Dance 7", sequence = "wOS_UAP_Other_kakalupa_shuffle_dance_7", group = 2, rarity = "Epic", duration = 22.06667, loop = true},
    {name = "Kakalupa Shuffle Dance 8", sequence = "wOS_UAP_Other_kakalupa_shuffle_dance_8", group = 2, rarity = "Epic", duration = 22.97778, loop = true},
    {name = "Kakalupa Shuffle Dance 9", sequence = "wOS_UAP_Other_kakalupa_shuffle_dance_9", group = 2, rarity = "Epic", duration = 24.64444, loop = true},
    {name = "Kakalupa Sims Dance 1", sequence = "wOS_UAP_Other_kakalupa_sims_dance_1", group = 2, rarity = "Rare", duration = 25.71111, loop = true},
    {name = "Kakalupa Sims Dance 2", sequence = "wOS_UAP_Other_kakalupa_sims_dance_2", group = 2, rarity = "Rare", duration = 26.33333, loop = true},
    {name = "Kakalupa Sims Dance 3", sequence = "wOS_UAP_Other_kakalupa_sims_dance_3", group = 2, rarity = "Rare", duration = 30.97778, loop = true},
    {name = "Kakalupa Sims Dance 4", sequence = "wOS_UAP_Other_kakalupa_sims_dance_4", group = 2, rarity = "Rare", duration = 29.06667, loop = true},
    {name = "Kakalupa Sims Dance 5", sequence = "wOS_UAP_Other_kakalupa_sims_dance_5", group = 2, rarity = "Rare", duration = 29.35556, loop = true},
    {name = "Kakalupa Sims Dance 6", sequence = "wOS_UAP_Other_kakalupa_sims_dance_6", group = 2, rarity = "Rare", duration = 29.15556, loop = true},
    {name = "Kakalupa Sims Dance 7", sequence = "wOS_UAP_Other_kakalupa_sims_dance_7", group = 2, rarity = "Rare", duration = 30.13333, loop = true},
    {name = "Kami Dance", sequence = "wOS_UAP_Other_kami_dance", group = 2, rarity = "Epic", duration = 11.71667, loop = true},
    {name = "Laydown Lying Back", sequence = "wOS_UAP_Other_laydown_lying_back", group = 2, rarity = "Uncommon", duration = 0.03333, loop = true},
    {name = "Laydown Prone", sequence = "wOS_UAP_Other_laydown_prone", group = 2, rarity = "Uncommon", duration = 5.38333, loop = true},
    {name = "Laydown Sit", sequence = "wOS_UAP_Other_laydown_sit", group = 2, rarity = "Uncommon", duration = 0.03333, loop = true},
    {name = "Lethal Company Dance", sequence = "wOS_UAP_Other_lethal_company_dance", group = 2, rarity = "Epic", duration = 5.01667, loop = true},
    {name = "Lights Camera Action", sequence = "wOS_UAP_Other_lights_camera_action", group = 2, rarity = "Legendary", duration = 18.01667, loop = true},
    {name = "Macarena Dance", sequence = "wOS_UAP_Other_macarena_dance", group = 2, rarity = "Epic", duration = 8.25, loop = true},
    {name = "Malo Mart Dance", sequence = "wOS_UAP_Other_malo_mart_dance", group = 2, rarity = "Epic", duration = 2.18333, loop = true},
    {name = "Naruto Run", sequence = "wOS_UAP_Other_naruto_run", group = 2, rarity = "Rare", duration = 3.9, loop = true},
    {name = "Omae Wa Mou", sequence = "wOS_UAP_Other_omae_wa_mou", group = 2, rarity = "Uncommon", duration = 83.31667, loop = true},
    {name = "Over The Top", sequence = "wOS_UAP_Other_over_the_top", group = 2, rarity = "Epic", duration = 83.31667, loop = true},
    {name = "Rickroll", sequence = "wOS_UAP_Other_rickroll", group = 2, rarity = "Mythical", duration = 2.76667, loop = true},
    {name = "Shake It", sequence = "wOS_UAP_Other_shake_it", group = 2, rarity = "Epic", duration = 10.28333, loop = true},
    {name = "Shoulder Shake", sequence = "wOS_UAP_Other_shoulder_shake", group = 2, rarity = "Rare", duration = 0.95, loop = true},
    {name = "Simp Walk", sequence = "wOS_UAP_Other_simp_walk", group = 2, rarity = "Rare", duration = 1.23333, loop = true},
    {name = "Skibidi Pa Pa Pa", sequence = "wOS_UAP_Other_skibidi_pa_pa_pa", group = 2, rarity = "Epic", duration = 44.65, loop = true},
    {name = "Specialist", sequence = "wOS_UAP_Other_specialist", group = 2, rarity = "Glitched", duration = 83.31667, loop = true},
    {name = "Super Animal Royale Dance", sequence = "wOS_UAP_Other_super_animal_royale_dance", group = 2, rarity = "Epic", duration = 1.28333, loop = true},
    {name = "Take On Me", sequence = "wOS_UAP_Other_take_on_me", group = 2, rarity = "Legendary", duration = 4.68333, loop = true},
    {name = "Toca Toca", sequence = "wOS_UAP_Other_toca_toca", group = 2, rarity = "Epic", duration = 32.41667, loop = true},
    {name = "Toothless Dance", sequence = "wOS_UAP_Other_toothless_dance", group = 2, rarity = "Legendary", duration = 18.21667, loop = true},
    {name = "Twerk", sequence = "wOS_UAP_Other_twerk", group = 2, rarity = "Epic", duration = 15.21667, loop = true},
    {name = "Vmd Feelings", sequence = "wOS_UAP_Other_vmd_feelings", group = 2, rarity = "Epic", duration = 51.85, loop = true},
    {name = "Vmd Fighter", sequence = "wOS_UAP_Other_vmd_fighter", group = 2, rarity = "Legendary", duration = 83.31667, loop = true},
    {name = "Vmd Galaxias", sequence = "wOS_UAP_Other_vmd_galaxias", group = 2, rarity = "Epic", duration = 73.21667, loop = true},
    {name = "Vmd Sweet Dreams", sequence = "wOS_UAP_Other_vmd_sweet_dreams", group = 2, rarity = "Epic", duration = 83.31667, loop = true},
    {name = "Vmd The Other Side", sequence = "wOS_UAP_Other_vmd_the_other_side", group = 2, rarity = "Epic", duration = 49.25, loop = true},
    {name = "Vmd Work Bitch", sequence = "wOS_UAP_Other_vmd_work_bitch", group = 2, rarity = "Epic", duration = 82.15, loop = true},
    {name = "Who Put You On The Planet", sequence = "wOS_UAP_Other_who_put_you_on_the_planet", group = 2, rarity = "Uncommon", duration = 14.38333, loop = true},
    {name = "Zufolo Impazzito Dance", sequence = "wOS_UAP_Other_zufolo_impazzito_dance", group = 2, rarity = "Epic", duration = 28.51667, loop = true},
    {name = "A Light That Never Comes (Choreography)", sequence = "wOS_UAP_Other_shadow_dances_a_light_that_never_comes", group = 2, rarity = "Legendary", duration = 83.31667, loop = true},
    {name = "Addiction (Choreography)", sequence = "wOS_UAP_Other_shadow_dances_addiction", group = 2, rarity = "Epic", duration = 83.31667, loop = true},
    {name = "All Eyes On Me (Choreography)", sequence = "wOS_UAP_Other_shadow_dances_all_eyes_on_me", group = 2, rarity = "Epic", duration = 58.78333, loop = true},
    {name = "Bad Romance (Choreography)", sequence = "wOS_UAP_Other_shadow_dances_bad_romance", group = 2, rarity = "Legendary", duration = 83.31667, loop = true},
    {name = "Bamm (Choreography)", sequence = "wOS_UAP_Other_shadow_dances_bamm", group = 2, rarity = "Epic", duration = 83.31667, loop = true},
    {name = "Beep Beep Im A Sheep (Choreography)", sequence = "wOS_UAP_Other_shadow_dances_beep_beep_im_a_sheep", group = 2, rarity = "Epic", duration = 53.88333, loop = true},
    {name = "Boombayah (Choreography)", sequence = "wOS_UAP_Other_shadow_dances_boombayah", group = 2, rarity = "Legendary", duration = 47.41667, loop = true},
    {name = "Broken (Choreography)", sequence = "wOS_UAP_Other_shadow_dances_broken", group = 2, rarity = "Epic", duration = 83.31667, loop = true},
    {name = "Classic (Choreography)", sequence = "wOS_UAP_Other_shadow_dances_classic", group = 2, rarity = "Epic", duration = 83.31667, loop = true},
    {name = "Confident (Choreography)", sequence = "wOS_UAP_Other_shadow_dances_confident", group = 2, rarity = "Epic", duration = 76.18333, loop = true},
    {name = "Ddu Du Ddu Du (Choreography)", sequence = "wOS_UAP_Other_shadow_dances_ddu_du_ddu_du", group = 2, rarity = "Legendary", duration = 55.11667, loop = true},
    {name = "Diamonds (Choreography)", sequence = "wOS_UAP_Other_shadow_dances_diamonds", group = 2, rarity = "Epic", duration = 83.31667, loop = true},
    {name = "Dna (Choreography)", sequence = "wOS_UAP_Other_shadow_dances_dna", group = 2, rarity = "Epic", duration = 83.31667, loop = true},
    {name = "Everybody Do The Flop (Choreography)", sequence = "wOS_UAP_Other_shadow_dances_everybody_do_the_flop", group = 2, rarity = "Epic", duration = 34.15, loop = true},
    {name = "Fighter (Choreography)", sequence = "wOS_UAP_Other_shadow_dances_fighter", group = 2, rarity = "Epic", duration = 83.31667, loop = true},
    {name = "Follow The Leader (Choreography)", sequence = "wOS_UAP_Other_shadow_dances_follow_the_leader", group = 2, rarity = "Epic", duration = 83.31667, loop = true},
    {name = "Get Lucky (Choreography)", sequence = "wOS_UAP_Other_shadow_dances_get_lucky", group = 2, rarity = "Legendary", duration = 83.31667, loop = true},
    {name = "In The Name Of Love (Choreography)", sequence = "wOS_UAP_Other_shadow_dances_in_the_name_of_love", group = 2, rarity = "Epic", duration = 46.35, loop = true},
    {name = "It Stains In Your Color (Choreography)", sequence = "wOS_UAP_Other_shadow_dances_it_stains_in_your_color", group = 2, rarity = "Epic", duration = 83.31667, loop = true},
    {name = "Lips Are Movin (Choreography)", sequence = "wOS_UAP_Other_shadow_dances_lips_are_movin", group = 2, rarity = "Epic", duration = 62.51667, loop = true},
    {name = "Love Me If You Can (Choreography)", sequence = "wOS_UAP_Other_shadow_dances_love_me_if_you_can", group = 2, rarity = "Epic", duration = 83.31667, loop = true},
    {name = "Love Trial (Choreography)", sequence = "wOS_UAP_Other_shadow_dances_love_trial", group = 2, rarity = "Epic", duration = 83.31667, loop = true},
    {name = "Me Me Me (Choreography)", sequence = "wOS_UAP_Other_shadow_dances_me_me_me", group = 2, rarity = "Epic", duration = 79.45, loop = true},
    {name = "Mic Drop (Choreography)", sequence = "wOS_UAP_Other_shadow_dances_mic_drop", group = 2, rarity = "Legendary", duration = 83.31667, loop = true},
    {name = "More Harder Better Faster Stronger (Choreography)", sequence = "wOS_UAP_Other_shadow_dances_more_harder_better_faster_stronger", group = 2, rarity = "Glitched", duration = 83.31667, loop = true},
    {name = "Nekomim Switch (Choreography)", sequence = "wOS_UAP_Other_shadow_dances_nekomim_switch", group = 2, rarity = "Epic", duration = 83.31667, loop = true},
    {name = "Pop Stars (Choreography)", sequence = "wOS_UAP_Other_shadow_dances_pop_stars", group = 2, rarity = "Mythical", duration = 76.28333, loop = true},
    {name = "Scream Side 1 (Choreography)", sequence = "wOS_UAP_Other_shadow_dances_scream_side_1", group = 2, rarity = "Epic", duration = 83.31667, loop = true},
    {name = "Scream Side 2 (Choreography)", sequence = "wOS_UAP_Other_shadow_dances_scream_side_2", group = 2, rarity = "Epic", duration = 83.31667, loop = true},
    {name = "Smile (Choreography)", sequence = "wOS_UAP_Other_shadow_dances_smile", group = 2, rarity = "Epic", duration = 63.58333, loop = true},
    {name = "Solo (Choreography)", sequence = "wOS_UAP_Other_shadow_dances_solo", group = 2, rarity = "Epic", duration = 83.31667, loop = true},
    {name = "Sweet Devil (Choreography)", sequence = "wOS_UAP_Other_shadow_dances_sweet_devil", group = 2, rarity = "Epic", duration = 83.31667, loop = true},
    {name = "Taki Taki (Choreography)", sequence = "wOS_UAP_Other_shadow_dances_taki_taki", group = 2, rarity = "Legendary", duration = 36.68333, loop = true},
    {name = "The Other Side (Choreography)", sequence = "wOS_UAP_Other_shadow_dances_the_other_side", group = 2, rarity = "Epic", duration = 49.25, loop = true},
    {name = "The Zombie Song (Choreography)", sequence = "wOS_UAP_Other_shadow_dances_the_zombie_song", group = 2, rarity = "Glitched", duration = 83.31667, loop = true},
    {name = "Toxic (Choreography)", sequence = "wOS_UAP_Other_shadow_dances_toxic", group = 2, rarity = "Glitched", duration = 77.11667, loop = true},
    {name = "Umbrella Remix (Choreography)", sequence = "wOS_UAP_Other_shadow_dances_umbrella_remix", group = 2, rarity = "Mythical", duration = 51.01667, loop = true},
    {name = "Yeah Oh Ahhh Oh (Choreography)", sequence = "wOS_UAP_Other_shadow_dances_yeah_oh_ahhh_oh", group = 2, rarity = "Epic", duration = 83.31667, loop = true},
    {name = "Yes Or Yes (Choreography)", sequence = "wOS_UAP_Other_shadow_dances_yes_or_yes", group = 2, rarity = "Epic", duration = 37.08333, loop = true},
    {name = "Zutter (Choreography)", sequence = "wOS_UAP_Other_shadow_dances_zutter", group = 2, rarity = "Epic", duration = 65.51667, loop = true},
    {name = "All Mannrobics", sequence = "wOS_UAP_TF2_all_aerobic", group = 2, rarity = "Epic", duration = 7.51667, loop = true},
    {name = "Demoman Mannrobics", sequence = "wOS_UAP_TF2_demoman_aerobic", group = 2, rarity = "Epic", duration = 6.38333, loop = true},
    {name = "Demoman Conga", sequence = "wOS_UAP_TF2_demoman_conga", group = 2, rarity = "Rare", duration = 11.50667, loop = true},
    {name = "Demoman Kazotsky Kick", sequence = "wOS_UAP_TF2_demoman_russian", group = 2, rarity = "Legendary", duration = 20.04, loop = true},
    {name = "Engineer Mannrobics", sequence = "wOS_UAP_TF2_engineer_aerobic", group = 2, rarity = "Epic", duration = 7.18333, loop = true},
    {name = "Engineer Conga", sequence = "wOS_UAP_TF2_engineer_conga", group = 2, rarity = "Rare", duration = 11.50667, loop = true},
    {name = "Engineer Kazotsky Kick", sequence = "wOS_UAP_TF2_engineer_russian", group = 2, rarity = "Legendary", duration = 11.2, loop = true},
    {name = "Heavy Mannrobics", sequence = "wOS_UAP_TF2_heavy_aerobic", group = 2, rarity = "Epic", duration = 7.85, loop = true},
    {name = "Heavy Conga", sequence = "wOS_UAP_TF2_heavy_conga", group = 2, rarity = "Rare", duration = 11.50667, loop = true},
    {name = "Heavy Kazotsky Kick", sequence = "wOS_UAP_TF2_heavy_russian", group = 2, rarity = "Legendary", duration = 9.62667, loop = true},
    {name = "Medic Mannrobics", sequence = "wOS_UAP_TF2_medic_aerobic", group = 2, rarity = "Epic", duration = 7.51667, loop = true},
    {name = "Medic Conga", sequence = "wOS_UAP_TF2_medic_conga", group = 2, rarity = "Rare", duration = 11.50667, loop = true},
    {name = "Medic Kazotsky Kick", sequence = "wOS_UAP_TF2_medic_russian", group = 2, rarity = "Legendary", duration = 15.61333, loop = true},
    {name = "Pyro Mannrobics", sequence = "wOS_UAP_TF2_pyro_aerobic", group = 2, rarity = "Epic", duration = 6.81667, loop = true},
    {name = "Pyro Conga", sequence = "wOS_UAP_TF2_pyro_conga", group = 2, rarity = "Rare", duration = 11.50667, loop = true},
    {name = "Pyro Kazotsky Kick", sequence = "wOS_UAP_TF2_pyro_russian", group = 2, rarity = "Legendary", duration = 11.2, loop = true},
    {name = "Scout Mannrobics", sequence = "wOS_UAP_TF2_scout_aerobic", group = 2, rarity = "Epic", duration = 6.76667, loop = true},
    {name = "Scout Conga", sequence = "wOS_UAP_TF2_scout_conga", group = 2, rarity = "Rare", duration = 11.50667, loop = true},
    {name = "Scout Kazotsky Kick", sequence = "wOS_UAP_TF2_scout_russian", group = 2, rarity = "Legendary", duration = 12.0, loop = true},
    {name = "Sniper Mannrobics", sequence = "wOS_UAP_TF2_sniper_aerobic", group = 2, rarity = "Epic", duration = 6.1, loop = true},
    {name = "Sniper Conga", sequence = "wOS_UAP_TF2_sniper_conga", group = 2, rarity = "Rare", duration = 11.50667, loop = true},
    {name = "Sniper Kazotsky Kick", sequence = "wOS_UAP_TF2_sniper_russian", group = 2, rarity = "Legendary", duration = 20.8, loop = true},
    {name = "Soldier Mannrobics", sequence = "wOS_UAP_TF2_soldier_aerobic", group = 2, rarity = "Epic", duration = 6.18333, loop = true},
    {name = "Soldier Conga", sequence = "wOS_UAP_TF2_soldier_conga", group = 2, rarity = "Rare", duration = 11.50667, loop = true},
    {name = "Soldier Kazotsky Kick", sequence = "wOS_UAP_TF2_soldier_russian", group = 2, rarity = "Legendary", duration = 10.4, loop = true},
    {name = "Spy Mannrobics", sequence = "wOS_UAP_TF2_spy_aerobic", group = 2, rarity = "Epic", duration = 5.76667, loop = true},
    {name = "Spy Conga", sequence = "wOS_UAP_TF2_spy_conga", group = 2, rarity = "Rare", duration = 11.50667, loop = true},
    {name = "Spy Kazotsky Kick", sequence = "wOS_UAP_TF2_spy_russian", group = 2, rarity = "Legendary", duration = 21.6, loop = true},
}
E.ByItem = {}
for id, entry in ipairs(E.Catalog) do
    entry.id = id
    entry.item = 804000 + id
    entry.key = "ITEM_" .. entry.item
    E.ByItem[entry.key] = entry
end

