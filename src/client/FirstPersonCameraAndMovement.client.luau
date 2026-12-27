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

-- === INPUT ACTION SYSTEM (Contextos separados evitam conflito da tecla E com ProximityPrompt) ===
local function createInputContexts(): ({ [string]: InputAction }, InputContext)
    local playerGui = localPlayer:WaitForChild("PlayerGui")
    for _, oldName in { "HorrorInputContext", "LockerInputContext" } do
        local old = playerGui:FindFirstChild(oldName)
        if old then
            old:Destroy()
        end
    end

    local playCtx = Instance.new("InputContext")
    playCtx.Name = "HorrorInputContext"
    playCtx.Enabled = true
    playCtx.Priority = 100
    playCtx.Parent = playerGui

    local lockerCtx = Instance.new("InputContext")
    lockerCtx.Name = "LockerInputContext"
    lockerCtx.Enabled = false
    lockerCtx.Priority = 120
    lockerCtx.Parent = playerGui

    local actions: { [string]: InputAction } = {}

    local function addBoolAction(
        parentCtx: InputContext,
        name: string,
        displayName: string,
        keys: { Enum.KeyCode }
    )
        local action = Instance.new("InputAction")
        action.Name = name
        action.DisplayName = displayName
        action.Type = Enum.InputActionType.Bool
        action.Parent = parentCtx

        for i, keyCode in keys do
            local binding = Instance.new("InputBinding")
            binding.Name = "Binding_" .. tostring(i)
            binding.KeyCode = keyCode
            binding.Parent = action
        end
        actions[name] = action
    end

    addBoolAction(playCtx, "Sprint", "Correr", { Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonL3 })
    addBoolAction(
        playCtx,
        "Crouch",
        "Agachar",
        { Enum.KeyCode.LeftControl, Enum.KeyCode.C, Enum.KeyCode.ButtonB }
    )
    addBoolAction(playCtx, "LeanLeft", "Inclinar Esquerda", { Enum.KeyCode.Z })
    addBoolAction(playCtx, "LeanRight", "Inclinar Direita", { Enum.KeyCode.X })
    addBoolAction(playCtx, "LookBehind", "Olhar para Trás", { Enum.KeyCode.Q, Enum.KeyCode.ButtonL1 })
    addBoolAction(playCtx, "Distraction", "Assobio (Distração)", { Enum.KeyCode.G })

    -- Só fica ativo quando isHidden == true
    addBoolAction(lockerCtx, "ExitLocker", "Sair do Armário", { Enum.KeyCode.Space, Enum.KeyCode.E })

    return actions, lockerCtx
end

local actions, lockerInputContext = createInputContexts()

actions.Sprint.Pressed:Connect(function()
    if not isExhausted and not isCrouched and not isHidden then
        isSprinting = true
    end
end)
actions.Sprint.Released:Connect(function()
    isSprinting = false
end)

actions.Crouch.Pressed:Connect(function()
    if isHidden then
        return
    end
    isCrouched = not isCrouched
    if isCrouched then
        isSprinting = false
    end
    net.InteractRequest:FireServer("SetCrouch", isCrouched)
end)

actions.LeanLeft.Pressed:Connect(function()
    leanDir = -1
end)
actions.LeanLeft.Released:Connect(function()
    if leanDir == -1 then
        leanDir = 0
    end
end)

actions.LeanRight.Pressed:Connect(function()
    leanDir = 1
end)
actions.LeanRight.Released:Connect(function()
    if leanDir == 1 then
        leanDir = 0
    end
end)

actions.LookBehind.Pressed:Connect(function()
    if not isHidden then
        isLookingBack = true
    end
end)
actions.LookBehind.Released:Connect(function()
    isLookingBack = false
end)

actions.ExitLocker.Pressed:Connect(function()
    if isHidden then
        net.InteractRequest:FireServer("ExitLocker")
    end
end)

actions.Distraction.Pressed:Connect(function()
    if not isHidden then
        net.InteractRequest:FireServer("DistractionWhistle")
    end
end)

-- Mantém o corpo visível em 1ª pessoa (exceto cabeça e acessórios ligados à cabeça)
local function isAttachedToHead(part: BasePart): boolean
    for _, child in part:GetChildren() do
        if child:IsA("Weld") or child:IsA("WeldConstraint") then
            local p0 = child.Part0
            local p1 = child.Part1
            if (p0 and p0.Name == "Head") or (p1 and p1.Name == "Head") then
                return true
            end
        end
    end
    return false
end

local function applyVisibleBody(character: Model)
    local function handlePart(inst: Instance)
        if not inst:IsA("BasePart") or inst.Name == "Head" then
            return
        end
        if inst:FindFirstAncestorOfClass("Accessory") and isAttachedToHead(inst) then
            return
        end

        inst.LocalTransparencyModifier = 0
        inst:GetPropertyChangedSignal("LocalTransparencyModifier"):Connect(function()
            if not isHidden then
                inst.LocalTransparencyModifier = 0
            end
        end)
    end

    for _, desc in character:GetDescendants() do
        handlePart(desc)
    end
    character.DescendantAdded:Connect(handlePart)
end

net.ToggleDeathState.OnClientEvent:Connect(function(enabled: boolean)
    local char = localPlayer.Character
    local hum = if char then char:FindFirstChildOfClass("Humanoid") else nil
    if hum then
        hum:SetStateEnabled(Enum.HumanoidStateType.Dead, enabled)
    end
end)

local function setBodyVisibility(character: Model?, visible: boolean)
    if not character then
        return
    end
    local targetModifier = if visible then 0 else 1
    for _, desc in character:GetDescendants() do
        if desc:IsA("BasePart") and desc.Name ~= "Head" then
            if desc:FindFirstAncestorOfClass("Accessory") and isAttachedToHead(desc) then
                continue
            end
            desc.LocalTransparencyModifier = targetModifier
        end
    end
end

net.HidingStateChanged.OnClientEvent:Connect(function(hidden: boolean, camCFrame: CFrame?)
    isHidden = hidden
    lockerInputContext.Enabled = hidden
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
