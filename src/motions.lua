-- The motions of the demons, played from the free camera of the mod Field Free Camera. Neither mod needs the other one: the messages go
-- through yayoi-mcm (docs/ACTIONS.md of that mod). Without it nothing here ever starts.
local ME, CHANNEL = "makiyayoi.demon-followers", "makiyayoi.field-free-camera"
local menu = infinifusion.mod("makiyayoi.yayoi-mcm")
local get, call = unreal.object.get, unreal.object.call
local log = infinifusion.log
local motions = {}

local LINES = {
    { text = "Change Motion", keys = { { action = "previous", key = "Z", pad = "Gamepad_LeftShoulder" }, { action = "next", key = "X", pad = "Gamepad_RightShoulder" } } },
    { text = "Play Again", keys = { { action = "again", key = "R", pad = "Gamepad_FaceButton_Bottom" } } },
    { text = "Back to Idle", keys = { { action = "idle", key = "C", pad = "Gamepad_FaceButton_Left" } } },
}

-- { motion of the game, what it is called }. Many demons use one animation for several of them: the first one here counts.
-- Those with the same name are numbered for each demon.
-- In English in every language, like the list of controls of the free camera. Only the name of the demon is the game's.
local NAMES = { idle = "Idle", weak = "Weakened", run = "Run", attack = "Attack", skill = "Skill", magatsuhi = "Magatsuhi Skill", damage = "Damage", talk = "Talk",
                command = "Command", level = "Level Up", garden = "Demon Haunt", sit = "Sit", event = "Event" }
local NOBODY = "Point the camera at a demon"
local ORDER = { { "IDLE01", "idle" }, { "IDLE02", "idle" }, { "DYING", "weak" }, { "DYING_END", "weak" }, { "RUN", "run" }, { "ATTACK", "attack" }, { "SKILL_INITIAL", "skill" } }
for i = 2, 10 do ORDER[#ORDER + 1] = { "SKILL_INITIAL" .. i, "skill" } end
for _, name in ipairs { "NEKORYU", "BAKUEN", "FROST", "SHINRAI", "KYOSEN", "TEMBATSU", "NOROI", "HARVEST", "KYUSHO", "SHITEN", "YONKI", "QADISTU",
                        "DANA", "RYORAN", "YOSEI", "JUNAN", "JUNZAI", "TENSHI" } do ORDER[#ORDER + 1] = { "SKILL_MAGATSUHI_" .. name, "magatsuhi" } end
for _, one in ipairs { { "DAMAGE", "damage" }, { "HEAVY_DAMAGE", "damage" }, { "TALK", "talk" }, { "TALK_YES", "talk" }, { "TALK_NO", "talk" }, { "TALK_YOROSHIKU", "talk" },
                       { "COMMAND", "command" }, { "LEVEL_UP", "level" } } do ORDER[#ORDER + 1] = one end
for i = 1, 4 do ORDER[#ORDER + 1] = { "GARDEN_WAIT_" .. i, "garden" } end
for i = 1, 4 do ORDER[#ORDER + 1] = { "GARDEN_SIT_" .. i, "sit" } end
for i = 0, 9 do ORDER[#ORDER + 1] = { "EX_MOTION_" .. i, "event" } end

local lists = {}                    -- { [demon id] = { { motion, name = , number = , long = seconds, nil if it goes on } } }
local places = {}                   -- { [figure] = which one of its list is chosen }
local open, told = false, false     -- whether the free camera is open, and whether it has our buttons
local pressed = {}                  -- actions since the last frame
local shown = ""                    -- the text that the free camera shows
local look = 0                      -- seconds until the next look at which demon is in view

local function send(message)
    message.from = ME
    local ok, why = pcall(menu.send, CHANNEL, message)
    if not ok then log("no message to the free camera: " .. tostring(why)) end
end

menu.message.on("post", function(event)
    local channel, message = table.unpack(event.arguments, 1, 2)
    if channel ~= CHANNEL or type(message) ~= "table" then return end
    if message.event == "opened" then open, told, pressed, shown, look = true, false, {}, "", 0
    elseif message.event == "closed" then open, pressed = false, {}
    elseif message.event == "pressed" and message.to == ME and open then pressed[#pressed + 1] = message.action end
end)

local function read(place, name)
    local ok, value = pcall(get, place, name)
    return ok and value ~= infinifusion.null and value or nil
end

-- What the demon has: every animation once. Read when the demon is in view for the first time.
local function list_of(one)
    if lists[one.id] then return lists[one.id] end
    local out, had, count = {}, {}, {}
    local all = read(one.player, "MotionTable")
    for _, item in ipairs(ORDER) do
        local motion, name = item[1], item[2]
        local fine, there = pcall(call, one.actor, "HasValidMotion", motion)
        if fine and there then
            local first = all and read(all, "Map[" .. motion .. "].AnimationDefault")
            local loop = all and read(all, "Map[" .. motion .. "].AnimationLoop")
            local key = first and loop and first ~= loop and tostring(first) .. " " .. tostring(loop) or tostring(first or loop or motion)
            if not had[key] then
                had[key] = true
                count[name] = (count[name] or 0) + 1
                local long
                if not loop then
                    local got, seconds = pcall(call, first, "GetPlayLength")
                    long = got and tonumber(seconds) or 3
                end
                out[#out + 1] = { motion, name = name, number = count[name], long = long }
            end
        end
    end
    lists[one.id] = out
    local words = {}
    for i, item in ipairs(out) do words[i] = item[1] .. (item.long and (" %.1f"):format(item.long) or "") end
    log(("motions of %d: %d: %s"):format(one.id, #out, table.concat(words, ", ")))
    return out
end

-- The demon nearest to the middle of the screen, among those that stand at their place. nil if none is within 40 degrees
local function in_view(team)
    local camera = unreal.gameplay_statics.GetPlayerCameraManager(0)
    local at, turn = call(camera, "GetCameraLocation"), call(camera, "GetCameraRotation")
    local yaw, pitch = math.rad(turn.Yaw), math.rad(turn.Pitch or 0)
    local best, most = nil, math.cos(math.rad(40))
    for _, one in ipairs(team) do
        if one.last and one.home and one.visible then
            local x, y, z = one.last.X - at.X, one.last.Y - at.Y, one.last.Z + (one.middle or 80) - at.Z
            local near = (x * math.cos(yaw) * math.cos(pitch) + y * math.sin(yaw) * math.cos(pitch) + z * math.sin(pitch)) / math.max(1, math.sqrt(x * x + y * y + z * z))
            if near > most then best, most = one, near end
        end
    end
    return best
end

local function text_of(one, name_of)
    local list = list_of(one)
    if #list == 0 then return "" end
    local item = list[places[one] or 1]
    local several = false
    for _, other in ipairs(list) do several = several or other.name == item.name and other.number > 1 end
    return ("%s   %s%s   %d / %d"):format(name_of(one.id), NAMES[item.name], several and " " .. item.number or "", places[one] or 1, #list)
end

local function act(one, action)
    local list = list_of(one)
    if #list == 0 then return end
    local place = places[one] or 1
    if action == "idle" then one:rest(); return end
    if action == "next" then place = place % #list + 1
    elseif action == "previous" then place = (place - 2) % #list + 1
    elseif action ~= "again" then return end
    places[one] = place
    one:act(list[place][1], list[place].long)
end

-- To be called in every frame in which the demons are seen through the free camera.
function motions.step(team, seconds, name_of)
    if not open or #team == 0 then return end
    if not told then told = true; send { event = "actions", lines = LINES } end
    local actions = pressed
    pressed = {}
    look = look - seconds
    if #actions == 0 and look > 0 then return end
    look = 0.25
    local one = in_view(team)
    if one then for _, action in ipairs(actions) do act(one, action) end end
    local text = one and text_of(one, name_of) or NOBODY
    if text ~= shown then shown = text; send { event = "text", text = text } end
end

-- To be called in every other frame: all of them stand as usual again.
function motions.stop(team)
    for _, one in ipairs(team) do one:rest() end
    if next(places) then places = {} end
    pressed = {}
end

return motions
