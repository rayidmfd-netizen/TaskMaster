-- TASK MASTER AUTO START
local MAIN_URL = "https://raw.githubusercontent.com/rayidmfd-netizen/TaskMaster/029e26051ffb9fcbcf4b947e9dd66d6c3d9f6352/TASK_MASTER.lua"

local LOADER_URL = "https://raw.githubusercontent.com/rayidmfd-netizen/TaskMaster/main/TASK_MASTER_AUTO_START.lua"

local targetPlaceId = game.PlaceId

local queue = queue_on_teleport
    or (syn and syn.queue_on_teleport)
    or (fluxus and fluxus.queue_on_teleport)

if type(queue) == "function" then
    local queuedCode = string.format(
        "if game.PlaceId == %d then loadstring(game:HttpGet(%q))() end",
        targetPlaceId,
        LOADER_URL
    )

    pcall(queue, queuedCode)
end

local ok, source = pcall(function()
    return game:HttpGet(MAIN_URL)
end)

if not ok or type(source) ~= "string" then
    warn("[TASK MASTER] Download failed")
    return
end

local compileOK, chunk = pcall(loadstring, source)

if compileOK and type(chunk) == "function" then
    chunk()
else
    warn("[TASK MASTER] Compile failed")
end
