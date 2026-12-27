--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Remotes = require(ReplicatedStorage.Shared.Remotes)

local localPlayer = Players.LocalPlayer
local net = Remotes.Get()

local scareShake = 0

net.WalriderStateChanged.OnClientEvent:Connect(function(state: string)
    if state == "Scare" then
        scareShake = 0.28
    elseif state == "Awakened" or state == "PossessedStalker" then
        scareShake = 0.42
    end
end)

-- Mecânica fiel ao Outlast:
-- 1) Antes dos 5 fusíveis (ScareVisible = true): aparições breves e tremeluzentes de susto (sem dano!).
-- 2) Após despertar (Active = true): sem a câmera parece só fumaça negra; com filmadora [V] / NV [F] aparece o corpo espectral!
RunService.RenderStepped:Connect(function(dt: number)
    if scareShake > 0.002 then
        scareShake = math.max(0, scareShake - dt * 0.55)
        local cam = workspace.CurrentCamera
        if cam and localPlayer:GetAttribute("IsHidden") ~= true then
            local rx = (math.random() - 0.5) * scareShake
            local ry = (math.random() - 0.5) * scareShake
            cam.CFrame = cam.CFrame * CFrame.new(rx * 0.45, ry * 0.45, 0)
        end
    end

    local walrider = workspace:FindFirstChild("Walrider", true)
    if not walrider or not walrider:IsA("Model") then
        return
    end

    local isActive = walrider:GetAttribute("Active") == true
    local isScare = (not isActive) and walrider:GetAttribute("ScareVisible") == true
    local camRaised = localPlayer:GetAttribute("CamcorderRaised") == true
    local nvOn = localPlayer:GetAttribute("NightVision") == true
    local flicker = math.sin(os.clock() * 38) * 0.14

    for _, desc in walrider:GetDescendants() do
        if desc:IsA("BasePart") then
            local isVisualPart = desc.Name ~= "HumanoidRootPart"
            if isVisualPart and isActive and camRaised then
                -- Despertado + câmera na tela: corpo espectral nítido em NV, translúcido sem NV
                desc.Transparency = if nvOn then 0.20 else 0.45
                desc.LocalTransparencyModifier = 0
            elseif isVisualPart and isScare then
                -- Aparição de susto pré-despertar: vulto tremeluzente visível mesmo sem NV (mais nítido na câmera!)
                local baseT = if camRaised then (if nvOn then 0.22 else 0.36) else 0.58
                desc.Transparency = math.clamp(baseT + flicker, 0.14, 0.85)
                desc.LocalTransparencyModifier = 0
            else
                -- Root, dormente, ou despertado sem a câmera levantada: invisível!
                desc.Transparency = 1
                desc.LocalTransparencyModifier = 1
            end
        elseif desc:IsA("ParticleEmitter") then
            desc.Enabled = isActive or isScare
            if isScare then
                desc.Rate = 65
            elseif isActive then
                desc.Rate = if camRaised then 24 else 42
            end
        elseif desc:IsA("Light") then
            desc.Enabled = (isActive and camRaised) or (isScare and flicker > -0.05)
        end
    end
end)
