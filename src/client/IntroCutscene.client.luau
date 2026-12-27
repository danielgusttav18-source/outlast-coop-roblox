--!strict

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local localPlayer = Players.LocalPlayer

-- Cutscene curta e fluida (5s, pulável com [Space]) da chegada de carro no Manicômio na chuva
task.spawn(function()
    local char = localPlayer.Character or localPlayer.CharacterAdded:Wait()
    local root = char:WaitForChild("HumanoidRootPart", 10)
    if not root or not root:IsA("BasePart") then
        return
    end

    -- Só roda se o mapa tiver o ponto de chegada de carro
    local introAnchor = workspace:FindFirstChild("IntroCarCamStart", true)
    local introEnd = workspace:FindFirstChild("IntroCarCamEnd", true)
    if not introAnchor or not introAnchor:IsA("BasePart") or not introEnd or not introEnd:IsA("BasePart") then
        return
    end

    local cam = workspace.CurrentCamera
    if not cam then
        return
    end

    local skipped = false
    local skipConn = UserInputService.InputBegan:Connect(function(input: InputObject)
        if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.Return then
            skipped = true
        end
    end)

    local playerGui = localPlayer:WaitForChild("PlayerGui")
    local introGui = Instance.new("ScreenGui")
    introGui.Name = "OutlastIntroOverlay"
    introGui.IgnoreGuiInset = true
    introGui.DisplayOrder = 30
    introGui.Parent = playerGui

    local caption = Instance.new("TextLabel")
    caption.Size = UDim2.new(0.7, 0, 0, 52)
    caption.Position = UDim2.new(0.15, 0, 1, -110)
    caption.BackgroundColor3 = Color3.fromRGB(8, 10, 10)
    caption.BackgroundTransparency = 0.35
    caption.Font = Enum.Font.GothamMedium
    caption.TextSize = 18
    caption.TextWrapped = true
    caption.TextColor3 = Color3.fromRGB(235, 240, 235)
    caption.Text = "Cheguei ao Manicômio Mount Massive... A chuva não para. [Espaço para pular]"
    caption.Parent = introGui
    local cCorner = Instance.new("UICorner")
    cCorner.CornerRadius = UDim.new(0, 6)
    cCorner.Parent = caption

    localPlayer:SetAttribute("InIntroCutscene", true)
    cam.CameraType = Enum.CameraType.Scriptable

    local startCF = introAnchor.CFrame
    local endCF = introEnd.CFrame
    local duration = 5.0
    local elapsed = 0

    while elapsed < duration and not skipped do
        local dt = RunService.RenderStepped:Wait()
        elapsed += dt
        local t = math.clamp(elapsed / duration, 0, 1)
        -- Curva smoothstep para movimento cinematográfico de câmera
        local smooth = t * t * (3 - 2 * t)
        cam.CFrame = startCF:Lerp(endCF, smooth)
        if elapsed > 2.4 then
            caption.Text =
                "Minha câmera está pronta. Preciso entrar pela Portaria ou achar o acesso do Porão."
        end
    end

    skipConn:Disconnect()
    introGui:Destroy()
    localPlayer:SetAttribute("InIntroCutscene", false)
    cam.CameraType = Enum.CameraType.Custom
end)
