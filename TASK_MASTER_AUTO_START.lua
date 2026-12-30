-- TASK MASTER AUTO START
-- Uses the exact TASK_MASTER.lua commit supplied by the user.
-- Save this file in the repository as TASK_MASTER_AUTO_START.lua.
-- Run this loader once in the executor.

local MAIN_URL = "https://raw.githubusercontent.com/rayidmfd-netizen/TaskMaster/029e26051ffb9fcbcf4b947e9dd66d6c3d9f6352/TASK_MASTER.lua"
local LOADER_URL = "https://raw.githubusercontent.com/rayidmfd-netizen/TaskMaster/main/TASK_MASTER_AUTO_START.lua"

local queue = queue_on_teleport
    or (syn and syn.queue_on_teleport)
    or (fluxus and fluxus.queue_on_teleport)

if type(queue) ~= "function" then
    warn("[TASK MASTER] queue_on_teleport is unavailable")
    return
end

local queued, queueError = pcall(function()
    queue('loadstring(game:HttpGet("' .. LOADER_URL .. '"))()')
end)

if not queued then
    warn("[TASK MASTER] Failed to queue restart: " .. tostring(queueError))
    return
end

local ok, source = pcall(function()
    return game:HttpGet(MAIN_URL)
end)

if not ok or type(source) ~= "string" or source == "" then
    warn("[TASK MASTER] Failed to download main script: " .. tostring(source))
    return
end

local compileOK, chunk = pcall(loadstring, source)
if not compileOK or type(chunk) ~= "function" then
    warn("[TASK MASTER] Failed to compile main script: " .. tostring(chunk))
    return
end

print("[TASK MASTER] AUTO RESTART: QUEUED")
chunk()
