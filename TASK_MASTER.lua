--==================================================
-- TASK MASTER | BY if0rry
-- BLACK MENU | WHITE BUTTONS
-- NEW PUBLIC SERVER HOP
-- SINGLE CRATE | 5 TELEPORTS PER CRATE
-- NUMBERS | REPEAT UNTIL BOARD OPENS
-- COMPASS + GENERATOR | SAME LOCATION BUTTON
-- FULL AUTO SEQUENCE | NOCLIP + LOCKPICK ASSIST AUTO-ON
--==================================================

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
    Generator = false,
    Numbers = false,
    Wires = false
}

-- Coordinator phases:
-- WIRES -> GENERATOR/COMPASS -> CRATES_1 -> NUMBERS -> CRATES_2 -> SERVER_HOP
local CoordinatorEnabled = true
local CoordinatorPhase = "STARTING"
local CoordinatorBusy = false
local CratePhaseComplete = false
local NumbersPhaseComplete = false

local TaskBusy = {
    Numbers = false,
    Wires = false
}

local NoclipEnabled = true
local CrateEnabled = false
local CrateBusy = false

local CrateVisited = {}
local CrateAddedConnection = nil

local GeneratorLastTap = 0
local GeneratorWasInside = false

local LastWiresBoard = nil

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
    ["LOCKPICK ASSIST"] = 6,
    ["REMOVE"] = 7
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
    NumbersWires = Vector3.new(-354.067, 3.000, 1398.064)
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

makeButton(teleportCard, "TP COMPASS GENERATOR", 53, function()
    teleportToTask("Generator")
end)

makeButton(teleportCard, "TP NUMBERS / WIRES", 82, function()
    teleportToTask("NumbersWires")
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
        and crate.Name:find("MilitaryCrate", 1, true)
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
            taskStatus.Text = "STATUS: AUTO SEQUENCE CONTROL"
        end
    )

    taskButtons[name] = button
    updateTaskButton(name)
end

createTaskButton("Generator", 54)
createTaskButton("Numbers", 87)
createTaskButton("Wires", 120)

local stopCrates

local stopAll = makeButton(taskCard, "STOP ALL TASKS", 163, function()
    CoordinatorEnabled = false
    CoordinatorPhase = "STOPPED"
    for name in pairs(TaskStates) do
        TaskStates[name] = false
        updateTaskButton(name)
    end
    stopCrates()
    taskStatus.Text = "STATUS: AUTO SEQUENCE STOPPED"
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

local crateStatus = statusLabel(crateCard, "STATUS: STARTING", 31)

local crateButton = makeButton(
    crateCard,
    "AUTO TELEPORT: OFF",
    58
)

--==================================================
-- CRATE SYSTEM: FIVE TELEPORTS PER CRATE
--==================================================

local function crateIsOpened(crate)
    if not crate or not crate.Parent then
        return true
    end
    return crate:GetAttribute("MilitaryCrateOpened") == true
        or crate:GetAttribute("MinigameSolved") == true
end

local function processCrates()
    if CrateBusy or not CrateEnabled or not running then return end
    CrateBusy = true
    local emptySince = nil

    while CrateEnabled and running do
        local runtime = getCrateRuntime()
        if not runtime then
            crateStatus.Text = "STATUS: WAITING FOR RUNTIME"
            task.wait(0.5)
            continue
        end

        local crate = getFirstAvailableCrate()
        if not crate then
            emptySince = emptySince or os.clock()
            crateStatus.Text = "STATUS: CHECKING FOR REMAINING CRATES"
            if os.clock() - emptySince >= 10 then
                CratePhaseComplete = true
                CrateEnabled = false
                break
            end
            task.wait(0.5)
            continue
        end

        emptySince = nil
        crateStatus.Text = "STATUS: TARGETING " .. crate.Name
        local successfulTeleports = 0

        while CrateEnabled and running and crate.Parent == runtime
        and successfulTeleports < 5 do
            local character = player.Character
            local root = character and character:FindFirstChild("HumanoidRootPart")
            local part = getCratePart(crate)

            if not root or not root.Parent or not part or not part.Parent then
                crateStatus.Text = "STATUS: WAITING FOR TARGET"
                task.wait(1 / 3)
                continue
            end

            local ok, err = pcall(function()
                root.CFrame = part.CFrame * CFrame.new(0, 4, 0)
            end)
            if ok then
                successfulTeleports += 1
                crateStatus.Text = "STATUS: " .. crate.Name .. " | " .. successfulTeleports .. "/5"
            else
                warn("[TASK MASTER] Crate: " .. tostring(err))
            end
            task.wait(1 / 3)
        end

        if not CrateEnabled or not running then break end

        crateStatus.Text = "STATUS: WAITING FOR OPEN - " .. crate.Name
        local waitStarted = os.clock()
        while CrateEnabled and running and crate.Parent == runtime
        and not crateIsOpened(crate) do
            if os.clock() - waitStarted >= 60 then
                crateStatus.Text = "STATUS: BLOCKED - CRATE NOT CONFIRMED OPEN"
                CrateEnabled = false
                break
            end
            task.wait(0.25)
        end

        if not CrateEnabled or not running then break end
        if crateIsOpened(crate) or crate.Parent ~= runtime then
            CrateVisited[crate] = true
            crateStatus.Text = "STATUS: CRATE CONFIRMED"
            print("[TASK MASTER] Crate complete: " .. crate.Name)
            task.wait(0.4)
        end
    end

    CrateBusy = false
    if CratePhaseComplete then
        crateStatus.Text = "STATUS: CRATE PHASE COMPLETE"
    elseif CrateEnabled and running then
        crateStatus.Text = "STATUS: ON | WAITING"
    end
end

stopCrates = function()
    CrateEnabled = false

    if CrateAddedConnection then
        CrateAddedConnection:Disconnect()
        CrateAddedConnection = nil
    end

    crateButton.Text = "AUTO TELEPORT: OFF"
    crateButton.BackgroundColor3 = Color3.new(1, 1, 1)
    crateStatus.Text = "STATUS: OFF"
end

local function startCrates()
    if not running or CrateEnabled then return end

    CratePhaseComplete = false
    CrateEnabled = true

    crateButton.Text = "AUTO TELEPORT: ON"
    crateButton.BackgroundColor3 = Color3.fromRGB(205, 205, 205)
    crateStatus.Text = "STATUS: SCANNING"

    task.spawn(processCrates)
end

track(crateButton.MouseButton1Click:Connect(function()
    if CrateEnabled then
        stopCrates()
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
-- AUTO OPEN TASKS + MILITARY CRATES | 5 STUDS
--==================================================

local AutoOpenedPrompts = {}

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

                    local anchor = prompt.Parent

                    if anchor and anchor:IsA("BasePart") then
                        local distance =
                            (root.Position - anchor.Position).Magnitude

                        if distance <= 5 then
                            local last = AutoOpenedPrompts[prompt] or 0

                            if os.clock() - last >= 1 then
                                AutoOpenedPrompts[prompt] = os.clock()

                                pcall(function()
                                    fireproximityprompt(prompt)
                                end)
                            end
                        elseif distance > 7 then
                            AutoOpenedPrompts[prompt] = nil
                        end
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

    local backdrop = mg and mg:FindFirstChild("Backdrop")
    local taskCardFrame = backdrop and backdrop:FindFirstChild("TaskCard")
    local contentFrame = taskCardFrame and taskCardFrame:FindFirstChild("Content")
    local wiringFrame = contentFrame and contentFrame:FindFirstChild("Wiring")
    local wiresStillVisible = wiringFrame and wiringFrame.Visible

    local active = TaskStates.Generator
        and not wiresStillVisible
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

local function numbersBoardText()
    local world = workspace:FindFirstChild("World")
    local root = world and world:FindFirstChild("CodeDoorMath")
    local board = root and root:FindFirstChild("Board")
    if not board then return "" end

    -- The board UI hierarchy can vary; inspect all text objects on the board
    -- instead of relying on one exact Informer/SurfaceGui path.
    local found = {}
    for _, object in ipairs(board:GetDescendants()) do
        if object:IsA("TextLabel")
        or object:IsA("TextButton")
        or object:IsA("TextBox") then
            local value = object.Text
            if type(value) == "string" and value ~= "" then
                table.insert(found, string.upper(value))
            end
        end
    end

    return table.concat(found, " ")
end

local function numbersSolved()
    return numbersBoardText():find("ACCESS GRANTED", 1, true) ~= nil
end

local function numbersActive()
    if not TaskStates.Numbers or NumbersPhaseComplete or numbersSolved() then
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
        while running and CoordinatorEnabled and TaskStates.Numbers do
            if numbersSolved() then
                NumbersPhaseComplete = true
                print("[TASK MASTER] Numbers confirmed: ACCESS GRANTED")
                break
            end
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

            -- Count the actual Mannequin objects anywhere inside the
            -- room's SpawnedModels folder (including nested folders/models).
            -- Count each Mannequin once, then add the required 12.
            local mannequinCount = 0

            for _, object in ipairs(models:GetDescendants()) do
                if object.Name == "Mannequin" then
                    mannequinCount += 1
                end
            end

            -- The board answer is the total mannequin count plus 12.
            local answer = tostring(mannequinCount + 12)

            print(
                "[TASK MASTER] Room mannequins found: "
                .. mannequinCount
                .. " | Added 12 | Final code: "
                .. answer
            )

            local other = board:FindFirstChild("Other", true)
            local numbers = board:FindFirstChild("Numbers", true)

            if not other or not numbers then
                warn("[TASK MASTER] Numbers board controls not found; retrying...")
                task.wait(0.5)
                continue
            end

            local function findClickDetector(target)
                if not target then return nil end

                if target:IsA("ClickDetector") then
                    return target
                end

                -- Board buttons are Parts with a direct ClickDetector child.
                local direct = target:FindFirstChild("ClickDetector")
                if direct and direct:IsA("ClickDetector") then
                    return direct
                end

                return target:FindFirstChildWhichIsA("ClickDetector", true)
            end

            local function findBoardButton(container, buttonName)
                if not container then return nil end

                local button = container:FindFirstChild(buttonName)
                if button then return button end

                return container:FindFirstChild(buttonName, true)
            end

            local function clickPart(target)
                if not running or not CoordinatorEnabled
                or not TaskStates.Numbers then
                    return false
                end

                local detector = findClickDetector(target)

                if not detector then
                    warn("[TASK MASTER] Missing ClickDetector: "
                        .. tostring(target and target:GetFullName() or "nil"))
                    return false
                end

                if typeof(fireclickdetector) ~= "function" then
                    warn("[TASK MASTER] fireclickdetector is unavailable")
                    return false
                end

                -- fireclickdetector commonly returns nil even when the
                -- click was sent, so success is determined by pcall only.
                local ok, err = pcall(function()
                    fireclickdetector(detector)
                end)

                if not ok then
                    warn("[TASK MASTER] Click failed for "
                        .. target:GetFullName() .. ": " .. tostring(err))
                    return false
                end

                task.wait(0.25)
                return true
            end

            print(
                "[TASK MASTER] Numbers answer: "
                .. mannequinCount
                .. " + 12 = "
                .. answer
            )

            -- Clear the previous entry before typing the new answer.
            local clearButton = findBoardButton(other, "Clear")
            if not clickPart(clearButton) then
                warn("[TASK MASTER] Numbers Clear button could not be activated; retrying...")
                task.wait(0.5)
                continue
            end

            local entered = true

            -- Press each digit separately, in order.
            for digit in answer:gmatch("%d") do
                if not running or not CoordinatorEnabled
                or not TaskStates.Numbers then
                    entered = false
                    break
                end

                local digitButton = findBoardButton(numbers, digit)

                if not digitButton then
                    entered = false
                    warn("[TASK MASTER] Number button not found: " .. digit)
                    break
                end

                if not clickPart(digitButton) then
                    entered = false
                    warn("[TASK MASTER] Could not press number: " .. digit)
                    break
                end

                print("[TASK MASTER] Pressed digit: " .. digit)
            end

            if entered then
                task.wait(0.25)

                local enterButton = findBoardButton(other, "Enter")
                if clickPart(enterButton) then
                    print("[TASK MASTER] Submitted number: " .. answer)
                else
                    warn("[TASK MASTER] Could not press Enter")
                end
            end

            -- Allow the server to validate the answer before retrying.
            for _ = 1, 12 do
                if numbersSolved() or not running
                or not CoordinatorEnabled or not TaskStates.Numbers then
                    break
                end
                task.wait(0.25)
            end

            task.wait(0.25)
        end
    end)

    if not success then
        warn("[TASK MASTER] Numbers: " .. tostring(err))
    end

    NumbersWorkerBusy = false
end

--==================================================
-- WIRES
--==================================================

local function wiresActive()
    if not TaskStates.Wires or CoordinatorPhase ~= "WIRES" then return false end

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
end

--==================================================
-- TASK WATCHER
--==================================================

task.spawn(function()
    while running do
        if CoordinatorEnabled and CoordinatorPhase == "WIRES"
        and TaskStates.Wires and not TaskBusy.Wires and wiresActive() then
            TaskBusy.Wires = true
            task.spawn(function()
                local ok, err = pcall(runWires)
                if not ok then warn("[TASK MASTER] Wires: " .. tostring(err)) end
                TaskBusy.Wires = false
            end)
        end

        if CoordinatorEnabled and CoordinatorPhase == "NUMBERS"
        and TaskStates.Numbers and not TaskBusy.Numbers
        and numbersActive() then
            TaskBusy.Numbers = true
            task.spawn(function()
                local ok, err = pcall(runNumbers)
                if not ok then warn("[TASK MASTER] Numbers: " .. tostring(err)) end
                TaskBusy.Numbers = false
            end)
        end

        for name in pairs(TaskStates) do
            updateTaskButton(name)
        end
        taskStatus.Text = "STATUS: " .. tostring(CoordinatorPhase)
        task.wait(0.25)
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
-- CREATE SERVER | CUSTOM SERVER
--==================================================

local serverCard = makeCard("CREATE SERVER", 105)

makeLabel(
    serverCard,
    "CREATE CUSTOM SERVER | AUTOMATIC",
    UDim2.new(0, 12, 0, 8),
    UDim2.new(1, -24, 0, 20),
    C.Accent
)

local serverStatus = statusLabel(serverCard, "STATUS: READY", 31)
local serverHopBusy = false

local function serverHop()
    if not running or serverHopBusy then return end

    serverHopBusy = true
    serverStatus.Text = "STATUS: OPENING TELEPORT..."

    task.spawn(function()
        local ok, err = pcall(function()
            local gameUI = playerGui:WaitForChild("Interface")
                :WaitForChild("GameUI")

            local openButton = gameUI:WaitForChild("HUBTp")
                :WaitForChild("TeleportUI")
                :WaitForChild("Button")

            local teleport = gameUI:WaitForChild("Main")
                :WaitForChild("Frames")
                :WaitForChild("Teleport")

            local custom = teleport:WaitForChild("CUSTOMServer")

            local createButton = custom:WaitForChild("Info")
                :WaitForChild("CreateServer")

            local confirmation = gameUI:WaitForChild("Confirmations")
                :WaitForChild("YesOrNo")

            firesignal(openButton.Activated)
            task.wait(1)

            if not running then return end

            custom.Visible = true
            task.wait(0.5)

            if not running then return end

            firesignal(createButton.Activated)

            local appeared = false

            for _ = 1, 40 do
                if not running then return end

                if confirmation.Visible then
                    appeared = true
                    break
                end

                task.wait(0.25)
            end

            if not appeared then
                error("CREATE CUSTOM SERVER confirmation did not appear")
            end

            local yesButton = confirmation:FindFirstChild("Yes", true)

            if not yesButton or not yesButton:IsA("TextButton") then
                error("Confirmation YES button was not found")
            end

            task.wait(0.3)

            if not running then return end

            firesignal(yesButton.Activated)

            serverStatus.Text = "STATUS: YES PRESSED - JOINING..."
            print("[TASK MASTER] Custom server confirmation pressed")
        end)

        if not ok then
            serverStatus.Text = "STATUS: FAILED"
            warn("[TASK MASTER] Custom Server: " .. tostring(err))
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
-- LOCKPICK ASSIST
-- Holds tension and releases automatically when the game reports rattling.
-- Player still aligns the pin with A/D; target angle is randomized by the game.
--==================================================

local LockpickAssistEnabled = true
local LockpickHolding = false
local LockpickStatusLabel = nil
local lockpickCard = makeCard("LOCKPICK ASSIST", 112)

makeLabel(
    lockpickCard,
    "LOCKPICK | AUTO TENSION ASSIST",
    UDim2.new(0, 12, 0, 8),
    UDim2.new(1, -24, 0, 20),
    C.Accent
)

LockpickStatusLabel = statusLabel(
    lockpickCard,
    "STATUS: OFF | ALIGN WITH A / D",
    30
)

local lockpickButton = makeButton(
    lockpickCard,
    "LOCKPICK ASSIST: OFF",
    58
)

local function sendTension(pressed)
    if LockpickHolding == pressed then return end
    LockpickHolding = pressed
    pcall(function()
        VIM:SendKeyEvent(pressed, Enum.KeyCode.W, false, game)
    end)
end

local function getLockpickStatus()
    local mg = getMinigame()
    local backdrop = mg and mg:FindFirstChild("Backdrop")
    local taskCard = backdrop and backdrop:FindFirstChild("TaskCard")
    local contentFrame = taskCard and taskCard:FindFirstChild("Content")
    local lockpick = contentFrame and contentFrame:FindFirstChild("Lockpick")
    if not (mg and mg.Enabled and lockpick and lockpick.Visible) then
        return nil
    end

    local status
    for _, obj in ipairs(lockpick:GetDescendants()) do
        if obj:IsA("TextLabel") then
            local value = string.upper(obj.Text)
            if value:find("RATTLING", 1, true)
            or value:find("PICK SNAPPED", 1, true)
            or value:find("LOCK OPEN", 1, true)
            or value:find("CYLINDER TURNING", 1, true) then
                status = value
                break
            end
        end
    end
    return status
end

local function stopLockpickAssist()
    LockpickAssistEnabled = false
    sendTension(false)
    lockpickButton.Text = "LOCKPICK ASSIST: OFF"
    lockpickButton.BackgroundColor3 = Color3.new(1, 1, 1)
    LockpickStatusLabel.Text = "STATUS: OFF | ALIGN WITH A / D"
end

track(lockpickButton.MouseButton1Click:Connect(function()
    if LockpickAssistEnabled then
        stopLockpickAssist()
    else
        LockpickAssistEnabled = true
        lockpickButton.Text = "LOCKPICK ASSIST: ON"
        lockpickButton.BackgroundColor3 = Color3.fromRGB(205, 205, 205)
        LockpickStatusLabel.Text = "STATUS: WAITING FOR LOCKPICK"
    end
end))

task.spawn(function()
    while running do
        if LockpickAssistEnabled then
            local status = getLockpickStatus()
            if not status then
                sendTension(false)
                LockpickStatusLabel.Text = "STATUS: WAITING FOR LOCKPICK"
            elseif status:find("RATTLING", 1, true)
            or status:find("PICK SNAPPED", 1, true)
            or status:find("LOCK OPEN", 1, true) then
                sendTension(false)
                LockpickStatusLabel.Text = "STATUS: RELEASE | ADJUST WITH A / D"
            else
                sendTension(true)
                LockpickStatusLabel.Text = "STATUS: TENSIONING | A / D TO ALIGN"
            end
        else
            sendTension(false)
        end
        task.wait(0.05)
    end
    sendTension(false)
end)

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
    CoordinatorEnabled = false
    CoordinatorPhase = "REMOVED"

    for name in pairs(TaskStates) do
        TaskStates[name] = false
    end

    stopCrates()
    stopLockpickAssist()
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
-- AUTO START | ALL ASSISTS ENABLED
--==================================================

-- Enable movement assist immediately and keep it active after respawn.
setNoclip(true)
noclipButton.Text = "NOCLIP: ON"
noclipButton.BackgroundColor3 = Color3.fromRGB(205, 205, 205)

-- Lockpick assist starts automatically. Pin alignment remains manual with A / D.
LockpickAssistEnabled = true
lockpickButton.Text = "LOCKPICK ASSIST: ON"
lockpickButton.BackgroundColor3 = Color3.fromRGB(205, 205, 205)
LockpickStatusLabel.Text = "STATUS: WAITING FOR LOCKPICK"

-- Start the sequence immediately; crate handling waits for its runtime when needed.
-- This prevents a missing/late crate folder from blocking the earlier tasks.
task.spawn(function()
    if not running then return end
    CoordinatorEnabled = true
    taskStatus.Text = "STATUS: AUTO SEQUENCE STARTING"
    runCoordinator()
end)

print("====================================")
print("[TASK MASTER] BY if0rry")
print("[TASK MASTER] Sequence: COMPASS -> CRATES -> NUMBERS -> CRATES -> SERVER HOP")
print("[TASK MASTER] Numbers: WAIT FOR ACCESS GRANTED")
print("[TASK MASTER] Compass: FIRST; SUCCESS ALSO CONFIRMS WIRES")
print("[TASK MASTER] Lockpick Assist: MANUAL ALIGN + AUTO TENSION RELEASE")
print("[TASK MASTER] Compass Generator: SAME LOCATION")
print("[TASK MASTER] Military Crates: TWO CONTROLLED PHASES")
print("[TASK MASTER] Crate Teleports: 5 EACH")
print("[TASK MASTER] Next Crate: AFTER DISAPPEAR")
print("[TASK MASTER] Noclip: ON")
print("[TASK MASTER] Server Hop: NO REPEATS")
print("[TASK MASTER] GUI: BLACK / WHITE")
print("====================================")
