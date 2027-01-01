-- Talking to a demon that follows. The window, the answers, the name, the voice, the camera and the pause are the game's own:
-- a script actor of the game (as every NPC has one) runs commands this mod adds to a script table. The texts are in talk_lines.lua.
local lines = require "talk_lines"
local nickname = require "nickname"
local get, call = unreal.object.get, unreal.object.call
local log = infinifusion.log

local BASE = "/Game/Blueprints/Event/Script/BP_EventScriptBase.BP_EventScriptBase_C"
local RUNNER = "/Game/Blueprints/Event/Script/BP_EventScript.BP_EventScript_C"
local COMMON = "/Game/Blueprints/Map/Common/MapCommonCtrl.MapCommonCtrl_C"
-- The commands go to the end of a small table, where the game itself never gets to.
local TABLE = "/Game/Blueprints/Event/Script/BossRushTalk/BossRushTalk_3c"
local TEXTS = "/Script/Project.ScriptMessageAsset"
local SYSTEM = "/Game/Blueprints/Gamedata/BinTable/Common/SystemMess.SystemMess"
local VOICES = "/Game/Sound/CueSheet/Devil/Devil_vo/"
local TAG = "DemonFollowersTalk"

local M = {}
local demons = {}                   -- [demon id] = its entry in talk_lines.lua
local on = false                    -- whether talking is switched on
local clock, won = 0, -math.huge    -- seconds so far, and when the last battle was won
local base                          -- the script actor: { actor =, age =, tag = definition of its values, rows = place of each form in the table }
local held                          -- the demon the hero looks at from close by (figure)
local ready, open, pressed = 0, false, false    -- how long a talk has been possible, whether "Talk" is on the screen, whether the button was pressed
local entry                         -- the talk to begin with: { actor =, row = }. Until the first command runs
local running                       -- { one = figure, time =, begun = } during a talk. Until its texts are there also { texts = the object with them, lines = what is to be in it, row = }. tags = definitions
local ended = math.huge             -- seconds since the last talk
local told = {}                     -- [demon id] = its last talks, newest first
local errors, rest = 0, 0           -- number of unexpected failures, and seconds left to rest. After three, not tried again until switched off and on

---------------------------------------------------------------- the commands

-- The game gets only a few empty talks, one for each form. They name their lines by numbers (slots) that all of them share. The lines of the
-- chosen talk go into a new message object right before it begins. With every talk in the tables, Infinifusion had to go through all of them
-- at each change of any mod: with 275 demons the game stood still for 1.3 seconds each time.
local SPEAKER = "DemonFollowers_speaker"
local FIRST = 900000000             -- numbers of the slots. Any will do, nothing else is in the message object
local SLOTS = { "open1", "open2", "ask", "text1", "text2", "reply11", "reply12", "reply21", "reply22" }
local NUMBER = {}                   -- [slot] = its number
for _, more in ipairs { "", "more_" } do
    for i, name in ipairs(SLOTS) do NUMBER[more .. name] = FIRST + (more == "" and 0 or #SLOTS) + i end
end
-- The forms: pages of the opening and of the two replies, then the same for the second part.
local FORMS = { "111", "222", "211_122", "211_222" }

local function pages(what) return what[1] and what or { what } end

local function form(talk)
    local function part(one) return #pages(one.open) .. #pages(one.answers[1].reply) .. #pages(one.answers[2].reply) end
    return part(talk) .. (talk.more and "_" .. part(talk.more) or "")
end

local function commands()
    local out = {}
    local function add(command) out[#out + 1] = command end
    for _, key in ipairs(FORMS) do
        -- One command for each page
        local function say(label, slot, count)
            for i = 1, count do add { label = i == 1 and label or nil, command = "MESSAGE", message = NUMBER[slot .. i], actor = SPEAKER } end
        end
        -- A question with its answers. After the reply it goes on with the next part, or the talk ends
        local function part(label, slot, counts, more)
            local open, one, two = counts:match("(%d)(%d)(%d)")
            say(label .. "_open", slot .. "open", tonumber(open))
            add { command = "SEL_MESSAGE", message = NUMBER[slot .. "ask"] }
            local choices = {}
            for i = 1, 2 do choices[i] = { message = NUMBER[slot .. "text" .. i], to = label .. "_reply" .. i } end
            add { command = "SELECT", choices = choices }
            for i, count in ipairs { one, two } do
                say(label .. "_reply" .. i, slot .. "reply" .. i, tonumber(count))
                if more then
                    add { command = "GOTO_LABEL", to = label .. "_more_open" }
                else
                    add { command = "RETURN_FOCUS" }
                    add { command = "END" }
                end
            end
            if more then part(label .. "_more", "more_", more) end
        end
        local name = "talk_" .. key
        add { label = name, command = "AUTO_FOCUS", Text_1 = SPEAKER }
        part(name, "", key:match("^%d+"), key:match("_(%d+)$"))
    end
    return out
end

-- Goes in when the game loads the table, so it must be there from the start, also while talking is switched off.
smtvv.event_script { asset = TABLE, commands = commands() }

for _, who in ipairs(lines.demons) do demons[who.id] = who end

-- The talks of a demon. Its file is read when they are needed for the first time.
local function talks(id)
    local set = demons[id].set
    lines.sets[set] = lines.sets[set] or require(set)
    return lines.sets[set]
end

-- What to write into the slots for a talk: [slot] = { text =, data = who speaks it and the voice }. In the game's language, otherwise in English.
local function filled(id, talk)
    local language = unreal.internationalization.GetCurrentLanguage()
    local function text(one)
        local code = language
        while code do
            if one[code] then return one[code] end
            code = code:match("^(.*)%-[^-]*$")
        end
        return one.en
    end
    local out = {}
    local function say(slot, one, voice)
        local name = voice and (VOICES .. demons[id].voice .. voice):match("[^/]+$")
        local data = { Name = tostring(id) }
        if voice then data.Voice, data.Cue = name, VOICES .. demons[id].voice .. voice .. "." .. name end
        out[slot] = { text = "<chara " .. id .. ">\n" .. (voice and "<voice " .. name .. ">\n" or "") .. text(one), data = data }
    end
    -- The voice comes with the first page
    local function all(slot, what, voice)
        for i, page in ipairs(pages(what)) do say(slot .. i, page, i == 1 and voice or nil) end
    end
    local function part(slot, one)
        all(slot .. "open", one.open, one.voice)
        say(slot .. "ask", one.ask)
        for i, answer in ipairs(one.answers) do
            out[slot .. "text" .. i] = { text = text(answer.text) }
            all(slot .. "reply" .. i, answer.reply, answer.voice)
        end
        if one.more then part("more_", one.more) end
    end
    part("", talk)
    return out
end

M.talks, M.form, M.filled = talks, form, filled       -- for tools/test.py

---------------------------------------------------------------- choosing a talk

-- What is so right now. Each question alone, so that one that fails only leaves out its talks.
local AREAS = { [60] = "taito", [61] = "minato", [62] = "shinagawa", [63] = "chiyoda", [64] = "shinjuku" }
local function facts(count)
    local out = {}
    local function ask(fn)
        local ok, name = pcall(fn)
        if ok and name then out[name] = true end
    end
    ask(function() return AREAS[smtvv.map_data.GetMapID()] end)
    ask(function()
        local moon = smtvv.game_data.GetMoonAge()
        return moon == "E_MOON_AGE_FULL" and "full_moon" or moon == "E_MOON_AGE_SILENT" and "new_moon"
    end)
    ask(function()
        local most = smtvv.party_data.GetPlayerAbilityDataByAbilityName("E_ABILITYNAME_MAXHP")
        return most > 0 and smtvv.party_data.GetPlayerHP("E_PLAYER_NAHOBINO") < most * 0.35 and "hurt"
    end)
    ask(function() return clock - won < 120 and "won" end)
    ask(function() return count >= 3 and "crowd" end)
    return out
end

-- One that fits what is so now, if it was not among the last 4. Otherwise one for any time, not among the last 6. The one told longest ago if there is no other.
local function choose(id, count)
    local now, special, plain = facts(count), {}, {}
    local set = talks(id)
    told[id] = told[id] or {}
    local told = told[id]
    local function age(talk)
        for i, name in ipairs(told) do if name == talk.name then return i end end
        return math.huge
    end
    local oldest
    for _, talk in ipairs(set) do if not talk.when or now[talk.when] then
        if age(talk) > (talk.when and 4 or 6) then table.insert(talk.when and special or plain, talk) end
        if not oldest or age(talk) > age(oldest) then oldest = talk end
    end end
    local from = #special > 0 and special or plain
    local talk = from[1] and from[math.random(#from)] or oldest
    table.insert(told, 1, talk.name)
    told[9] = nil
    return talk
end

smtvv.battle.finish.on(function(battle) if battle.result == "E_BTL_END_ENEMY_0" then won = clock end end)

---------------------------------------------------------------- "Talk" on the screen

local function window()
    local manager = unreal.class("/Script/Project.ProjectUIManager").Get()
    return manager and (call(manager, "BPI_GetCommonWindowCtrl"))
end

local function sound(name) pcall(function() call(unreal.class("/Script/Project.ProjectSoundManager").Get(), "PlaySystemSE", name) end) end

-- An NPC, a chest or something else to examine is in reach. That comes first.
local function taken()
    return (call(smtvv.common.GetMapCommon(), "BPI_CheckAActionLock"))
end

local function close()
    ready, pressed = 0, false
    if not open then return end
    open = false
    if not taken() then call(window(), "IActionWindowClose") end        -- otherwise it is no longer ours
end

local function show()
    local at = window()
    if not at or call(at, "IActionWindowIsActive") then return end
    call(at, "IActionWindowOpenByLabel", "E_WIDGET_PRIO_MAP_AACTION_WINDOW", SYSTEM, "SYS_MESS_AWINDOW_TALK", 0, 1)
    sound("ActionWindowOpen")
    open = true
end

-- The button the game uses for talking to someone.
unreal.class(COMMON).ActPadEvt_Map_Action_K2Node_ActionPadEvent_9.on("post", function() if open then pressed = true end end)

---------------------------------------------------------------- the script actor

local function release()
    if not base then return end
    if base.tag then pcall(base.tag.remove, base.tag) end
    if not running then pcall(call, base.actor, "K2_DestroyActor") end       -- during a talk it still has to give the controls back
    base = nil
end

-- Removes those left over from an earlier run.
function M.sweep()
    for _, actor in ipairs(unreal.gameplay_statics.GetAllActorsWithTag(TAG) or {}) do pcall(call, actor, "K2_DestroyActor") end
end

-- Has the script actor there while a demon that can talk follows. Far below the ground and without collision, nothing of it is seen.
local function prepare(at, seconds)
    if not base then
        if not unreal.system.LoadClassAsset_Blocking(BASE) then error("no class for scripts") end
        local rows = unreal.system.LoadAsset_Blocking(TABLE .. ".BossRushTalk_3c")
        if not rows then error("no table for scripts") end
        local place = { Translation = { X = at.X, Y = at.Y, Z = at.Z - 3000 }, Rotation = { X = 0, Y = 0, Z = 0, W = 1 }, Scale3D = { X = 1, Y = 1, Z = 1 } }
        local actor = unreal.gameplay_statics.BeginDeferredActorSpawnFromClass(BASE, place, "AlwaysSpawn", nil)
        if not actor then error("the script actor was not spawned") end
        base = { actor = actor, age = 0 }
        call(actor, "SetActorEnableCollision", false)
        unreal.gameplay_statics.FinishSpawningActor(actor, place)
        call(actor, "SetDataTable", rows)
        unreal.system.SetBoolPropertyByName(actor, "UseFacingAngle", false)     -- this mod looks at the direction itself
        base.table = rows
        base.tag = unreal.object { object = actor, persistent = true, restore = false, set = { Tags = { TAG } } }
    end
    base.age = base.age + seconds
    if not base.rows then
        local found, count = {}, 0
        for i, name in ipairs(unreal.data_table_library.GetDataTableRowNames(base.table)) do
            local own = tostring(name):match("_(talk_[%d_]+)$")
            if own then found[own], count = i - 1, count + 1 end
        end
        if count > 0 then
            base.rows = found
            log(("talk: %d forms in the table"):format(count))
        elseif base.age > 5 then
            error("the talks are not in the table")
        end
    end
    -- One second more, so that the first command is surely seen (the function below)
    return base.rows and base.age > 1.5
end

-- The game always begins with the first row of a table. Right before that, sets the row where the chosen talk begins.
unreal.class(RUNNER).Update.on("pre", function(now)
    if not entry or get(now.self, "BaseActor") ~= entry.actor then return end
    unreal.system.SetIntPropertyByName(now.self, "Step", entry.row)
    entry = nil
end)

---------------------------------------------------------------- every frame

-- Makes the message object of the talk. Its lines are there a few frames later (missing, below), then the talk begins.
local function start(one, count)
    local talk = choose(one.id, count)
    local row = assert(base.rows["talk_" .. form(talk)], "no form for " .. talk.name)
    local texts = unreal.gameplay_statics.SpawnObject(TEXTS, base.actor)
    if not texts then error("no object for the texts") end
    call(base.actor, "SetMessage", texts)               -- also keeps it from being cleaned up
    local all, messages = filled(one.id, talk), {}
    for slot, what in pairs(all) do
        messages[#messages + 1] = { MessageID = NUMBER[slot], MessageLabel = slot, MessageTextPages = { what.text }, MessagePageData = what.data and { what.data } or nil }
        if what.data and what.data.Cue then pcall(unreal.system.LoadAsset_Blocking, what.data.Cue) end
    end
    table.sort(messages, function(a, b) return a.MessageID < b.MessageID end)
    close()
    nickname.ask(one.id)
    sound("ActionWindowDecide")
    log(("talk: %d %s"):format(one.id, talk.name))
    running = { one = one, actor = base.actor, time = 0, texts = texts, lines = all, row = row, tags = {
        unreal.object { object = texts, persistent = true, restore = false, set = { Messages = messages } },
        unreal.object { object = base.actor, persistent = true, restore = false, set = { ActorList = { one.actor } } } } }
end

-- What is still missing, nil if everything is there. The second value: only a doubt, the talk can begin anyway.
local function missing()
    local list = get(running.actor, "ActorList") or {}
    if #list ~= 1 or list[1] ~= running.one.actor then return "the demon" end
    local there = {}
    for _, message in ipairs(get(running.texts, "Messages") or {}) do there[message.MessageID] = message.MessageTextPages[1] end
    for slot, what in pairs(running.lines) do
        if not there[NUMBER[slot]] then return "the line " .. slot end
        if there[NUMBER[slot]] ~= what.text then return "the same text in " .. slot, true end
        if call(running.texts, "GetMessageIdByLabel", slot) ~= NUMBER[slot] then return "the number of " .. slot, true end
    end
end

local function finish(why)
    log("talk ended" .. (why and ": " .. why or ""))
    for _, tag in ipairs(running.tags) do pcall(tag.remove, tag) end
    if running.texts and not (base and base.actor == running.actor) then pcall(call, running.actor, "K2_DestroyActor") end      -- the demons went before it began
    entry, running, held, ended = nil, nil, nil, 0
end

-- The demon that is being talked to (figure), nil without a talk. To be called every frame.
function M.poll(seconds)
    clock, ended = clock + seconds, ended + seconds
    if not running then
        if ended > 0.5 then nickname.forget() end       -- the window needs a moment to go
        return nil
    end
    running.time = running.time + seconds
    if running.texts then
        local ok, what, doubt = pcall(missing)
        if not ok then
            finish("the texts could not be read: " .. tostring(what))
        elseif not what or doubt and running.time > 0.3 then
            log(what and "talk: begins without " .. what or ("talk: texts there after %.2f s"):format(running.time))
            running.texts, running.time = nil, 0
            entry = { actor = running.actor, row = running.row }
            if not pcall(call, running.actor, "StartScript") then finish("the script actor is gone") end
        elseif running.time > 2 then            -- the game still has the controls, nothing to give back
            finish("the texts did not arrive: " .. what)
        end
        return running and running.one
    end
    local ok, script = pcall(get, running.actor, "EventScript")
    if not ok then
        finish("the script actor is gone")
    elseif script then
        running.begun = true
        if entry and running.time > 3 then entry = nil; log("talk: the first command was not seen") end
    elseif running.begun then
        finish()
    elseif running.time > 5 then            -- never began: gives the controls back
        pcall(call, running.actor, "EndScript")
        finish("it did not begin")
    end
    return running and running.one
end

-- true right after a talk, while the controls and the camera come back.
function M.just_ended() return ended < 1 end

-- Shows nothing (another screen, a battle and so on).
function M.pause()
    if running then return end
    held = nil
    pcall(close)
end

-- The demons are gone.
function M.forget()
    M.pause()
    release()
end

function M.enable(value)
    if on == value then return end
    on, errors, rest = value, 0, 0
    log("talk: " .. tostring(value))
    if not on then M.forget() end
end

local function look(team, at, ahead, pace, seconds)
    local able = false
    for _, one in ipairs(team) do able = able or demons[one.id] ~= nil end
    if not able then return M.forget() end
    if not prepare(at, seconds) then return end
    local best, distance, angle, near, first
    for _, one in ipairs(team) do if one.last and one.home and one.visible then      -- home: waits at its place (main.lua)
        local dx, dy = one.last.X - at.X, one.last.Y - at.Y
        local d = math.sqrt(dx * dx + dy * dy)
        local a = math.deg(math.acos(math.max(-1, math.min(1, (dx * ahead.X + dy * ahead.Y) / math.max(1, d)))))
        local reach = 220 + one.radius
        -- The one the hero looks at. If two are in the same direction (one line), the nearer one. Not another one at once
        local order = a + d * 0.1 - (held == one and 10 or 0)
        if d < reach + 60 and a < (d < 120 and 75 or 60) and (not best or order < first) then
            best, distance, angle, near, first = one, d, a, reach, order
        end
    end end
    if best and not demons[best.id] then best = nil end        -- the hero looks at another one
    if best ~= held then close(); held = best end
    if not held then return end
    if distance > near + (open and 60 or 0) or angle > (distance < 120 and 75 or open and 60 or 45) or pace > (open and 450 or 150) then return close() end
    if taken() then
        open, ready, pressed = false, 0, false          -- the window now belongs to someone else
        return
    end
    ready = ready + seconds
    if open and not call(window(), "IActionWindowIsActive") then open = false end       -- someone else closed it
    if open and pressed then return start(held, #team) end
    pressed = false
    if not open and ready > 0.2 then show() end
end

-- at = the hero's feet, ahead = the direction the hero faces, pace = distance per second.
function M.look(team, at, ahead, pace, seconds)
    rest = rest - seconds
    if not on or rest > 0 then return end
    local ok, why = pcall(look, team, at, ahead, pace, seconds)
    if ok then return end
    errors = errors + 1
    rest = errors < 3 and 10 or math.huge
    log(("talk: error %d: %s"):format(errors, tostring(why)))
    M.forget()
end

-- Whether the hero is about to talk to it.
function M.holds(one) return held == one end

return M
