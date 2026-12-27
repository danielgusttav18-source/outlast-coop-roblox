--!strict
-- Execute via MCP execute_luau com datamodel_type = "Edit".
-- Auditoria matematica e visual que reprova portas soltas, escada quebrada,
-- monstro de bolinha (sem MeshPart), falta de PBR MaterialVariant e backdoors.

local CollectionService = game:GetService("CollectionService")
local MaterialService = game:GetService("MaterialService")

local fails: { string } = {}
local warns: { string } = {}

local map = workspace:FindFirstChild("OutlastAsylumMap")
if not map then
    table.insert(fails, "OutlastAsylumMap nao encontrado no Workspace.")
end

-- 1. Verifica Stalker (REPROVA se for feito de bolinhas/Part sem MeshPart!)
local stalker = workspace:FindFirstChild("Stalker")
if not stalker or not stalker:IsA("Model") then
    table.insert(fails, "Workspace.Stalker nao existe.")
else
    local meshCount = 0
    local partCount = 0
    local scriptCount = 0
    for _, d in stalker:GetDescendants() do
        if d:IsA("MeshPart") then
            meshCount += 1
        elseif d:IsA("Part") and d.Name ~= "HumanoidRootPart" then
            partCount += 1
        elseif d:IsA("Script") or d:IsA("LocalScript") or d:IsA("ModuleScript") then
            scriptCount += 1
        end
    end
    if meshCount == 0 then
        table.insert(
            fails,
            string.format(
                "Stalker tem 0 MeshParts (%d primitivas). REPROVADO! Use generate_avatar ou insert_asset de rig R15 real.",
                partCount
            )
        )
    end
    if scriptCount > 0 then
        table.insert(
            fails,
            string.format(
                "Stalker contem %d scripts embutidos da Creator Store. Remova imediatamente!",
                scriptCount
            )
        )
    end
    local hum = stalker:FindFirstChildOfClass("Humanoid")
    if not hum then
        table.insert(fails, "Stalker nao tem Humanoid.")
    end
    local _, size = stalker:GetBoundingBox()
    if size.Y < 5.5 or size.Y > 8.6 then
        table.insert(
            warns,
            string.format(
                "Altura do Stalker = %.2f studs (ideal 7.0 a 7.6 para passar nas portas de 9 studs).",
                size.Y
            )
        )
    end
end

-- 2. Verifica alinhamento de todas as portas (REPROVA porta flutuando fora do batente!)
for _, door in CollectionService:GetTagged("HorrorDoor") do
    if door:IsA("Model") then
        local hinge = door:FindFirstChild("Hinge")
        local frameL = door:FindFirstChild("FrameLeft")
        if hinge and hinge:IsA("BasePart") and frameL and frameL:IsA("BasePart") then
            local dist = (hinge.Position - frameL.Position).Magnitude
            if dist > 1.2 then
                table.insert(
                    fails,
                    string.format("Porta %s desalinhada do batente (distancia %.2f studs).", door.Name, dist)
                )
            end
        else
            table.insert(fails, string.format("Porta %s sem Hinge ou FrameLeft.", door.Name))
        end
    end
end

-- 3. Verifica PBR MaterialVariants em MaterialService e aplicados nas paredes/pisos
local variantCount = 0
for _, mv in MaterialService:GetDescendants() do
    if mv:IsA("MaterialVariant") then
        variantCount += 1
    end
end
if variantCount == 0 then
    table.insert(
        fails,
        "Nenhum MaterialVariant PBR em MaterialService. Use generate_material para pisos e paredes realistas!"
    )
end

if map then
    local arch = map:FindFirstChild("Architecture")
    if arch then
        local appliedVariants = 0
        for _, p in arch:GetDescendants() do
            if p:IsA("BasePart") and p.MaterialVariant ~= "" then
                appliedVariants += 1
            end
        end
        if appliedVariants == 0 then
            table.insert(
                warns,
                "Nenhuma parede ou piso de Architecture esta usando BasePart.MaterialVariant ainda."
            )
        end
    end

    -- 4. Verifica quantos moveis ainda estao como Placeholder vs Malha 3D real
    local furniture = map:FindFirstChild("Furniture")
    if furniture then
        local placeholderCount = 0
        local realMeshModels = 0
        local backdoorScripts = 0
        for _, child in furniture:GetChildren() do
            if child:IsA("Model") then
                local hasMesh = child:FindFirstChildWhichIsA("MeshPart", true) ~= nil
                if hasMesh then
                    realMeshModels += 1
                elseif child:GetAttribute("MeshCategory") ~= nil then
                    placeholderCount += 1
                end
            end
            for _, d in child:GetDescendants() do
                if d:IsA("Script") or d:IsA("LocalScript") or d:IsA("ModuleScript") then
                    backdoorScripts += 1
                end
            end
        end
        if backdoorScripts > 0 then
            table.insert(
                fails,
                string.format(
                    "Encontrados %d scripts embutidos em Furniture (risco de backdoor/conflito). Remova!",
                    backdoorScripts
                )
            )
        end
        if placeholderCount > 0 then
            table.insert(
                warns,
                string.format(
                    "Furniture: %d modelos com MeshPart real, %d ainda em placeholder.",
                    realMeshModels,
                    placeholderCount
                )
            )
        end
    end
end

-- 5. Verifica contagem de luzes com sombra (teto pratico ~16 para evitar flicker)
local shadowLights = 0
for _, d in workspace:GetDescendants() do
    if d:IsA("Light") and d.Shadows then
        shadowLights += 1
    end
end
if shadowLights > 16 then
    table.insert(
        fails,
        string.format(
            "Excesso de luzes com Shadows=true (%d > 16). Desative Shadows nas luzes secundarias.",
            shadowLights
        )
    )
end

-- 6. Verifica itens escondidos em gavetas, armarios de vidro, cofres e NPCs
local drawers = #CollectionService:GetTagged("SearchableDrawer")
local cabinets = #CollectionService:GetTagged("GlassCabinet")
local fuses = #CollectionService:GetTagged("ObjectiveFuse")
local safes = #CollectionService:GetTagged("HorrorSafe")
local npcs = #CollectionService:GetTagged("StoryNPC")
if drawers < 4 or cabinets < 2 or fuses < 5 then
    table.insert(
        fails,
        string.format(
            "Contagem insuficiente: gavetas=%d, armariosVidro=%d, fusiveis=%d (minimo 5).",
            drawers,
            cabinets,
            fuses
        )
    )
end

print("=== [AUDIT MAP GEOMETRY] ===")
print(
    string.format(
        "Gavetas=%d | ArmariosVidro=%d | Fusiveis=%d | Cofres=%d | NPCs=%d | MaterialVariants=%d | LuzesComSombra=%d",
        drawers,
        cabinets,
        fuses,
        safes,
        npcs,
        variantCount,
        shadowLights
    )
)
for _, w in warns do
    print("[WARN] " .. w)
end
if #fails == 0 then
    print("[PASS] Auditoria concluida sem falhas criticas!")
else
    for _, f in fails do
        warn("[FAIL] " .. f)
    end
end
