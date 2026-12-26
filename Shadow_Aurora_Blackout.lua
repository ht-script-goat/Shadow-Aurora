--[[
SHADOW AURORA | BLACKOUT EDITION
FISCH MOBILE HUB - UI / ASSISTANT SHELL
Version: 1.0.0

Compatibility:
- Luau client environment with LocalPlayer and PlayerGui.
- Designed as a self-contained interface prototype.
- Delta Executor compatibility is NOT guaranteed.
- This file contains interface controls, local notes, trackers and calculators only.
- It does NOT automate fishing, reel timing, selling, quests, teleportation,
  ESP, remotes, anti-cheat bypasses or any Fisch server/gameplay actions.
- No remote code loading, HTTP requests, obfuscated payloads or credential access.

For a supported Roblox Studio project, place this in a LocalScript.
]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
if not player then
    warn("[SHADOW AURORA] LocalPlayer unavailable.")
    return
end

local playerGui = player:WaitForChild("PlayerGui")

local existing = playerGui:FindFirstChild("ShadowAurora")
if existing then
    existing:Destroy()
end

local Theme = {
    Background = Color3.fromRGB(8, 8, 9),
    Header = Color3.fromRGB(12, 12, 14),
    Sidebar = Color3.fromRGB(15, 15, 17),
    Panel = Color3.fromRGB(19, 19, 22),
    Card = Color3.fromRGB(27, 27, 30),
    CardHover = Color3.fromRGB(37, 37, 41),
    Border = Color3.fromRGB(76, 76, 82),
    Silver = Color3.fromRGB(190, 190, 198),
    White = Color3.fromRGB(242, 242, 245),
    Muted = Color3.fromRGB(145, 145, 154),
    DarkText = Color3.fromRGB(20, 20, 22),
    Good = Color3.fromRGB(185, 185, 193),
    Warning = Color3.fromRGB(125, 125, 133)
}

local State = {
    toggles = {},
    currentCategory = "Home",
    currentTab = "Overview",
    destroyed = false,
    minimized = false,
    money = 0,
    targetMoney = 0,
    xp = 0,
    targetXP = 0,
    selectedRod = "Not selected",
    notes = {}
}

local function create(className, properties, parent)
    local object = Instance.new(className)
    for property, value in pairs(properties or {}) do
        object[property] = value
    end
    object.Parent = parent
    return object
end

local function corner(parent, radius)
    return create("UICorner", {
        CornerRadius = UDim.new(0, radius or 8)
    }, parent)
end

local function stroke(parent, color, thickness, transparency)
    return create("UIStroke", {
        Color = color or Theme.Border,
        Thickness = thickness or 1,
        Transparency = transparency or 0
    }, parent)
end

local function label(parent, text, size, position, textSize, color, font)
    return create("TextLabel", {
        Size = size,
        Position = position or UDim2.new(),
        BackgroundTransparency = 1,
        Text = text,
        TextColor3 = color or Theme.White,
        TextSize = textSize or 12,
        Font = font or Enum.Font.Gotham,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center
    }, parent)
end

local function makeButton(parent, text, size, position)
    local button = create("TextButton", {
        Size = size,
        Position = position or UDim2.new(),
        BackgroundColor3 = Theme.Card,
        BorderSizePixel = 0,
        Text = text,
        TextColor3 = Theme.White,
        TextSize = 11,
        Font = Enum.Font.GothamSemibold,
        AutoButtonColor = true
    }, parent)
    corner(button, 7)
    stroke(button, Theme.Border, 1, 0.35)
    return button
end

local gui = create("ScreenGui", {
    Name = "ShadowAurora",
    ResetOnSpawn = false,
    IgnoreGuiInset = false,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    DisplayOrder = 50
}, playerGui)

local main = create("Frame", {
    Name = "Main",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.new(0.94, 0, 0, 485),
    BackgroundColor3 = Theme.Background,
    BorderSizePixel = 0,
    ClipsDescendants = true
}, gui)
corner(main, 12)
stroke(main, Theme.Border, 1.4, 0.1)

local sizeConstraint = create("UISizeConstraint", {
    MinSize = Vector2.new(300, 360),
    MaxSize = Vector2.new(620, 620)
}, main)

local mainScale = create("UIScale", {
    Scale = 1
}, main)

local function updateScale()
    local camera = workspace.CurrentCamera
    if not camera then return end
    local viewport = camera.ViewportSize
    mainScale.Scale = math.clamp(math.min(viewport.X / 430, viewport.Y / 570), 0.72, 1)
end
updateScale()

local header = create("Frame", {
    Name = "Header",
    Size = UDim2.new(1, 0, 0, 66),
    BackgroundColor3 = Theme.Header,
    BorderSizePixel = 0
}, main)
corner(header, 12)

local title = label(
    header, "SHADOW AURORA",
    UDim2.new(1, -125, 0, 27),
    UDim2.fromOffset(14, 7), 19, Theme.White, Enum.Font.GothamBold
)
local subtitle = label(
    header, "FISCH  /  BLACKOUT EDITION",
    UDim2.new(1, -125, 0, 17),
    UDim2.fromOffset(15, 36), 9, Theme.Muted, Enum.Font.GothamMedium
)

local minimizeButton = makeButton(
    header, "—", UDim2.fromOffset(32, 30), UDim2.new(1, -79, 0, 17)
)
minimizeButton.TextSize = 17

local closeButton = makeButton(
    header, "×", UDim2.fromOffset(32, 30), UDim2.new(1, -40, 0, 17)
)
closeButton.TextSize = 19

-- Main drag behavior: drag only from the header, excluding its buttons.
local function makeDraggable(handle, target, excludedButtons)
    local dragging = false
    local dragInput
    local dragStart
    local startPosition

    handle.InputBegan:Connect(function(input)
        if input.UserInputType ~= Enum.UserInputType.MouseButton1
            and input.UserInputType ~= Enum.UserInputType.Touch then
            return
        end

        local pointer = input.Position
        for _, button in ipairs(excludedButtons or {}) do
            local p = button.AbsolutePosition
            local s = button.AbsoluteSize
            if pointer.X >= p.X and pointer.X <= p.X + s.X
                and pointer.Y >= p.Y and pointer.Y <= p.Y + s.Y then
                return
            end
        end

        dragging = true
        dragStart = input.Position
        startPosition = target.Position

        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
            end
        end)
    end)

    handle.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if dragging and input == dragInput then
            local delta = input.Position - dragStart
            target.Position = UDim2.new(
                startPosition.X.Scale,
                startPosition.X.Offset + delta.X,
                startPosition.Y.Scale,
                startPosition.Y.Offset + delta.Y
            )
        end
    end)
end

makeDraggable(header, main, {minimizeButton, closeButton})

-- Floating launcher icon; it remains movable while the hub is minimized.
local floatingIcon = create("TextButton", {
    Name = "ShadowAuroraFloatingIcon",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.new(0.86, 0, 0.55, 0),
    Size = UDim2.fromOffset(58, 58),
    BackgroundColor3 = Theme.Header,
    BorderSizePixel = 0,
    Text = "SA",
    TextColor3 = Theme.White,
    TextSize = 19,
    Font = Enum.Font.GothamBold,
    Visible = false,
    AutoButtonColor = true
}, gui)
corner(floatingIcon, 29)
stroke(floatingIcon, Theme.Silver, 2, 0.05)

local iconDragging = false
local iconMoved = false
local iconStart
local iconStartPosition
local iconDragInput

floatingIcon.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch
        or input.UserInputType == Enum.UserInputType.MouseButton1 then
        iconDragging = true
        iconMoved = false
        iconStart = input.Position
        iconStartPosition = floatingIcon.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                iconDragging = false
            end
        end)
    end
end)

floatingIcon.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch
        or input.UserInputType == Enum.UserInputType.MouseMovement then
        iconDragInput = input
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if iconDragging and input == iconDragInput then
        local delta = input.Position - iconStart
        if delta.Magnitude > 7 then
            iconMoved = true
        end
        floatingIcon.Position = UDim2.new(
            iconStartPosition.X.Scale,
            iconStartPosition.X.Offset + delta.X,
            iconStartPosition.Y.Scale,
            iconStartPosition.Y.Offset + delta.Y
        )
    end
end)

local function minimizeHub()
    State.minimized = true
    main.Visible = false
    floatingIcon.Visible = true
end

local function restoreHub()
    State.minimized = false
    main.Visible = true
    floatingIcon.Visible = false
end

minimizeButton.Activated:Connect(minimizeHub)
floatingIcon.Activated:Connect(function()
    if not iconMoved then
        restoreHub()
    end
end)

closeButton.Activated:Connect(function()
    State.destroyed = true
    gui:Destroy()
end)

-- Body layout.
local body = create("Frame", {
    Name = "Body",
    Position = UDim2.fromOffset(8, 74),
    Size = UDim2.new(1, -16, 1, -112),
    BackgroundTransparency = 1
}, main)

local sidebar = create("Frame", {
    Name = "Sidebar",
    Size = UDim2.new(0, 112, 1, 0),
    BackgroundColor3 = Theme.Sidebar,
    BorderSizePixel = 0
}, body)
corner(sidebar, 9)

local sidebarPadding = create("UIPadding", {
    PaddingTop = UDim.new(0, 8),
    PaddingLeft = UDim.new(0, 6),
    PaddingRight = UDim.new(0, 6),
    PaddingBottom = UDim.new(0, 6)
}, sidebar)

local sidebarLayout = create("UIListLayout", {
    Padding = UDim.new(0, 5),
    SortOrder = Enum.SortOrder.LayoutOrder
}, sidebar)

local content = create("Frame", {
    Name = "Content",
    Position = UDim2.new(0, 120, 0, 0),
    Size = UDim2.new(1, -120, 1, 0),
    BackgroundTransparency = 1
}, body)

local tabsFrame = create("ScrollingFrame", {
    Name = "Tabs",
    Size = UDim2.new(1, 0, 0, 39),
    BackgroundColor3 = Theme.Panel,
    BorderSizePixel = 0,
    ScrollBarThickness = 2,
    ScrollingDirection = Enum.ScrollingDirection.X,
    AutomaticCanvasSize = Enum.AutomaticSize.X,
    CanvasSize = UDim2.new()
}, content)
corner(tabsFrame, 8)

local tabsLayout = create("UIListLayout", {
    FillDirection = Enum.FillDirection.Horizontal,
    Padding = UDim.new(0, 5),
    SortOrder = Enum.SortOrder.LayoutOrder
}, tabsFrame)

local page = create("ScrollingFrame", {
    Name = "Page",
    Position = UDim2.fromOffset(0, 46),
    Size = UDim2.new(1, 0, 1, -46),
    BackgroundColor3 = Theme.Panel,
    BorderSizePixel = 0,
    ScrollBarThickness = 3,
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    CanvasSize = UDim2.new()
}, content)
corner(page, 8)

create("UIPadding", {
    PaddingTop = UDim.new(0, 9),
    PaddingLeft = UDim.new(0, 9),
    PaddingRight = UDim.new(0, 9),
    PaddingBottom = UDim.new(0, 9)
}, page)

local pageLayout = create("UIListLayout", {
    Padding = UDim.new(0, 7),
    SortOrder = Enum.SortOrder.LayoutOrder
}, page)

-- Footer status.
local footer = label(
    main, "SHADOW AURORA  •  LOCAL UI",
    UDim2.new(1, -18, 0, 22),
    UDim2.new(0, 9, 1, -27), 9, Theme.Muted, Enum.Font.GothamMedium
)
footer.TextXAlignment = Enum.TextXAlignment.Center

-- UI helpers.
local function clearPage()
    for _, child in ipairs(page:GetChildren()) do
        if child:IsA("GuiObject") and not child:IsA("UIListLayout")
            and not child:IsA("UIPadding") then
            child:Destroy()
        end
    end
    for _, child in ipairs(tabsFrame:GetChildren()) do
        if child:IsA("GuiObject") and not child:IsA("UIListLayout") then
            child:Destroy()
        end
    end
end

local function addSection(text)
    local section = label(
        page, string.upper(text),
        UDim2.new(1, 0, 0, 27), nil, 12, Theme.Silver, Enum.Font.GothamBold
    )
    return section
end

local function addInfo(titleText, description)
    local card = create("Frame", {
        Size = UDim2.new(1, 0, 0, 55),
        BackgroundColor3 = Theme.Card,
        BorderSizePixel = 0
    }, page)
    corner(card, 7)
    label(card, titleText, UDim2.new(1, -16, 0, 22),
        UDim2.fromOffset(9, 5), 11, Theme.White, Enum.Font.GothamSemibold)
    label(card, description or "", UDim2.new(1, -16, 0, 18),
        UDim2.fromOffset(9, 29), 9, Theme.Muted, Enum.Font.Gotham)
    return card
end

local function addToggle(key, titleText, description)
    local card = create("Frame", {
        Size = UDim2.new(1, 0, 0, 58),
        BackgroundColor3 = Theme.Card,
        BorderSizePixel = 0
    }, page)
    corner(card, 7)

    label(card, titleText, UDim2.new(1, -76, 0, 22),
        UDim2.fromOffset(9, 5), 11, Theme.White, Enum.Font.GothamSemibold)
    label(card, description or "Local interface preference",
        UDim2.new(1, -76, 0, 20), UDim2.fromOffset(9, 29),
        9, Theme.Muted, Enum.Font.Gotham)

    local button = makeButton(card, "OFF",
        UDim2.fromOffset(48, 25), UDim2.new(1, -57, 0.5, -12))
    State.toggles[key] = State.toggles[key] == true

    local function refresh()
        local enabled = State.toggles[key]
        button.Text = enabled and "ON" or "OFF"
        button.BackgroundColor3 = enabled and Theme.Silver or Theme.Border
        button.TextColor3 = enabled and Theme.DarkText or Theme.White
    end
    refresh()

    button.Activated:Connect(function()
        State.toggles[key] = not State.toggles[key]
        refresh()
    end)
end

local function addActionButton(text, callback)
    local button = makeButton(page, text, UDim2.new(1, 0, 0, 37))
    button.Activated:Connect(function()
        if callback then
            local ok, err = pcall(callback)
            if not ok then
                warn("[SHADOW AURORA] UI action failed:", err)
            end
        end
    end)
    return button
end

local function addInput(titleText, placeholder, initialValue, onChanged)
    local wrapper = create("Frame", {
        Size = UDim2.new(1, 0, 0, 62),
        BackgroundColor3 = Theme.Card,
        BorderSizePixel = 0
    }, page)
    corner(wrapper, 7)

    label(wrapper, titleText, UDim2.new(1, -14, 0, 20),
        UDim2.fromOffset(8, 3), 10, Theme.White, Enum.Font.GothamSemibold)

    local box = create("TextBox", {
        Size = UDim2.new(1, -16, 0, 28),
        Position = UDim2.fromOffset(8, 28),
        BackgroundColor3 = Theme.Panel,
        BorderSizePixel = 0,
        Text = tostring(initialValue or ""),
        PlaceholderText = placeholder or "",
        PlaceholderColor3 = Theme.Muted,
        TextColor3 = Theme.White,
        TextSize = 10,
        Font = Enum.Font.Gotham,
        ClearTextOnFocus = false
    }, wrapper)
    corner(box, 5)

    box.FocusLost:Connect(function()
        if onChanged then
            onChanged(box.Text)
        end
    end)
    return box
end

local function addChoice(titleText, choices, initial, onSelected)
    local wrapper = create("Frame", {
        Size = UDim2.new(1, 0, 0, 58),
        BackgroundColor3 = Theme.Card,
        BorderSizePixel = 0
    }, page)
    corner(wrapper, 7)

    label(wrapper, titleText, UDim2.new(0.48, 0, 1, 0),
        UDim2.fromOffset(9, 0), 10, Theme.White, Enum.Font.GothamSemibold)

    local selected = initial or choices[1]
    local button = makeButton(wrapper, tostring(selected),
        UDim2.new(0.48, -8, 0, 30), UDim2.new(0.52, 0, 0.5, -15))

    button.Activated:Connect(function()
        local index = table.find(choices, selected) or 0
        index = (index % #choices) + 1
        selected = choices[index]
        button.Text = tostring(selected)
        if onSelected then onSelected(selected) end
    end)
    return wrapper
end

local function addMeter(titleText, value, target)
    local card = create("Frame", {
        Size = UDim2.new(1, 0, 0, 58),
        BackgroundColor3 = Theme.Card,
        BorderSizePixel = 0
    }, page)
    corner(card, 7)
    label(card, titleText .. ": " .. tostring(value) .. " / " .. tostring(target),
        UDim2.new(1, -16, 0, 20), UDim2.fromOffset(9, 4),
        10, Theme.White, Enum.Font.GothamSemibold)

    local bar = create("Frame", {
        Position = UDim2.fromOffset(9, 32),
        Size = UDim2.new(1, -18, 0, 9),
        BackgroundColor3 = Theme.Border,
        BorderSizePixel = 0
    }, card)
    corner(bar, 5)

    local ratio = target > 0 and math.clamp(value / target, 0, 1) or 0
    local fill = create("Frame", {
        Size = UDim2.new(ratio, 0, 1, 0),
        BackgroundColor3 = Theme.Silver,
        BorderSizePixel = 0
    }, bar)
    corner(fill, 5)
end

local categories = {
    Home = {"Overview"},
    Fishing = {"Auto Fish", "Fish AI", "Casting", "Shaking", "Reeling", "Stat Modifier", "Equip"},
    Stats = {"Player Stats", "XP Tracker", "Fishing Records"},
    Economy = {"Money Manager", "Sell Calculator", "Inventory"},
    Shops = {"Rod Catalog", "Equipment", "Items"},
    Collect = {"Bestiary", "Rare Fish", "Collections"},
    Rewards = {"Daily", "Codes", "Rewards"},
    ["Rods & Quests"] = {"Rod Database", "Quest Database", "Progression"}
}

local categoryOrder = {
    "Home", "Fishing", "Stats", "Webhooks",
    "Economy", "Shops", "Collect", "Rewards",
    "Rods & Quests"
}

local function buildPage(category, tab)
    clearPage()
    State.currentCategory = category
    local tabs = categories[category] or {"Overview"}
    State.currentTab = tab or tabs[1]

    for _, tabName in ipairs(tabs) do
        local tabButton = makeButton(
            tabsFrame, tabName, UDim2.fromOffset(94, 30)
        )
        if tabName == State.currentTab then
            tabButton.BackgroundColor3 = Theme.Silver
            tabButton.TextColor3 = Theme.DarkText
        end
        tabButton.Activated:Connect(function()
            buildPage(category, tabName)
        end)
    end

    addSection(category .. "  /  " .. State.currentTab)

    if category == "Home" then
        addInfo("Welcome to SHADOW AURORA",
            "Blackout Edition • Mobile interface prototype")
        addInfo("Runtime", "Local interface only; no Fisch game actions connected.")
        addInfo("Safety", "No remote loaders, credential access or anti-cheat bypass.")
        addInfo("Navigation", "Use the left menu and the top tabs.")
        addActionButton("Minimize hub", minimizeHub)

    elseif category == "Fishing" then
        if State.currentTab == "Auto Fish" then
            addInfo("Fishing Assistant",
                "Controls below are local UI preferences, not an auto-fishing exploit.")
            addToggle("fish_assistant", "Fishing assistant panel", "Show your own fishing checklist.")
            addToggle("catch_log", "Catch log", "Enable local catch-note tracking.")
            addToggle("session_timer", "Session timer", "Track time spent playing.")
        elseif State.currentTab == "Fish AI" then
            addInfo("Fish AI reference", "Use this page to record observations and preferred strategies.")
            addToggle("fish_notes", "Observation notes", "Local preference only.")
            addToggle("rare_alert_notes", "Rare catch reminder", "Reminder preference only.")
        elseif State.currentTab == "Casting" then
            addInfo("Casting guide", "A reference checklist; does not cast or send game inputs.")
            addToggle("casting_checklist", "Show casting checklist", "Keep a local checklist visible.")
        elseif State.currentTab == "Shaking" then
            addInfo("Shaking guide", "Manual gameplay reference only.")
            addToggle("shake_checklist", "Shaking checklist", "Local display preference.")
        elseif State.currentTab == "Reeling" then
            addInfo("Reeling assistant", "No automated reel timing or input simulation is included.")
            addToggle("reel_notes", "Reel timing notes", "Track observations manually.")
            addToggle("reel_reminder", "Reel reminder", "Local reminder preference.")
        elseif State.currentTab == "Stat Modifier" then
            addInfo("Stat reference", "Read-only notes; no player stat modification.")
            addToggle("stat_reference", "Show stat reference", "Local display preference.")
        elseif State.currentTab == "Equip" then
            addInfo("Equipment notes", "Record your preferred rod and equipment.")
            addInput("Preferred rod", "Enter rod name", State.selectedRod, function(value)
                State.selectedRod = value
            end)
        end

    elseif category == "Stats" then
        if State.currentTab == "Player Stats" then
            addInfo("Player statistics", "This prototype does not read private or game-server values.")
            addInput("Current XP", "Enter your current XP", State.xp, function(value)
                State.xp = math.max(0, tonumber(value) or 0)
            end)
        elseif State.currentTab == "XP Tracker" then
            addInput("Current XP", "Example: 12000", State.xp, function(value)
                State.xp = math.max(0, tonumber(value) or 0)
                buildPage("Stats", "XP Tracker")
            end)
            addInput("Target XP", "Example: 20000", State.targetXP, function(value)
                State.targetXP = math.max(0, tonumber(value) or 0)
                buildPage("Stats", "XP Tracker")
            end)
            addMeter("XP progress", State.xp, State.targetXP)
        else
            addInfo("Fishing records", "Use manual notes to record catches and milestones.")
            addToggle("record_notes", "Record notes", "Local preference only.")
        end

    elseif category == "Economy" then
        if State.currentTab == "Money Manager" then
            addInput("Current money (C$)", "Enter current balance", State.money, function(value)
                State.money = math.max(0, tonumber(value) or 0)
                buildPage("Economy", "Money Manager")
            end)
            addInput("Target money (C$)", "Enter target balance", State.targetMoney, function(value)
                State.targetMoney = math.max(0, tonumber(value) or 0)
                buildPage("Economy", "Money Manager")
            end)
            addMeter("Money progress", State.money, State.targetMoney)
            addInfo("Remaining", "C$ " .. tostring(math.max(0, State.targetMoney - State.money)))
        elseif State.currentTab == "Sell Calculator" then
            addInfo("Sell calculator", "Estimate a sale total using values you enter.")
            local prices = {}
            addInput("Item value (C$)", "Example: 1250", "", function(value)
                prices.item = math.max(0, tonumber(value) or 0)
            end)
            addInput("Quantity", "Example: 4", "", function(value)
                prices.quantity = math.max(0, tonumber(value) or 0)
            end)
            addActionButton("Calculate estimate", function()
                local total = (prices.item or 0) * (prices.quantity or 0)
                addInfo("Estimated total", "C$ " .. tostring(total))
            end)
        else
            addInfo("Inventory notes", "Manual inventory planner; no inventory scraping.")
            addToggle("inventory_notes", "Inventory checklist", "Local preference only.")
        end

    elseif category == "Shops" then
        addInfo(State.currentTab, "Reference and personal planning only.")
        addInput("Search item or rod", "Type a name to note", "", function(value)
            State.notes.shopSearch = value
        end)
        addInfo("Catalog status", "Game catalog data must be verified in-game.")

    elseif category == "Collect" then
        if State.currentTab == "Rare Fish" then
            addInfo("Rare fish tracker", "Manual checklist; no ESP or player/world scanning.")
            addInput("Fish name", "Enter a fish name", "", function(value)
                State.notes.rareFish = value
            end)
            addToggle("rare_checklist", "Rare fish checklist", "Local tracking preference.")
        elseif State.currentTab == "Bestiary" then
            addInfo("Bestiary planner", "Record your own collection progress.")
            addInput("Fish to track", "Enter fish name", "", function(value)
                State.notes.bestiary = value
            end)
        else
            addInfo("Collections", "Manual collection notes.")
            addToggle("collection_notes", "Collection reminders", "Local preference only.")
        end

    elseif category == "Rewards" then
        addInfo(State.currentTab, "Manual reward and code checklist.")
        addToggle("reward_reminders", "Reward reminders", "Local preference only.")
        addInfo("Security", "Never paste account passwords or session cookies into scripts.")

    elseif category == "Rods & Quests" then
        if State.currentTab == "Rod Database" then
            addInfo("Rod database", "Add and verify rod details manually; availability changes.")
            addInput("Rod name", "Enter target rod", State.selectedRod, function(value)
                State.selectedRod = value
            end)
            addInfo("Selected rod", State.selectedRod)
        elseif State.currentTab == "Quest Database" then
            addInfo("Quest planner", "Record prerequisites and dependencies.")
            addInput("Quest name", "Enter quest name", "", function(value)
                State.notes.quest = value
            end)
            addInput("Required fish / item", "Enter requirement", "", function(value)
                State.notes.requirement = value
            end)
            addToggle("quest_checklist", "Quest checklist", "Local tracking preference.")
        else
            addInfo("Progression planner", "This is intentionally the final section.")
            addInfo("Step 1", "Choose a target rod.")
            addInfo("Step 2", "Verify current availability and requirements in-game.")
            addInfo("Step 3", "Record prerequisite rods, fish, items and level.")
            addInfo("Step 4", "Set a money and XP target in the Economy and Stats pages.")
            addInfo("Step 5", "Complete objectives manually and update your checklist.")
        end

    elseif category == "Webhooks" then
        addInfo("Webhooks unavailable", "No webhook or external data transmission is included.")
    end
end

-- Sidebar category buttons.
for index, category in ipairs(categoryOrder) do
    local button = makeButton(
        sidebar, category,
        UDim2.new(1, 0, 0, 34)
    )
    button.LayoutOrder = index
    button.TextSize = 10
    button.Activated:Connect(function()
        buildPage(category)
    end)
end

-- Footer telemetry is deliberately local and minimal.
local frameCounter = 0
local elapsed = 0
local fps = 0
RunService.RenderStepped:Connect(function(dt)
    if State.destroyed then return end
    frameCounter += 1
    elapsed += dt
    if elapsed >= 1 then
        fps = frameCounter
        frameCounter = 0
        elapsed = 0
        footer.Text = "SHADOW AURORA  •  FPS " .. tostring(fps) .. "  •  LOCAL UI"
    end
end)

buildPage("Home")

print("[SHADOW AURORA] Blackout interface loaded.")
print("[SHADOW AURORA] UI and local planners only; gameplay automation is not included.")
