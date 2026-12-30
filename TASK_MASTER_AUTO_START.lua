--==================================================
-- TASK MASTER | AUTO START AFTER TELEPORT
-- Run this loader once in Delta.
--==================================================

local MAIN_URL = "https://raw.githubusercontent.com/rayidmfd-netizen/TaskMaster/main/TASK_MASTER.lua"
local LOADER_URL = "https://raw.githubusercontent.com/rayidmfd-netizen/TaskMaster/main/TASK_MASTER_AUTO_START.lua"

local queue = queue_on_teleport
    or (syn and syn.queue_on_teleport)
    or (fluxus and fluxus.queue_on_teleport)

if type(queue) ~= "function" then
    warn("[TASK MASTER] queue_on_teleport is unavailable")
else
    local queued, queueError = pcall(function()
        queue('loadstring(game:HttpGet("' .. LOADER_URL .. '"))()')
    end)
    if not queued then
        warn("[TASK MASTER] Failed to queue restart: " .. tostring(queueError))
    else
        print("[TASK MASTER] AUTO RESTART: QUEUED")
    end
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

local runOK, runError = pcall(chunk)
if not runOK then
    warn("[TASK MASTER] Main script error: " .. tostring(runError))
end
