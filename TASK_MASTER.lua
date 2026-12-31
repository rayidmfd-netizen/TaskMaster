--==================================================    
-- TASK MASTER | BY if0rry    
-- BLACK MENU | WHITE BUTTONS    
-- NEW PUBLIC SERVER HOP    
-- SINGLE CRATE | 5 TELEPORTS PER CRATE    
-- NUMBERS | REPEAT UNTIL BOARD OPENS    
-- AUTO NUMBERS -> WIRES TRANSITION    
-- COMPASS + GENERATOR | SAME LOCATION BUTTON    
-- AUTO LOCKPICK | KEYBOARD FIX    
--==================================================    
    
--==================================================
-- AUTO RESTART AFTER SERVER TELEPORT
--==================================================
local TASK_MASTER_URL = "https://raw.githubusercontent.com/rayidmfd-netizen/TaskMaster/main/TASK_MASTER.lua"

local queueTaskMaster =
    queue_on_teleport
    or (syn and syn.queue_on_teleport)
    or (fluxus and fluxus.queue_on_teleport)

if type(queueTaskMaster) == "function" then
    local queued, queueError = pcall(function()
        queueTaskMaster(
            'loadstring(game:HttpGet("' .. TASK_MASTER_URL .. '"))()'
        )
    end)

    if queued then
        print("[TASK MASTER] AUTO RESTART QUEUED FOR NEXT SERVER")
    else
        warn("[TASK MASTER] AUTO RESTART QUEUE FAILED: " .. tostring(queueError))
    end
else
    warn("[TASK MASTER] queue_on_teleport is unavailable; automatic restart after teleport is not supported by this executor")
end

-- SERVICES    
local Players = game:GetService("Players")    
local UIS = game:GetService("UserInputService")    
local RunService = game:GetService("RunService")    
local VIM = game:GetService("VirtualInputManager")    
local GuiService = game:GetService("GuiService")    
local HttpService = game:GetService("HttpService")    
local TeleportService = game:GetService("TeleportService")    
    
local player = Players.LocalPlayer    
local playerGui = player:WaitForChild("PlayerGui")    
    
--==================================================    
-- STATE    
--==================================================    
    
local running = true    
    
local TaskStates = {    
    Generator = true,    
    Numbers = true,    
    Wires = true    
}    
    
local TaskBusy = {    
    Numbers = false,    
    Wires = false    
}    
    
local NoclipEnabled = false    
local CrateEnabled = false    
local CrateBusy = false    
    
local CrateVisited = {}    
local CrateAddedConnection = nil    
    
local GeneratorLastTap = 0    
local GeneratorWasInside = false    
    
local LastWiresBoard = nil    
    
-- Workflow: NUMBERS -> 2 CRATES -> WIRES/COMPASS/GENERATOR    
--          -> 2 CRATES -> NEW PUBLIC SERVER    
local WorkflowStage = "NUMBERS"    
local WorkflowBusy = false    
local WorkflowCratesCompleted = 0    
local WorkflowFinished = false    
local serverHop    
    
local OriginalCollision = {}    
local connections = {}    
    
local function track(connection)    
    table.insert(connections, connection)    
    return connection    
end    
    
--==================================================    
-- SERVER HISTORY    
--==================================================    
    
local ServerHistory = {}    
    
pcall(function()    
    local saved = TeleportService:GetTeleportSetting(    
        "TaskMasterVisitedServers"    
    )    
    
    if type(saved) == "table" then    
        ServerHistory = saved    
    end    
end)    
    
local function saveServerHistory()    
    pcall(function()    
        TeleportService:SetTeleportSetting(    
            "TaskMasterVisitedServers",    
            ServerHistory    
        )    
    end)    
end    
    
local function rememberServer(jobId)    
    if not jobId or jobId == "" then return end    
    
    ServerHistory[jobId] = true    
    saveServerHistory()    
end    
    
rememberServer(game.JobId)    
    
--==================================================    
-- COLORS    
--==================================================    
    
local C = {    
    Background = Color3.fromRGB(0, 0, 0),    
    Panel = Color3.fromRGB(8, 8, 8),    
    Card = Color3.fromRGB(17, 17, 17),    
    Selected = Color3.fromRGB(195, 195, 195),    
    Accent = Color3.fromRGB(255, 255, 255),    
    Text = Color3.fromRGB(255, 255, 255),    
    Gray = Color3.fromRGB(165, 165, 165),    
    Red = Color3.fromRGB(255, 255, 255),    
    Green = Color3.fromRGB(255, 255, 255)    
}    
    
--==================================================    
-- OLD GUI CLEANUP    
--==================================================    
    
local old = playerGui:FindFirstChild("TaskMaster")    
if old then    
    old:Destroy()    
end    
    
--==================================================    
-- GUI    
--==================================================    
    
local gui = Instance.new("ScreenGui")    
gui.Name = "TaskMaster"    
gui.ResetOnSpawn = false    
gui.IgnoreGuiInset = true    
gui.DisplayOrder = 999    
gui.Parent = playerGui    
gui.Enabled = false    
local function corner(obj, radius)    
    local c = Instance.new("UICorner")    
    c.CornerRadius = UDim.new(0, radius or 9)    
    c.Parent = obj    
end    
    
local function stroke(obj)    
    local s = Instance.new("UIStroke")    
    s.Color = C.Accent    
    s.Transparency = 0.65    
    s.Thickness = 1    
    s.Parent = obj    
end    
    
local main = Instance.new("Frame")    
main.Name = "Main"    
main.AnchorPoint = Vector2.new(0.5, 0.5)    
main.Position = UDim2.fromScale(0.5, 0.5)    
main.Size = UDim2.new(0, 300, 0, 300)    
main.BackgroundColor3 = C.Background    
main.BackgroundTransparency = 0    
main.Parent = gui    
corner(main, 13)    
stroke(main)    
    
local sizeLimit = Instance.new("UISizeConstraint")    
sizeLimit.MinSize = Vector2.new(280, 280)    
sizeLimit.MaxSize = Vector2.new(320, 320)    
sizeLimit.Parent = main    
    
--==================================================    
-- HEADER    
--==================================================    
    
local header = Instance.new("Frame")    
header.Size = UDim2.new(1, 0, 0, 44)    
header.BackgroundColor3 = C.Panel    
header.Parent = main    
corner(header, 12)    
    
local title = Instance.new("TextLabel")    
title.BackgroundTransparency = 1    
title.Position = UDim2.new(0, 13, 0, 0)    
title.Size = UDim2.new(0.75, 0, 1, 0)    
title.Font = Enum.Font.GothamBold    
title.Text = "TASK MASTER  |  if0rry"    
title.TextSize = 11    
title.TextColor3 = C.Text    
title.TextXAlignment = Enum.TextXAlignment.Left    
title.Parent = header    
    
local minimize = Instance.new("TextButton")    
minimize.Size = UDim2.new(0, 30, 0, 28)    
minimize.Position = UDim2.new(1, -37, 0, 8)    
minimize.Text = "—"    
minimize.TextSize = 15    
minimize.Font = Enum.Font.GothamBold    
minimize.TextColor3 = Color3.new(0, 0, 0)    
minimize.BackgroundColor3 = Color3.new(1, 1, 1)    
minimize.Parent = header    
corner(minimize, 7)    
    
--==================================================    
-- DRAG SUPPORT    
--==================================================    
    
local dragging = false    
local dragStart    
local startPosition    
    
track(header.InputBegan:Connect(function(input)    
    if input.UserInputType == Enum.UserInputType.MouseButton1    
    or input.UserInputType == Enum.UserInputType.Touch then    
    
        dragging = true    
        dragStart = input.Position    
        startPosition = main.Position    
    
        track(input.Changed:Connect(function()    
            if input.UserInputState == Enum.UserInputState.End then    
                dragging = false    
            end    
        end))    
    end    
end))    
    
track(UIS.InputChanged:Connect(function(input)    
    if not dragging then return end    
    
    if input.UserInputType == Enum.UserInputType.MouseMovement    
    or input.UserInputType == Enum.UserInputType.Touch then    
    
        local delta = input.Position - dragStart    
    
        main.Position = UDim2.new(    
            startPosition.X.Scale,    
            startPosition.X.Offset + delta.X,    
            startPosition.Y.Scale,    
            startPosition.Y.Offset + delta.Y    
        )    
    end    
end))    
    
--==================================================    
-- MINIMIZE    
--==================================================    
    
local floating = Instance.new("TextButton")    
floating.Size = UDim2.new(0, 40, 0, 40)    
floating.Position = UDim2.new(0, 15, 0.5, -24)    
floating.Text = "TM"    
floating.TextSize = 16    
floating.Font = Enum.Font.GothamBold    
floating.TextColor3 = Color3.new(0, 0, 0)    
floating.BackgroundColor3 = Color3.new(1, 1, 1)    
floating.Visible = false    
floating.Parent = gui    
corner(floating, 24)    
stroke(floating)    
    
track(minimize.MouseButton1Click:Connect(function()    
    main.Visible = false    
    floating.Visible = true    
end))    
    
track(floating.MouseButton1Click:Connect(function()    
    main.Visible = true    
    floating.Visible = false    
end))    
    
--==================================================    
-- CONTENT + CARD ORDER    
--==================================================    
    
local content = Instance.new("ScrollingFrame")    
content.Position = UDim2.new(0, 9, 0, 53)    
content.Size = UDim2.new(1, -18, 1, -62)    
content.BackgroundTransparency = 1    
content.BorderSizePixel = 0    
content.ScrollBarThickness = 3    
content.ScrollBarImageColor3 = C.Accent    
content.AutomaticCanvasSize = Enum.AutomaticSize.Y    
content.CanvasSize = UDim2.new()    
content.Parent = main    
    
local layout = Instance.new("UIListLayout")    
layout.Padding = UDim.new(0, 5)    
layout.SortOrder = Enum.SortOrder.LayoutOrder    
layout.Parent = content    
    
local padding = Instance.new("UIPadding")    
padding.PaddingBottom = UDim.new(0, 8)    
padding.Parent = content    
    
local CardOrder = {    
    ["TASK TELEPORT"] = 1,    
    ["CREATE SERVER"] = 2,    
    ["TASK AUTOMATION"] = 3,    
    ["MILITARY CRATES"] = 4,    
    ["NOCLIP"] = 5,    
    ["REMOVE"] = 6    
}    
    
local function makeLabel(parent, text, position, size, color)    
    local label = Instance.new("TextLabel")    
    label.BackgroundTransparency = 1    
    label.Position = position    
    label.Size = size    
    label.Font = Enum.Font.GothamMedium    
    label.Text = text    
    label.TextSize = 11    
    label.TextColor3 = color or C.Text    
    label.TextXAlignment = Enum.TextXAlignment.Left    
    label.Parent = parent    
    return label    
end    
    
local function makeButton(parent, text, y, callback)    
    local button = Instance.new("TextButton")    
    button.Size = UDim2.new(1, -20, 0, 29)    
    button.Position = UDim2.new(0, 10, 0, y)    
    button.BackgroundColor3 = Color3.new(1, 1, 1)    
    button.TextColor3 = Color3.new(0, 0, 0)    
    button.TextSize = 11    
    button.Font = Enum.Font.GothamBold    
    button.Text = text    
    button.AutoButtonColor = true    
    button.Parent = parent    
    corner(button, 7)    
    
    if callback then    
        track(button.MouseButton1Click:Connect(callback))    
    end    
    
    return button    
end    
    
local function makeCard(name, height)    
    local frame = Instance.new("Frame")    
    frame.Name = name    
    frame.LayoutOrder = CardOrder[name] or 99    
    frame.Size = UDim2.new(1, -4, 0, height)    
    frame.BackgroundColor3 = C.Panel    
    frame.Parent = content    
    corner(frame, 10)    
    return frame    
end    
    
local function statusLabel(parent, text, y)    
    return makeLabel(    
        parent,    
        text,    
        UDim2.new(0, 12, 0, y),    
        UDim2.new(1, -24, 0, 18),    
        C.Gray    
    )    
end    
    
--==================================================    
-- TASK TELEPORT    
--==================================================    
    
local TaskLocations = {    
    Generator = Vector3.new(-401.392, 3.000, 849.517),    
    Numbers = Vector3.new(-354.067, 3.000, 1398.064),    
    Wires = Vector3.new(-401.392, 3.000, 849.517),    
    Colors = Vector3.new(366.973, 3.000, 1311.950)    
}    
    
local teleportBusy = false    
    
local teleportCard = makeCard("TASK TELEPORT", 185)    
    
makeLabel(    
    teleportCard,    
    "TASK TELEPORT",    
    UDim2.new(0, 12, 0, 8),    
    UDim2.new(1, -24, 0, 20),    
    C.Accent    
)    
    
local teleportStatus = statusLabel(    
    teleportCard,    
    "STATUS: READY",    
    30    
)    
    
local function teleportToPosition(target, label)    
    if not running or teleportBusy then return end    
    
    teleportBusy = true    
    teleportStatus.Text = "STATUS: TELEPORTING..."    
    
    local ok, err = pcall(function()    
        local character = player.Character    
            or player.CharacterAdded:Wait()    
    
        local root = character:WaitForChild("HumanoidRootPart", 10)    
    
        if not root then    
            error("HumanoidRootPart not found")    
        end    
    
        root.CFrame = CFrame.new(target)    
    end)    
    
    teleportStatus.Text = ok    
        and ("STATUS: ARRIVED - " .. label:upper())    
        or "STATUS: TELEPORT FAILED"    
    
    if not ok then    
        warn("[TASK MASTER] Teleport: " .. tostring(err))    
    end    
    
    teleportBusy = false    
end    
    
local function teleportToTask(name)    
    local target = TaskLocations[name]    
    if target then    
        teleportToPosition(target, name)    
    end    
end    
    
makeButton(teleportCard, "TP COMPASS GENERATOR / WIRES", 53, function()    
    teleportToTask("Generator")    
end)    
    
makeButton(teleportCard, "TP NUMBERS", 82, function()    
    teleportToTask("Numbers")    
end)    
    
makeButton(teleportCard, "TP COLORS", 111, function()    
    teleportToTask("Colors")    
end)    
    
--==================================================    
-- MILITARY CRATES HELPERS    
--==================================================    
    
local function getCrateRuntime()    
    local folder = workspace:FindFirstChild("MilitaryCrates")    
    return folder and folder:FindFirstChild("Runtime")    
end    
    
local function getCratePart(crate)    
    if not crate or not crate:IsA("Model") then    
        return nil    
    end    
    
    if crate.PrimaryPart and crate.PrimaryPart.Parent then    
        return crate.PrimaryPart    
    end    
    
    return crate:FindFirstChildWhichIsA("BasePart", true)    
end    
    
local function getFirstAvailableCrate()    
    local runtime = getCrateRuntime()    
    if not runtime then return nil end    
    
    for _, crate in ipairs(runtime:GetChildren()) do    
        if crate:IsA("Model")    
        and crate.Parent == runtime    
        and not CrateVisited[crate] then    
            return crate    
        end    
    end    
    
    return nil    
end    
    
makeButton(teleportCard, "TP MILITARY CRATE", 140, function()    
    local crate = getFirstAvailableCrate()    
    
    if not crate then    
        teleportStatus.Text = "STATUS: NO CRATE FOUND"    
        return    
    end    
    
    local part = getCratePart(crate)    
    
    if not part then    
        teleportStatus.Text = "STATUS: CRATE PART NOT FOUND"    
        return    
    end    
    
    teleportToPosition(    
        (part.CFrame * CFrame.new(0, 4, 0)).Position,    
        "MILITARY CRATE"    
    )    
end)    
    
--==================================================    
-- TASK AUTOMATION    
--==================================================    
    
local taskCard = makeCard("TASK AUTOMATION", 220)    
    
makeLabel(    
    taskCard,    
    "AUTOMATIC TASKS",    
    UDim2.new(0, 12, 0, 8),    
    UDim2.new(1, -24, 0, 20),    
    C.Accent    
)    
    
local taskStatus = statusLabel(taskCard, "STATUS: STARTING", 29)    
local taskButtons = {}    
    
local function updateTaskButton(name)    
    local button = taskButtons[name]    
    if not button then return end    
    
    local enabled = TaskStates[name]    
    
    button.Text = name:upper() .. (enabled and " : ON" or " : OFF")    
    button.BackgroundColor3 = enabled    
        and Color3.fromRGB(205, 205, 205)    
        or Color3.new(1, 1, 1)    
end    
    
local function createTaskButton(name, y)    
    local button = makeButton(    
        taskCard,    
        name:upper(),    
        y,    
        function()    
            TaskStates[name] = not TaskStates[name]    
            updateTaskButton(name)    
        end    
    )    
    
    taskButtons[name] = button    
    updateTaskButton(name)    
end    
    
createTaskButton("Generator", 54)    
createTaskButton("Numbers", 87)    
createTaskButton("Wires", 120)    
    
makeButton(taskCard, "STOP ALL TASKS", 163, function()    
    for name in pairs(TaskStates) do    
        TaskStates[name] = false    
        updateTaskButton(name)    
    end    
    
    taskStatus.Text = "STATUS: ALL TASKS STOPPED"    
end)    
    
--==================================================    
-- MILITARY CRATES GUI    
--==================================================    
    
local crateCard = makeCard("MILITARY CRATES", 100)    
    
makeLabel(    
    crateCard,    
    "MILITARY CRATES",    
    UDim2.new(0, 12, 0, 8),    
    UDim2.new(1, -24, 0, 20),    
    C.Accent    
)    
    
local crateStatus = statusLabel(crateCard, "STATUS: WAITING FOR NUMBERS", 31)    
    
local crateButton = makeButton(    
    crateCard,    
    "AUTO TELEPORT: OFF",    
    58    
)    
    
--==================================================    
-- STAGED CRATE SYSTEM: 5 TELEPORTS, THEN WAIT FOR DESPAWN    
--==================================================    
    
local function stopCrates()    
    CrateEnabled = false    
    crateButton.Text = "AUTO TELEPORT: OFF"    
    crateButton.BackgroundColor3 = Color3.new(1, 1, 1)    
    crateStatus.Text = "STATUS: OFF"    
end    
    
local function runCrateStage(crateTarget, stageName)    
    if not running or CrateBusy then    
        return false    
    end    
    
    CrateBusy = true    
    CrateEnabled = true    
    crateButton.Text = "AUTO TELEPORT: ON"    
    crateButton.BackgroundColor3 = Color3.fromRGB(205, 205, 205)    
    
    local completed = 0    
    
    while running and CrateEnabled and completed < crateTarget do    
        local runtime = getCrateRuntime()    
    
        if not runtime then    
            crateStatus.Text = "STATUS: WAITING FOR RUNTIME"    
            task.wait(0.5)    
            continue    
        end    
    
        local crate = getFirstAvailableCrate()    
    
        if not crate then    
            crateStatus.Text = "STATUS: WAITING FOR CRATE "    
                .. tostring(completed + 1) .. "/" .. tostring(crateTarget)    
            task.wait(0.5)    
            continue    
        end    
    
        crateStatus.Text = "STATUS: " .. stageName    
            .. " | " .. crate.Name .. " | 0/5"    
    
        local successfulTeleports = 0    
    
        while running and CrateEnabled    
        and crate.Parent == runtime    
        and successfulTeleports < 5 do    
    
            local character = player.Character    
            local root = character    
                and character:FindFirstChild("HumanoidRootPart")    
            local part = getCratePart(crate)    
    
            if not root or not root.Parent or not part or not part.Parent then    
                crateStatus.Text = "STATUS: WAITING FOR CRATE TARGET"    
                task.wait(0.35)    
                continue    
            end    
    
            local ok, err = pcall(function()    
                root.CFrame = part.CFrame * CFrame.new(0, 4, 0)    
            end)    
    
            if ok then    
                successfulTeleports += 1    
                crateStatus.Text = "STATUS: " .. stageName    
                    .. " | " .. crate.Name .. " | "    
                    .. successfulTeleports .. "/5"    
            else    
                warn("[TASK MASTER] Crate: " .. tostring(err))    
            end    
    
            task.wait(1 / 3)    
        end    
    
        if not running or not CrateEnabled then    
            break    
        end    
    
        -- Do not count a crate unless all five teleports succeeded.    
        if successfulTeleports < 5 then    
            crateStatus.Text = "STATUS: CRATE INCOMPLETE - RETRYING"    
            task.wait(1)    
            continue    
        end    
    
        -- Five teleports are complete; wait until the crate disappears.    
        crateStatus.Text = "STATUS: WAITING FOR " .. crate.Name .. " TO DISAPPEAR"    
    
        while running and CrateEnabled and crate.Parent == runtime do    
            task.wait(1)    
        end    
    
        if crate.Parent ~= runtime then    
            CrateVisited[crate] = true    
            completed += 1    
    
            crateStatus.Text = "STATUS: " .. stageName    
                .. " | CRATES " .. completed .. "/" .. crateTarget    
    
            print("[TASK MASTER] Crate completed: " .. crate.Name    
                .. " | 5/5 teleports | Stage "    
                .. completed .. "/" .. crateTarget)    
        end    
    end    
    
    CrateEnabled = false    
    CrateBusy = false    
    crateButton.Text = "AUTO TELEPORT: OFF"    
    crateButton.BackgroundColor3 = Color3.new(1, 1, 1)    
    
    return running and completed >= crateTarget    
end    
    
local function startCrates()    
    if not running or CrateBusy then return end    
    task.spawn(function()    
        runCrateStage(2, "MANUAL CRATE STAGE")    
    end)    
end    
    
track(crateButton.MouseButton1Click:Connect(function()    
    if CrateEnabled then    
        CrateEnabled = false    
        crateStatus.Text = "STATUS: STOPPING..."    
    else    
        startCrates()    
    end    
end))    
    
--==================================================    
-- MINIGAME    
--==================================================    
    
local function getMinigame()    
    return playerGui:FindFirstChild("MinigameGui")    
end    
    
--==================================================    
-- AUTO LOCKPICK | KEYBOARD FIX    
--==================================================    
    
local LockpickHeld = false    
local LockpickWasOpen = false    
local LockpickWasAligned = false    
local LockpickLastMove = 0    
local LockpickStepFunction = nil    
    
local function getLockpickGui()    
    local mg = getMinigame()    
    if not mg then return nil end    
    
    local backdrop = mg:FindFirstChild("Backdrop")    
    local taskCard = backdrop and backdrop:FindFirstChild("TaskCard")    
    local contentFrame = taskCard and taskCard:FindFirstChild("Content")    
    local lock = contentFrame and contentFrame:FindFirstChild("Lockpick")    
    
    return mg, lock    
end    
    
local function findLockpickFunction()    
    if type(getgc) ~= "function" then    
        return nil    
    end    
    
    local ok, objects = pcall(getgc, true)    
    if not ok or type(objects) ~= "table" then    
        return nil    
    end    
    
    for _, fn in ipairs(objects) do    
        if type(fn) == "function" then    
            local infoOK, name = pcall(debug.info, fn, "n")    
    
            if infoOK and name == "stepLockpick" then    
                return fn    
            end    
        end    
    end    
    
    return nil    
end    
    
local function lockpickKeyDown(key)    
    pcall(function()    
        VIM:SendKeyEvent(true, key, false, game)    
    end)    
end    
    
local function lockpickKeyUp(key)    
    pcall(function()    
        VIM:SendKeyEvent(false, key, false, game)    
    end)    
end    
    
local function lockpickPress()    
    if LockpickHeld or not running then return end    
    
    lockpickKeyDown(Enum.KeyCode.W)    
    LockpickHeld = true    
    
    print("[LOCKPICK] W DOWN")    
end    
    
local function lockpickRelease()    
    if LockpickHeld then    
        lockpickKeyUp(Enum.KeyCode.W)    
        LockpickHeld = false    
    
        print("[LOCKPICK] W UP")    
    end    
end    
    
local function lockpickTap(key)    
    if not running then return end    
    
    lockpickKeyDown(key)    
    task.wait(0.04)    
    lockpickKeyUp(key)    
end    
    
local function readLockpickValues()    
    if not LockpickStepFunction then    
        return nil    
    end    
    
    local ok, upvalues = pcall(debug.getupvalues, LockpickStepFunction)    
    
    if not ok or type(upvalues) ~= "table" then    
        return nil    
    end    
    
    return upvalues[6], upvalues[11], upvalues[19]    
end    
    
local function getLockpickStatusText(status)    
    if type(status) == "string" then    
        return status    
    end    
    
    if typeof(status) == "Instance" then    
        local ok, value = pcall(function()    
            return status.Text    
        end)    
    
        if ok and type(value) == "string" then    
            return value    
        end    
    end    
    
    return ""    
end    
    
task.spawn(function()    
    print("[AUTO LOCKPICK] STARTING")    

    while running do    
        local mg, lock = getLockpickGui()    

        if not LockpickStepFunction then    
            LockpickStepFunction = findLockpickFunction()    

            if LockpickStepFunction then    
                print("[AUTO LOCKPICK] stepLockpick FOUND")    
            end    
        end    

        local isOpen = mg ~= nil    
            and mg.Enabled    
            and lock ~= nil    
            and lock.Visible    

        if isOpen and not LockpickWasOpen then    
            LockpickWasAligned = false    
            lockpickRelease()    
            print("[LOCKPICK] OPENED")    
        elseif not isOpen then    
            LockpickWasAligned = false    
        end    

        LockpickWasOpen = isOpen    

        if isOpen and LockpickStepFunction then    
            local current, target, status = readLockpickValues()    

            if type(current) == "number"    
            and type(target) == "number" then    

                local difference = target - current    

                if math.abs(difference) > 4 then    
                    LockpickWasAligned = false    
                    lockpickRelease()    

                    if os.clock() - LockpickLastMove >= 0.08 then    
                        if difference > 0 then    
                            lockpickTap(Enum.KeyCode.D)    
                            print("[LOCKPICK] D RIGHT")    
                        else    
                            lockpickTap(Enum.KeyCode.A)    
                            print("[LOCKPICK] A LEFT")    
                        end    

                        LockpickLastMove = os.clock()    
                    end    
                else    
                    local state = getLockpickStatusText(status)    

                    if state:find("RATTLING", 1, true) then    
                        LockpickWasAligned = false    
                        lockpickRelease()    
                    elseif not LockpickWasAligned then    
                        -- Press W immediately when alignment is first detected, including on the first visible frame.
                        lockpickRelease()
                        if running and mg.Enabled and lock.Visible then
                            lockpickPress()
                            LockpickWasAligned = LockpickHeld
                            print("[LOCKPICK] ALIGNED ON START - PRESSING W")
                        end    
                    end    
                end    
            else    
                LockpickWasAligned = false    
                lockpickRelease()    
            end    
        else    
            LockpickWasAligned = false    
            lockpickRelease()    
        end    

        task.wait(0.06)    
    end    

    lockpickRelease()    
    lockpickKeyUp(Enum.KeyCode.A)    
    lockpickKeyUp(Enum.KeyCode.D)    

    print("[AUTO LOCKPICK] STOPPED")    
end)    

local AutoOpenedPrompts = {}    
local AutoPromptNearSince = {}    
local CRATE_OPEN_DELAY = 1  -- Wait one second before the first crate-open attempt.  
    
local function isAllowedPrompt(prompt)    
    local path = prompt:GetFullName()    
    
    return path:find("MilitaryCrates.Runtime", 1, true)    
        or path:find("ScientistVaultGenerator", 1, true)    
        or path:find("VaultDoorScientist", 1, true)    
end    
    
task.spawn(function()    
    while running do    
        local character = player.Character    
        local root = character    
            and character:FindFirstChild("HumanoidRootPart")    
    
        if root and typeof(fireproximityprompt) == "function" then    
            for _, prompt in ipairs(workspace:GetDescendants()) do    
                if prompt:IsA("ProximityPrompt")    
                and prompt.Enabled    
                and isAllowedPrompt(prompt) then    
    
                    -- ProximityPrompt may be parented to an Attachment,  
                    -- so resolve the actual BasePart before measuring distance.  
                    local anchor = prompt.Parent  
                    if anchor and not anchor:IsA("BasePart") then  
                        anchor = anchor:FindFirstAncestorWhichIsA("BasePart")  
                    end  
  
                    if anchor then  
                        local distance = (root.Position - anchor.Position).Magnitude  
  
                        if distance <= 5 then  
                            local now = os.clock()  
                            AutoPromptNearSince[prompt] = AutoPromptNearSince[prompt] or now  
                            local isCratePrompt = prompt:GetFullName():find("MilitaryCrates.Runtime", 1, true) ~= nil  
                            local delayRequired = isCratePrompt and CRATE_OPEN_DELAY or 0  
  
                            if now - AutoPromptNearSince[prompt] >= delayRequired then  
                                local last = AutoOpenedPrompts[prompt] or 0  
                                if now - last >= 1 then  
                                    -- Only record an attempt after the executor call succeeds.  
                                    local fired = pcall(function()  
                                        fireproximityprompt(prompt)  
                                    end)  
                                    if fired then  
                                        AutoOpenedPrompts[prompt] = now  
                                        print("[TASK MASTER] Prompt pressed: " .. prompt:GetFullName())  
                                    else  
                                        warn("[TASK MASTER] Prompt press failed: " .. prompt:GetFullName())  
                                    end  
                                end  
                            end  
                        elseif distance > 7 then  
                            AutoOpenedPrompts[prompt] = nil  
                            AutoPromptNearSince[prompt] = nil  
                        end  
                    else  
                        AutoOpenedPrompts[prompt] = nil  
                        AutoPromptNearSince[prompt] = nil  
                    end  
                end    
            end    
        end    
    
        task.wait(0.2)    
    end    
end)    
    
--==================================================    
-- GENERATOR    
--==================================================    
    
local function generatorActive()    
    local mg = getMinigame()    
    local generator = mg and mg:FindFirstChild("GeneratorCheck")    
    local ring = generator and generator:FindFirstChild("Ring")    
    local pivot = ring and ring:FindFirstChild("NeedlePivot")    
    local tap = ring and ring:FindFirstChild("TapArea")    
    
    local active = TaskStates.Generator    
        and mg and mg.Enabled    
        and generator and generator.Visible    
        and ring and ring.Visible    
        and pivot and tap and tap.Visible and tap.Active    
    
    return active, ring, pivot    
end    
    
local function angleDifference(a, b)    
    return math.abs((a - b + 180) % 360 - 180)    
end    
    
local function generatorTap()    
    local camera = workspace.CurrentCamera    
    if not camera then return end    
    
    local center = camera.ViewportSize / 2    
    
    for _ = 1, 3 do    
        if not running or not generatorActive() then    
            break    
        end    
    
        VIM:SendMouseButtonEvent(    
            center.X, center.Y, 0, true, game, 0    
        )    
    
        task.wait(0.025)    
    
        VIM:SendMouseButtonEvent(    
            center.X, center.Y, 0, false, game, 0    
        )    
    
        task.wait(0.025)    
    end    
end    
    
track(RunService.RenderStepped:Connect(function()    
    if not running then return end    
    
    local active, ring, pivot = generatorActive()    
    
    if not active then    
        GeneratorWasInside = false    
        return    
    end    
    
    local inside = false    
    
    for _, targetName in ipairs({"Target-1", "Target1"}) do    
        local target = ring:FindFirstChild(targetName)    
    
        if target and target.Visible then    
            if angleDifference(    
                pivot.Rotation % 360,    
                target.Rotation % 360    
            ) <= 4 then    
                inside = true    
                break    
            end    
        end    
    end    
    
    if inside    
    and not GeneratorWasInside    
    and os.clock() - GeneratorLastTap >= 0.4 then    
    
        GeneratorLastTap = os.clock()    
        task.spawn(generatorTap)    
    end    
    
    GeneratorWasInside = inside    
end))    
    
--==================================================    
-- NUMBERS | REPEAT UNTIL BOARD OPENS    
--==================================================    
    
local NumbersWorkerBusy = false    
    
local function numbersActive()    
    if not TaskStates.Numbers then    
        return false    
    end    
    
    local world = workspace:FindFirstChild("World")    
    local root = world and world:FindFirstChild("CodeDoorMath")    
    
    if not root then return false end    
    
    local models = root:FindFirstChild("SpawnedModels")    
    local board = root:FindFirstChild("Board")    
    
    if not models or not board then    
        return false    
    end    
    
    return true, root    
end    
    
local function runNumbers()    
    if NumbersWorkerBusy then return end    
    NumbersWorkerBusy = true    
    
    local success, err = pcall(function()    
        while running and TaskStates.Numbers do    
            local active, root = numbersActive()    
    
            if not active then    
                break    
            end    
    
            local board = root:FindFirstChild("Board")    
            local models = root:FindFirstChild("SpawnedModels")    
    
            if not board or not models then    
                break    
            end    
    
            if board.Parent ~= root then    
                break    
            end    
    
            local mannequins = {}    
    
            for _, model in ipairs(models:GetChildren()) do    
                if model:FindFirstChild("Mannequin") then    
                    table.insert(mannequins, model)    
                end    
            end    
    
            local answer = tostring(#mannequins + 12)    
    
            local other = board:FindFirstChild("Other")    
            local numbers = board:FindFirstChild("Numbers")    
    
            if not other or not numbers then    
                task.wait(0.5)    
                continue    
            end    
    
            local function clickPart(part)    
                if not running or not TaskStates.Numbers then    
                    return false    
                end    
    
                if not part then    
                    return false    
                end    
    
                local detector =    
                    part:FindFirstChildOfClass("ClickDetector")    
    
                if not detector    
                or typeof(fireclickdetector) ~= "function" then    
                    return false    
                end    
    
                local ok = pcall(    
                    fireclickdetector,    
                    detector,    
                    100000    
                )    
    
                task.wait(0.12)    
    
                return ok    
            end    
    
            print(    
                "[TASK MASTER] Numbers answer: "    
                .. #mannequins    
                .. " + 12 = "    
                .. answer    
            )    
    
            if not clickPart(other:FindFirstChild("Clear")) then    
                task.wait(0.3)    
                continue    
            end    
    
            local entered = true    
    
            for digit in answer:gmatch(".") do    
                if not running or not TaskStates.Numbers then    
                    entered = false    
                    break    
                end    
    
                if not clickPart(numbers:FindFirstChild(digit)) then    
                    entered = false    
                    break    
                end    
            end    
    
            if entered then    
                task.wait(0.2)    
    
                clickPart(other:FindFirstChild("Enter"))    
    
                print(    
                    "[TASK MASTER] Submitted: "    
                    .. answer    
                )    
            end    
    
            task.wait(0.5)    
        end    
    end)    
    
    if not success then    
        warn("[TASK MASTER] Numbers: " .. tostring(err))    
    end    
    
    NumbersWorkerBusy = false    
end    
    
--==================================================    
-- AUTO WORKFLOW: NUMBERS SUCCESS    
--==================================================    
    
local function numbersBoardOpened()    
    local world = workspace:FindFirstChild("World")    
    local root = world and world:FindFirstChild("CodeDoorMath")    
    local board = root and root:FindFirstChild("Board")    
    local informer = board and board:FindFirstChild("Informer")    
    local surfaceGui = informer and informer:FindFirstChild("SurfaceGui")    
    local label = surfaceGui and surfaceGui:FindFirstChild("TextLabel")    
    
    return label ~= nil    
        and label:IsA("TextLabel")    
        and label.Text:match("^OPENED BY") ~= nil    
end    
    
local function beginAfterNumbers()    
    if not running or WorkflowBusy or WorkflowStage ~= "NUMBERS" then    
        return    
    end    
    
    WorkflowBusy = true    
    WorkflowStage = "CRATES_AFTER_NUMBERS"    
    
    TaskStates.Numbers = false    
    updateTaskButton("Numbers")    
    taskStatus.Text = "STATUS: NUMBERS COMPLETED"    
    
    task.spawn(function()    
        print("[TASK MASTER] Numbers completed; collecting first 2 crates")    
    
        local ok = runCrateStage(2, "AFTER NUMBERS")    
        if not running then    
            WorkflowBusy = false    
            return    
        end    
    
        if not ok then    
            taskStatus.Text = "STATUS: FIRST CRATE STAGE STOPPED"    
            WorkflowBusy = false    
            return    
        end    
    
        WorkflowCratesCompleted += 2    
        WorkflowStage = "WIRES_COMPASS_GENERATOR"    
    
        while running and teleportBusy do    
            task.wait(0.1)    
        end    
    
        if running then    
            TaskStates.Wires = true    
            TaskStates.Generator = true    
            updateTaskButton("Wires")    
            updateTaskButton("Generator")    
            teleportToPosition(    
                TaskLocations.Wires,    
                "WIRES / COMPASS / GENERATOR"    
            )    
            taskStatus.Text = "STATUS: WAITING FOR WIRES / COMPASS"    
            print("[TASK MASTER] First 2 crates complete; moved to shared task area")    
        end    
    
        WorkflowBusy = false    
    end)    
end    
    
task.spawn(function()    
    while running and WorkflowStage == "NUMBERS" do    
        if numbersBoardOpened() then    
            print("[TASK MASTER] Numbers board OPENED")    
            beginAfterNumbers()    
            break    
        end    
        task.wait(0.25)    
    end    
end)    
    
--==================================================    
-- WIRES    
--==================================================    
    
local function wiresActive()    
    if not TaskStates.Wires then return false end    
    
    local mg = getMinigame()    
    local backdrop = mg and mg:FindFirstChild("Backdrop")    
    local cardFrame = backdrop and backdrop:FindFirstChild("TaskCard")    
    local contentFrame = cardFrame and cardFrame:FindFirstChild("Content")    
    local wiring = contentFrame and contentFrame:FindFirstChild("Wiring")    
    
    local active = mg and mg.Enabled    
        and backdrop and backdrop.Visible    
        and cardFrame and cardFrame.Visible    
        and wiring and wiring.Visible    
    
    return active, wiring    
end    
    
local function colorsMatch(a, b)    
    return math.abs(a.R - b.R) < 0.01    
        and math.abs(a.G - b.G) < 0.01    
        and math.abs(a.B - b.B) < 0.01    
end    
    
local function clickWireButton(button)    
    if not running or not wiresActive() or not button then    
        return false    
    end    
    
    local pos = button.AbsolutePosition    
    local size = button.AbsoluteSize    
    local inset = GuiService:GetGuiInset()    
    
    local x = pos.X + size.X / 2    
    local y = pos.Y + size.Y / 2 + inset.Y    
    
    VIM:SendMouseMoveEvent(x, y, game)    
    task.wait(0.2)    
    
    if not wiresActive() then return false end    
    
    VIM:SendMouseButtonEvent(x, y, 0, true, game, 0)    
    task.wait(0.15)    
    
    VIM:SendMouseButtonEvent(x, y, 0, false, game, 0)    
    task.wait(0.3)    
    
    return true    
end    
    
local function runWires()    
    local active, wiring = wiresActive()    
    
    if not active or not wiring then return end    
    if wiring == LastWiresBoard then return end    
    
    local used = {}    
    
    for i = 1, 4 do    
        if not wiresActive() then return end    
    
        local input = wiring:FindFirstChild("Input" .. i)    
        local socket = input and input:FindFirstChild("Socket")    
        local contact = socket and socket:FindFirstChild("Contact")    
    
        if not input or not contact then return end    
    
        local match    
    
        for j = 1, 4 do    
            local output = wiring:FindFirstChild("Output" .. j)    
            local outSocket = output and output:FindFirstChild("Socket")    
            local outContact = outSocket    
                and outSocket:FindFirstChild("Contact")    
    
            if output and outContact    
            and not used[output]    
            and colorsMatch(    
                contact.BackgroundColor3,    
                outContact.BackgroundColor3    
            ) then    
                match = output    
                break    
            end    
        end    
    
        if match then    
            print(    
                "[TASK MASTER] "    
                .. input.Name .. " -> " .. match.Name    
            )    
    
            if not clickWireButton(input)    
            or not clickWireButton(match) then    
                return    
            end    
    
            used[match] = true    
        end    
    end    
    
    LastWiresBoard = wiring    
    print("[TASK MASTER] Wires finished")    
    
    -- The user's completion rule treats Compass success as Wires success.    
    -- The existing reliable completion event here is the completed Wires board.    
    if running and WorkflowStage == "WIRES_COMPASS_GENERATOR"    
    and not WorkflowBusy and not WorkflowFinished then    
        WorkflowBusy = true    
        WorkflowStage = "CRATES_AFTER_WIRES"    
    
        task.spawn(function()    
            TaskStates.Wires = false    
            updateTaskButton("Wires")    
            taskStatus.Text = "STATUS: WIRES / COMPASS COMPLETED"    
    
            print("[TASK MASTER] Shared task complete; collecting next 2 crates")    
    
            local ok = runCrateStage(2, "AFTER WIRES / COMPASS")    
            if not running then    
                WorkflowBusy = false    
                return    
            end    
    
            if ok then    
                WorkflowCratesCompleted += 2    
                WorkflowStage = "SERVER_HOP"    
                WorkflowFinished = true    
                crateStatus.Text = "STATUS: 4/4 CRATES COMPLETED"    
                taskStatus.Text = "STATUS: 4 CRATES DONE - SERVER HOP"    
                print("[TASK MASTER] Four crates completed; searching a new server")    
    
                task.wait(0.5)    
                if running then    
                    serverHop()    
                end    
            else    
                taskStatus.Text = "STATUS: SECOND CRATE STAGE STOPPED"    
            end    
    
            WorkflowBusy = false    
        end)    
    end    
end    
    
--==================================================    
-- TASK WATCHER    
--==================================================    
    
task.spawn(function()    
    while running do    
        if TaskStates.Numbers    
        and not TaskBusy.Numbers    
        and numbersActive() then    
    
            TaskBusy.Numbers = true    
    
            task.spawn(function()    
                local ok, err = pcall(runNumbers)    
    
                if not ok then    
                    warn("[TASK MASTER] Numbers: " .. tostring(err))    
                end    
    
                TaskBusy.Numbers = false    
            end)    
        end    
    
        if TaskStates.Wires    
        and not TaskBusy.Wires    
        and wiresActive() then    
    
            TaskBusy.Wires = true    
    
            task.spawn(function()    
                local ok, err = pcall(runWires)    
    
                if not ok then    
                    warn("[TASK MASTER] Wires: " .. tostring(err))    
                end    
    
                TaskBusy.Wires = false    
            end)    
        end    
    
        local activeNames = {}    
    
        for name, enabled in pairs(TaskStates) do    
            if enabled then    
                table.insert(activeNames, name)    
            end    
        end    
    
        table.sort(activeNames)    
    
        taskStatus.Text = #activeNames > 0    
            and ("STATUS: ON | " .. table.concat(activeNames, ", "))    
            or "STATUS: WAITING"    
    
        task.wait(0.3)    
    end    
end)    
    
--==================================================    
-- NOCLIP    
--==================================================    
    
local function restoreCollision()    
    for part, original in pairs(OriginalCollision) do    
        if part and part.Parent then    
            pcall(function()    
                part.CanCollide = original    
            end)    
        end    
    end    
    
    table.clear(OriginalCollision)    
end    
    
local function setNoclip(state)    
    NoclipEnabled = state    
    
    if not state then    
        restoreCollision()    
        return    
    end    
    
    local character = player.Character    
    if not character then return end    
    
    for _, obj in ipairs(character:GetDescendants()) do    
        if obj:IsA("BasePart") then    
            if OriginalCollision[obj] == nil then    
                OriginalCollision[obj] = obj.CanCollide    
            end    
    
            obj.CanCollide = false    
        end    
    end    
end    
    
local noclipCard = makeCard("NOCLIP", 85)    
    
makeLabel(    
    noclipCard,    
    "NOCLIP",    
    UDim2.new(0, 12, 0, 8),    
    UDim2.new(1, -24, 0, 20),    
    C.Accent    
)    
    
local noclipButton    
    
noclipButton = makeButton(    
    noclipCard,    
    "NOCLIP: OFF",    
    43,    
    function()    
        setNoclip(not NoclipEnabled)    
    
        noclipButton.Text = NoclipEnabled    
            and "NOCLIP: ON" or "NOCLIP: OFF"    
    
        noclipButton.BackgroundColor3 = NoclipEnabled    
            and Color3.fromRGB(205, 205, 205)    
            or Color3.new(1, 1, 1)    
    end    
)    
    
track(RunService.Stepped:Connect(function()    
    if not running or not NoclipEnabled then return end    
    
    local character = player.Character    
    if not character then return end    
    
    for _, obj in ipairs(character:GetDescendants()) do    
        if obj:IsA("BasePart") then    
            if OriginalCollision[obj] == nil then    
                OriginalCollision[obj] = obj.CanCollide    
            end    
    
            obj.CanCollide = false    
        end    
    end    
end))    
    
--==================================================  
-- CREATE SERVER | CUSTOM SERVER | RETRY UNTIL TELEPORT  
--==================================================  
  
local serverCard = makeCard("CREATE SERVER", 105)  
  
makeLabel(  
    serverCard,  
    "CREATE CUSTOM SERVER | AUTO RETRY",  
    UDim2.new(0, 12, 0, 8),  
    UDim2.new(1, -24, 0, 20),  
    C.Accent  
)  
  
local serverStatus = statusLabel(serverCard, "STATUS: READY", 31)  
local serverHopBusy = false  
  
serverHop = function()  
    if not running or serverHopBusy then return end  
  
    serverHopBusy = true  
    task.spawn(function()  
        local startingJobId = game.JobId  
        local attempt = 0  
  
        while running and game.JobId == startingJobId do  
            attempt += 1  
            serverStatus.Text = "STATUS: CREATE ATTEMPT " .. attempt  
  
            local ok, err = pcall(function()  
                local gameUI = playerGui:WaitForChild("Interface")  
                    :WaitForChild("GameUI")  
  
                local topbarTeleportButton = playerGui:WaitForChild("TopbarStandard")  
                    :WaitForChild("Holders")  
                    :WaitForChild("Left")  
                    :WaitForChild("Teleports")  
                    :WaitForChild("IconButton")  
                    :WaitForChild("Menu")  
                    :WaitForChild("IconSpot")  
                    :WaitForChild("ClickRegion")  
  
                local teleport = gameUI:WaitForChild("Main")  
                    :WaitForChild("Frames")  
                    :WaitForChild("Teleport")  
  
                local custom = teleport:WaitForChild("CUSTOMServer")  
                local createButton = custom:WaitForChild("Info")  
                    :WaitForChild("CreateServer")  
  
                local confirmation = gameUI:WaitForChild("Confirmations")  
                    :WaitForChild("YesOrNo")  
  
                -- Press the tested Topbar Teleports button before creating the server.  
                if not topbarTeleportButton:IsA("GuiButton") then  
                    error("Topbar Teleports ClickRegion is not a GuiButton")  
                end  
                firesignal(topbarTeleportButton.Activated)  
                task.wait(1)  
                if not running then return end  
  
                custom.Visible = true  
                task.wait(0.5)  
                if not running then return end  
  
                -- Clear any stale confirmation before requesting creation.  
                if confirmation.Visible then  
                    local oldNo = confirmation:FindFirstChild("No", true)  
                    if oldNo and oldNo:IsA("TextButton") then  
                        firesignal(oldNo.Activated)  
                        task.wait(0.3)  
                    end  
                end  
  
                firesignal(createButton.Activated)  
  
                local appeared = false  
                for _ = 1, 60 do -- wait up to 15 seconds  
                    if not running then return end  
                    if confirmation.Visible then  
                        appeared = true  
                        break  
                    end  
                    task.wait(0.25)  
                end  
  
                if not appeared then  
                    error("Confirmation did not appear")  
                end  
  
                local yesButton = confirmation:FindFirstChild("Yes", true)  
                if not yesButton or not yesButton:IsA("TextButton") then  
                    error("YES button was not found")  
                end  
  
                task.wait(0.4)  
                if not running then return end  
  
                firesignal(yesButton.Activated)  
                serverStatus.Text = "STATUS: CONFIRMED - WAITING FOR NEW SERVER"  
                print("[TASK MASTER] Custom server confirmation pressed; attempt " .. attempt)  
            end)  
  
            if not ok then  
                serverStatus.Text = "STATUS: FAILED - RETRYING"  
                warn("[TASK MASTER] Custom Server attempt " .. attempt .. ": " .. tostring(err))  
                task.wait(5)  
            else  
                -- A successful YES click is not enough: verify that teleport happened.  
                local changed = false  
                for _ = 1, 40 do -- wait up to 20 seconds  
                    if not running then break end  
                    if game.JobId ~= startingJobId then  
                        changed = true  
                        break  
                    end  
                    task.wait(0.5)  
                end  
  
                if changed then  
                    serverStatus.Text = "STATUS: NEW SERVER JOINED"  
                    print("[TASK MASTER] New server joined")  
                    break  
                end  
  
                if running then  
                    serverStatus.Text = "STATUS: NO TELEPORT - RETRYING"  
                    warn("[TASK MASTER] No server change detected; retrying creation")  
                    task.wait(5)  
                end  
            end  
        end  
  
        serverHopBusy = false  
    end)  
end  
  
makeButton(  
    serverCard,  
    "CREATE CUSTOM SERVER",  
    58,  
    serverHop  
)  
  
--==================================================    
-- CHARACTER RESPAWN    
--==================================================    
    
track(player.CharacterAdded:Connect(function(character)    
    restoreCollision()    
    
    task.spawn(function()    
        character:WaitForChild("HumanoidRootPart", 10)    
    
        if running and NoclipEnabled then    
            setNoclip(true)    
        end    
    end)    
end))    
    
--==================================================    
-- REMOVE    
--==================================================    
    
local removeCard = makeCard("REMOVE", 85)    
    
makeLabel(    
    removeCard,    
    "REMOVE TASK MASTER",    
    UDim2.new(0, 12, 0, 8),    
    UDim2.new(1, -24, 0, 20),    
    C.Red    
)    
    
local removeButton = makeButton(    
    removeCard,    
    "REMOVE EVERYTHING",    
    43    
)    
    
local function cleanup()    
    if not running then return end    
    
    running = false    
    
    for name in pairs(TaskStates) do    
        TaskStates[name] = false    
    end    
    
    -- Stop Lockpick keys immediately    
    lockpickRelease()    
    lockpickKeyUp(Enum.KeyCode.A)    
    lockpickKeyUp(Enum.KeyCode.D)    
    
    stopCrates()    
    setNoclip(false)    
    restoreCollision()    
    
    if CrateAddedConnection then    
        CrateAddedConnection:Disconnect()    
        CrateAddedConnection = nil    
    end    
    
    for _, connection in ipairs(connections) do    
        pcall(function()    
            connection:Disconnect()    
        end)    
    end    
    
    table.clear(connections)    
    
    if gui then    
        gui:Destroy()    
    end    
    
    print("[TASK MASTER] Removed successfully")    
end    
    
track(removeButton.MouseButton1Click:Connect(cleanup))    
    
--==================================================    
-- AUTO START    
--==================================================    
    
setNoclip(true)    
noclipButton.Text = "NOCLIP: ON"    
noclipButton.BackgroundColor3 = Color3.fromRGB(205, 205, 205)    
    
-- Start at Numbers automatically.    
-- The original Numbers automation remains enabled and runs from Task Watcher.    
task.delay(1, function()    
    if running then    
        teleportToTask("Numbers")    
    end    
end)    
    
print("====================================")    
print("[TASK MASTER] BY if0rry")    
print("[TASK MASTER] Generator: ON")    
print("[TASK MASTER] Numbers: REPEAT UNTIL BOARD OPENS")    
print("[TASK MASTER] Numbers -> Wires: AUTO TRANSITION")    
print("[TASK MASTER] Wires: ON")    
print("[TASK MASTER] Lockpick: AUTO")    
print("[TASK MASTER] Compass Generator: SAME LOCATION")    
print("[TASK MASTER] Workflow: NUMBERS -> 2 CRATES -> WIRES/COMPASS")    
print("[TASK MASTER] Workflow: 2 MORE CRATES -> NEW SERVER")    
print("[TASK MASTER] Crates: 5 TELEPORTS EACH, WAIT FOR DESPAWN")    
print("[TASK MASTER] Noclip: ON")    
print("[TASK MASTER] Server Hop: NO REPEATS")    
print("[TASK MASTER] GUI: BLACK / WHITE")    
print("====================================")    
