--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local localPlayer = Players.LocalPlayer
local net = Remotes.Get()

localPlayer.CameraMode = Enum.CameraMode.LockFirstPerson

local isSprinting = false
local isCrouched = false
local isExhausted = false
local isHidden = false
local isLookingBack = false
local leanDir = 0
local currentLean = 0
local currentCrouchOffset = 0
local currentLookBackYaw = 0
local bobTimer = 0
local stamina = Config.MAX_STAMINA
local lastStepNoiseAt = 0

local lockerBaseCFrame: CFrame? = nil
local lockerYaw = 0
local lockerPitch = 0

-- Apenas tronco/braços/pernas ficam visíveis em 1ª pessoa; cabeça e TODOS acessórios (cabelo/chapéu) ficam invisíveis
local VISIBLE_BODY_PARTS: { [string]: boolean } = {
    UpperTorso = true,
    LowerTorso = true,
    Torso = true,
    LeftUpperArm = true,
    LeftLowerArm = true,
    LeftHand = true,
    RightUpperArm = true,
    RightLowerArm = true,
    RightHand = true,
    LeftUpperLeg = true,
    LeftLowerLeg = true,
    LeftFoot = true,
    RightUpperLeg = true,
    RightLowerLeg = true,
    RightFoot = true,
    ["Left Arm"] = true,
    ["Right Arm"] = true,
    ["Left Leg"] = true,
    ["Right Leg"] = true,
}

local function shouldShowInFirstPerson(inst: BasePart): boolean
    if inst:FindFirstAncestorOfClass("Accessory") ~= nil then
        return false
    end
    return VISIBLE_BODY_PARTS[inst.Name] == true
end

local function setBodyVisibility(character: Model?, visible: boolean)
    if not character then
        return
    end
    for _, desc in character:GetDescendants() do
        if desc:IsA("BasePart") then
            if visible and shouldShowInFirstPerson(desc) then
                desc.LocalTransparencyModifier = 0
            else
                desc.LocalTransparencyModifier = 1
            end
        end
    end
end

local function applyVisibleBody(character: Model)
    local function handlePart(inst: Instance)
        if not inst:IsA("BasePart") then
            return
        end
        local show = shouldShowInFirstPerson(inst)
        inst.LocalTransparencyModifier = if show and not isHidden then 0 else 1
        inst:GetPropertyChangedSignal("LocalTransparencyModifier"):Connect(function()
            local desired = if show and not isHidden then 0 else 1
            if inst.LocalTransparencyModifier ~= desired then
                inst.LocalTransparencyModifier = desired
            end
        end)
    end

    for _, desc in character:GetDescendants() do
        handlePart(desc)
    end
    character.DescendantAdded:Connect(handlePart)
end

-- === CONTROLES 100% CONFIÁVEIS VIA USERINPUTSERVICE (FUNCIONA EM QUALQUER STUDIO/CLIENTE) ===
UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
    if gameProcessed then
        return
    end
    local key = input.KeyCode

    if isHidden then
        if key == Enum.KeyCode.Space or key == Enum.KeyCode.E then
            net.InteractRequest:FireServer("ExitLocker")
        end
        return
    end

    if key == Enum.KeyCode.LeftShift or key == Enum.KeyCode.ButtonL3 then
        if not isExhausted and not isCrouched then
            isSprinting = true
        end
    elseif key == Enum.KeyCode.LeftControl or key == Enum.KeyCode.C or key == Enum.KeyCode.ButtonB then
        isCrouched = not isCrouched
        if isCrouched then
            isSprinting = false
        end
        net.InteractRequest:FireServer("SetCrouch", isCrouched)
    elseif key == Enum.KeyCode.Z then
        leanDir = -1
    elseif key == Enum.KeyCode.X then
        leanDir = 1
    elseif key == Enum.KeyCode.Q or key == Enum.KeyCode.ButtonL1 then
        isLookingBack = true
    elseif key == Enum.KeyCode.G then
        net.InteractRequest:FireServer("DistractionWhistle")
    end
end)

UserInputService.InputEnded:Connect(function(input: InputObject)
    local key = input.KeyCode
    if key == Enum.KeyCode.LeftShift or key == Enum.KeyCode.ButtonL3 then
        isSprinting = false
    elseif (key == Enum.KeyCode.Z and leanDir == -1) or (key == Enum.KeyCode.X and leanDir == 1) then
        leanDir = 0
    elseif key == Enum.KeyCode.Q or key == Enum.KeyCode.ButtonL1 then
        isLookingBack = false
    end
end)

net.ToggleDeathState.OnClientEvent:Connect(function(enabled: boolean)
    local char = localPlayer.Character
    local hum = if char then char:FindFirstChildOfClass("Humanoid") else nil
    if hum then
        hum:SetStateEnabled(Enum.HumanoidStateType.Dead, enabled)
    end
end)

net.HidingStateChanged.OnClientEvent:Connect(function(hidden: boolean, camCFrame: CFrame?)
    isHidden = hidden
    lockerBaseCFrame = camCFrame
    lockerYaw = 0
    lockerPitch = 0
    isSprinting = false
    isLookingBack = false
    setBodyVisibility(localPlayer.Character, not hidden)

    local cam = workspace.CurrentCamera
    if cam then
        cam.CameraType = if hidden then Enum.CameraType.Scriptable else Enum.CameraType.Custom
    end
end)

local function setupCharacter(character: Model)
    isCrouched = false
    isSprinting = false
    isLookingBack = false
    local hum = character:WaitForChild("Humanoid") :: Humanoid
    hum:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
    applyVisibleBody(character)
end

localPlayer.CharacterAdded:Connect(setupCharacter)
if localPlayer.Character then
    setupCharacter(localPlayer.Character)
end

RunService:BindToRenderStep(
    "OutlastCameraAndMovement",
    Enum.RenderPriority.Camera.Value + 1,
    function(dt: number)
        local cam = workspace.CurrentCamera
        if not cam then
            return
        end

        local lerpAlpha = 1 - (1 - 0.18) ^ (dt * 60)

        if isHidden and lockerBaseCFrame then
            if cam.CameraType ~= Enum.CameraType.Scriptable then
                cam.CameraType = Enum.CameraType.Scriptable
            end
            local delta = UserInputService:GetMouseDelta()
            lockerYaw = math.clamp(lockerYaw - delta.X * 0.16, -32, 32)
            lockerPitch = math.clamp(lockerPitch - delta.Y * 0.14, -22, 22)
            cam.CFrame = lockerBaseCFrame * CFrame.Angles(math.rad(lockerPitch), math.rad(lockerYaw), 0)
            return
        end

        local char = localPlayer.Character
        if not char then
            return
        end
        local hum = char:FindFirstChildOfClass("Humanoid")
        local root = char:FindFirstChild("HumanoidRootPart")
        if not hum or not root or not root:IsA("BasePart") then
            return
        end

        local status = localPlayer:GetAttribute("Status")
        if status == "Dead" then
            isSprinting = false
            isCrouched = false
            return
        end

        local isDowned = status == "Downed"
        local horizontalSpeed =
            Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z).Magnitude
        local isMoving = horizontalSpeed > 1.2

        if isDowned then
            hum.WalkSpeed = Config.DOWNED_SPEED
            isSprinting = false
            isCrouched = false
        else
            if isSprinting and isMoving then
                stamina = math.max(0, stamina - Config.STAMINA_DRAIN_PER_SEC * dt)
                if stamina <= 0 then
                    isExhausted = true
                    isSprinting = false
                end
            else
                stamina = math.min(Config.MAX_STAMINA, stamina + Config.STAMINA_REGEN_PER_SEC * dt)
                if isExhausted and stamina >= Config.STAMINA_EXHAUST_THRESHOLD then
                    isExhausted = false
                end
            end
            localPlayer:SetAttribute("Stamina", math.floor(stamina + 0.5))

            if isSprinting and isMoving then
                hum.WalkSpeed = Config.SPRINT_SPEED
            elseif isCrouched then
                hum.WalkSpeed = Config.CROUCH_SPEED
            else
                hum.WalkSpeed = Config.WALK_SPEED
            end
        end

        local now = os.clock()
        if isMoving and not isCrouched and not isDowned then
            local stepInterval = if isSprinting then 0.34 else 0.58
            if (now - lastStepNoiseAt) >= stepInterval then
                lastStepNoiseAt = now
                net.NoiseTelemetry:FireServer(if isSprinting then "SprintStep" else "WalkStep", 1)
            end
        end

        -- Lean lateral com raycast anti-wallclip
        local targetLean = leanDir * 1.45
        if targetLean ~= 0 then
            local rayParams = RaycastParams.new()
            rayParams.FilterType = Enum.RaycastFilterType.Exclude
            rayParams.FilterDescendantsInstances = { char }
            local origin = root.Position + Vector3.new(0, 1.5, 0)
            local hit = workspace:Raycast(origin, cam.CFrame.RightVector * targetLean, rayParams)
            if hit then
                targetLean = leanDir * math.max(0, (hit.Position - origin).Magnitude - 0.5)
            end
        end
        currentLean += (targetLean - currentLean) * lerpAlpha

        local targetCrouch = if isDowned then -2.0 elseif isCrouched then -1.35 else 0
        currentCrouchOffset += (targetCrouch - currentCrouchOffset) * lerpAlpha

        local bobY = 0
        local bobX = 0
        if isMoving then
            bobTimer += dt * (if isSprinting then 13.5 elseif isCrouched then 5.5 else 8.8)
            local amp = if isSprinting then 0.22 elseif isCrouched then 0.06 else 0.11
            bobY = math.sin(bobTimer) * amp
            bobX = math.cos(bobTimer * 0.5) * (amp * 0.55)
        end

        hum.CameraOffset = Vector3.new(bobX, currentCrouchOffset + bobY, -0.35)

        local targetLookBack = if isLookingBack then math.rad(165) else 0
        currentLookBackYaw += (targetLookBack - currentLookBackYaw) * lerpAlpha

        local leanRoll = math.rad(-currentLean * 9)
        cam.CFrame = cam.CFrame
            * CFrame.new(currentLean, 0, 0)
            * CFrame.Angles(0, currentLookBackYaw, leanRoll)
    end
)
