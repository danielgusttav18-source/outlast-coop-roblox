--!strict

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local localPlayer = Players.LocalPlayer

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
}

local cachedModel: Model? = nil
local motors: StalkerMotors? = nil
local cycle = 0
local breathTimer = 0
local lastStepHalf = 0
local stompShake = 0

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

    -- Só anima proceduralmente rigs procedurais (BruteV2/BruteV3); se o usuário trocar por um R15 com Animator, não interfere
    local rigVer = found:GetAttribute("StalkerRigVersion")
    if rigVer ~= "BruteV2" and rigVer ~= "BruteV3" then
        cachedModel = found
        motors = nil
        return nil
    end

    local root = found:FindFirstChild("HumanoidRootPart")
    if not root or not root:IsA("BasePart") then
        return nil
    end

    cachedModel = found
    motors = {
        Root = root,
        RootJoint = findMotor(found, "RootJoint"),
        Waist = findMotor(found, "Waist"),
        Neck = findMotor(found, "Neck"),
        LeftShoulder = findMotor(found, "LeftShoulder"),
        RightShoulder = findMotor(found, "RightShoulder"),
        LeftElbow = findMotor(found, "LeftElbow"),
        RightElbow = findMotor(found, "RightElbow"),
        LeftHip = findMotor(found, "LeftHip"),
        RightHip = findMotor(found, "RightHip"),
        LeftKnee = findMotor(found, "LeftKnee"),
        RightKnee = findMotor(found, "RightKnee"),
        LeftChainJoint = findMotor(found, "LeftChainJoint"),
        RightChainJoint = findMotor(found, "RightChainJoint"),
    }
    return motors
end

local function setTransform(motor: Motor6D?, target: CFrame, alpha: number)
    if motor then
        motor.Transform = motor.Transform:Lerp(target, alpha)
    end
end

RunService.RenderStepped:Connect(function(dt: number)
    local rig = resolveStalker()
    if not rig then
        return
    end

    local vel = rig.Root.AssemblyLinearVelocity
    local speed = Vector3.new(vel.X, 0, vel.Z).Magnitude
    local moveBlend = math.clamp(speed / 12, 0, 1.45)
    local isMoving = speed > 0.8

    breathTimer += dt
    if isMoving then
        cycle += dt * (4.2 + speed * 0.42)
    end

    local alpha = 1 - (1 - 0.22) ^ (dt * 60)
    local sinC = math.sin(cycle)
    local cosC = math.cos(cycle)
    local breath = math.sin(breathTimer * 2.4)

    -- Detecção de pisada pesada para micro-tremor de câmera por proximidade
    if isMoving then
        local stepHalf = math.floor(cycle / math.pi)
        if stepHalf ~= lastStepHalf then
            lastStepHalf = stepHalf
            local char = localPlayer.Character
            local pRoot = if char then char:FindFirstChild("HumanoidRootPart") else nil
            if pRoot and pRoot:IsA("BasePart") then
                local dist = (pRoot.Position - rig.Root.Position).Magnitude
                if dist < 34 then
                    local strength = math.clamp(1 - (dist / 34), 0, 1) * (0.45 + moveBlend * 0.55)
                    stompShake = math.max(stompShake, strength * 0.22)
                end
            end
        end
    end

    -- Corpo pesado balançando de um lado para o outro (passo brutal estilo Chris Walker)
    local bodyBob = if isMoving then math.abs(sinC) * 0.26 * moveBlend else breath * 0.04
    local bodyRoll = if isMoving then sinC * math.rad(5.5) * moveBlend else 0
    setTransform(rig.RootJoint, CFrame.new(0, bodyBob, 0) * CFrame.Angles(0, 0, bodyRoll), alpha)

    local hunchPitch = math.rad(-10 - moveBlend * 11) + breath * math.rad(1.8)
    local torsoTwist = if isMoving then cosC * math.rad(9) * moveBlend else 0
    setTransform(rig.Waist, CFrame.Angles(hunchPitch, torsoTwist, -bodyRoll * 0.5), alpha)

    -- Cabeça pesada e olhar fixo/inquietante
    local headTilt = math.sin(breathTimer * 1.1) * math.rad(6)
    local headPitch = math.rad(8 + moveBlend * 7) - breath * math.rad(1.5)
    setTransform(rig.Neck, CFrame.Angles(headPitch, -torsoTwist * 0.45, headTilt), alpha)

    -- Pernas com passo largo e pesado
    local legSwing = if isMoving then sinC * math.rad(34) * math.min(moveBlend, 1.2) else 0
    local leftKneeBend = if isMoving then math.max(0, -cosC) * math.rad(38) * math.min(moveBlend, 1.2) else 0
    local rightKneeBend = if isMoving then math.max(0, cosC) * math.rad(38) * math.min(moveBlend, 1.2) else 0

    setTransform(rig.LeftHip, CFrame.Angles(legSwing, 0, 0), alpha)
    setTransform(rig.RightHip, CFrame.Angles(-legSwing, 0, 0), alpha)
    setTransform(rig.LeftKnee, CFrame.Angles(-leftKneeBend, 0, 0), alpha)
    setTransform(rig.RightKnee, CFrame.Angles(-rightKneeBend, 0, 0), alpha)

    -- Braços largos e ameaçadores balançando em oposição às pernas
    local armSwing = if isMoving then -sinC * math.rad(28) * math.min(moveBlend, 1.25) else 0
    local armSpread = math.rad(8 + breath * 2)
    setTransform(rig.LeftShoulder, CFrame.Angles(armSwing + math.rad(12), 0, -armSpread), alpha)
    setTransform(rig.RightShoulder, CFrame.Angles(-armSwing + math.rad(12), 0, armSpread), alpha)

    local elbowFlex = math.rad(16 + moveBlend * 14)
    setTransform(rig.LeftElbow, CFrame.Angles(elbowFlex + math.max(0, armSwing) * 0.4, 0, 0), alpha)
    setTransform(rig.RightElbow, CFrame.Angles(elbowFlex + math.max(0, -armSwing) * 0.4, 0, 0), alpha)

    -- Correntes nos pulsos balançando com inércia atrasada
    local chainSwingL = if isMoving
        then -cosC * math.rad(26) * math.min(moveBlend, 1.3)
        else math.sin(breathTimer * 1.9) * math.rad(4)
    local chainSwingR = if isMoving
        then cosC * math.rad(26) * math.min(moveBlend, 1.3)
        else math.cos(breathTimer * 1.9) * math.rad(4)
    setTransform(rig.LeftChainJoint, CFrame.Angles(chainSwingL, 0, math.rad(-6)), alpha)
    setTransform(rig.RightChainJoint, CFrame.Angles(chainSwingR, 0, math.rad(6)), alpha)

    -- Aplica tremor sutil na câmera do jogador quando o brutamontes pisa forte perto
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
