-- Formations. From the widths of the demons (radius), gives their places { back = along the trail behind the hero (in front if negative), side = to the right (left if negative) }.
-- Directions follow the trail walked, not the hero's body. Turning on the spot does not swing the demons around.
-- g makes the gaps smaller (1 = as they are, 0.6 = 60%). The widths of the demons stay, so they never overlap. Larger distances are made in M.places.
-- To add one, write a function here and add it to the choices of Formation in src/menu.lua.
local M, F = {}, {}
local GAP = 25                      -- gap between neighbors

-- One line. The wide formations turn into this in narrow places.
function F.column(radii, g)
    local out, back = {}, 120 * g
    for i, r in ipairs(radii) do
        out[i] = { back = back + r, side = 0 }
        back = back + r * 2 + 30 * g
    end
    return out
end

-- Spreads out a little behind the hero. Three: left back, back, right back. Two: left back, right back. One: back.
function F.fan(radii, g)
    local out = {}
    if #radii < 2 then return F.column(radii, g) end
    if #radii == 2 then             -- both at the same distance, to be even
        local side = math.max((radii[1] + radii[2] + GAP * g) / 2, 50 * g + math.max(radii[1], radii[2]) / 2)
        for i, r in ipairs(radii) do out[i] = { back = 90 * g + r, side = i == 1 and -side or side } end
        return out
    end
    local middle = 140 * g + radii[2]
    out[2] = { back = middle, side = 0 }
    for _, i in ipairs { 1, 3 } do
        local back, reach = 90 * g + radii[i], radii[i] + radii[2] + GAP * g
        local side = math.sqrt(math.max(0, reach ^ 2 - (middle - back) ^ 2))
        out[i] = { back = back, side = (i == 1 and -1 or 1) * math.max(side, 60 * g + radii[i] / 2, (radii[1] + radii[3] + GAP * g) / 2) }
    end
    return out
end

-- The first on the left, the second on the right, the third behind. back is how far behind the two at the sides are, room the space from the hero's middle to their bodies.
local function escort(radii, back, room, g)
    back, room = back * g, math.max(45, room * g)       -- never into the hero
    local out = {}
    for i, r in ipairs(radii) do
        if i < 3 then out[i] = { back = back, side = (i == 1 and -1 or 1) * (room + r) } end
    end
    if radii[3] then
        local far = 120 * g + radii[3]
        for i = 1, 2 do             -- far enough back not to overlap a large demon
            local reach = radii[i] + radii[3] + GAP * g
            if reach > math.abs(out[i].side) then far = math.max(far, back + math.sqrt(reach ^ 2 - out[i].side ^ 2)) end
        end
        out[3] = { back = far, side = 0 }
    end
    return out
end

-- Left, right and behind the hero.
function F.flank(radii, g) return escort(radii, 30, 60, g) end

-- Diagonally in front on both sides, and behind. The front stays free, to see enemies and what to examine.
function F.vanguard(radii, g) return escort(radii, -130, 90, g) end

function M.known(name) return F[name] ~= nil end

-- The places in a formation. spread is the distance the player set (1 = 100%). Above 1, the same formation for demons of ordinary width is added
-- on top: everything moves apart, the shape stays, and large demons do not end up very far away.
function M.places(name, radii, spread)
    local out = F[name](radii, math.min(1, spread))
    if spread > 1 then
        local usual = {}
        for i, r in ipairs(radii) do usual[i] = math.min(50, r) end
        for i, more in ipairs(F[name](usual, 1)) do
            out[i] = { back = out[i].back + more.back * (spread - 1), side = out[i].side + more.side * (spread - 1) }
        end
    end
    return out
end

return M
