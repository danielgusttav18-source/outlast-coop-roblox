--!strict

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local localPlayer = Players.LocalPlayer
local net = Remotes.Get()

type StalkerMotors = {
    Root: BasePart,
    RootJoint: Motor6D?,
    Waist: Motor6D?,
    Neck: Motor6D?,
    LeftShoulder: Motor6D?,
    RightShoulder: Motor6D?,
    LeftElbow: Motor6D?,
    RightElbow: Motor6D?,
    LeftHip: Motor6D?,
    RightHip: Motor6D?,
    LeftKnee: Motor6D?,
    RightKnee: Motor6D?,
    LeftChainJoint: Motor6D?,
    RightChainJoint: Motor6D?,
    ChainSound: Sound?,
}

local cachedModel: Model? = nil
local motors: StalkerMotors? = nil
local cycle = 0
local breathTimer = 0
local lastStepHalf = 0
local stompShake = 0
local attackAnimTimer = 0
local grabAnimTimer = 0

local function findMotor(model: Model, name: string): Motor6D?
    local inst = model:FindFirstChild(name, true)
    if inst and inst:IsA("Motor6D") then
        return inst
    end
    return nil
end

local function resolveStalker(): StalkerMotors?
    if cachedModel and cachedModel.Parent and motors and motors.Root.Parent then
        return motors
    end

    local found = workspace:FindFirstChild("Stalker", true)
    if not found or not found:IsA("Model") then
        cachedModel = nil
        motors = nil
        return nil
    end

    if found:GetAttribute("UseAssetAnimations") == true then
        cachedModel = found
        motors = nil
        return nil
    end

    local root = found:FindFirstChild("HumanoidRootPart")
    if not root or not root:IsA("BasePart") then
        return nil
    end

    -- Verifica se o modelo tem ao menos joints R15 para animacao procedural fallback (inclusive avatares 3D reais!)
    local rootJoint = findMotor(found, "RootJoint") or findMotor(found, "Root")
    local leftHip = findMotor(found, "LeftHip")
    local rightHip = findMotor(found, "RightHip")
    if not rootJoint and not leftHip and not rightHip then
        cachedModel = found
        motors = nil
        return nil
    end

    -- Áudio espacial 3D de correntes pesadas arrastando no chão (configurado em Config.AUDIO.ChainDrag)
    local chainSound = root:FindFirstChild("ChainDragSound") :: Sound?
    if not chainSound and Config.AUDIO.ChainDrag ~= "" then
        local s = Instance.new("Sound")
        s.Name = "ChainDragSound"
        s.SoundId = Config.AUDIO.ChainDrag
        s.Looped = true
        s.Volume = 0.0
        s.RollOffMode = Enum.RollOffMode.InverseTapered
        s.RollOffMinDistance = 8
        s.RollOffMaxDistance = 60
        s.Parent = root
        pcall(function()
            s:Play()
        end)
        chainSound = s
    end

    cachedModel = found
    motors = {
        Root = root,
        RootJoint = rootJoint,
        Waist = findMotor(found, "Waist"),
        Neck = findMotor(found, "Neck"),
        LeftShoulder = findMotor(found, "LeftShoulder"),
        RightShoulder = findMotor(found, "RightShoulder"),
        LeftElbow = findMotor(found, "LeftElbow"),
        RightElbow = findMotor(found, "RightElbow"),
        LeftHip = leftHip,
        RightHip = rightHip,
        LeftKnee = findMotor(found, "LeftKnee"),
        RightKnee = findMotor(found, "RightKnee"),
        LeftChainJoint = findMotor(found, "LeftChainJoint"),
        RightChainJoint = findMotor(found, "RightChainJoint"),
        ChainSound = chainSound,
    }
    return motors
end

local function setTransform(motor: Motor6D?, target: CFrame, alpha: number)
    if motor then
        motor.Transform = motor.Transform:Lerp(target, alpha)
    end
end

net.StalkerEventFx.OnClientEvent:Connect(function(kind: string)
    if kind == "AttackSwing" then
        attackAnimTimer = 0.72
    elseif kind == "LockerGrab" then
        grabAnimTimer = 1.05
    end
end)

RunService.RenderStepped:Connect(function(dt: number)
    breathTimer += dt

    -- Animação sutil de balanço nos NPCs de história (pacientes loucos inofensivos)
    for _, npc in CollectionService:GetTagged(Config.TAGS.StoryNPC) do
        if npc:IsA("Model") then
            local waist = npc:FindFirstChild("StoryWaist", true)
            if waist and waist:IsA("Motor6D") then
                local phase = (npc:GetAttribute("AnimPhase") :: number?) or 0
                local rock = math.sin(breathTimer * 2.6 + phase) * math.rad(14)
                waist.Transform = CFrame.Angles(rock, math.sin(breathTimer * 1.1 + phase) * math.rad(6), 0)
            end
        end
    end

    local rig = resolveStalker()
    if not rig then
        return
    end

    local possessed = cachedModel ~= nil and cachedModel:GetAttribute("PossessedByWalrider") == true
    local alpha = 1 - (1 - 0.24) ^ (dt * 60)

    if possessed then
        -- Animação dramática do Gordão sendo possuído / convulsionando pelo Walrider
        local convulse = math.sin(breathTimer * 28) * math.rad(18)
        setTransform(
            rig.RootJoint,
            CFrame.new(0, 1.4 + math.sin(breathTimer * 8) * 0.35, 0)
                * CFrame.Angles(math.rad(-20), 0, convulse * 0.4),
            alpha
        )
        setTransform(rig.Waist, CFrame.Angles(math.rad(-25), convulse, 0), alpha)
        setTransform(rig.Neck, CFrame.Angles(math.rad(-35), -convulse, convulse), alpha)
        setTransform(rig.LeftShoulder, CFrame.Angles(math.rad(110), 0, math.rad(-42)), alpha)
        setTransform(rig.RightShoulder, CFrame.Angles(math.rad(110), 0, math.rad(42)), alpha)
        if rig.ChainSound then
            rig.ChainSound.Volume = 0.65
            rig.ChainSound.PlaybackSpeed = 1.45
        end
        return
    end

    local vel = rig.Root.AssemblyLinearVelocity
    local speed = Vector3.new(vel.X, 0, vel.Z).Magnitude
    local moveBlend = math.clamp(speed / 11, 0, 1.55)
    local isMoving = speed > 0.7

    if isMoving then
        cycle += dt * (4.6 + speed * 0.45)
    end

    -- Volume e velocidade das correntes arrastando no chão conforme a velocidade do Gordão
    if rig.ChainSound then
        local targetVol = if isMoving then math.clamp(0.28 + moveBlend * 0.45, 0, 0.85) else 0.06
        rig.ChainSound.Volume += (targetVol - rig.ChainSound.Volume) * alpha
        rig.ChainSound.PlaybackSpeed = 0.82 + moveBlend * 0.38
    end

    local sinC = math.sin(cycle)
    local cosC = math.cos(cycle)
    local breath = math.sin(breathTimer * 2.6)

    if isMoving then
        local stepHalf = math.floor(cycle / math.pi)
        if stepHalf ~= lastStepHalf then
            lastStepHalf = stepHalf
            local char = localPlayer.Character
            local pRoot = if char then char:FindFirstChild("HumanoidRootPart") else nil
            if pRoot and pRoot:IsA("BasePart") then
                local dist = (pRoot.Position - rig.Root.Position).Magnitude
                if dist < 36 then
                    local strength = math.clamp(1 - (dist / 36), 0, 1) * (0.45 + moveBlend * 0.55)
                    stompShake = math.max(stompShake, strength * 0.24)
                end
            end
        end
    end

    -- Animação fluida de caminhada pesada / corrida (sem aparência travada!)
    local bodyBob = if isMoving then math.abs(sinC) * 0.30 * moveBlend else breath * 0.06
    local bodyRoll = if isMoving then sinC * math.rad(7.5) * moveBlend else 0
    setTransform(rig.RootJoint, CFrame.new(0, bodyBob, 0) * CFrame.Angles(0, 0, bodyRoll), alpha)

    local hunchPitch = math.rad(-10 - moveBlend * 12) + breath * math.rad(2.2)
    local torsoTwist = if isMoving then cosC * math.rad(13) * moveBlend else 0
    setTransform(rig.Waist, CFrame.Angles(hunchPitch, torsoTwist, -bodyRoll * 0.55), alpha)

    local headTilt = math.sin(breathTimer * 1.3) * math.rad(8)
    local headPitch = math.rad(10 + moveBlend * 8) - breath * math.rad(2)
    setTransform(rig.Neck, CFrame.Angles(headPitch, -torsoTwist * 0.5, headTilt), alpha)

    -- Pernas com passada pesada natural
    local legSwing = if isMoving then sinC * math.rad(38) * math.min(moveBlend, 1.25) else 0
    local leftKneeBend = if isMoving then math.max(0, -cosC) * math.rad(42) * math.min(moveBlend, 1.25) else 0
    local rightKneeBend = if isMoving then math.max(0, cosC) * math.rad(42) * math.min(moveBlend, 1.25) else 0

    setTransform(rig.LeftHip, CFrame.Angles(legSwing, 0, 0), alpha)
    setTransform(rig.RightHip, CFrame.Angles(-legSwing, 0, 0), alpha)
    setTransform(rig.LeftKnee, CFrame.Angles(-leftKneeBend, 0, 0), alpha)
    setTransform(rig.RightKnee, CFrame.Angles(-rightKneeBend, 0, 0), alpha)

    -- Animação de GOLPE (AttackSwing) ou AGARRAR (LockerGrab) sobrepõe os braços!
    if grabAnimTimer > 0 then
        grabAnimTimer = math.max(0, grabAnimTimer - dt)
        local t = math.sin((grabAnimTimer / 1.05) * math.pi)
        setTransform(rig.LeftShoulder, CFrame.Angles(math.rad(95 * t), 0, math.rad(18 * t)), alpha * 1.4)
        setTransform(rig.RightShoulder, CFrame.Angles(math.rad(95 * t), 0, math.rad(-18 * t)), alpha * 1.4)
        setTransform(rig.LeftElbow, CFrame.Angles(math.rad(45 * t), 0, 0), alpha * 1.4)
        setTransform(rig.RightElbow, CFrame.Angles(math.rad(45 * t), 0, 0), alpha * 1.4)
    elseif attackAnimTimer > 0 then
        attackAnimTimer = math.max(0, attackAnimTimer - dt)
        local p = 1 - (attackAnimTimer / 0.72)
        local slash = if p < 0.35 then -math.rad(75) * (p / 0.35) else math.rad(115) * ((p - 0.35) / 0.65)
        setTransform(
            rig.RightShoulder,
            CFrame.Angles(slash + math.rad(35), math.rad(-25), math.rad(22)),
            alpha * 1.6
        )
        setTransform(rig.RightElbow, CFrame.Angles(math.rad(28), 0, 0), alpha * 1.6)
        setTransform(rig.LeftShoulder, CFrame.Angles(math.rad(25), 0, math.rad(-18)), alpha)
    else
        local armSwing = if isMoving then -sinC * math.rad(34) * math.min(moveBlend, 1.3) else 0
        local armSpread = math.rad(12 + breath * 2.5)
        setTransform(rig.LeftShoulder, CFrame.Angles(armSwing + math.rad(14), 0, -armSpread), alpha)
        setTransform(rig.RightShoulder, CFrame.Angles(-armSwing + math.rad(14), 0, armSpread), alpha)

        local elbowFlex = math.rad(18 + moveBlend * 16)
        setTransform(rig.LeftElbow, CFrame.Angles(elbowFlex + math.max(0, armSwing) * 0.45, 0, 0), alpha)
        setTransform(rig.RightElbow, CFrame.Angles(elbowFlex + math.max(0, -armSwing) * 0.45, 0, 0), alpha)
    end

    -- Correntes longas balançando e arrastando atrás dos pulsos
    local chainSwingL = if isMoving
        then -cosC * math.rad(32) * math.min(moveBlend, 1.35)
        else math.sin(breathTimer * 1.8) * math.rad(5)
    local chainSwingR = if isMoving
        then cosC * math.rad(32) * math.min(moveBlend, 1.35)
        else math.cos(breathTimer * 1.8) * math.rad(5)
    setTransform(rig.LeftChainJoint, CFrame.Angles(chainSwingL, 0, math.rad(-6)), alpha)
    setTransform(rig.RightChainJoint, CFrame.Angles(chainSwingR, 0, math.rad(6)), alpha)

    if stompShake > 0.002 then
        stompShake = math.max(0, stompShake - dt * 1.35)
        local cam = workspace.CurrentCamera
        if cam and localPlayer:GetAttribute("IsHidden") ~= true then
            local rx = (math.random() - 0.5) * stompShake
            local ry = (math.random() - 0.5) * stompShake
            cam.CFrame = cam.CFrame * CFrame.new(rx * 0.5, ry * 0.5, 0)
        end
    end
end)
