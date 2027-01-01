-- The name over the lines of a talk: the nickname of the demon, if the mod Demon Nicknames is there and has one. Neither mod needs the other
-- one: question and answer go through yayoi-mcm (docs/API.md of that mod). Without an answer the name stays as the game has it.
local ME, CHANNEL = "makiyayoi.demon-followers", "makiyayoi.demon-nicknames"
local menu = infinifusion.mod("makiyayoi.yayoi-mcm")
local M = {}
local asked                         -- the demon of the talk: { id =, own = its name in the game, name = its nickname, as soon as it is there }

local function read(text)           -- a text of the game comes as a string or as a table
    if type(text) == "table" then text = text.value or text.source end
    return type(text) == "string" and text ~= "" and text or nil
end

-- At the beginning of a talk. The answer is there before the window is.
function M.ask(id)
    asked = nil
    local ok, why = pcall(function()
        asked = { id = id, own = read(smtvv.devil_data.GetDevilName(id)) }
        menu.send(CHANNEL, { ask = "name", demon = id, from = ME })
    end)
    if not ok then infinifusion.log("not asked for a nickname: " .. tostring(why)) end
end
function M.forget() asked = nil end

menu.message.on("post", function(event)
    local channel, message = table.unpack(event.arguments, 1, 2)
    if channel ~= CHANNEL or not asked or type(message) ~= "table" then return end
    if message.answer == "name" and message.to == ME and message.demon == asked.id then
        asked.name = read(message.name)
        if asked.name then infinifusion.log(("talk: %d is called %s"):format(asked.id, asked.name)) end
    end
end)

-- The window asks for the name again and again. Everybody in the game speaks there, but only this demon during its talk.
unreal.class("/Game/Blueprints/UI/Message/WB_MsgWindow.WB_MsgWindow_C").GetText_0.on("post", function(now)
    if asked and asked.name and read(now.ReturnValue) == asked.own then now.ReturnValue = asked.name end
end)

return M
