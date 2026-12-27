--!strict

local CollectionService = game:GetService("CollectionService")
local PathfindingService = game:GetService("PathfindingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AssetCatalog = require(ReplicatedStorage.Shared.AssetCatalog)
local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local ServerBus = require(script.Parent.ServerBus)

local net = Remotes.Get()

type AIState = "Patrol" | "Investigate" | "Chase" | "CheckLocker" | "Possessed"

local stalkerModel: Model? = nil
local stalkerRoot: BasePart? = nil
local stalkerHumanoid: Humanoid? = nil

local currentState: AIState = "Patrol"
local targetPlayer: Player? = nil
local targetLocker: Model? = nil
local investigatePoint: Vector3? = nil
local lastSeenPosition: Vector3? = nil
local lastSightTime = 0
local lastAttackTime = 0
local lastCalloutTime = 0
local investigateExpireTime = 0
local isPossessed = false

local loadedTracks: { [string]: AnimationTrack } = {}
local currentLocoTrack: AnimationTrack? = nil

local waypoints: { PathWaypoint } = {}
local waypointIndex = 1
local lastPathCompute = 0
local currentPatrolGoal: Vector3? = nil

-- Watchdog anti-travamento: impede o Gordão de ficar parado sem fazer nada
local lastProgressPos: Vector3? = nil
local lastProgressTime = os.clock()

local activePath = PathfindingService:CreatePath({
    AgentRadius = 1.65,
    AgentHeight = 7.4,
    AgentCanJump = false,
    AgentCanClimb = false,
    WaypointSpacing = 4,
    Costs = {
        HorrorDoor = 2,
        SqueezeGap = math.huge,
        RestrictedZone = math.huge,
    },
})

local function resolveAnimId(model: Model, attrName: string, catalogValue: string): string
    local attr = model:GetAttribute(attrName)
    if typeof(attr) == "string" then
        local normAttr = AssetCatalog.NormalizeId(attr)
        if normAttr ~= "" then
            return normAttr
        end
    end
    return AssetCatalog.NormalizeId(catalogValue)
end

local function loadOptionalAssetAnimations(model: Model, hum: Humanoid)
    table.clear(loadedTracks)
    currentLocoTrack = nil
    local catalogAnims = AssetCatalog.Animations.Stalker
    local mapping: { [string]: string } = {
        Idle = resolveAnimId(model, "AnimIdle", catalogAnims.Idle),
        Walk = resolveAnimId(model, "AnimWalk", catalogAnims.Walk),
        Chase = resolveAnimId(model, "AnimChase", catalogAnims.Chase),
        Attack = resolveAnimId(model, "AnimAttack", catalogAnims.Attack),
        DoorBash = resolveAnimId(model, "AnimDoorBash", catalogAnims.DoorBash),
    }

    local hasAny = false
    for _, id in mapping do
        if id ~= "" then
            hasAny = true
            break
        end
    end
    if not hasAny and model:GetAttribute("UseAssetAnimations") ~= true then
        return
    end

    local animator = hum:FindFirstChildOfClass("Animator")
    if not animator then
        local created = Instance.new("Animator")
        created.Parent = hum
        animator = created
    end
    if not animator then
        return
    end

    local loadedAny = false
    for key, assetId in mapping do
        if assetId ~= "" then
            local anim = Instance.new("Animation")
            anim.Name = "StalkerAnim_" .. key
            anim.AnimationId = assetId
            local ok, track = pcall(function()
                return animator:LoadAnimation(anim)
            end)
            if ok and track then
                local isAction = (key == "Attack" or key == "DoorBash")
                track.Looped = not isAction
                track.Priority = if isAction
                    then Enum.AnimationPriority.Action
                    else Enum.AnimationPriority.Movement
                loadedTracks[key] = track
                loadedAny = true
            end
        end
    end
    if loadedAny then
        model:SetAttribute("UseAssetAnimations", true)
    end
end

local function updateAssetLocomotionTrack()
    if not stalkerModel or stalkerModel:GetAttribute("UseAssetAnimations") ~= true or not stalkerRoot then
        return
    end
    local vel = stalkerRoot.AssemblyLinearVelocity
    local flatSpeed = Vector3.new(vel.X, 0, vel.Z).Magnitude
    local desired: AnimationTrack? = nil
    if flatSpeed < 0.8 then
        desired = loadedTracks.Idle
    elseif currentState == "Chase" or currentState == "CheckLocker" then
        desired = loadedTracks.Chase or loadedTracks.Walk
    else
        desired = loadedTracks.Walk or loadedTracks.Chase
    end
    if desired ~= currentLocoTrack then
        if currentLocoTrack then
            currentLocoTrack:Stop(0.2)
        end
        currentLocoTrack = desired
        if desired then
            desired:Play(0.2)
        end
    end
end

local function setState(newState: AIState)
    if currentState == newState then
        return
    end
    local prev = currentState
    currentState = newState
    workspace:SetAttribute("StalkerState", newState)
    if stalkerModel then
        stalkerModel:SetAttribute("AIState", newState)
    end
    if newState == "Chase" then
        net.StalkerEventFx:FireAllClients("ChaseStart")
        ServerBus.BroadcastAudioCue(
            "StalkerSpotted",
            if stalkerRoot then stalkerRoot.Position else nil,
            nil,
            nil
        )
    elseif newState == "CheckLocker" then
        ServerBus.BroadcastAudioCue(
            "StalkerLockerCheck",
            if stalkerRoot then stalkerRoot.Position else nil,
            nil,
            nil
        )
    elseif prev == "Chase" then
        net.StalkerEventFx:FireAllClients("ChaseEnd")
    end
end

local function emitLittlePigCallout(force: boolean?, lineIndex: number?)
    local now = os.clock()
    if not force and (now - lastCalloutTime) < Config.STALKER.CalloutCooldown then
        return
    end
    if not stalkerRoot then
        return
    end
    lastCalloutTime = now
    net.StalkerEventFx:FireAllClients("LittlePig", stalkerRoot.Position)
    ServerBus.BroadcastAudioCue("StalkerVoiceLine", stalkerRoot.Position, nil, lineIndex)
end

local function lockNetworkOwnership(model: Model)
    for _, desc in model:GetDescendants() do
        if desc:IsA("BasePart") then
            desc.Anchored = false
            pcall(function()
                desc:SetNetworkOwner(nil)
            end)
        end
    end
end

local function findStalker(): boolean
    if stalkerModel and stalkerModel.Parent and stalkerRoot and stalkerHumanoid then
        return true
    end

    local found = workspace:FindFirstChild("Stalker", true)
    if found and found:IsA("Model") then
        local root = found:FindFirstChild("HumanoidRootPart")
        local hum = found:FindFirstChildOfClass("Humanoid")
        if root and root:IsA("BasePart") and hum then
            stalkerModel = found
            stalkerRoot = root
            stalkerHumanoid = hum
            -- Garante RigType R15 quando o modelo usa peças R15 (evita congelamento em modo R6 sem Torso!)
            if found:FindFirstChild("UpperTorso") then
                hum.RigType = Enum.HumanoidRigType.R15
            end
            hum.RequiresNeck = false
            hum.PlatformStand = false
            hum.Sit = false
            hum.AutoRotate = true
            hum:ChangeState(Enum.HumanoidStateType.Running)
            root.CanCollide = false
            local upperTorso = found:FindFirstChild("UpperTorso")
            if upperTorso and upperTorso:IsA("BasePart") then
                upperTorso.CanCollide = true
            end
            local lowerTorso = found:FindFirstChild("LowerTorso")
            if lowerTorso and lowerTorso:IsA("BasePart") then
                lowerTorso.CanCollide = true
            end
            lockNetworkOwnership(found)
            loadOptionalAssetAnimations(found, hum)
            found:SetAttribute("AIState", currentState)
            workspace:SetAttribute("StalkerState", currentState)
            lastPathCompute = 0
            return true
        end
    end
    return false
end

local function getPatrolPositions(preferSameFloorY: number?): { Vector3 }
    local allNodes: { Vector3 } = {}
    local sameFloorNodes: { Vector3 } = {}
    for _, inst in CollectionService:GetTagged(Config.TAGS.PatrolNode) do
        local pos: Vector3? = nil
        if inst:IsA("BasePart") then
            pos = inst.Position
        elseif inst:IsA("Model") then
            pos = inst:GetPivot().Position
        end
        if pos then
            table.insert(allNodes, pos)
            if preferSameFloorY and math.abs(pos.Y - preferSameFloorY) < 7 then
                table.insert(sameFloorNodes, pos)
            end
        end
    end
    if preferSameFloorY and #sameFloorNodes >= 2 then
        return sameFloorNodes
    end
    return allNodes
end

local function findNearestDoor(position: Vector3, maxDist: number): Model?
    local best: Model? = nil
    local bestDist = maxDist
    for _, inst in CollectionService:GetTagged(Config.TAGS.Door) do
        if inst:IsA("Model") then
            local hinge = inst:FindFirstChild("Hinge")
            local doorPos = if hinge and hinge:IsA("BasePart")
                then hinge.Position
                else inst:GetPivot().Position
            local dist = (doorPos - position).Magnitude
            if dist < bestDist and math.abs(doorPos.Y - position.Y) < 8 then
                bestDist = dist
                best = inst
            end
        end
    end
    return best
end

local function computePathTo(goal: Vector3): boolean
    if not stalkerRoot then
        return false
    end
    lastPathCompute = os.clock()
    local ok = pcall(function()
        activePath:ComputeAsync(stalkerRoot.Position, goal)
    end)
    if ok and activePath.Status == Enum.PathStatus.Success then
        waypoints = activePath:GetWaypoints()
        waypointIndex = if #waypoints >= 2 then 2 else 1
        return true
    end
    waypoints = {}
    waypointIndex = 1
    return false
end

activePath.Blocked:Connect(function(blockedWaypointIndex: number)
    if blockedWaypointIndex >= waypointIndex then
        lastPathCompute = 0
    end
end)

local function hasLineOfSightToPlayer(player: Player): boolean
    if not stalkerRoot or not stalkerModel then
        return false
    end
    local char = player.Character
    if not char then
        return false
    end
    local pRoot = char:FindFirstChild("HumanoidRootPart")
    if not pRoot or not pRoot:IsA("BasePart") then
        return false
    end

    -- Ignora jogadores que ainda estão lá fora no estacionamento da chegada (apenas em MountMassiveMap)
    if workspace:FindFirstChild("MountMassiveMap") and pRoot.Position.X < -118 then
        return false
    end

    local hideInfo = if ServerBus.GetHideInfo then ServerBus.GetHideInfo(player) else nil
    if hideInfo and hideInfo.IsHidden then
        return false
    end

    local origin = stalkerRoot.Position + Vector3.new(0, 1.8, 0)
    local toTarget = (pRoot.Position + Vector3.new(0, 1.2, 0)) - origin
    local dist = toTarget.Magnitude
    local isCrouched = player:GetAttribute("IsCrouched") == true
    local maxRange = if isCrouched then Config.STALKER.CrouchVisionRange else Config.STALKER.VisionRange
    if dist > maxRange then
        return false
    end

    local dir = toTarget.Unit
    local dot = stalkerRoot.CFrame.LookVector:Dot(dir)
    if dot < Config.STALKER.VisionHalfAngleCos and dist > 11 then
        return false
    end

    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = { stalkerModel }

    local hit = workspace:Raycast(origin, toTarget, params)
    return hit ~= nil and hit.Instance:IsDescendantOf(char)
end

local function scanForTargets(): Player?
    if not stalkerRoot then
        return nil
    end
    local bestPlayer: Player? = nil
    local bestDist = math.huge

    for _, player in Players:GetPlayers() do
        if ServerBus.IsPlayerAlive and not ServerBus.IsPlayerAlive(player) then
            continue
        end
        if hasLineOfSightToPlayer(player) then
            local char = player.Character
            local pRoot = if char then char:FindFirstChild("HumanoidRootPart") else nil
            if pRoot and pRoot:IsA("BasePart") then
                local dist = (pRoot.Position - stalkerRoot.Position).Magnitude
                if dist < bestDist then
                    bestDist = dist
                    bestPlayer = player
                end
            end
        end
    end

    return bestPlayer
end

ServerBus.OnNoise(function(event: ServerBus.NoiseEvent)
    if isPossessed or not stalkerRoot then
        return
    end
    if workspace:FindFirstChild("MountMassiveMap") and event.Position.X < -118 then
        return
    end
    local dist = (event.Position - stalkerRoot.Position).Magnitude
    if dist > event.Radius then
        return
    end

    if currentState == "Chase" and (os.clock() - lastSightTime) < 1.5 then
        return
    end

    setState("Investigate")
    investigatePoint = event.Position
    investigateExpireTime = os.clock() + Config.STALKER.InvestigateWaitSeconds + 8
    lastPathCompute = 0
    if event.Kind == "Generator" or event.Kind == "DoorBash" or event.Kind == "Distraction" then
        emitLittlePigCallout(false)
    end
end)

ServerBus.SetStalkerPossessed = function(possessed: boolean)
    isPossessed = possessed
    if possessed then
        setState("Possessed")
        targetPlayer = nil
        targetLocker = nil
        investigatePoint = nil
        waypoints = {}
        if stalkerModel then
            stalkerModel:SetAttribute("PossessedByWalrider", true)
        end
        if stalkerHumanoid and stalkerRoot then
            stalkerHumanoid.WalkSpeed = 0
            stalkerHumanoid:MoveTo(stalkerRoot.Position)
        end
    else
        if stalkerModel then
            stalkerModel:SetAttribute("PossessedByWalrider", false)
        end
        setState("Patrol")
    end
end

ServerBus.GetStalkerPosition = function(): Vector3?
    if stalkerRoot and stalkerRoot.Parent then
        return stalkerRoot.Position
    end
    return nil
end

local function stepMovement()
    if not stalkerRoot or not stalkerHumanoid then
        return
    end
    if #waypoints == 0 or waypointIndex > #waypoints then
        return
    end

    local wp = waypoints[waypointIndex]
    local flatDelta =
        Vector3.new(wp.Position.X - stalkerRoot.Position.X, 0, wp.Position.Z - stalkerRoot.Position.Z)

    if wp.Label == "HorrorDoor" and flatDelta.Magnitude < 7.0 then
        local door = findNearestDoor(wp.Position, 7.5)
        if door and ServerBus.OpenDoorByAI then
            ServerBus.OpenDoorByAI(door)
        end
    end

    if flatDelta.Magnitude <= Config.STALKER.WaypointReachRadius then
        waypointIndex += 1
        if waypointIndex <= #waypoints then
            stalkerHumanoid:MoveTo(waypoints[waypointIndex].Position)
        end
    else
        stalkerHumanoid:MoveTo(wp.Position)
    end
end

local function updateProximityAndSanity()
    if not stalkerRoot then
        return
    end
    local maxRange = Config.STALKER.ProximityStaticRange
    for _, player in Players:GetPlayers() do
        local char = player.Character
        local pRoot = if char then char:FindFirstChild("HumanoidRootPart") else nil
        if pRoot and pRoot:IsA("BasePart") then
            local dist = (pRoot.Position - stalkerRoot.Position).Magnitude
            local intensity = if isPossessed then 0 else math.clamp(1 - (dist / maxRange), 0, 1)
            net.StalkerProximity:FireClient(player, intensity)
            if intensity > 0.35 and ServerBus.DrainPlayerSanity then
                ServerBus.DrainPlayerSanity(
                    player,
                    Config.SANITY_DRAIN_NEAR_MONSTER_PER_SEC * 0.25 * intensity
                )
            end
        end
    end
end

local function chooseNextPatrolNode(sameFloorOnly: boolean)
    if not stalkerRoot then
        return
    end
    local nodes = getPatrolPositions(if sameFloorOnly then stalkerRoot.Position.Y else nil)
    if #nodes == 0 then
        currentPatrolGoal = nil
        return
    end
    -- Escolhe um nó diferente e distante do atual para manter patrulha dinâmica
    local chosen = nodes[math.random(1, #nodes)]
    for _ = 1, 6 do
        local candidate = nodes[math.random(1, #nodes)]
        local farFromSelf = (candidate - stalkerRoot.Position).Magnitude > 16
        local differentFromPrev = not currentPatrolGoal or (candidate - currentPatrolGoal).Magnitude > 4
        if farFromSelf and differentFromPrev then
            chosen = candidate
            break
        end
    end
    currentPatrolGoal = chosen
    if not computePathTo(chosen) then
        -- Fallback para outro nó no mesmo andar
        local localNodes = getPatrolPositions(stalkerRoot.Position.Y)
        if #localNodes > 0 then
            local pick = localNodes[math.random(1, #localNodes)]
            currentPatrolGoal = pick
            if not computePathTo(pick) and stalkerHumanoid then
                stalkerHumanoid:MoveTo(pick)
            end
        end
    end
end

-- Loop principal da IA (10 Hz para decisão + watchdog anti-travamento)
task.spawn(function()
    local nextStaticBroadcast = 0
    local nextAmbientPatrolCallout = os.clock() + 18

    while true do
        task.wait(0.1)
        if not findStalker() or not stalkerRoot or not stalkerHumanoid then
            continue
        end

        local now = os.clock()

        if now >= nextStaticBroadcast then
            nextStaticBroadcast = now + 0.25
            updateProximityAndSanity()
        end

        if isPossessed then
            continue
        end

        -- Recupera imediatamente caso o Humanoid caia em estado físico travado
        local humState = stalkerHumanoid:GetState()
        if
            humState == Enum.HumanoidStateType.Physics
            or humState == Enum.HumanoidStateType.PlatformStanding
            or humState == Enum.HumanoidStateType.FallingDown
            or humState == Enum.HumanoidStateType.Ragdoll
        then
            stalkerHumanoid.PlatformStand = false
            stalkerHumanoid.Sit = false
            stalkerHumanoid:ChangeState(Enum.HumanoidStateType.Running)
        end

        -- Watchdog anti-travamento: se o Gordão ficar preso por > 2.2s, destrava e escolhe nova rota
        if not lastProgressPos or (stalkerRoot.Position - lastProgressPos).Magnitude > 1.6 then
            lastProgressPos = stalkerRoot.Position
            lastProgressTime = now
        elseif (now - lastProgressTime) > 2.2 then
            lastProgressTime = now
            lastProgressPos = stalkerRoot.Position
            if currentState == "Investigate" then
                investigatePoint = nil
                setState("Patrol")
            elseif currentState == "Chase" and (now - lastSightTime) > 1.8 then
                -- Jogador provavelmente escapou por passagem estreita!
                emitLittlePigCallout(false)
                setState("Patrol")
                targetPlayer = nil
            end
            chooseNextPatrolNode(true)
        end

        local spotted = scanForTargets()
        if spotted then
            local newlySpotted = (currentState ~= "Chase" or targetPlayer ~= spotted)
            targetPlayer = spotted
            setState("Chase")
            lastSightTime = now
            if newlySpotted then
                emitLittlePigCallout(false)
            end
            if ServerBus.MarkPlayerSpotted then
                ServerBus.MarkPlayerSpotted(spotted)
            end
            local char = spotted.Character
            local pRoot = if char then char:FindFirstChild("HumanoidRootPart") else nil
            if pRoot and pRoot:IsA("BasePart") then
                lastSeenPosition = pRoot.Position
            end
        end

        local usedDirectChase = false

        if currentState == "Chase" and targetPlayer then
            stalkerHumanoid.WalkSpeed = Config.STALKER.ChaseSpeed

            local hideInfo = if ServerBus.GetHideInfo then ServerBus.GetHideInfo(targetPlayer) else nil
            if hideInfo and hideInfo.IsHidden and hideInfo.SpotModel then
                if hideInfo.EnteredInSight then
                    setState("CheckLocker")
                    targetLocker = hideInfo.SpotModel
                    lastPathCompute = 0
                else
                    setState("Investigate")
                    investigatePoint = lastSeenPosition
                    investigateExpireTime = now + Config.STALKER.InvestigateWaitSeconds
                    targetPlayer = nil
                end
                continue
            end

            local char = targetPlayer.Character
            local pRoot = if char then char:FindFirstChild("HumanoidRootPart") else nil
            local alive = if ServerBus.IsPlayerAlive then ServerBus.IsPlayerAlive(targetPlayer) else false

            if not alive or not pRoot or not pRoot:IsA("BasePart") then
                setState("Patrol")
                targetPlayer = nil
                chooseNextPatrolNode(true)
                continue
            end

            local distToTarget = (pRoot.Position - stalkerRoot.Position).Magnitude
            if distToTarget <= Config.STALKER.AttackRange then
                if (now - lastAttackTime) >= Config.STALKER.AttackCooldown then
                    lastAttackTime = now
                    net.StalkerEventFx:FireAllClients("AttackSwing", stalkerRoot.Position)
                    ServerBus.BroadcastAudioCue("StalkerAttack", stalkerRoot.Position, nil, nil)
                    if loadedTracks.Attack then
                        loadedTracks.Attack:Play(0.08)
                    end
                    emitLittlePigCallout(false, 1)
                    if ServerBus.DamagePlayer then
                        ServerBus.DamagePlayer(targetPlayer, Config.STALKER.AttackDamage, "Stalker")
                    end
                end
            end

            if (now - lastSightTime) > Config.STALKER.LoseSightSeconds then
                setState("Investigate")
                investigatePoint = lastSeenPosition or pRoot.Position
                investigateExpireTime = now + Config.STALKER.InvestigateWaitSeconds
                targetPlayer = nil
            elseif
                spotted == targetPlayer
                and distToTarget <= 16
                and math.abs(pRoot.Position.Y - stalkerRoot.Position.Y) < 4
            then
                stalkerHumanoid:MoveTo(pRoot.Position)
                usedDirectChase = true
            elseif (now - lastPathCompute) >= Config.STALKER.PathRecomputeInterval then
                if not computePathTo(pRoot.Position) then
                    if
                        spotted == targetPlayer
                        and math.abs(pRoot.Position.Y - stalkerRoot.Position.Y) < 4
                    then
                        stalkerHumanoid:MoveTo(pRoot.Position)
                        usedDirectChase = true
                    else
                        emitLittlePigCallout(false)
                    end
                end
            end
        elseif currentState == "CheckLocker" and targetLocker and targetPlayer then
            stalkerHumanoid.WalkSpeed = Config.STALKER.InvestigateSpeed
            local exitPart = targetLocker:FindFirstChild("ExitPart")
            local goalPos = if exitPart and exitPart:IsA("BasePart")
                then exitPart.Position
                else targetLocker:GetPivot().Position

            local dist = (goalPos - stalkerRoot.Position).Magnitude
            if dist <= 6.8 then
                local currentHide = if ServerBus.GetHideInfo then ServerBus.GetHideInfo(targetPlayer) else nil
                if currentHide and currentHide.IsHidden and currentHide.SpotModel == targetLocker then
                    net.StalkerEventFx:FireAllClients("LockerGrab", stalkerRoot.Position)
                    emitLittlePigCallout(true)
                    if ServerBus.ForceExitLocker then
                        ServerBus.ForceExitLocker(targetPlayer, true)
                    end
                    if ServerBus.DamagePlayer then
                        ServerBus.DamagePlayer(targetPlayer, Config.STALKER.AttackDamage, "LockerAmbush")
                    end
                    lastAttackTime = now
                    targetLocker = nil
                    setState("Chase")
                    lastSightTime = now
                else
                    targetLocker = nil
                    targetPlayer = nil
                    setState("Patrol")
                    chooseNextPatrolNode(true)
                end
            elseif (now - lastPathCompute) >= Config.STALKER.PathRecomputeInterval then
                computePathTo(goalPos)
            end
        elseif currentState == "Investigate" and investigatePoint then
            stalkerHumanoid.WalkSpeed = Config.STALKER.InvestigateSpeed
            local dist = (investigatePoint - stalkerRoot.Position).Magnitude
            if dist <= 5.5 or now >= investigateExpireTime then
                investigatePoint = nil
                setState("Patrol")
                chooseNextPatrolNode(true)
            elseif (now - lastPathCompute) >= 0.8 then
                if not computePathTo(investigatePoint) then
                    investigatePoint = nil
                    setState("Patrol")
                    chooseNextPatrolNode(true)
                end
            end
        else
            stalkerHumanoid.WalkSpeed = Config.STALKER.PatrolSpeed
            if now >= nextAmbientPatrolCallout then
                nextAmbientPatrolCallout = now + math.random(20, 34)
                emitLittlePigCallout(false)
            end
            if not currentPatrolGoal then
                chooseNextPatrolNode(true)
            end
            local goal = currentPatrolGoal
            if goal then
                local dist = (goal - stalkerRoot.Position).Magnitude
                if dist <= 5.5 then
                    chooseNextPatrolNode(math.random() < 0.72)
                elseif (#waypoints == 0 or waypointIndex > #waypoints) and (now - lastPathCompute) >= 1.0 then
                    if not computePathTo(goal) then
                        if math.abs(goal.Y - stalkerRoot.Position.Y) < 4 then
                            stalkerHumanoid:MoveTo(goal)
                            usedDirectChase = true
                        else
                            chooseNextPatrolNode(true)
                        end
                    end
                end
            end
        end

        local nearbyDoor = findNearestDoor(stalkerRoot.Position, 6.8)
        if nearbyDoor and nearbyDoor:GetAttribute("DoorOpen") ~= true and ServerBus.OpenDoorByAI then
            if loadedTracks.DoorBash then
                loadedTracks.DoorBash:Play(0.08)
            end
            ServerBus.OpenDoorByAI(nearbyDoor)
        end

        if not usedDirectChase then
            stepMovement()
        end

        updateAssetLocomotionTrack()
    end
end)
