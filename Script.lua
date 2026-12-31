local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local VirtualInputManager = game:GetService("VirtualInputManager")

local HiddenStorage = game:GetService("ReplicatedStorage"):FindFirstChild("HiddenPlayersStorage")
if not HiddenStorage then
    HiddenStorage = Instance.new("Folder")
    HiddenStorage.Name = "HiddenPlayersStorage"
    HiddenStorage.Parent = game:GetService("ReplicatedStorage")
end

local menuCollapsed = false
local playersHidden = false
local exceptionsEnabled = false
local fovEnabled = false
local mouseUnlocked = false
local fpsEnabled = false
local fovValue = 70
local excludedPlayers = {}
local fovConnection = nil
local fpsConnection = nil

-- Скайбокс
local SkyboxId = "5158681442"
local originalSkybox = nil
local skyboxEnabled = false
local skyboxObjects = {}

-- Auto Bhop
local bhopEnabled = false
local bhopKey = Enum.KeyCode.Space
local isBindingBhop = false
local bhopMode = "Hold"
local bhopToggleActive = false
local bhopHolding = false
local bhopConnection = nil

-- Auto Emotes
local emoteEnabled = false
local emoteKey = Enum.KeyCode.E
local isBindingEmote = false
local selectedEmoteIndex = 1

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

-- ===== СКАЙБОКС (5158681442) =====
local function applySkybox()
    if skyboxEnabled then
        if not originalSkybox then
            originalSkybox = {}
            for _, v in ipairs(Lighting:GetChildren()) do
                if v:IsA("Sky") then
                    table.insert(originalSkybox, v:Clone())
                end
            end
        end
        for _, v in ipairs(Lighting:GetChildren()) do
            if v:IsA("Sky") then v:Destroy() end
        end
        local sky = Instance.new("Sky")
        sky.SkyboxBk = "rbxassetid://" .. SkyboxId
        sky.SkyboxDn = "rbxassetid://" .. SkyboxId
        sky.SkyboxFt = "rbxassetid://" .. SkyboxId
        sky.SkyboxLf = "rbxassetid://" .. SkyboxId
        sky.SkyboxRt = "rbxassetid://" .. SkyboxId
        sky.SkyboxUp = "rbxassetid://" .. SkyboxId
        sky.Parent = Lighting
        table.insert(skyboxObjects, sky)
    else
        for _, v in ipairs(Lighting:GetChildren()) do
            if v:IsA("Sky") then v:Destroy() end
        end
        if originalSkybox then
            for _, v in ipairs(originalSkybox) do
                v:Clone().Parent = Lighting
            end
        end
    end
end

-- ===== ГИБРИДНЫЙ ПРЫЖОК ДЛЯ BHOP =====
local function tryJump()
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    if hum.Health <= 0 or hum.Sit or hum.PlatformStand then return end
    if hum.FloorMaterial == Enum.Material.Air then return end

    -- 1) Сброс + Jump
    hum.Jump = false
    hum.Jump = true

    -- 2) Принудительное состояние прыжка
    pcall(function()
        hum:ChangeState(Enum.HumanoidStateType.Jumping)
    end)

    -- 3) Эмуляция пробела
    if keypress and keyrelease then
        keypress(Enum.KeyCode.Space)
        task.defer(function()
            task.wait(0.03)
            keyrelease(Enum.KeyCode.Space)
        end)
    else
        VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.Space, false, game)
        task.defer(function()
            task.wait(0.03)
            VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.Space, false, game)
        end)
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
PageVisualContainer.CanvasSize = UDim2.new(0, 0, 0, 300)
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

local PageBinds = Instance.new("ScrollingFrame")
PageBinds.Name = "PageBinds"
PageBinds.Size = UDim2.new(1, 0, 1, 0)
PageBinds.BackgroundTransparency = 1
PageBinds.BorderSizePixel = 0
PageBinds.ScrollBarThickness = 4
PageBinds.ScrollBarImageColor3 = Color3.fromRGB(255, 255, 255)
PageBinds.CanvasSize = UDim2.new(0, 0, 0, 300)
PageBinds.Visible = false
PageBinds.Parent = ContentFrame

local PageBindsInner = Instance.new("Frame")
PageBindsInner.Size = UDim2.new(1, 0, 1, 0)
PageBindsInner.BackgroundTransparency = 1
PageBindsInner.Parent = PageBinds

local PageBindsList = Instance.new("UIListLayout")
PageBindsList.SortOrder = Enum.SortOrder.LayoutOrder
PageBindsList.Padding = UDim.new(0, 12)
PageBindsList.Parent = PageBindsInner

local PageBindsPadding = Instance.new("UIPadding")
PageBindsPadding.PaddingLeft, PageBindsPadding.PaddingRight, PageBindsPadding.PaddingTop = UDim.new(0, 5), UDim.new(0, 18), UDim.new(0, 8)
PageBindsPadding.Parent = PageBindsInner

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

    return SwitchBG, setStatus, Frame, Label
end

local ToggleHideBtn, setHideStatus = createToggle(PagePlayers, "Скрыть игроков", 1)
local ToggleExceptBtn, setExceptStatus = createToggle(PagePlayers, "Исключения", 2)

local function updateVisualCanvas()
    local totalHeight = 20
    totalHeight = totalHeight + (fovEnabled and 68 or 34) + 12
    totalHeight = totalHeight + 34 + 12
    totalHeight = totalHeight + 34 + 12
    PageVisualContainer.CanvasSize = UDim2.new(0, 0, 0, totalHeight)
end

-- ===== FOV =====
local FovContainer = Instance.new("Frame")
FovContainer.Name = "FovContainer"
FovContainer.Size = UDim2.new(1, 0, 0, 34)
FovContainer.BackgroundTransparency = 1
FovContainer.ClipsDescendants = true
FovContainer.LayoutOrder = 1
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
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
        if isSliding then
            updateSliderValue(input.Position)
        end
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        isSliding = false
    end
end)

local ToggleFpsBtn, setFpsStatus = createToggle(PageVisual, "Счетчик FPS", 2)
local ToggleSkyboxBtn, setSkyboxStatus = createToggle(PageVisual, "Скайбокс", 3)

-- ===== AUTO BHOP (гибрид, Stepped) =====
local BhopContainer = Instance.new("Frame")
BhopContainer.Name = "BhopContainer"
BhopContainer.Size = UDim2.new(1, 0, 0, 34)
BhopContainer.BackgroundTransparency = 1
BhopContainer.ClipsDescendants = true
BhopContainer.LayoutOrder = 1
BhopContainer.Parent = PageBindsInner

local ToggleBhopBtn, setBhopStatus, BhopTopFrame, BhopLabel = createToggle(BhopContainer, "Auto Bhop", 1)
BhopTopFrame.Position = UDim2.new(0, 0, 0, 0)
BhopLabel.Size = UDim2.new(1, -145, 1, 0)

local KeybindBtn = Instance.new("TextButton")
KeybindBtn.Name = "KeybindBtn"
KeybindBtn.Size = UDim2.new(0, 75, 0, 24)
KeybindBtn.Position = UDim2.new(1, -135, 0.5, -12)
KeybindBtn.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
KeybindBtn.BackgroundTransparency = 0.2
KeybindBtn.Text = "[ " .. bhopKey.Name .. " ]"
KeybindBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
KeybindBtn.TextSize = 13
KeybindBtn.Font = Enum.Font.SourceSansBold
KeybindBtn.Visible = false
KeybindBtn.Parent = BhopTopFrame

Instance.new("UICorner", KeybindBtn).CornerRadius = UDim.new(0, 6)

local BhopModeFrame = Instance.new("Frame")
BhopModeFrame.Name = "BhopModeFrame"
BhopModeFrame.Size = UDim2.new(1, 0, 0, 34)
BhopModeFrame.Position = UDim2.new(0, 0, 0, 36)
BhopModeFrame.BackgroundTransparency = 1
BhopModeFrame.Parent = BhopContainer

local ModeLabel = Instance.new("TextLabel")
ModeLabel.Size = UDim2.new(0, 65, 1, 0)
ModeLabel.BackgroundTransparency = 1
ModeLabel.Text = "Режим:"
ModeLabel.TextColor3 = Color3.fromRGB(220, 220, 220)
ModeLabel.TextSize = 14
ModeLabel.Font = Enum.Font.SourceSansBold
ModeLabel.TextXAlignment = Enum.TextXAlignment.Left
ModeLabel.Parent = BhopModeFrame

local HoldModeBtn = Instance.new("TextButton")
HoldModeBtn.Size = UDim2.new(0, 85, 0, 24)
HoldModeBtn.Position = UDim2.new(0, 65, 0.5, -12)
HoldModeBtn.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
HoldModeBtn.BackgroundTransparency = 0.1
HoldModeBtn.Text = "Зажатие"
HoldModeBtn.TextColor3 = Color3.fromRGB(20, 20, 20)
HoldModeBtn.TextSize = 13
HoldModeBtn.Font = Enum.Font.SourceSansBold
HoldModeBtn.Parent = BhopModeFrame

Instance.new("UICorner", HoldModeBtn).CornerRadius = UDim.new(0, 6)

local ToggleModeBtn = Instance.new("TextButton")
ToggleModeBtn.Size = UDim2.new(0, 100, 0, 24)
ToggleModeBtn.Position = UDim2.new(0, 158, 0.5, -12)
ToggleModeBtn.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
ToggleModeBtn.BackgroundTransparency = 0.3
ToggleModeBtn.Text = "Переключение"
ToggleModeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
ToggleModeBtn.TextSize = 13
ToggleModeBtn.Font = Enum.Font.SourceSansBold
ToggleModeBtn.Parent = BhopModeFrame

Instance.new("UICorner", ToggleModeBtn).CornerRadius = UDim.new(0, 6)

local function updateBhopModeUI()
    if bhopMode == "Hold" then
        TweenService:Create(HoldModeBtn, TweenInfo.new(0.15), {BackgroundColor3 = Color3.fromRGB(255, 255, 255), BackgroundTransparency = 0.1, TextColor3 = Color3.fromRGB(20, 20, 20)}):Play()
        TweenService:Create(ToggleModeBtn, TweenInfo.new(0.15), {BackgroundColor3 = Color3.fromRGB(60, 60, 60), BackgroundTransparency = 0.3, TextColor3 = Color3.fromRGB(255, 255, 255)}):Play()
    else
        TweenService:Create(ToggleModeBtn, TweenInfo.new(0.15), {BackgroundColor3 = Color3.fromRGB(255, 255, 255), BackgroundTransparency = 0.1, TextColor3 = Color3.fromRGB(20, 20, 20)}):Play()
        TweenService:Create(HoldModeBtn, TweenInfo.new(0.15), {BackgroundColor3 = Color3.fromRGB(60, 60, 60), BackgroundTransparency = 0.3, TextColor3 = Color3.fromRGB(255, 255, 255)}):Play()
    end
end

HoldModeBtn.MouseButton1Click:Connect(function()
    bhopMode = "Hold"
    bhopToggleActive = false
    updateBhopModeUI()
end)

ToggleModeBtn.MouseButton1Click:Connect(function()
    bhopMode = "Toggle"
    bhopHolding = false
    updateBhopModeUI()
end)

KeybindBtn.MouseButton1Click:Connect(function()
    isBindingBhop = true
    KeybindBtn.Text = "[ ... ]"
    KeybindBtn.TextColor3 = Color3.fromRGB(0, 255, 120)
end)

ToggleBhopBtn.MouseButton1Click:Connect(function()
    bhopEnabled = not bhopEnabled
    setBhopStatus(bhopEnabled)
    KeybindBtn.Visible = bhopEnabled

    local targetHeight = bhopEnabled and 72 or 34
    TweenService:Create(BhopContainer, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = UDim2.new(1, 0, 0, targetHeight)}):Play()

    if not bhopEnabled then
        bhopHolding = false
        bhopToggleActive = false
        isBindingBhop = false
        KeybindBtn.Text = "[ " .. bhopKey.Name .. " ]"
        KeybindBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
        if bhopConnection then
            bhopConnection:Disconnect()
            bhopConnection = nil
        end
    else
        if bhopConnection then bhopConnection:Disconnect() end
        bhopConnection = RunService.Stepped:Connect(function()
            if not bhopEnabled then return end
            local shouldJump = (bhopMode == "Hold" and bhopHolding) or (bhopMode == "Toggle" and bhopToggleActive)
            if not shouldJump then return end
            tryJump()
        end)
    end
end)

-- ===== AUTO EMOTES =====
local EmoteContainer = Instance.new("Frame")
EmoteContainer.Name = "EmoteContainer"
EmoteContainer.Size = UDim2.new(1, 0, 0, 34)
EmoteContainer.BackgroundTransparency = 1
EmoteContainer.ClipsDescendants = true
EmoteContainer.LayoutOrder = 2
EmoteContainer.Parent = PageBindsInner

local ToggleEmoteBtn, setEmoteStatus, EmoteTopFrame, EmoteLabel = createToggle(EmoteContainer, "Auto Emotes", 1)
EmoteTopFrame.Position = UDim2.new(0, 0, 0, 0)
EmoteLabel.Size = UDim2.new(1, -145, 1, 0)

local EmoteKeyBtn = Instance.new("TextButton")
EmoteKeyBtn.Name = "EmoteKeyBtn"
EmoteKeyBtn.Size = UDim2.new(0, 75, 0, 24)
EmoteKeyBtn.Position = UDim2.new(1, -135, 0.5, -12)
EmoteKeyBtn.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
EmoteKeyBtn.BackgroundTransparency = 0.2
EmoteKeyBtn.Text = "[ " .. emoteKey.Name .. " ]"
EmoteKeyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
EmoteKeyBtn.TextSize = 13
EmoteKeyBtn.Font = Enum.Font.SourceSansBold
EmoteKeyBtn.Visible = false
EmoteKeyBtn.Parent = EmoteTopFrame

Instance.new("UICorner", EmoteKeyBtn).CornerRadius = UDim.new(0, 6)

local EmoteSelectFrame = Instance.new("Frame")
EmoteSelectFrame.Name = "EmoteSelectFrame"
EmoteSelectFrame.Size = UDim2.new(1, 0, 0, 34)
EmoteSelectFrame.Position = UDim2.new(0, 0, 0, 36)
EmoteSelectFrame.BackgroundTransparency = 1
EmoteSelectFrame.Parent = EmoteContainer

local EmoteSelectLabel = Instance.new("TextLabel")
EmoteSelectLabel.Size = UDim2.new(0, 80, 1, 0)
EmoteSelectLabel.BackgroundTransparency = 1
EmoteSelectLabel.Text = "Цифра:"
EmoteSelectLabel.TextColor3 = Color3.fromRGB(220, 220, 220)
EmoteSelectLabel.TextSize = 14
EmoteSelectLabel.Font = Enum.Font.SourceSansBold
EmoteSelectLabel.TextXAlignment = Enum.TextXAlignment.Left
EmoteSelectLabel.Parent = EmoteSelectFrame

local EmoteNumberBox = Instance.new("TextBox")
EmoteNumberBox.Name = "EmoteNumberBox"
EmoteNumberBox.Size = UDim2.new(0, 50, 0, 24)
EmoteNumberBox.Position = UDim2.new(0, 80, 0.5, -12)
EmoteNumberBox.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
EmoteNumberBox.BackgroundTransparency = 0.3
EmoteNumberBox.Text = tostring(selectedEmoteIndex)
EmoteNumberBox.TextColor3 = Color3.fromRGB(255, 255, 255)
EmoteNumberBox.TextSize = 14
EmoteNumberBox.Font = Enum.Font.SourceSansBold
EmoteNumberBox.ClearTextOnFocus = false
EmoteNumberBox.Parent = EmoteSelectFrame

Instance.new("UICorner", EmoteNumberBox).CornerRadius = UDim.new(0, 6)

EmoteNumberBox.FocusLost:Connect(function()
    local n = tonumber(EmoteNumberBox.Text)
    if n and n >= 1 and n <= 9 then
        selectedEmoteIndex = math.floor(n)
    else
        EmoteNumberBox.Text = tostring(selectedEmoteIndex)
    end
end)

EmoteKeyBtn.MouseButton1Click:Connect(function()
    isBindingEmote = true
    EmoteKeyBtn.Text = "[ ... ]"
    EmoteKeyBtn.TextColor3 = Color3.fromRGB(0, 255, 120)
end)

ToggleEmoteBtn.MouseButton1Click:Connect(function()
    emoteEnabled = not emoteEnabled
    setEmoteStatus(emoteEnabled)
    EmoteKeyBtn.Visible = emoteEnabled

    local targetHeight = emoteEnabled and 72 or 34
    TweenService:Create(EmoteContainer, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = UDim2.new(1, 0, 0, targetHeight)}):Play()
end)

-- ===== СПИСОК ИГРОКОВ =====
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

ToggleFovBtn.MouseButton1Click:Connect(function()
    fovEnabled = not fovEnabled
    setFovStatus(fovEnabled)
    local targetHeight = fovEnabled and 68 or 34
    TweenService:Create(FovContainer, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = UDim2.new(1, 0, 0, targetHeight)}):Play()
    updateVisualCanvas()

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

ToggleSkyboxBtn.MouseButton1Click:Connect(function()
    skyboxEnabled = not skyboxEnabled
    setSkyboxStatus(skyboxEnabled)
    applySkybox()
end)

task.spawn(function()
    while true do
        task.wait(0.4)
        if playersHidden then
            updateVisibility()
        end
    end
end)

ToggleExceptBtn.MouseButton1Click:Connect(function()
    exceptionsEnabled = not exceptionsEnabled
    setExceptStatus(exceptionsEnabled)
    toggleDropdown(exceptionsEnabled)
    updateVisibility()
end)

-- ===== ВВОД =====
local function playEmote()
    if not emoteEnabled then return end
    VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.G, false, game)
    VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.G, false, game)

    local n = selectedEmoteIndex
    local digitKey
    if n == 1 then digitKey = Enum.KeyCode.One
    elseif n == 2 then digitKey = Enum.KeyCode.Two
    elseif n == 3 then digitKey = Enum.KeyCode.Three
    elseif n == 4 then digitKey = Enum.KeyCode.Four
    elseif n == 5 then digitKey = Enum.KeyCode.Five
    elseif n == 6 then digitKey = Enum.KeyCode.Six
    elseif n == 7 then digitKey = Enum.KeyCode.Seven
    elseif n == 8 then digitKey = Enum.KeyCode.Eight
    elseif n == 9 then digitKey = Enum.KeyCode.Nine
    end

    if digitKey then
        VirtualInputManager:SendKeyEvent(true, digitKey, false, game)
        VirtualInputManager:SendKeyEvent(false, digitKey, false, game)
    end
end

UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if isBindingBhop then
        if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode ~= Enum.KeyCode.Unknown then
            bhopKey = input.KeyCode
            isBindingBhop = false
            KeybindBtn.Text = "[ " .. bhopKey.Name .. " ]"
            KeybindBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
        end
        return
    end
    if isBindingEmote then
        if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode ~= Enum.KeyCode.Unknown then
            emoteKey = input.KeyCode
            isBindingEmote = false
            EmoteKeyBtn.Text = "[ " .. emoteKey.Name .. " ]"
            EmoteKeyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
        end
        return
    end

    if gameProcessed then return end

    if bhopEnabled and input.KeyCode == bhopKey then
        if bhopMode == "Hold" then
            bhopHolding = true
        elseif bhopMode == "Toggle" then
            bhopToggleActive = not bhopToggleActive
        end
    end

    if emoteEnabled and input.KeyCode == emoteKey then
        playEmote()
    end

    if input.KeyCode == Enum.KeyCode.RightAlt then
        mouseUnlocked = not mouseUnlocked
        if mouseUnlocked then
            UserInputService.MouseBehavior = Enum.MouseBehavior.Default
        else
            UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
        end
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if bhopEnabled and input.KeyCode == bhopKey then
        if bhopMode == "Hold" then
            bhopHolding = false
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

ToggleMenuBtn.MouseButton1Click:Connect(function()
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
    fovEnabled = false
    fpsEnabled = false
    bhopEnabled = false
    skyboxEnabled = false
    emoteEnabled = false
    bhopHolding = false
    bhopToggleActive = false
    if fovConnection then fovConnection:Disconnect() fovConnection = nil end
    if fpsConnection then fpsConnection:Disconnect() fpsConnection = nil end
    if bhopConnection then bhopConnection:Disconnect() bhopConnection = nil end
    local Camera = workspace.CurrentCamera
    if Camera then Camera.FieldOfView = 70 end
    applySkybox()
    updateVisibility()
    FpsDisplay.Visible = false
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
