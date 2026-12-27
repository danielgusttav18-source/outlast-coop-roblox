--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local ServerBus = require(script.Parent.ServerBus)

local net = Remotes.Get()

local walriderModel: Model? = nil
local walriderRoot: BasePart? = nil
local isAwake = false
local lastAttackAt = 0

local function resolveWalrider(): boolean
    if walriderModel and walriderModel.Parent and walriderRoot and walriderRoot.Parent then
        return true
    end
    local found = workspace:FindFirstChild("Walrider", true)
    if found and found:IsA("Model") then
        local root = found:FindFirstChild("HumanoidRootPart")
        if root and root:IsA("BasePart") then
            walriderModel = found
            walriderRoot = root
            return true
        end
    end
    return false
end

local function findNearestLivingPlayer(origin: Vector3): (Player?, BasePart?)
    local bestPlayer: Player? = nil
    local bestRoot: BasePart? = nil
    local bestDist = math.huge

    for _, player in Players:GetPlayers() do
        if ServerBus.IsPlayerAlive and not ServerBus.IsPlayerAlive(player) then
            continue
        end
        local hideInfo = if ServerBus.GetHideInfo then ServerBus.GetHideInfo(player) else nil
        if hideInfo and hideInfo.IsHidden then
            continue
        end
        local char = player.Character
        local root = if char then char:FindFirstChild("HumanoidRootPart") else nil
        if root and root:IsA("BasePart") then
            local dist = (root.Position - origin).Magnitude
            if dist < bestDist then
                bestDist = dist
                bestPlayer = player
                bestRoot = root
            end
        end
    end

    return bestPlayer, bestRoot
end

local function moveWalriderTowards(goal: Vector3, speed: number, dt: number)
    if not walriderModel or not walriderRoot then
        return
    end
    local currentPos = walriderRoot.Position
    local delta = goal - currentPos
    local dist = delta.Magnitude
    if dist < 0.2 then
        return
    end
    local step = math.min(dist, speed * dt)
    local nextPos = currentPos + delta.Unit * step
    local lookAt = Vector3.new(goal.X, nextPos.Y, goal.Z)
    if (lookAt - nextPos).Magnitude < 0.05 then
        lookAt = nextPos + walriderRoot.CFrame.LookVector
    end
    walriderModel:PivotTo(CFrame.lookAt(nextPos, lookAt))
end

-- O Walrider desperta SOMENTE na parte final (quando a energia do gerador é restaurada)!
ServerBus.OnPowerRestored(function()
    if isAwake then
        return
    end
    isAwake = true
    workspace:SetAttribute("WalriderActive", true)

    task.spawn(function()
        if not resolveWalrider() or not walriderModel or not walriderRoot then
            return
        end

        walriderModel:SetAttribute("Active", true)
        net.WalriderStateChanged:FireAllClients("Awakened", walriderRoot.Position)

        -- Clímax estilo Outlast: o Walrider vai até o Gordão (Leitão) e o possui!
        local stalkerPos = if ServerBus.GetStalkerPosition then ServerBus.GetStalkerPosition() else nil
        if stalkerPos then
            walriderModel:PivotTo(CFrame.new(stalkerPos + Vector3.new(0, 6, 0)))
            if ServerBus.SetStalkerPossessed then
                ServerBus.SetStalkerPossessed(true)
            end
            net.WalriderStateChanged:FireAllClients("PossessedStalker", stalkerPos)
            net.StalkerEventFx:FireAllClients("WalriderPossession", stalkerPos)
            ServerBus.BroadcastAudioCue("StalkerSpotted", stalkerPos, nil, nil)
            task.wait(2.8)
        end

        net.WalriderStateChanged:FireAllClients("Hunting", walriderRoot.Position)

        local STEP = 0.05
        while isAwake and walriderModel and walriderModel.Parent and walriderRoot do
            task.wait(STEP)
            local target, tRoot = findNearestLivingPlayer(walriderRoot.Position)
            if target and tRoot then
                local hoverGoal = tRoot.Position + Vector3.new(0, 1.5, 0)
                moveWalriderTowards(hoverGoal, Config.WALRIDER.FloatSpeed, STEP)

                local dist = (tRoot.Position - walriderRoot.Position).Magnitude
                local prox = math.clamp(1 - (dist / 62), 0, 1)
                net.StalkerProximity:FireClient(target, prox)

                if prox > 0.3 and ServerBus.DrainPlayerSanity then
                    ServerBus.DrainPlayerSanity(target, Config.SANITY_DRAIN_NEAR_MONSTER_PER_SEC * STEP * 1.4)
                end

                if dist <= Config.WALRIDER.AttackRange then
                    local now = os.clock()
                    if (now - lastAttackAt) >= Config.WALRIDER.AttackCooldown then
                        lastAttackAt = now
                        ServerBus.BroadcastAudioCue("StalkerAttack", walriderRoot.Position, nil, nil)
                        if ServerBus.DamagePlayer then
                            ServerBus.DamagePlayer(target, Config.WALRIDER.AttackDamage, "Walrider")
                        end
                    end
                end
            end
        end
    end)
end)
