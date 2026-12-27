--!strict

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local localPlayer = Players.LocalPlayer

-- Mecânica fiel ao Outlast:
-- Sem a câmera levantada, o Walrider parece APENAS uma fumaça negra sinistra (partículas).
-- Com a filmadora levantada [V] (e ainda mais nítido na Visão Noturna [F]), o corpo espectral dele aparece!
RunService.RenderStepped:Connect(function()
    local walrider = workspace:FindFirstChild("Walrider", true)
    if not walrider or not walrider:IsA("Model") then
        return
    end

    local isActive = walrider:GetAttribute("Active") == true
    local camRaised = localPlayer:GetAttribute("CamcorderRaised") == true
    local nvOn = localPlayer:GetAttribute("NightVision") == true

    for _, desc in walrider:GetDescendants() do
        if desc:IsA("BasePart") then
            if isActive and desc.Name ~= "HumanoidRootPart" and camRaised then
                -- Visível pela câmera (muito mais nítido em visão noturna, translúcido espectral sem NV)
                desc.Transparency = if nvOn then 0.20 else 0.45
                desc.LocalTransparencyModifier = 0
            else
                -- Sem a câmera na tela (ou inativo): invisível! Jogador vê só a fumaça negra!
                desc.Transparency = 1
                desc.LocalTransparencyModifier = 1
            end
        elseif desc:IsA("ParticleEmitter") then
            desc.Enabled = isActive
            if isActive then
                desc.Rate = if camRaised then 24 else 42
            end
        elseif desc:IsA("Light") then
            desc.Enabled = isActive and camRaised
        end
    end
end)
