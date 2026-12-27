--!strict

local CollectionService = game:GetService("CollectionService")
local PathfindingService = game:GetService("PathfindingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local ServerBus = require(script.Parent.ServerBus)

local net = Remotes.Get()

type AIState = "Patrol" | "Investigate" | "Chase" | "CheckLocker"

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
local investigateExpireTime = 0

local waypoints: { PathWaypoint } = {}
local waypointIndex = 1
local lastPathCompute = 0
local patrolIndex = 1

local activePath = PathfindingService:CreatePath({
    AgentRadius = 2.2,
    AgentHeight = 8.0,
    AgentCanJump = false,
    AgentCanClimb = false,
    WaypointSpacing = 4,
    Costs = {
        HorrorDoor = 2,
        RestrictedZone = math.huge,
    },
})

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
            lockNetworkOwnership(found)
            return true
        end
    end
    return false
end

local function getPatrolPositions(): { Vector3 }
    local nodes: { Vector3 } = {}
    for _, inst in CollectionService:GetTagged(Config.TAGS.PatrolNode) do
        if inst:IsA("BasePart") then
            table.insert(nodes, inst.Position)
        elseif inst:IsA("Model") then
            table.insert(nodes, inst:GetPivot().Position)
        end
    end
    return nodes
end

local function findNearestDoor(position: Vector3, maxDist: number): Model?
    local best: Model? = nil
    local bestDist = maxDist
    for _, inst in CollectionService:GetTagged(Config.TAGS.Door) do
        if inst:IsA("Model") then
            local dist = (inst:GetPivot().Position - position).Magnitude
            if dist < bestDist then
                bestDist = dist
                best = inst
            end
        end
    end
    return best
end

local function computePathTo(goal: Vector3)
    if not stalkerRoot then
        return
    end
    lastPathCompute = os.clock()
    local ok = pcall(function()
        activePath:ComputeAsync(stalkerRoot.Position, goal)
    end)
    if ok and activePath.Status == Enum.PathStatus.Success then
        waypoints = activePath:GetWaypoints()
        waypointIndex = if #waypoints >= 2 then 2 else 1
    else
        waypoints = {}
        waypointIndex = 1
    end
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
    if dot < Config.STALKER.VisionHalfAngleCos and dist > 9 then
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
    if not stalkerRoot then
        return
    end
    local dist = (event.Position - stalkerRoot.Position).Magnitude
    if dist > event.Radius then
        return
    end

    if currentState == "Chase" and (os.clock() - lastSightTime) < 1.5 then
        return
    end

    currentState = "Investigate"
    investigatePoint = event.Position
    investigateExpireTime = os.clock() + Config.STALKER.InvestigateWaitSeconds + 6
    lastPathCompute = 0
end)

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

    if wp.Label == "HorrorDoor" and flatDelta.Magnitude < 6.5 then
        local door = findNearestDoor(wp.Position, 7.0)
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

local function updateProximityStatic()
    if not stalkerRoot then
        return
    end
    local maxRange = Config.STALKER.ProximityStaticRange
    for _, player in Players:GetPlayers() do
        local char = player.Character
        local pRoot = if char then char:FindFirstChild("HumanoidRootPart") else nil
        if pRoot and pRoot:IsA("BasePart") then
            local dist = (pRoot.Position - stalkerRoot.Position).Magnitude
            local intensity = math.clamp(1 - (dist / maxRange), 0, 1)
            net.StalkerProximity:FireClient(player, intensity)
        end
    end
end

-- Loop principal da IA (10 Hz para decisão + movimento contínuo)
task.spawn(function()
    local nextStaticBroadcast = 0

    while true do
        task.wait(0.1)
        if not findStalker() or not stalkerRoot or not stalkerHumanoid then
            continue
        end

        local now = os.clock()

        if now >= nextStaticBroadcast then
            nextStaticBroadcast = now + 0.2
            updateProximityStatic()
        end

        local spotted = scanForTargets()
        if spotted then
            targetPlayer = spotted
            currentState = "Chase"
            lastSightTime = now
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
                    currentState = "CheckLocker"
                    targetLocker = hideInfo.SpotModel
                    lastPathCompute = 0
                else
                    currentState = "Investigate"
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
                currentState = "Patrol"
                targetPlayer = nil
                continue
            end

            local distToTarget = (pRoot.Position - stalkerRoot.Position).Magnitude
            if distToTarget <= Config.STALKER.AttackRange then
                if (now - lastAttackTime) >= Config.STALKER.AttackCooldown then
                    lastAttackTime = now
                    if ServerBus.DamagePlayer then
                        ServerBus.DamagePlayer(targetPlayer, Config.STALKER.AttackDamage, "Stalker")
                    end
                end
            end

            if (now - lastSightTime) > Config.STALKER.LoseSightSeconds then
                currentState = "Investigate"
                investigatePoint = lastSeenPosition or pRoot.Position
                investigateExpireTime = now + Config.STALKER.InvestigateWaitSeconds
                targetPlayer = nil
            elseif spotted == targetPlayer and distToTarget <= 14 then
                -- Perseguição direta em linha de visão curta para evitar pausa antes do ataque
                stalkerHumanoid:MoveTo(pRoot.Position)
                usedDirectChase = true
            elseif (now - lastPathCompute) >= Config.STALKER.PathRecomputeInterval then
                computePathTo(pRoot.Position)
            end
        elseif currentState == "CheckLocker" and targetLocker and targetPlayer then
            stalkerHumanoid.WalkSpeed = Config.STALKER.InvestigateSpeed
            local exitPart = targetLocker:FindFirstChild("ExitPart")
            local goalPos = if exitPart and exitPart:IsA("BasePart")
                then exitPart.Position
                else targetLocker:GetPivot().Position

            local dist = (goalPos - stalkerRoot.Position).Magnitude
            if dist <= 6.5 then
                local currentHide = if ServerBus.GetHideInfo then ServerBus.GetHideInfo(targetPlayer) else nil
                if currentHide and currentHide.IsHidden and currentHide.SpotModel == targetLocker then
                    if ServerBus.ForceExitLocker then
                        ServerBus.ForceExitLocker(targetPlayer, true)
                    end
                    if ServerBus.DamagePlayer then
                        ServerBus.DamagePlayer(targetPlayer, Config.STALKER.AttackDamage, "LockerAmbush")
                    end
                    lastAttackTime = now
                    targetLocker = nil
                    currentState = "Chase"
                    lastSightTime = now
                else
                    targetLocker = nil
                    targetPlayer = nil
                    currentState = "Patrol"
                    lastPathCompute = 0
                end
            elseif (now - lastPathCompute) >= Config.STALKER.PathRecomputeInterval then
                computePathTo(goalPos)
            end
        elseif currentState == "Investigate" and investigatePoint then
            stalkerHumanoid.WalkSpeed = Config.STALKER.InvestigateSpeed
            local dist = (investigatePoint - stalkerRoot.Position).Magnitude
            if dist <= 5.0 or now >= investigateExpireTime then
                investigatePoint = nil
                currentState = "Patrol"
                lastPathCompute = 0
            elseif (now - lastPathCompute) >= 0.8 then
                computePathTo(investigatePoint)
            end
        else
            stalkerHumanoid.WalkSpeed = Config.STALKER.PatrolSpeed
            local nodes = getPatrolPositions()
            if #nodes > 0 then
                if patrolIndex > #nodes then
                    patrolIndex = 1
                end
                local goal = nodes[patrolIndex]
                local dist = (goal - stalkerRoot.Position).Magnitude
                if dist <= 5.0 then
                    patrolIndex = (patrolIndex % #nodes) + 1
                    computePathTo(nodes[patrolIndex])
                elseif (#waypoints == 0 or waypointIndex > #waypoints) and (now - lastPathCompute) >= 1.2 then
                    computePathTo(goal)
                end
            end
        end

        local nearbyDoor = findNearestDoor(stalkerRoot.Position, 6.5)
        if nearbyDoor and nearbyDoor:GetAttribute("DoorOpen") ~= true and ServerBus.OpenDoorByAI then
            ServerBus.OpenDoorByAI(nearbyDoor)
        end

        if not usedDirectChase then
            stepMovement()
        end
    end
end)
