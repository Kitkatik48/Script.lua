local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

local CONFIG_FILE = "evade_hub_config.json"
local config = {}

local HiddenStorage = game:GetService("ReplicatedStorage"):FindFirstChild("HiddenPlayersStorage")
if not HiddenStorage then
    HiddenStorage = Instance.new("Folder")
    HiddenStorage.Name = "HiddenPlayersStorage"
    HiddenStorage.Parent = game:GetService("ReplicatedStorage")
end

local menuCollapsed = false
local playersHidden = false
local exceptionsEnabled = false
local skyboxEnabled = false
local fovEnabled = false
local mouseUnlocked = false
local fpsEnabled = false
local fovValue = 70
local excludedPlayers = {}
local fovConnection = nil
local fpsConnection = nil

local TEXTURE_IDS = {
    Bk = "rbxassetid://339404245",
    Dn = "rbxassetid://339404111",
    Ft = "rbxassetid://339404021",
    Lf = "rbxassetid://339403889",
    Rt = "rbxassetid://339403759",
    Up = "rbxassetid://339403565"
}

local function hideCharacter(character)
    if character and character:IsDescendantOf(workspace) then
        character.Parent = HiddenStorage
    end
end

local function restoreCharacter(character)
    if character and character:IsDescendantOf(HiddenStorage) then
        character.Parent = workspace
    end
end

local function updateVisibility()
    if not playersHidden then
        for _, char in ipairs(HiddenStorage:GetChildren()) do
            restoreCharacter(char)
        end
        return
    end

    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and player.Character then
            if exceptionsEnabled and excludedPlayers[player.Name] then
                restoreCharacter(player.Character)
            else
                hideCharacter(player.Character)
            end
        end
    end
end

local function hijackSky(sky)
    if not sky or not sky:IsA("Sky") then return end
    sky.SkyboxBk = TEXTURE_IDS.Bk
    sky.SkyboxDn = TEXTURE_IDS.Dn
    sky.SkyboxFt = TEXTURE_IDS.Ft
    sky.SkyboxLf = TEXTURE_IDS.Lf
    sky.SkyboxRt = TEXTURE_IDS.Rt
    sky.SkyboxUp = TEXTURE_IDS.Up
end

local function updateSkyboxState()
    if skyboxEnabled then
        for _, child in ipairs(Lighting:GetChildren()) do
            hijackSky(child)
        end
    end
end
if PlayerGui:FindFirstChild("EvadeHubGui") then
    PlayerGui.EvadeHubGui:Destroy()
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "EvadeHubGui"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = PlayerGui
local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.new(0, 420, 0, 180) 
MainFrame.Position = UDim2.new(0, 20, 0.3, 0)
MainFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
MainFrame.BackgroundTransparency = 0.65 
MainFrame.BorderSizePixel = 0
MainFrame.ClipsDescendants = true
MainFrame.Active = true
MainFrame.Parent = ScreenGui

local MainCorner = Instance.new("UICorner")
MainCorner.CornerRadius = UDim.new(0, 12)
MainCorner.Parent = MainFrame

local MainStroke = Instance.new("UIStroke")
MainStroke.Thickness = 2
MainStroke.Color = Color3.fromRGB(255, 255, 255)
MainStroke.Transparency = 0.5
MainStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
MainStroke.Parent = MainFrame

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -90, 0, 40)
Title.Position = UDim2.new(0, 18, 0, 0)
Title.BackgroundTransparency = 1
Title.Text = "EVADE HUB"
Title.TextColor3 = Color3.fromRGB(255, 255, 255)
Title.TextSize = 16
Title.Font = Enum.Font.SourceSansBold
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Active = true
Title.Parent = MainFrame

local FpsDisplay = Instance.new("TextLabel")
FpsDisplay.Name = "FpsDisplay"
FpsDisplay.Size = UDim2.new(0, 80, 0, 20)
FpsDisplay.Position = UDim2.new(1, -155, 0, 10)
FpsDisplay.BackgroundTransparency = 1
FpsDisplay.Text = ""
FpsDisplay.TextColor3 = Color3.fromRGB(255, 255, 255)
FpsDisplay.TextSize = 14
FpsDisplay.Font = Enum.Font.SourceSansBold
FpsDisplay.TextXAlignment = Enum.TextXAlignment.Right
FpsDisplay.Visible = false
FpsDisplay.Parent = MainFrame

local SidebarFrame = Instance.new("Frame")
SidebarFrame.Name = "SidebarFrame"
SidebarFrame.Size = UDim2.new(0, 120, 1, -40)
SidebarFrame.Position = UDim2.new(0, 0, 0, 40)
SidebarFrame.BackgroundTransparency = 1
SidebarFrame.Parent = MainFrame

local SidebarList = Instance.new("UIListLayout")
SidebarList.SortOrder = Enum.SortOrder.LayoutOrder
SidebarList.Padding = UDim.new(0, 6)
SidebarList.Parent = SidebarFrame

local SidebarPadding = Instance.new("UIPadding")
SidebarPadding.PaddingLeft = UDim.new(0, 10)
SidebarPadding.PaddingTop = UDim.new(0, 8)
SidebarPadding.Parent = SidebarFrame

local tabsList = {}
local pagesList = {}

local function createTabButton(name, layoutOrder)
    local TabBtn = Instance.new("TextButton")
    TabBtn.Size = UDim2.new(1, -6, 0, 32)
    TabBtn.BackgroundColor3 = Color3.fromRGB(80, 80, 80)
    TabBtn.BackgroundTransparency = 1
    TabBtn.Text = ""
    TabBtn.LayoutOrder = layoutOrder
    TabBtn.Parent = SidebarFrame

    Instance.new("UICorner", TabBtn).CornerRadius = UDim.new(0, 5)

    local Label = Instance.new("TextLabel")
    Label.Size = UDim2.new(1, -10, 1, 0)
    Label.Position = UDim2.new(0, 10, 0, 0)
    Label.BackgroundTransparency = 1
    Label.Text = name
    Label.TextColor3 = Color3.fromRGB(255, 255, 255)
    Label.TextSize = 15
    Label.Font = Enum.Font.SourceSansBold
    Label.TextXAlignment = Enum.TextXAlignment.Left
    Label.Parent = TabBtn

    table.insert(tabsList, TabBtn)
    return TabBtn
end

local ToggleMenuBtn = Instance.new("TextButton")
ToggleMenuBtn.Size = UDim2.new(0, 28, 0, 28)
ToggleMenuBtn.AnchorPoint = Vector2.new(1, 0)
ToggleMenuBtn.Position = UDim2.new(1, -45, 0, 6)
ToggleMenuBtn.BackgroundTransparency = 1
ToggleMenuBtn.Text = "-"
ToggleMenuBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
ToggleMenuBtn.TextSize = 20
ToggleMenuBtn.Font = Enum.Font.SourceSansBold
ToggleMenuBtn.ZIndex = 100
ToggleMenuBtn.Active = true
ToggleMenuBtn.Parent = MainFrame

local CloseMenuBtn = Instance.new("TextButton")
CloseMenuBtn.Size = UDim2.new(0, 28, 0, 28)
CloseMenuBtn.AnchorPoint = Vector2.new(1, 0)
CloseMenuBtn.Position = UDim2.new(1, -10, 0, 6)
CloseMenuBtn.BackgroundTransparency = 1
CloseMenuBtn.Text = "X"
CloseMenuBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
CloseMenuBtn.TextSize = 15
CloseMenuBtn.Font = Enum.Font.SourceSansBold
CloseMenuBtn.ZIndex = 100
CloseMenuBtn.Active = true
CloseMenuBtn.Parent = MainFrame

local ContentFrame = Instance.new("Frame")
ContentFrame.Name = "ContentFrame"
ContentFrame.Size = UDim2.new(1, -130, 1, -40)
ContentFrame.Position = UDim2.new(0, 130, 0, 40)
ContentFrame.BackgroundTransparency = 1
ContentFrame.Parent = MainFrame

local PagePlayers = Instance.new("Frame")
PagePlayers.Name = "PagePlayers"
PagePlayers.Size = UDim2.new(1, 0, 1, 0)
PagePlayers.BackgroundTransparency = 1
PagePlayers.Visible = true
PagePlayers.Parent = ContentFrame

local PagePlayersList = Instance.new("UIListLayout")
PagePlayersList.SortOrder = Enum.SortOrder.LayoutOrder
PagePlayersList.Padding = UDim.new(0, 12)
PagePlayersList.Parent = PagePlayers

local PagePlayersPadding = Instance.new("UIPadding")
PagePlayersPadding.PaddingLeft, PagePlayersPadding.PaddingRight, PagePlayersPadding.PaddingTop = UDim.new(0, 5), UDim.new(0, 18), UDim.new(0, 8)
PagePlayersPadding.Parent = PagePlayers

local PageVisualContainer = Instance.new("ScrollingFrame")
PageVisualContainer.Name = "PageVisualContainer"
PageVisualContainer.Size = UDim2.new(1, 0, 1, 0)
PageVisualContainer.BackgroundTransparency = 1
PageVisualContainer.BorderSizePixel = 0
PageVisualContainer.ScrollBarThickness = 4
PageVisualContainer.ScrollBarImageColor3 = Color3.fromRGB(255, 255, 255)
PageVisualContainer.CanvasSize = UDim2.new(0, 0, 0, 180)
PageVisualContainer.Visible = false
PageVisualContainer.Parent = ContentFrame

local PageVisual = Instance.new("Frame")
PageVisual.Name = "PageVisual"
PageVisual.Size = UDim2.new(1, 0, 1, 0)
PageVisual.BackgroundTransparency = 1
PageVisual.Parent = PageVisualContainer

local PageVisualList = Instance.new("UIListLayout")
PageVisualList.SortOrder = Enum.SortOrder.LayoutOrder
PageVisualList.Padding = UDim.new(0, 12)
PageVisualList.Parent = PageVisual

local PageVisualPadding = Instance.new("UIPadding")
PageVisualPadding.PaddingLeft, PageVisualPadding.PaddingRight, PageVisualPadding.PaddingTop = UDim.new(0, 5), UDim.new(0, 18), UDim.new(0, 8)
PageVisualPadding.Parent = PageVisual
local PageBinds = Instance.new("Frame")
PageBinds.Name = "PageBinds"
PageBinds.Size = UDim2.new(1, 0, 1, 0)
PageBinds.BackgroundTransparency = 1
PageBinds.Visible = false
PageBinds.Parent = ContentFrame

local PageBindsList = Instance.new("UIListLayout")
PageBindsList.SortOrder = Enum.SortOrder.LayoutOrder
PageBindsList.Padding = UDim.new(0, 12)
PageBindsList.Parent = PageBinds

local PageBindsPadding = Instance.new("UIPadding")
PageBindsPadding.PaddingLeft, PageBindsPadding.PaddingRight, PageBindsPadding.PaddingTop = UDim.new(0, 5), UDim.new(0, 18), UDim.new(0, 8)
PageBindsPadding.Parent = PageBinds

pagesList["Tab1"] = PagePlayers
pagesList["Tab2"] = PageVisualContainer
pagesList["Tab3"] = PageBinds

local function createToggle(parent, text, layoutOrder)
    local Frame = Instance.new("Frame")
    Frame.Size = UDim2.new(1, 0, 0, 34)
    Frame.BackgroundTransparency = 1
    Frame.LayoutOrder = layoutOrder
    Frame.Parent = parent

    local Label = Instance.new("TextLabel")
    Label.Size = UDim2.new(1, -60, 1, 0)
    Label.BackgroundTransparency = 1
    Label.Text = text
    Label.TextColor3 = Color3.fromRGB(255, 255, 255)
    Label.TextSize = 16
    Label.Font = Enum.Font.SourceSansBold
    Label.TextXAlignment = Enum.TextXAlignment.Left
    Label.Parent = Frame

    local SwitchBG = Instance.new("TextButton")
    SwitchBG.Size = UDim2.new(0, 50, 0, 24)
    SwitchBG.Position = UDim2.new(1, -50, 0.5, -12)
    SwitchBG.BackgroundColor3 = Color3.fromRGB(80, 80, 80)
    SwitchBG.BackgroundTransparency = 0.3
    SwitchBG.Text = ""
    SwitchBG.Parent = Frame

    Instance.new("UICorner", SwitchBG).CornerRadius = UDim.new(1, 0)

    local Circle = Instance.new("Frame")
    Circle.Size = UDim2.new(0, 18, 0, 18)
    Circle.Position = UDim2.new(0, 3, 0.5, -9)
    Circle.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    Circle.BorderSizePixel = 0
    Circle.Parent = SwitchBG

    Instance.new("UICorner", Circle).CornerRadius = UDim.new(1, 0)

    local function setStatus(state)
        local targetPos = state and UDim2.new(1, -21, 0.5, -9) or UDim2.new(0, 3, 0.5, -9)
        local targetColor = state and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(80, 80, 80)
        local targetTransparency = state and 0 or 0.3
        TweenService:Create(Circle, TweenInfo.new(0.2), {Position = targetPos}):Play()
        TweenService:Create(SwitchBG, TweenInfo.new(0.2), {BackgroundColor3 = targetColor, BackgroundTransparency = targetTransparency}):Play()
    end

    return SwitchBG, setStatus, Frame
end
local ToggleHideBtn, setHideStatus = createToggle(PagePlayers, "Скрыть игроков", 1)
local ToggleExceptBtn, setExceptStatus = createToggle(PagePlayers, "Исключения", 2)
local ToggleSkyboxBtn, setSkyboxStatus = createToggle(PageVisual, "Сменить Скайбокс", 1)

local FovContainer = Instance.new("Frame")
FovContainer.Name = "FovContainer"
FovContainer.Size = UDim2.new(1, 0, 0, 34)
FovContainer.BackgroundTransparency = 1
FovContainer.ClipsDescendants = true
FovContainer.LayoutOrder = 2
FovContainer.Parent = PageVisual

local ToggleFovBtn, setFovStatus, FovToggleFrame = createToggle(FovContainer, "FOV кастомный", 1)
FovToggleFrame.Position = UDim2.new(0, 0, 0, 0)

local SliderFrame = Instance.new("Frame")
SliderFrame.Size = UDim2.new(1, 0, 0, 34)
SliderFrame.Position = UDim2.new(0, 0, 0, 34)
SliderFrame.BackgroundTransparency = 1
SliderFrame.Parent = FovContainer

local SliderLabel = Instance.new("TextLabel")
SliderLabel.Size = UDim2.new(0, 65, 1, 0)
SliderLabel.BackgroundTransparency = 1
SliderLabel.Text = "Значение"
SliderLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
SliderLabel.TextSize = 14
SliderLabel.Font = Enum.Font.SourceSansBold
SliderLabel.TextXAlignment = Enum.TextXAlignment.Left
SliderLabel.Parent = SliderFrame

local SliderBG = Instance.new("TextButton")
SliderBG.Size = UDim2.new(1, -125, 0, 6)
SliderBG.Position = UDim2.new(0, 75, 0.5, -3)
SliderBG.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
SliderBG.Text = ""
SliderBG.Parent = SliderFrame

Instance.new("UICorner", SliderBG).CornerRadius = UDim.new(1, 0)

local Fill = Instance.new("Frame")
Fill.Size = UDim2.new((fovValue - 30) / (120 - 30), 0, 1, 0)
Fill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
Fill.BorderSizePixel = 0
Fill.Parent = SliderBG

Instance.new("UICorner", Fill).CornerRadius = UDim.new(1, 0)

local ValueLabel = Instance.new("TextLabel")
ValueLabel.Size = UDim2.new(0, 45, 1, 0)
ValueLabel.Position = UDim2.new(1, -45, 0, 0)
ValueLabel.BackgroundTransparency = 1
ValueLabel.Text = tostring(fovValue)
ValueLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
ValueLabel.TextSize = 14
ValueLabel.Font = Enum.Font.SourceSansBold
ValueLabel.TextXAlignment = Enum.TextXAlignment.Right
ValueLabel.Parent = SliderFrame

local snapBtn = Instance.new("Frame")
snapBtn.Size = UDim2.new(0, 14, 0, 14)
snapBtn.AnchorPoint = Vector2.new(0.5, 0.5)
snapBtn.Position = UDim2.new((fovValue - 30) / (120 - 30), 0, 0.5, 0)
snapBtn.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
snapBtn.Parent = SliderBG

Instance.new("UICorner", snapBtn).CornerRadius = UDim.new(1, 0)

local isSliding = false
local function updateSliderValue(inputPos)
    local relativeX = math.clamp((inputPos.X - SliderBG.AbsolutePosition.X) / SliderBG.AbsoluteSize.X, 0, 1)
    fovValue = math.floor(30 + (relativeX * (120 - 30)))
    ValueLabel.Text = tostring(fovValue)
    Fill.Size = UDim2.new(relativeX, 0, 1, 0)
    snapBtn.Position = UDim2.new(relativeX, 0, 0.5, 0)
    
    local Camera = workspace.CurrentCamera
    if fovEnabled and Camera then
        Camera.FieldOfView = fovValue
    end
end

SliderBG.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        isSliding = true
        updateSliderValue(input.Position)
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if isSliding and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        updateSliderValue(input.Position)
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        isSliding = false
    end
end)

local ToggleFpsBtn, setFpsStatus = createToggle(PageVisual, "Счетчик FPS", 3)

local DropdownFrame = Instance.new("Frame")
DropdownFrame.Name = "DropdownFrame"
DropdownFrame.Size = UDim2.new(1, -145, 0, 0)
DropdownFrame.Position = UDim2.new(0, 135, 0, 165) 
DropdownFrame.BackgroundTransparency = 1
DropdownFrame.ClipsDescendants = true
DropdownFrame.Parent = MainFrame

local DropdownBG = Instance.new("ScrollingFrame")
DropdownBG.Size = UDim2.new(1, 0, 0, 120)
DropdownBG.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
DropdownBG.BackgroundTransparency = 0.4
DropdownBG.BorderSizePixel = 0
DropdownBG.ScrollBarThickness = 5
DropdownBG.CanvasSize = UDim2.new(0, 0, 0, 0)
DropdownBG.Parent = DropdownFrame

Instance.new("UICorner", DropdownBG).CornerRadius = UDim.new(0, 6)

local DropdownList = Instance.new("UIListLayout")
DropdownList.SortOrder = Enum.SortOrder.Name
DropdownList.Parent = DropdownBG
local function refreshPlayerList()
    for _, child in ipairs(DropdownBG:GetChildren()) do
        if child:IsA("TextButton") then child:Destroy() end
    end
    local count = 0
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            count = count + 1
            local PBtn = Instance.new("TextButton")
            PBtn.Size = UDim2.new(1, 0, 0, 28)
            PBtn.BackgroundTransparency = 1
            PBtn.Text = "  " .. player.DisplayName .. " (@" .. player.Name .. ")"
            PBtn.TextColor3 = excludedPlayers[player.Name] and Color3.fromRGB(0, 255, 120) or Color3.fromRGB(255, 255, 255)
            PBtn.TextSize = 14
            PBtn.Font = Enum.Font.SourceSansBold
            PBtn.TextXAlignment = Enum.TextXAlignment.Left
            PBtn.Parent = DropdownBG
            
            PBtn.MouseButton1Click:Connect(function()
                excludedPlayers[player.Name] = not excludedPlayers[player.Name]
                PBtn.TextColor3 = excludedPlayers[player.Name] and Color3.fromRGB(0, 255, 120) or Color3.fromRGB(255, 255, 255)
                updateVisibility()
            end)
        end
    end
    DropdownBG.CanvasSize = UDim2.new(0, 0, 0, count * 28)
end

local function toggleDropdown(show)
    local targetHeight = show and 120 or 0
    local targetMainHeight = show and 300 or 180
    if show then refreshPlayerList() end
    TweenService:Create(DropdownFrame, TweenInfo.new(0.2), {Size = UDim2.new(1, -145, 0, targetHeight)}):Play()
    if not menuCollapsed then
        TweenService:Create(MainFrame, TweenInfo.new(0.2), {Size = UDim2.new(0, 420, 0, targetMainHeight)}):Play()
    end
end

local function selectTab(activeBtn, pageKey)
    for _, btn in ipairs(tabsList) do
        if btn == activeBtn then
            TweenService:Create(btn, TweenInfo.new(0.2), {BackgroundTransparency = 0.5}):Play()
        else
            TweenService:Create(btn, TweenInfo.new(0.2), {BackgroundTransparency = 1}):Play()
        end
    end
    
    for key, page in pairs(pagesList) do
        if key == pageKey then
            page.Visible = true
        else
            page.Visible = false
        end
    end

    if not menuCollapsed then
        if pageKey == "Tab1" and exceptionsEnabled then
            toggleDropdown(true)
        else
            toggleDropdown(false)
        end
    end
end

local Tab1 = createTabButton("Игроки", 1)
local Tab2 = createTabButton("Визуал", 2)
local Tab3 = createTabButton("Бинды", 3)

selectTab(Tab1, "Tab1")
Tab1.MouseButton1Click:Connect(function() selectTab(Tab1, "Tab1") end)
Tab2.MouseButton1Click:Connect(function() selectTab(Tab2, "Tab2") end)
Tab3.MouseButton1Click:Connect(function() selectTab(Tab3, "Tab3") end)

ToggleHideBtn.MouseButton1Click:Connect(function()
    playersHidden = not playersHidden
    setHideStatus(playersHidden)
    updateVisibility()
end)

ToggleSkyboxBtn.MouseButton1Click:Connect(function()
    skyboxEnabled = not skyboxEnabled
    setSkyboxStatus(skyboxEnabled)
    updateSkyboxState()
end)

ToggleFovBtn.MouseButton1Click:Connect(function()
    fovEnabled = not fovEnabled
    setFovStatus(fovEnabled)
    local targetHeight = fovEnabled and 68 or 34
    TweenService:Create(FovContainer, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = UDim2.new(1, 0, 0, targetHeight)}):Play()
    
    local Camera = workspace.CurrentCamera
    if not fovEnabled then
        if fovConnection then fovConnection:Disconnect() fovConnection = nil end
        if Camera then Camera.FieldOfView = 70 end
    else
        if Camera then
            Camera.FieldOfView = fovValue
            if fovConnection then fovConnection:Disconnect() end
            fovConnection = Camera:GetPropertyChangedSignal("FieldOfView"):Connect(function()
                if fovEnabled and Camera and Camera.FieldOfView ~= fovValue then 
                    Camera.FieldOfView = fovValue 
                end
            end)
        end
    end
end)

ToggleFpsBtn.MouseButton1Click:Connect(function()
    fpsEnabled = not fpsEnabled
    setFpsStatus(fpsEnabled)
    FpsDisplay.Visible = fpsEnabled
    
    if not fpsEnabled then
        if fpsConnection then fpsConnection:Disconnect() fpsConnection = nil end
    else
        if fpsConnection then fpsConnection:Disconnect() end
        fpsConnection = RunService.RenderStepped:Connect(function(deltaTime)
            FpsDisplay.Text = "FPS: " .. math.floor(1 / deltaTime)
        end)
    end
end)

Lighting.ChildAdded:Connect(function(child)
    if skyboxEnabled and child:IsA("Sky") then
        task.wait(0.2)
        hijackSky(child)
    end
end)

task.spawn(function()
    while true do
        task.wait(0.4)
        if playersHidden then
            updateVisibility()
        end
        if skyboxEnabled then
            updateSkyboxState()
        end
    end
end)

ToggleExceptBtn.MouseButton1Click:Connect(function()
    exceptionsEnabled = not exceptionsEnabled
    setExceptStatus(exceptionsEnabled)
    toggleDropdown(exceptionsEnabled)
    updateVisibility()
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if input.KeyCode == Enum.KeyCode.RightAlt then
        mouseUnlocked = not mouseUnlocked
        if mouseUnlocked then
            UserInputService.MouseBehavior = Enum.MouseBehavior.Default
        else
            UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
        end
    end
end)

local dragging, dragInput, dragStart, startPos
Title.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = MainFrame.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then dragging = false end
        end)
    end
end)
Title.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then dragInput = input end
end)
UserInputService.InputChanged:Connect(function(input)
    if input == dragInput and dragging then
        local delta = input.Position - dragStart
        MainFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end)

local_ToggleMenuBtn_Click = ToggleMenuBtn.MouseButton1Click:Connect(function()
    menuCollapsed = not menuCollapsed
    local currentTarget = exceptionsEnabled and PagePlayers.Visible and 300 or 180
    local targetHeight = menuCollapsed and 40 or currentTarget
    ToggleMenuBtn.Text = menuCollapsed and "+" or "-"
    TweenService:Create(MainFrame, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = UDim2.new(0, 420, 0, targetHeight)}):Play()
    ContentFrame.Visible = not menuCollapsed
    SidebarFrame.Visible = not menuCollapsed
    if DropdownFrame then 
        DropdownFrame.Visible = not menuCollapsed and exceptionsEnabled and PagePlayers.Visible 
    end
end)

CloseMenuBtn.MouseButton1Click:Connect(function()
    playersHidden = false
    skyboxEnabled = false
    fovEnabled = false
    fpsEnabled = false
    if fovConnection then fovConnection:Disconnect() fovConnection = nil end
    if fpsConnection then fpsConnection:Disconnect() fpsConnection = nil end
    local Camera = workspace.CurrentCamera
    if Camera then Camera.FieldOfView = 70 end
    updateVisibility()
    ContentFrame.Visible = false
    SidebarFrame.Visible = false
    local closeTween = TweenService:Create(MainFrame, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Size = UDim2.new(0, 420, 0, 0)})
    closeTween:Play()
    closeTween.Completed:Connect(function()
        if HiddenStorage then
            HiddenStorage:Destroy()
        end
        ScreenGui:Destroy()
    end)
end)
