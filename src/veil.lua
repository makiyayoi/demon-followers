-- How a demon comes and goes, as in the game itself: light or smoke and a sound that its kind has when it appears,
-- and those of a demon that returns quickly. The game has no such thing per race for going.
-- From Demon First Strike, but at the game's own speed: here nothing has to be over before a blow lands.
local get, call = unreal.object.get, unreal.object.call
local veil = {}

veil.SOFT, veil.GO = 0.15, 0.5               -- seconds in which a demon fades in without an effect, and in which it fades out
local FADE = { "[S] State_Dead" }           -- 0 = there, 1 = not to be seen
local BODY = 0.7                            -- seconds in which the game lets the body appear
local PARTICLES, SOUNDS = "/Game/Design/Effect/Particles/", "/Game/Sound/CueSheet/Field/fld_common/fld_dvl_spawn_"
local RETURN = { "cm/cm_200_002", "200_1" }
local PLAIN = { "cm/cm_214_000", "214" }    -- for a demon without one of its own

-- By the names of E_DEVIL_PERFORMANCE_TYPE, as the game spells them (DEVIL_PERFORMANCE_<name>_SPAWN):
-- the particles and the end of the sound's name, from DevilPerformanceTable.
-- body: in place of BODY. speed: how fast the effect goes by, 1 if not given.
local KINDS = {
    ARORPHOUS = { "cm/cm_201_000", "201", speed = 1.5 },  -- Haunt, Jaki, Foul. Their smoke would hide them for 3 seconds
    FAIRY = { "cm/cm_204_000", "204" },  -- Fairy, Jirae, Night
    BEAST = { "cm/cm_202_000", "202" },  -- Wilder, Beast, Avatar, Holy
    ONI = { "cm/cm_205_000", "205" },  -- Femme, Brute, Genma
    ANGEL = { "cm/cm_206_000", "206" },  -- Divine, Herald
    FALLENANGEL = { "cm/cm_207_000", "207" },  -- Fallen
    GODDESS = { "cm/cm_208_000", "208" },  -- Megami, Lady
    DRAGON = { "cm/cm_209_000", "209" },  -- Dragon, Snake
    EVILDRAGON = { "cm/cm_210_000", "210" },  -- Drake, Vile
    GOD = { "cm/cm_212_000", "212" },  -- Kishin, Wargod, Fury, Kunitsu
    SATAN = { "cm/cm_211_000", "211" },  -- Tyrant, Deity
    FLIGHT = { "cm/cm_203_000", "203", body = 1.3 },  -- Raptor, Avian and others that fly
    WATER = { "cm/cm_213_000", "213" },  -- those of the water
    PLA152 = { "skill/sk_400_00", "400" },  -- Hayataro
    SPIRIT = { "cm/cm_216_000", "216" },  -- Mitama, Element, Enigma, UMA
    DEV058 = { "cm/cm_204_000", "204" },  -- Jack Frost only. He has a motion instead, so here as the other fairies
    KADISHTU = { "cm/cm_217_000", "217" },  -- Qadistu
    MARICITEN = { "chara/Devil/dv_207_01", "218" },  -- Marici
}

local function full(root, path) return root .. path .. "." .. (root .. path):match("[^/]+$") end

-- from: the demon, or the default object of its class. Demons that other mods add may have none. Gives the kind and what was read.
local function kind_of(from)
    local ok, value = pcall(get, from, "m_SpawnPerformance")
    if not ok then return PLAIN, "none" end
    return KINDS[tostring(value):match("DEVIL_PERFORMANCE_(%w+)")] or PLAIN, value
end

local function load(kind)
    pcall(unreal.system.LoadAsset_Blocking, full(PARTICLES, kind[1]))
    pcall(unreal.system.LoadAsset_Blocking, full(SOUNDS, kind[2]))
end

-- Loads what belongs to a demon beforehand. class: its class, as a path.
function veil.prepare(class)
    load(RETURN)
    local folder, name = tostring(class):match("(/Game/[%w_/]+)%.([%w_]+_C)")
    if folder then load((kind_of(folder .. ".Default__" .. name))) end
end

local function show(actor, size, kind, read)
    load(kind)
    local ok, why = pcall(function()
        local good, own = pcall(function() return get(get(actor, "CharaParam"), "m_NkmEffectScale") end)
        size = math.max(0.3, math.min(3, size * (good and tonumber(own) or 1)))
        local at = call(get(actor, "Mesh"), "GetSocketLocation", "EFF_Null")
        local effect = unreal.gameplay_statics.SpawnEmitterAtLocation(full(PARTICLES, kind[1]), at, { Pitch = 0, Yaw = 0, Roll = 0 }, { X = size, Y = size, Z = size }, true, "None", true)
        if kind.speed then unreal.system.SetFloatPropertyByName(effect, "CustomTimeDilation", kind.speed) end
    end)
    local heard, reason = pcall(function() unreal.atom_statics.SpawnSound2D(full(SOUNDS, kind[2]), 1, 0, false, true) end)
    infinifusion.log(("effect %s (%s), size %.2f%s%s"):format(kind[1]:match("[^/]+$"), tostring(read), size, ok and "" or ": " .. tostring(why), heard and "" or ", sound: " .. tostring(reason)))
end

-- hidden: 0 to 1. Gives false if the demon cannot fade.
function veil.fade(actor, hidden) return (pcall(call, actor, "SetScalarParam", FADE, hidden)) end

-- size: the scale of the figure. Gives the seconds in which the body appears.
function veil.come(actor, size)
    local kind, read = kind_of(actor)
    show(actor, size, kind, read)
    return kind.body or BODY
end
function veil.go(actor, size) show(actor, size, RETURN, "return") end

return veil
