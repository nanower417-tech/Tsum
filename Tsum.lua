local CONFIG = {
    autoFarm = true,
    autoClickSpeed = 10,
    collectRange = 50,
    dupeEnabled = true,
    dupeDelay = 0.05,
    preferredRemote = nil,
    espEnabled = true,
    espRefreshRate = 2,
    espTargets = {"coin","coins","money","gem","diamond","tsum","pet","chest","collect","reward","present","gift","orb"},
    espColor = Color3.fromRGB(255,255,0),
    espTransparency = 0.3,
    espOutlineColor = Color3.fromRGB(255,0,0),
}

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local LocalPlayer = Players.LocalPlayer
local Workspace = game:GetService("Workspace")

local function findRemotesContaining(keyword)
    local found = {}
    local function search(parent)
        for _, obj in ipairs(parent:GetChildren()) do
            if obj:IsA("RemoteEvent") or obj:IsA("RemoteFunction") then
                if obj.Name:lower():find(keyword:lower()) then
                    table.insert(found, obj)
                end
            end
            if #obj:GetChildren() > 0 then
                search(obj)
            end
        end
    end
    search(ReplicatedStorage)
    search(Workspace)
    return found
end

local function isTarget(obj)
    local name = obj.Name:lower()
    for _, keyword in ipairs(CONFIG.espTargets) do
        if name:find(keyword:lower()) then return true end
    end
    return false
end

if CONFIG.autoFarm then
    task.spawn(function()
        while task.wait(1 / CONFIG.autoClickSpeed) do
            pcall(function()
                VirtualInputManager:SendMouseButtonEvent(LocalPlayer:GetMouse().X, LocalPlayer:GetMouse().Y, 0, true, game, 1)
                task.wait(0.01)
                VirtualInputManager:SendMouseButtonEvent(LocalPlayer:GetMouse().X, LocalPlayer:GetMouse().Y, 0, false, game, 1)
            end)
        end
    end)

    task.spawn(function()
        while task.wait(0.5) do
            pcall(function()
                local char = LocalPlayer.Character
                if not char then return end
                local root = char:FindFirstChild("HumanoidRootPart")
                if not root then return end
                for _, part in ipairs(Workspace:GetDescendants()) do
                    if part:IsA("BasePart") and isTarget(part) then
                        if (part.Position - root.Position).Magnitude <= CONFIG.collectRange then
                            firetouchinterest(root, part, 0)
                            firetouchinterest(root, part, 1)
                        end
                    end
                end
            end)
        end
    end)
end

if CONFIG.espEnabled then
    local highlights = {}
    local function clearOldHighlights()
        for obj, hl in pairs(highlights) do
            if not obj or not obj.Parent then
                pcall(function() hl:Destroy() end)
                highlights[obj] = nil
            end
        end
    end
    local function addHighlight(obj)
        if highlights[obj] then return end
        local hl = Instance.new("Highlight")
        hl.FillColor = CONFIG.espColor
        hl.FillTransparency = CONFIG.espTransparency
        hl.OutlineColor = CONFIG.espOutlineColor
        hl.OutlineTransparency = 0
        hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        hl.Parent = obj
        highlights[obj] = hl
    end
    task.spawn(function()
        while task.wait(CONFIG.espRefreshRate) do
            pcall(function()
                clearOldHighlights()
                for _, obj in ipairs(Workspace:GetDescendants()) do
                    if (obj:IsA("BasePart") or obj:IsA("Model")) and isTarget(obj) then
                        addHighlight(obj)
                    end
                end
            end)
        end
    end)
end

if CONFIG.dupeEnabled then
    task.spawn(function()
        local possibleRemotes = {}
        if CONFIG.preferredRemote then
            local explicit = ReplicatedStorage:FindFirstChild(CONFIG.preferredRemote)
            if explicit then table.insert(possibleRemotes, explicit) end
        end
        local keywords = {"reward","claim","collect","tsum","coin","money","gem","pet","finish","complete"}
        for _, kw in ipairs(keywords) do
            local remotes = findRemotesContaining(kw)
            for _, r in ipairs(remotes) do
                if not table.find(possibleRemotes, r) then
                    table.insert(possibleRemotes, r)
                end
            end
        end
        local argsVariants = { {}, {1}, {100}, {true}, {"collect"} }
        while task.wait(CONFIG.dupeDelay) do
            for _, remote in ipairs(possibleRemotes) do
                for _, args in ipairs(argsVariants) do
                    pcall(function()
                        if remote:IsA("RemoteEvent") then
                            remote:FireServer(unpack(args))
                        elseif remote:IsA("RemoteFunction") then
                            remote:InvokeServer(unpack(args))
                        end
                    end)
                end
            end
        end
    end)
end
