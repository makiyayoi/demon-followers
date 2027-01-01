-- Demon Followers {VERSION}
-- The demons of the party (up to 3) walk behind the hero in their order.
-- The settings are on the screen of yayoi-mcm (menu.lua).
local Trail = require "trail"
local figure = require "figure"
local formation = require "formation"
local motions = require "motions"
local talk = require "talk"
local travel = require "travel"
local call = unreal.object.call
local log = infinifusion.log
local save = infinifusion.save

local enabled = false               -- whether they follow. Off until yayoi-mcm gives the value
local seen, picked = false, nil     -- whether the page of sizes is open on the settings screen, and the id of the selected demon
local team = {}                     -- the demons on the field (figure), in the order of party. s is the position on the trail
local trail                         -- the hero's trail
local pawn, foot                    -- the hero and the height of the feet (from the position of the actor), found by measuring the ground
local still = {}                    -- notes for measuring the height of the feet
local hidden                        -- why they are hidden
local wait = 0                      -- seconds until the next one appears (all at once would stop the game for a moment)
local party = {}                    -- demon ids of the party (in order)
local percent_of                    -- function that gives the size of a demon (%) (menu.lua). nil until registered on the screen
local failed = {}                   -- demon ids that could not be spawned. Not tried again until Enabled is switched off and on
local stage                         -- where a demon stands to show its size on the settings screen { key =, at =, yaw = }
local shape = "fan"                  -- name of the formation
local narrow, look, clear = true, 0, 0       -- whether they are in one line because it is narrow, seconds until the next look, and how long it has been wide
local pace = 0                      -- distance the hero moves per second
local before                        -- where the hero's feet were one frame ago
local calm = 0                      -- how long the hero has stood still
local waiting                       -- since the hero stopped: { at = where, path = the points walked since, layout = the places they went to }. nil while following
local leave = 480                   -- follow again when the hero is this far from where it stopped (cm). Set by the player
local NEAR = 300 / 480              -- and also this part of it away from the edge of the nearest demon
local spread = 1                    -- distance while following, set by the player (1 = 100%)
local effects = true                -- whether they come and go with the light or smoke of their kind. Set by the player
local quiet = true                  -- whether those that appear only come back (after loading, a battle and so on): without an effect
local fresh = false                 -- whether the party was read since then
local here = 0                      -- seconds on the field since a save was loaded
local turn = 0                      -- seconds until the next of those that wait to appear
local late = 0                      -- how long some of the party have been missing
local away                          -- the hero went off the map, not into a battle: { map =, at = } where it was. nil otherwise
local aside                         -- where the hero was before it was put to a place without a leyline on the same map (the Demon Haunt)
local home                          -- the map of the trail
local moved = false                 -- whether the hero came by leyline, or a save was loaded: then they come with an effect although they only come back
local dim                           -- seconds they have waited for the picture to be bright after that. nil otherwise
local look_again = 0                -- seconds until the next look for a leyline
local early                         -- seconds since they began to come before the controls are back, while the picture gets bright. nil otherwise
local looked                        -- whether it was checked where the hero is, since the picture began to get bright
local elsewhere = 0                 -- seconds the hero has walked on a map without followers
local fought, known                 -- the map of the battle that made them go, and the height of the hero's feet before it. nil otherwise
local errors, rest = 0, 0           -- number of unexpected failures, and seconds left to rest
local fine = 0                      -- seconds they have followed since the last failure. After 60, the failures are forgotten

---------------------------------------------------------------- state

-- Second: the map if there is a battle.
local function on_field()
    local map = smtvv.map_data.GetMapID()
    if map < 60 or map > 64 then return false end
    if smtvv.external_reference.BPL_IsBattleExcuting() then return false, map end
    return true
end

-- Why to hide them. nil during normal play on the field.
local CHECKS = {
    { "scene", function(player) return call(player, "GetViewTarget") ~= call(player, "K2_GetPawn") end },
    { "buttons", function(player) return call(player, "IsProjectActionInputIgnored") end },
    { "walking", function(player) return call(player, "IsProjectMoveInputIgnored") end },
    { "pause", function() return unreal.gameplay_statics.IsGamePaused() end },
    { "menu", function() return smtvv.camp.IsCampOpen() end },
}
-- While the page of sizes is open on the settings screen, does not hide them although the controls are stopped (to see the size while changing it).
local WHILE_SEEN = { buttons = true, walking = true }
-- The mod Field Free Camera marks its camera with this tag. Neither mod needs the other one.
-- While the player looks through it, the demons stay visible although the view and the controls are not the hero's.
local FREE_CAMERA = "FieldFreeCamera"
local WHILE_FREE = { scene = true, buttons = true, walking = true }
local function through_free_camera(player)
    local ok, yes = pcall(function()
        local view = call(player, "GetViewTarget")
        return view and view ~= call(player, "K2_GetPawn") and call(view, "ActorHasTag", FREE_CAMERA)
    end)
    return ok and yes == true
end

local function busy(player, free)
    for _, check in ipairs(CHECKS) do if not (seen and WHILE_SEEN[check[1]] or free and WHILE_FREE[check[1]]) then
        local ok, yes = pcall(check[2], player)
        if ok and yes then return check[1] end
    end end
end

local function read_party()
    local ids = {}
    for _, index in ipairs(smtvv.party_data.GetNkmBattleUnitList()) do
        if index >= 0 and index <= 29 and #ids < 3 then
            local id = smtvv.party_data.GetNkmData(index).m_Id
            if id and id > 0 then ids[#ids + 1] = id end
        end
    end
    local text = table.concat(ids, " ")
    if text ~= table.concat(party, " ") then log("party: " .. text) end
    if effects and enabled and (moved or not quiet) then for _, id in ipairs(ids) do figure.prepare(id) end end      -- mostly while the menu is still open
    party, fresh = ids, true
end

local function drop(why)
    for _, one in ipairs(team) do log(("follower %d gone: %s destroyed=%s"):format(one.id, why, tostring(one:destroy()))) end
    figure.clear()
    team, trail, pawn, hidden, stage, waiting = {}, nil, nil, nil, nil, nil
    quiet, fresh, moved, dim, away, aside = true, false, false, nil, nil, nil
    talk.forget()
end

---------------------------------------------------------------- following

local function hit(a, b)
    local met, what = unreal.system.LineTraceSingle(a, b, "TraceTypeQuery3", false, { pawn }, "None", true, {}, {}, 0)
    return met and what.Location or nil
end

-- Measures the height of the hero's feet. The bottom of the collision shape is no use: it is about 59 cm below the ground (measured).
-- If the distance to the ground below stays the same for 0.25 seconds, the hero stands on it. It keeps changing during a jump, so that does not count.
local function measure(seconds)
    local at = call(pawn, "K2_GetActorLocation")
    local ground = hit({ X = at.X, Y = at.Y, Z = at.Z + 50 }, { X = at.X, Y = at.Y, Z = at.Z - 200 })
    local d = ground and ground.Z - at.Z
    if d and still.d and math.abs(d - still.d) < 2 then
        still.time = still.time + seconds
        if still.time >= 0.25 then
            if not foot or math.abs(foot - d) > 5 then log(("player: ground %.1f, %s"):format(d, figure.describe(pawn))) end
            foot = d
        end
    else
        still.d, still.time = d, 0
    end
    return at, d
end

-- The hero's feet: the ground itself when standing, the measured difference during a jump.
local function feet(seconds)
    local at, d = measure(seconds or 0)
    local ground = d and math.abs(d - foot) <= 25
    return { X = at.X, Y = at.Y, Z = at.Z + (ground and d or foot), air = not ground }
end

-- Follows the ground from from to to in steps of 80 cm. Stops at a wall or cliff. Gives the points passed and whether it arrived.
local function walk(from, to)
    local dx, dy = to.X - from.X, to.Y - from.Y
    local steps = math.max(1, math.ceil(math.sqrt(dx * dx + dy * dy) / 80))
    local out, last = {}, from
    for _ = 1, steps do
        local up = { X = last.X, Y = last.Y, Z = last.Z + 80 }
        local over = { X = last.X + dx / steps, Y = last.Y + dy / steps, Z = up.Z }
        if hit(up, over) then return out, false end
        local ground = hit(over, { X = over.X, Y = over.Y, Z = over.Z - 160 })
        if not ground then return out, false end
        last = { X = over.X, Y = over.Y, Z = ground.Z }
        out[#out + 1] = last
    end
    return out, true
end


-- The place of each demon in the current formation.
local function places(name)
    local radii = {}
    for i, one in ipairs(team) do radii[i] = one.radius end
    return formation.places(name, radii, spread)
end

-- Length of trail to have behind the hero when it begins: enough for three of the largest demons in a line.
local function length() return 1550 + 430 * math.max(0, spread - 1) end

-- Points on the ground behind the hero, nearest first.
local function behind(at)
    local ahead, far = call(pawn, "GetActorForwardVector"), length()
    return (walk(at, { X = at.X - ahead.X * far, Y = at.Y - ahead.Y * far, Z = at.Z }))
end

-- Direction of the trail (degrees). Taken from two points 80 cm apart, so small bends do not shake it.
local function way_at(s, before)
    s = math.min(s, trail.head)
    local a, b = trail:at(s - 80), trail:at(s + 80)
    local dx, dy = b.X - a.X, b.Y - a.Y
    return dx * dx + dy * dy > 400 and math.deg(math.atan(dy, dx)) or before
end

-- The point side to the right of s on the trail. Beyond the end of the trail, continues in the direction way.
local function spot(s, side, way)
    local at, turn, over = trail:at(math.min(s, trail.head)), math.rad(way), math.max(0, s - trail.head)
    return { X = at.X + math.cos(turn) * over - math.sin(turn) * side, Y = at.Y + math.sin(turn) * over + math.cos(turn) * side, Z = at.Z, air = at.air }
end

-- The pace that shifts the places. Not while they wait, the hero only walks around there.
local function rush() return waiting and 0 or pace end

-- true if there is no wall or cliff up to a place beside the trail. Looks further ahead for demons in front. Not checked over the trail of a jump (nil).
local function has_room(one, place)
    if place.side == 0 and place.back >= 0 then return true end
    local s = math.max(0, trail.head - place.back)
    local from = trail:at(math.min(s, trail.head))
    if from.air then return nil end
    local more = math.min(one.radius, 80) / 2
    local to = spot(s + (place.back < 0 and more + math.min(150, rush() * 0.25) or 0), place.side + (place.side > 0 and more or -more), way_at(s, one.yaw))
    return select(2, walk(from, to))
end

-- If one of them has no room, all go in one line. Back again after 0.7 seconds of wide ground. now decides without waiting.
local function check_room(seconds, now)
    look = look - seconds
    if look > 0 and not now then return end
    local passed = 0.1 - look
    look = 0.1
    local room = true
    for i, place in ipairs(places(shape)) do
        local yes = has_room(team[i], place)
        if yes == nil and not now then return end
        room = room and yes ~= false
    end
    clear = room and clear + passed or 0
    narrow = not room or narrow and clear < 0.7 and not now
end

local function targets() return places(narrow and "column" or shape) end

-- Puts them at their places at once.
local function put(one, place)
    one.s, one.side, one.lift, one.last, one.way = math.max(0, trail.head - place.back), place.side, 0, nil, nil
    one.from, one.speed, one.home = nil, nil, nil
end

local function start_trail(at)
    trail, waiting, calm, before = Trail.new(behind(at), at), nil, 0, at
    check_room(0, true)
    for i, place in ipairs(targets()) do put(team[i], place) end
end

-- Not shown too close to the camera, or while there is no place for it (beside a wall for example).
-- Without eye (free camera), the camera may come as close as the player likes.
local function show(one, eye)
    if not eye then return one:show(one.room) end
    local d = math.sqrt((eye.X - one.last.X) ^ 2 + (eye.Y - one.last.Y) ^ 2)
    one:show(one.room and d > math.min(one.radius, 100) + (one.visible and 60 or 100))
end

-- Lets a demon that left the party go with an effect, where it stood. false if nobody would see it.
local function part(one, eye, delay)
    if quiet or not effects or not one.last then return false end
    local ok, done = pcall(function()
        show(one, eye)
        if not one.visible then return false end
        one:move(one.last, nil, 0, 0)
        figure.leave(one, delay)
        return true
    end)
    return ok and done
end

-- Applies changes of the party. Demons that stay are only reordered, missing ones appear one by one.
local function match_party(seconds, eye)
    local old, new, lacking, gone = {}, {}, false, 0
    for i, one in ipairs(team) do old[i] = one end
    local missing, place
    for _, id in ipairs(party) do
        local found
        for i, one in pairs(old) do if one.id == id then found = i; break end end
        if found then
            new[#new + 1] = old[found]
            old[found] = nil
        elseif not failed[id] then
            lacking = true
            if not missing and percent_of(id) then missing, place = id, #new + 1 end
        end
    end
    for i = 1, 3 do local one = old[i] if one then
        if part(one, eye, gone * 0.25) then
            gone = gone + 1
            log(("follower %d leaves: not in the party"):format(one.id))
        else
            log(("follower %d gone: not in the party destroyed=%s"):format(one.id, tostring(one:destroy())))
        end
    end end
    team = new
    late = lacking and late + seconds or 0
    if fresh and #party > 0 and not lacking then quiet, known, moved = false, nil, false end      -- all are back: who comes now is new
    wait = wait - seconds
    if gone > 0 then turn = 0.3 end                                     -- the next one is seen when the first has left its place
    if missing and wait <= 0 then
        wait = quiet and not known and 0.1 or 0       -- new ones were loaded beforehand, and those from before a battle still are. At once, so that the others do not change places twice
        local at = trail:at(0)
        local one, why = figure.spawn(missing, at, call(pawn, "K2_GetActorRotation").Yaw, percent_of(missing) / 100)
        if one then
            table.insert(team, place, one)
            check_room(0, true)
            put(one, targets()[place])
            one:arrive(effects and (moved or not quiet), true)
        else
            failed[missing] = true
            log(("cannot show demon %d: %s"):format(missing, tostring(why)))
        end
    end
end

-- Lets those that are new appear, one after the other if with an effect. First all of them are made,
-- so that each one appears at the place where it stays: the places depend on how many there are.
local function welcome(seconds)
    turn = turn - seconds
    if late > 0 and late < 2 then return end
    if not effects then dim = nil end
    if dim then
        dim = dim + seconds
        if not travel.bright(dim) then return end
        log(("the picture is bright: waited %.2f s, getting bright for %.2f s, controls are back: %s"):format(dim, travel.fading, tostring(not early)))
        dim = nil
    end
    for i, place in ipairs(targets()) do
        local one = team[i]
        if one.coming and one.coming.waits and turn <= 0 then
            put(one, place)
            one.coming.due = true
            turn = one.coming.effect and 0.25 or 0
        end
    end
end

-- Moves closer. From far away, no faster than limit.
local function toward(now, goal, seconds, limit)
    local step = (goal - now) * (1 - math.exp(-8 * seconds))
    return now + math.max(-limit * seconds, math.min(limit * seconds, step))
end

-- Stands still and turns to the hero. The eyes and the head follow at once (figure.lua), the body only when the hero is more to the side. exact: always
local function face(one, at, seconds, exact)
    local dx, dy = at.X - one.last.X, at.Y - one.last.Y
    local turn = dx * dx + dy * dy > 900 and (math.deg(math.atan(dy, dx)) - one.yaw + 180) % 360 - 180 or 0
    one.turning = exact or math.abs(turn) > (one.turning and 2 or 20)
    one:move(one.last, one.turning and one.yaw + math.max(-25, math.min(25, turn)) or nil, 0, seconds)
    one:look(pawn)
end

-- During a talk: the demon turns to the hero, all others stay where they are. Those in front of the camera are hidden.
local function converse(one, player, seconds)
    local at, eye = call(player, "K2_GetPawn"), call(unreal.gameplay_statics.GetPlayerCameraManager(0), "GetCameraLocation")
    at = at and call(at, "K2_GetActorLocation")
    if not at or not one.last then return end
    face(one, at, seconds, true)
    one:show(true)
    local dx, dy = one.last.X - eye.X, one.last.Y - eye.Y
    local long = math.max(1, dx * dx + dy * dy)
    for _, other in ipairs(team) do if other ~= one and other.last then
        local x, y = other.last.X - eye.X, other.last.Y - eye.Y
        local part = math.max(0, math.min(1, (x * dx + y * dy) / long))
        if math.sqrt((x - part * dx) ^ 2 + (y - part * dy) ^ 2) < math.min(other.radius, 100) + 40 then other:show(false) end
    end end
end

-- One step from where it stood toward its place, past the hero and on the ground.
local function approach(one, to, seconds)
    local from = one.from
    local dx, dy = to.X - from.X, to.Y - from.Y
    local d = math.sqrt(dx * dx + dy * dy)
    one.speed = math.max(one.speed, math.min(one.speed + 2000 * seconds, pace + 350 + math.max(0, d - 500) * 1.5))
    local go = one.speed * seconds
    if d <= go + 1 then             -- there. The rest of the height is evened out by settle
        one.from, one.speed, one.lift = nil, nil, math.max(-60, math.min(60, from.Z - to.Z))
        return to
    end
    local at = { X = from.X + dx / d * go, Y = from.Y + dy / d * go, Z = from.Z + (to.Z - from.Z) * go / d }
    if (at.X - before.X) ^ 2 + (at.Y - before.Y) ^ 2 < 85 ^ 2 then      -- the hero is in the way: around, on the shorter side
        local x, y = from.X - before.X, from.Y - before.Y
        local side = x * (to.Y - before.Y) - y * (to.X - before.X) < 0 and -1 or 1
        local turn = math.atan(y, x) + side * go / 85
        at.X, at.Y = before.X + math.cos(turn) * 85, before.Y + math.sin(turn) * 85
    end
    local ground = hit({ X = at.X, Y = at.Y, Z = at.Z + 80 }, { X = at.X, Y = at.Y, Z = at.Z - 120 })
    if ground then at.Z = from.Z + (ground.Z - from.Z) * (1 - math.exp(-20 * seconds)) end
    one.from = at
    return at
end

local function follow(one, place, eye, seconds)
    local goal, side = trail.head - place.back, place.side
    local beside, away = 80, math.abs(one.side)
    if place.back < beside then
        goal = goal + rush() / 8      -- demons beside or in front must keep up while running
        if away < math.min(beside, math.abs(side) * 0.8) then goal = math.min(goal, trail.head - 110) end    -- first to the side, then to the front
    elseif away > 40 and one.s > trail.head - 100 and math.abs(side) < beside then
        side = one.side > 0 and beside or -beside       -- on the way back, does not pass through the hero either
    end
    local limit = 700 + 1.5 * rush()
    if one.speed then               -- setting off after waiting: speeds up little by little, and is only a bit faster than the hero
        one.speed = math.min(one.speed + 2000 * seconds, pace + 350 + math.max(0, goal - one.s - 500) * 1.5)
        limit = math.min(limit, one.speed)
        if not one.from and goal - one.s < 80 then one.speed = nil end
    end
    one.s = toward(one.s, math.max(0, goal), seconds, one.from and 1e9 or limit)
    if goal - one.s > 1500 then one.s = goal - 1500 end
    one.side = toward(one.side, side, seconds, 250 + 0.3 * pace)
    local way = way_at(one.s, one.way or one.yaw)
    if one.way then                 -- turns little by little, so that they are not swung around when the hero turns
        local turn = ((way - one.way + 180) % 360 - 180) * (1 - math.exp(-5 * seconds))
        way = one.way + math.max(-240 * seconds, math.min(240 * seconds, turn))
    end
    one.way = way
    local to = spot(one.s, one.side, way)
    -- On slopes, steps and beside the trail, the ground is at another height. Puts the feet on the ground. Over the trail of a jump, keeps the difference
    if one.from then
        to = approach(one, to, seconds)
    elseif not to.air then
        local reach = 25 + math.min(100, math.abs(one.side) + math.max(0, one.s - trail.head))
        local ground = hit({ X = to.X, Y = to.Y, Z = to.Z + reach }, { X = to.X, Y = to.Y, Z = to.Z - reach })
        local lift = ground and ground.Z - to.Z or 0
        if one.coming and not one.last then one.lift = lift else one:settle(lift, seconds) end
    end
    -- faces where it really goes while moving, and along the trail when standing
    local dx, dy = one.last and to.X - one.last.X or 0, one.last and to.Y - one.last.Y or 0
    local moved = math.sqrt(dx * dx + dy * dy)
    local speed = seconds > 0 and moved < 300 and moved / seconds or 0
    one.last = to
    one:move(to, speed > 40 and math.deg(math.atan(dy, dx)) or one.way, speed, seconds)
    one:look(nil)
    one.room = goal > -40
    one.home = not one.from and speed < 25 and math.abs(math.max(0, goal) - one.s) < 0.5 and math.abs(side - one.side) < 0.5
    show(one, eye)
end

---------------------------------------------------------------- waiting

-- When the hero stops, they take their places, and then stay there and look at the hero, who can walk around among them.
-- The trail does not go on meanwhile. The path walked since is kept apart, without the loops.
local function wander(at)
    local path = waiting.path
    local last = path[#path]
    if (at.X - last.X) ^ 2 + (at.Y - last.Y) ^ 2 + (at.Z - last.Z) ^ 2 < 225 then return end
    for i = 1, #path - 1 do
        local p = path[i]
        if (at.X - p.X) ^ 2 + (at.Y - p.Y) ^ 2 < 2500 and math.abs(at.Z - p.Z) < 60 then
            for k = #path, i + 1, -1 do path[k] = nil end
            break
        end
    end
    path[#path + 1] = at
end

local function left(at)
    if math.abs(at.Z - waiting.at.Z) > 250 and not at.air then return true end
    if (at.X - waiting.at.X) ^ 2 + (at.Y - waiting.at.Y) ^ 2 < leave ^ 2 then return false end
    for _, one in ipairs(team) do
        if one.last and math.sqrt((at.X - one.last.X) ^ 2 + (at.Y - one.last.Y) ^ 2) < leave * NEAR + one.radius then return false end
    end
    return true
end

-- The place of each one on the trail as it is now, with whether the way there from where it stands is free. Second: whether it is for all.
local function look_ahead()
    check_room(0, true)
    local out, all = {}, true
    for i, place in ipairs(targets()) do
        local one = team[i]
        local s = math.max(0, trail.head - place.back)
        local to = spot(s, place.side, way_at(s, one.yaw))
        local free = one.last ~= nil and select(2, walk({ X = one.last.X, Y = one.last.Y, Z = one.last.Z + one.lift }, to))
        out[i] = { s = s, side = place.side, to = to, free = free }
        all = all and free
    end
    return out, all
end

-- Goes straight from where it stands to its new place.
local function send(one, new)
    one.from = one.from or { X = one.last.X, Y = one.last.Y, Z = one.last.Z + one.lift }
    one.home, one.speed = nil, one.speed or 0
    one.s, one.side, one.lift, one.way = new.s, new.side, 0, nil
end

-- If the hero turned back and stopped soon, the trail is folded and some would stand in the same place or too close. Then lines them up straight behind the hero.
local function unfold(at)
    local places, tight = look_ahead(), false
    for i, place in ipairs(targets()) do            -- much nearer to the hero than along the trail
        local to = places[i].to
        if (to.X - at.X) ^ 2 + (to.Y - at.Y) ^ 2 < 0.36 * (place.back ^ 2 + place.side ^ 2) then tight = true end
    end
    for i = 1, #places do for j = i + 1, #places do
        local a, b = places[i].to, places[j].to
        if math.sqrt((a.X - b.X) ^ 2 + (a.Y - b.Y) ^ 2) < (team[i].radius + team[j].radius) * 0.8 then tight = true end
    end end
    if not tight then return end
    local old, turn, far = trail, math.rad(way_at(trail.head, call(pawn, "K2_GetActorRotation").Yaw)), length()
    local back = walk(at, { X = at.X - math.cos(turn) * far, Y = at.Y - math.sin(turn) * far, Z = at.Z })
    if #back < 8 then return end
    trail = Trail.new(back, at)
    local new, all = look_ahead()
    if not all then trail = old; check_room(0, true); return end
    for i, one in ipairs(team) do send(one, new[i]) end
end

-- Follows again. If the way is free, each one goes straight to its place behind the hero, otherwise along the trail.
local function set_off(at)
    local from, path = waiting.at, waiting.path
    waiting = nil
    local old = trail
    local dx, dy = at.X - from.X, at.Y - from.Y
    local way = math.rad(way_at(old.head, math.deg(math.atan(dy, dx))))
    if dx * math.cos(way) + dy * math.sin(way) < 0 then         -- turned back: a new trail, so that nobody goes to where the hero stood first
        local d, far = math.max(1, math.sqrt(dx * dx + dy * dy)), length()
        local more = walk(from, { X = from.X - dx / d * far, Y = from.Y - dy / d * far, Z = from.Z })
        if #more >= 8 then
            local back = {}
            for i = #path, 1, -1 do back[#back + 1] = path[i] end
            for _, p in ipairs(more) do back[#back + 1] = p end
            trail = Trail.new(back, at)
        end
    end
    local function along() for i = 2, #path do old:push(path[i]) end; old:push(at) end
    if trail == old then along() end
    local new, all = look_ahead()
    if not all and trail ~= old then
        trail = old                 -- something is in the way: along the trail walked, where every place is known
        along()
        new = look_ahead()
    end
    for i, one in ipairs(team) do
        one.home, one.speed, one.from = nil, 0, nil
        if new[i].free then send(one, new[i]) end
    end
end

-- Whether they wait. Goes on until the hero is some way off, so a few steps do not set them off.
local function watch(at, seconds)
    calm = pace < 40 and not at.air and calm + seconds or 0
    if not waiting then
        if calm > 0.2 then
            unfold(at)
            waiting = { at = trail.now, path = { trail.now } }
        end
        return
    end
    wander(at)
    if left(at) then set_off(at) end
end

-- Stands beside the hero, to the right on the screen, facing the camera. A little further back at a wall. Large demons are further back from the start.
local function show_beside(one, at, camera, seconds)
    local key = one.id .. " " .. one.size
    if not stage or stage.key ~= key then
        local view = call(camera, "GetCameraRotation").Yaw
        local distance, first = 60 + one.radius, nil
        for _, angle in ipairs(one.radius > 120 and { 45, 20, 90 } or { 90, 60, 30 }) do
            local turn = math.rad(view + angle)
            local to = { X = at.X + math.cos(turn) * distance, Y = at.Y + math.sin(turn) * distance, Z = at.Z }
            first = first or to
            if not hit({ X = at.X, Y = at.Y, Z = at.Z + 80 }, { X = to.X, Y = to.Y, Z = at.Z + 80 }) then
                local ground = hit({ X = to.X, Y = to.Y, Z = at.Z + 80 }, { X = to.X, Y = to.Y, Z = at.Z - 80 })
                if ground then stage = { key = key, at = { X = to.X, Y = to.Y, Z = ground.Z }, yaw = view + 180 }; break end
            end
        end
        if not stage or stage.key ~= key then stage = { key = key, at = first, yaw = view + 180 } end
    end
    one:here()
    one.lift, one.yaw, one.last, one.from, one.home = 0, stage.yaw, nil, nil, nil
    one:look(nil)
    one:move(stage.at, nil, 0, seconds)
    one:show(true)
end

-- free: seen through the free camera. The hero stands still, so they wait as usual, but offer no talk.
local function follow_all(seconds, free)
    local at = feet(seconds)
    local last = before or trail.now
    local jump = math.sqrt((at.X - last.X) ^ 2 + (at.Y - last.Y) ^ 2 + (at.Z - last.Z) ^ 2)
    if jump > 800 + 3000 * seconds then             -- teleporting and the like
        log(("jumped %.0f, start again"):format(jump))
        local left = aside or last
        local journey, there, far = travel.arrived(at, left)
        log(("leyline %.0f cm away, journey: %s"):format(far or -1, tostring(journey)))
        aside = not there and not moved and left or nil
        start_trail(at)
        journey = (journey or moved) and effects        -- moved: the game put the hero to its place only after loading
        if journey then dim = 0 end
        for _, one in ipairs(team) do one:arrive(journey, journey) end
        jump = 0
    elseif not waiting then
        trail:push(at)
    end
    before = at
    if seconds > 0 then pace = pace + (math.min(2000, jump / seconds) - pace) * (1 - math.exp(-10 * seconds)) end
    local camera = unreal.gameplay_statics.GetPlayerCameraManager(0)
    local eye = not free and call(camera, "GetCameraLocation") or nil
    match_party(seconds, eye)
    for _, one in ipairs(team) do
        local want = (percent_of(one.id) or one.factor * 100) / 100
        if one.factor ~= want then one:resize(want) end
    end
    local shown = seen and picked
    local on_stage
    for _, one in ipairs(team) do on_stage = on_stage or one.id == shown and one end
    if on_stage then                -- Puts only the demon selected on the settings screen beside the hero
        show_beside(on_stage, at, camera, seconds)
        for _, one in ipairs(team) do if one ~= on_stage then one:show(false) end end
        return
    end
    stage = nil
    watch(at, seconds)
    check_room(seconds)
    welcome(seconds)
    local goals, layout = targets(), {}
    for i, place in ipairs(goals) do layout[i] = ("%d %.0f %.0f"):format(team[i].id, place.back, place.side) end
    layout = table.concat(layout, ",")
    if waiting and waiting.layout ~= layout then        -- another formation, size or party: takes the new places first
        waiting.layout = layout
        for _, one in ipairs(team) do one.home = nil end
    end
    if free or early then talk.pause() else talk.look(team, at, call(pawn, "GetActorForwardVector"), pace, seconds) end
    for i, place in ipairs(goals) do
        local one = team[i]
        if one.coming and one.coming.effect and not one.coming.waits and one.last then       -- stays where its effect is
            one.held = true
            face(one, at, seconds)
            show(one, eye)
        elseif waiting and one.home and one.last then
            face(one, at, seconds, talk.holds(one))
            show(one, eye)
        else
            if one.held then one.held, one.speed = nil, one.speed or 0 end
            follow(one, place, eye, seconds)
            one:begin()
        end
    end
end

---------------------------------------------------------------- every frame

-- Asks the game for a name in its language.
local function name_of(id)
    local ok, text = pcall(smtvv.devil_data.GetDevilName, id)
    if ok and type(text) == "table" then text = text.value or text.source end
    return ok and type(text) == "string" and text ~= "" and text or "No." .. id
end

-- The hero came from another map: looks whether by leyline. At once, before the hero walks away from it.
local function look_for_leyline(now, seconds)
    look_again = look_again - seconds
    if not (away and effects and now and look_again <= 0) then return end
    look_again = 0.25
    local journey, _, far = travel.arrived(call(now, "K2_GetActorLocation"), away.map == smtvv.map_data.GetMapID() and away.at or nil)
    if not journey then return end
    log(("came by leyline, %.0f cm away"):format(far))
    away, moved, dim = nil, true, 0
    read_party()
end

-- After a journey or loading, the controls come back only when the picture is quite bright. Whether they may come before that.
local function may_come(why, now, seconds)
    if why ~= "buttons" and why ~= "walking" or not now or not effects then return false end
    if smtvv.camp.IsCampOpen() or unreal.gameplay_statics.IsGamePaused() then return false end
    if early then
        early = early + seconds
        return early < 2
    end
    if travel.poll(0) ~= "in" then looked = nil; return false end           -- the menu of the leyline gets bright too, before the journey
    if trail and not looked and not moved and before then
        looked = true
        local at = call(now, "K2_GetActorLocation")
        if not travel.arrived(at, aside or before) then return false end
    elseif not moved then return false end
    early = 0
    return true
end

local function step(player, seconds)
    local partner = talk.poll(seconds)
    figure.tick(seconds)
    for _, one in ipairs(team) do one:appear(seconds) end
    if not enabled then
        if #team > 0 then drop("turned off") end
        trail, away = nil, nil
        return
    end
    if rest > 0 then rest = rest - seconds; return end
    local there, battle = on_field()
    if not there then
        if battle and foot then known = foot end
        local left = trail and { map = home, at = before or trail.now } or away
        if #team > 0 then drop("not on the field") end
        away, early = not battle and left or nil, nil
        if (away or moved) and smtvv.external_reference.BPL_IsBattleExcuting() then away, battle = nil, true end         -- a battle on a map of its own
        if battle and here >= 1 then moved, dim = false, nil end          -- not one that was still going on while loading
        if moved then                   -- loaded at a place without followers: going to the field later is not loading
            elsewhere = not busy(player) and call(player, "K2_GetPawn") and elsewhere + seconds or 0
            if elsewhere >= 1 then moved, dim = false, nil end
        end
        trail, wait, fought, foot = nil, 1, battle or fought, nil
        return
    end
    if fought then                      -- back from a battle on the same map: everything is still loaded, so they come at once
        if fought == smtvv.map_data.GetMapID() and known then wait = 0 else known = nil end
        fought = nil
    end
    local now = call(player, "K2_GetPawn")
    if trail and now ~= pawn then
        local left = { map = home, at = before or trail.now }
        drop("the map changed")
        away, wait, early = left, 1, nil
    end
    if hidden or dim or moved then travel.poll(seconds) end
    if not trail then look_for_leyline(now, seconds) end
    for _, one in ipairs(team) do
        if not one:alive() then drop("lost"); wait = 1; break end
    end
    if partner then
        for _, one in ipairs(team) do if one == partner then converse(one, player, seconds) end end
        return
    end
    local free = through_free_camera(player)
    if not free then motions.stop(team) end
    local why = busy(player, free)
    if why and talk.just_ended() then                   -- the controls come back a moment after the talk
        for _, one in ipairs(team) do one.seeing = nil end      -- looks at the hero again, in case the talk changed that
        return
    end
    if may_come(why, now, seconds) then why = nil
    elseif early then
        if not why then log(("the controls are back after %.2f s"):format(early)) end
        early = nil
    end
    if why then
        motions.stop(team)
        talk.pause()
        if hidden ~= why then log("hidden: " .. why) end
        for _, one in ipairs(team) do one:show(false) end
        figure.clear()
        hidden = why
        return
    end
    if hidden then
        log("back from: " .. hidden)
        hidden, looked = nil, nil
        for _, one in ipairs(team) do if not (one.coming and one.coming.waits) then one:arrive(false) end end
        read_party()                -- if the party changed in the menu, applies it as soon as that closes
    end
    if not now then return end
    if not trail then
        if moved and effects then wait = 0 end         -- they wait for the picture, which takes as long
        wait = wait - seconds
        if wait > 0 then return end
        if pawn ~= now then pawn, foot, still = now, nil, {} end
        local _, d = measure(seconds)
        if not foot and known and d and math.abs(d - known) <= 10 then foot = known end         -- as before the battle: the hero stands
        if not foot then return end         -- waits until the hero stands on the ground
        if not fresh then read_party() end
        start_trail(feet())
        away, home = nil, smtvv.map_data.GetMapID()
    end
    follow_all(seconds, free)
    if free then motions.step(team, seconds, name_of) end
end

local menu
menu, percent_of = require("menu") {
    enable = function(on)
        if enabled == on then return end
        enabled, failed, errors, rest = on, {}, 0, 0
        if on and here >= 2 then                        -- switched on by the player, not by loading a save
            quiet = false
            if effects then for _, id in ipairs(party) do figure.prepare(id) end end
        end
        log("enabled: " .. tostring(on))
    end,
    form = function(name)
        if name ~= shape and formation.known(name or "") then shape, narrow, clear = name, true, 1 end
    end,
    spread = function(percent) if percent then spread = percent / 100 end end,
    leave = function(meters) if meters then leave = meters * 100 end end,
    effects = function(on) effects = on ~= false end,
    look = function(looking, id) seen, picked = looking, id end,
    talk = talk.enable,
    party = function()
        local out, had = {}, {}
        for _, one in ipairs(party) do
            if not had[one] then out[#out + 1] = { id = one, name = name_of(one) } end
            had[one] = true
        end
        return out
    end,
}

local started = false
infinifusion.tick.on(function(frame)
    local shown, wrong = pcall(menu, frame.seconds)
    if not shown then log("menu: " .. tostring(wrong)) end
    local player = unreal.gameplay_statics.GetPlayerController(0)
    if not player then return end
    if not started then
        started = true
        log("left from before: " .. figure.sweep())
        talk.sweep()
    end
    local ok, reason = pcall(step, player, math.min(frame.seconds, 0.1))
    if not ok then                  -- After an unexpected failure, removes them and rests. After three without a good minute in between, stops until Enabled is switched off and on
        pcall(drop, "error")
        team, trail = {}, nil
        pcall(figure.sweep)
        errors = errors + 1
        rest, fine = errors < 3 and 10 or math.huge, 0
        log(("error %d: %s"):format(errors, tostring(reason)))
    elseif errors > 0 and rest <= 0 and trail and not hidden then
        fine = fine + math.min(frame.seconds, 0.1)
        if fine >= 60 then errors = 0 end
    end
end)

infinifusion.every(1, function()
    local ok, why = pcall(function() if on_field() then
        here = here + 1
        read_party()
    end end)
    if not ok then log("cannot read the party: " .. tostring(why)) end
end)

save.loaded.on(function(game)
    drop("a save was loaded")
    wait, here, fought, known = 1, 0, nil, nil
    moved, dim, early, looked, elsewhere = true, 0, nil, nil, 0
    log("loaded (" .. tostring(game.start) .. "), left from before: " .. figure.sweep())
end)
