--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local ServerBus = require(script.Parent.ServerBus)

local net = Remotes.Get()

local walriderModel: Model? = nil
local walriderRoot: BasePart? = nil
local dormantCFrame: CFrame? = nil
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
            if not dormantCFrame then
                dormantCFrame = found:GetPivot()
            end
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

local function pickScarePositionForPlayer(player: Player): (Vector3?, BasePart?)
    local char = player.Character
    if not char or not walriderModel then
        return nil, nil
    end
    local pRoot = char:FindFirstChild("HumanoidRootPart")
    if not pRoot or not pRoot:IsA("BasePart") then
        return nil, nil
    end

    local flatLook = Vector3.new(pRoot.CFrame.LookVector.X, 0, pRoot.CFrame.LookVector.Z)
    if flatLook.Magnitude < 0.1 then
        flatLook = Vector3.new(0, 0, -1)
    else
        flatLook = flatLook.Unit
    end

    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = { char, walriderModel }

    local origin = pRoot.Position + Vector3.new(0, 1.5, 0)
    -- Tenta aparecer na frente do jogador no corredor/sala; se estiver de cara na parede, tenta nas costas
    for _, dir in { flatLook, -flatLook } do
        local hit = workspace:Raycast(origin, dir * 24, params)
        local clearDist = if hit then (hit.Position - origin).Magnitude - 3.0 else 22.0
        if clearDist >= 9.0 then
            local dist = math.clamp(clearDist * 0.78, 9.0, 19.0)
            local pos = pRoot.Position + dir * dist + Vector3.new(0, 1.4, 0)
            return pos, pRoot
        end
    end

    return nil, nil
end

-- === MODO SUSTO / APARICOES ANTES DE ATIVAR O GERADOR (SEM DAR DANO!) ===
task.spawn(function()
    task.wait(22)
    while not isAwake do
        task.wait(math.random(26, 44))
        if isAwake then
            break
        end
        if not resolveWalrider() or not walriderModel or not walriderRoot then
            continue
        end

        local candidates: { Player } = {}
        for _, player in Players:GetPlayers() do
            local alive = if ServerBus.IsPlayerAlive then ServerBus.IsPlayerAlive(player) else true
            local hideInfo = if ServerBus.GetHideInfo then ServerBus.GetHideInfo(player) else nil
            if alive and (not hideInfo or not hideInfo.IsHidden) then
                table.insert(candidates, player)
            end
        end
        if #candidates == 0 then
            continue
        end

        local victim = candidates[math.random(1, #candidates)]
        local spawnPos, pRoot = pickScarePositionForPlayer(victim)
        if not spawnPos or not pRoot or isAwake then
            continue
        end

        local lookGoal = Vector3.new(pRoot.Position.X, spawnPos.Y, pRoot.Position.Z)
        walriderModel:PivotTo(CFrame.lookAt(spawnPos, lookGoal))
        walriderModel:SetAttribute("ScareVisible", true)

        net.WalriderStateChanged:FireClient(victim, "Scare", spawnPos)
        net.StalkerEventFx:FireClient(victim, "WalriderScare", spawnPos)
        ServerBus.BroadcastAudioCue("WalriderScare", spawnPos, victim, nil)
        if ServerBus.DrainPlayerSanity then
            ServerBus.DrainPlayerSanity(victim, 8)
        end

        -- Estilo 1: paira encarando e avanca de leve; Estilo 2: cruza rapido na frente como vulto
        local isDashScare = math.random() < 0.45
        local sideDir = pRoot.CFrame.RightVector * (if math.random() < 0.5 then 1 else -1)
        local duration = if isDashScare then 0.95 else 1.55
        local elapsed = 0
        local STEP = 0.05

        while
            elapsed < duration
            and not isAwake
            and walriderModel
            and walriderModel.Parent
            and walriderRoot
        do
            task.wait(STEP)
            elapsed += STEP
            if not pRoot.Parent then
                break
            end
            local distToVictim = (pRoot.Position - walriderRoot.Position).Magnitude
            -- Some na hora se o jogador correr muito perto (nunca da dano antes dos 5 fusiveis!)
            if distToVictim < 6.5 then
                break
            end
            if isDashScare then
                moveWalriderTowards(walriderRoot.Position + sideDir * 12, 18.0, STEP)
            else
                local creepGoal =
                    Vector3.new(pRoot.Position.X, spawnPos.Y + math.sin(elapsed * 5) * 0.25, pRoot.Position.Z)
                moveWalriderTowards(creepGoal, 4.2, STEP)
            end
        end

        if not isAwake and walriderModel and walriderModel.Parent then
            walriderModel:SetAttribute("ScareVisible", false)
            if dormantCFrame then
                walriderModel:PivotTo(dormantCFrame)
            end
        end
    end
end)

-- O Walrider desperta PARA CACAR SOMENTE na parte final (quando a energia do gerador é restaurada)!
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

        walriderModel:SetAttribute("ScareVisible", false)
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
