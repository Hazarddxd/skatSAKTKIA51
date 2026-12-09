--[[
	skat/utils.luau - Game references, instance helpers, remotes, ByteNet access
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local PlayerScripts = LocalPlayer:WaitForChild("PlayerScripts")

local Utils = {}
Utils.__index = Utils

-- Cached references
Utils.refs = {}

-- Game mode detection
function Utils:GetGameMode()
	local Constants = ReplicatedStorage:FindFirstChild("Constants")
	if Constants then
		local ok, module = pcall(function() return require(Constants) end)
		if ok and module and module.PLACE_ENUMS then
			for name, id in pairs(module.PLACE_ENUMS) do
				if game.PlaceId == id then
					return name
				end
			end
		end
	end
	return "Unknown"
end

function Utils:IsEndlessSurvival()
	return self:GetGameMode() == "EndlessSurvival"
end

function Utils:IsKillerMode()
	local mode = self:GetGameMode()
	return mode == "KillerMode" or mode == "JuggernautMode"
end

-- Character references
function Utils:GetLocalCharacter()
	return Workspace:FindFirstChild("Characters to kill") and Workspace["Characters to kill"]:FindFirstChild(LocalPlayer.Name)
end

function Utils:GetLocalHumanoid()
	local char = self:GetLocalCharacter()
	return char and char:FindFirstChildOfClass("Humanoid")
end

function Utils:GetLocalRootPart()
	local char = self:GetLocalCharacter()
	return char and char:FindFirstChild("HumanoidRootPart")
end

function Utils:GetLocalHead()
	local char = self:GetLocalCharacter()
	return char and char:FindFirstChild("Head")
end

function Utils:IsAlive(character)
	character = character or self:GetLocalCharacter()
	if not character then return false end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	return humanoid and humanoid.Health > 0
end

function Utils:GetPlayerCharacter(player)
	player = player or LocalPlayer
	return Workspace:FindFirstChild("Characters to kill") and Workspace["Characters to kill"]:FindFirstChild(player.Name)
end

-- All survivors
function Utils:GetAllSurvivors()
	local survivors = {}
	local container = Workspace:FindFirstChild("Characters to kill")
	if container then
		for _, model in ipairs(container:GetChildren()) do
			if model:IsA("Model") and model:FindFirstChildOfClass("Humanoid") then
				table.insert(survivors, model)
			end
		end
	end
	return survivors
end

-- All killers
function Utils:GetAllKillers()
	local killers = {}
	local container = Workspace:FindFirstChild("Killers")
	if container then
		for _, model in ipairs(container:GetChildren()) do
			if model:IsA("Model") and model:FindFirstChildOfClass("Humanoid") then
				table.insert(killers, model)
			end
		end
	end
	return killers
end

-- Killer NPCs (server-side killers in Killers folder)
function Utils:GetKillerNPCs()
	local npcs = {}
	local container = Workspace:FindFirstChild("Killers")
	if container then
		for _, model in ipairs(container:GetChildren()) do
			if model:IsA("Model") and model:GetAttribute("IsSoldier") ~= true then
				local humanoid = model:FindFirstChildOfClass("Humanoid")
				if humanoid and humanoid.Health > 0 then
					table.insert(npcs, model)
				end
			end
		end
	end
	return npcs
end

-- Weapons in Workspace
function Utils:GetWorldWeapons()
	local weapons = {}
	local container = Workspace:FindFirstChild("Weapons")
	if container then
		for _, model in ipairs(container:GetChildren()) do
			if model:IsA("Model") and model:FindFirstChild("Hitbox") then
				table.insert(weapons, model)
			end
		end
	end
	return weapons
end

-- Mystery boxes
function Utils:GetMysteryBoxes()
	local boxes = {}
	local container = Workspace:FindFirstChild("Mystery Box")
	if container then
		for _, child in ipairs(container:GetChildren()) do
			if child:IsA("Model") and child.Name == "Box" then
				table.insert(boxes, child)
			end
		end
	end
	return boxes
end

-- Perks
function Utils:GetPerks()
	local perks = {}
	local container = Workspace:FindFirstChild("Perks")
	if container then
		for _, model in ipairs(container:GetChildren()) do
			if model:IsA("Model") and model:FindFirstChild("Range") then
				table.insert(perks, model)
			end
		end
	end
	return perks
end

-- Doors
function Utils:GetDoors()
	local doors = {}
	local container = Workspace:FindFirstChild("Doors")
	if container then
		for _, room in ipairs(container:GetChildren()) do
			if room:IsA("Model") then
				for _, doorModel in ipairs(room:GetChildren()) do
					if doorModel:IsA("Model") and doorModel:FindFirstChild("Door") then
						local door = doorModel.Door
						if door:FindFirstChild("Open") then
							table.insert(doors, {model = doorModel, door = door, room = room})
						end
					end
				end
			end
		end
	end
	return doors
end

-- Traps
function Utils:GetTraps()
	local traps = {}
	local container = Workspace:FindFirstChild("Traps")
	if container then
		for _, trap in ipairs(container:GetChildren()) do
			if trap:IsA("Model") and trap:FindFirstChild("Activators") then
				table.insert(traps, trap)
			end
		end
	end
	return traps
end

-- Power
function Utils:GetPowerState()
	local powerOn = ReplicatedStorage:FindFirstChild("PowerOn")
	return powerOn and powerOn.Value or false
end

-- Teleporter
function Utils:GetTeleporter()
	return Workspace.AREA51 and Workspace.AREA51:FindFirstChild("TeleporterRoom") and Workspace.AREA51.TeleporterRoom:FindFirstChild("Teleporter")
end

-- Energy machine
function Utils:GetEnergyMachine()
	return Workspace.AREA51 and Workspace.AREA51:FindFirstChild("CafeRoom") and Workspace.AREA51.CafeRoom:FindFirstChild("Coffee Machine")
end

-- Pack-a-Punch
function Utils:GetPackAPunch()
	return Workspace:FindFirstChild("PACKAPUNCH")
end

-- Points (currency)
function Utils:GetPoints()
	local leaderstats = LocalPlayer:FindFirstChild("leaderstats")
	return leaderstats and leaderstats:FindFirstChild("Points")
end

function Utils:GetPointsValue()
	local points = self:GetPoints()
	return points and points.Value or 0
end

-- Perks owned
function Utils:GetOwnedPerks()
	local perksFolder = LocalPlayer:FindFirstChild("Perks")
	local owned = {}
	if perksFolder then
		for _, boolValue in ipairs(perksFolder:GetChildren()) do
			if boolValue:IsA("BoolValue") and boolValue.Value then
				owned[boolValue.Name] = true
			end
		end
	end
	return owned
end

function Utils:GetPerkCount()
	local count = 0
	for _ in pairs(self:GetOwnedPerks()) do count = count + 1 end
	return count
end

-- Remote references
Utils.remotes = {}

function Utils:CacheRemotes()
	local remoteEvents = ReplicatedStorage:FindFirstChild("Remote Events")
	local remoteFunctions = ReplicatedStorage:FindFirstChild("Remote Functions")
	local characterRemotes = ReplicatedStorage:FindFirstChild("Character Remotes")

	if remoteEvents then
		for _, remote in ipairs(remoteEvents:GetChildren()) do
			if remote:IsA("RemoteEvent") then
				self.remotes[remote.Name] = remote
			end
		end
	end

	if remoteFunctions then
		for _, remote in ipairs(remoteFunctions:GetChildren()) do
			if remote:IsA("RemoteFunction") then
				self.remotes[remote.Name] = remote
			end
		end
	end

	if characterRemotes then
		for _, remote in ipairs(characterRemotes:GetChildren()) do
			if remote:IsA("RemoteEvent") or remote:IsA("RemoteFunction") then
				self.remotes["Character_" .. remote.Name] = remote
			end
		end
	end

	-- ByteNet remotes
	self.remotes.ByteNetReliable = ReplicatedStorage:FindFirstChild("ByteNetReliable")
	self.remotes.ByteNetUnreliable = ReplicatedStorage:FindFirstChild("ByteNetUnreliable")

	-- Common remotes by name
	self.remotes.Buy = self.remotes.Buy or (remoteEvents and remoteEvents:FindFirstChild("Buy"))
	self.remotes.GameOver = self.remotes.GameOver or (remoteEvents and remoteEvents:FindFirstChild("GameOver"))
	self.remotes.RoundEnded = self.remotes.RoundEnded or (remoteEvents and remoteEvents:FindFirstChild("RoundEnded"))
	self.remotes.PerkEvent = self.remotes.PerkEvent or (remoteEvents and remoteEvents:FindFirstChild("PerkEvent"))
	self.remotes.PlayerDown = self.remotes.PlayerDown or (remoteEvents and remoteEvents:FindFirstChild("PlayerDown"))
	self.remotes.UpgradePicked = self.remotes.UpgradePicked or (remoteEvents and remoteEvents:FindFirstChild("UpgradePicked"))
	self.remotes.UpgradeDropped = self.remotes.UpgradeDropped or (remoteEvents and remoteEvents:FindFirstChild("UpgradeDropped"))
	self.remotes.PromptStarter = self.remotes.PromptStarter or (remoteEvents and remoteEvents:FindFirstChild("PromptStarter"))
	self.remotes.EndDecision = self.remotes.EndDecision or (remoteEvents and remoteEvents:FindFirstChild("EndDecision"))
	self.remotes.TimeLeft = self.remotes.TimeLeft or (remoteEvents and remoteEvents:FindFirstChild("TimeLeft"))
	self.remotes.GamepassDetected = self.remotes.GamepassDetected or (remoteEvents and remoteEvents:FindFirstChild("GamepassDetected"))
	self.remotes.ClientDied = self.remotes.ClientDied or self.remotes.Character_ClientDied
	self.remotes.ServerTrip = self.remotes.ServerTrip or self.remotes.Character_ServerTrip
	self.remotes.ServerTeleport = self.remotes.ServerTeleport or self.remotes.Character_ServerTeleport
	self.remotes.InventoryInteractability = self.remotes.InventoryInteractability or self.remotes.Character_InventoryInteractability
	self.remotes.SkinsEquipped = self.remotes.SkinsEquipped or self.remotes.Character_SkinsEquipped
end

function Utils:GetRemote(name)
	return self.remotes[name]
end

function Utils:FireServer(name, ...)
	local remote = self:GetRemote(name)
	if remote and remote:IsA("RemoteEvent") then
		remote:FireServer(...)
		return true
	end
	return false
end

function Utils:InvokeServer(name, ...)
	local remote = self:GetRemote(name)
	if remote and remote:IsA("RemoteFunction") then
		return remote:InvokeServer(...)
	end
	return nil
end

-- ProximityPrompt helpers
function Utils:FireProximityPrompt(prompt, holdDuration)
	holdDuration = holdDuration or 0
	if prompt and prompt:IsA("ProximityPrompt") then
		prompt:InputHoldBegin()
		if holdDuration > 0 then
			task.wait(holdDuration)
		end
		prompt:InputHoldEnd()
		return true
	end
	return false
end

-- InputContext helpers
function Utils:GetInputContext(name)
	return ReplicatedStorage:FindFirstChild("InputContexts") and ReplicatedStorage.InputContexts:FindFirstChild(name)
end

function Utils:IsInputContextActive(name)
	local context = self:GetInputContext(name)
	return context and context.Enabled or false
end

-- Module requires (cached)
Utils.modules = {}

function Utils:RequireModule(path)
	if self.modules[path] then return self.modules[path] end
	local module = ReplicatedStorage:FindFirstChild(path)
	if module and module:IsA("ModuleScript") then
		local ok, result = pcall(function() return require(module) end)
		if ok then
			self.modules[path] = result
			return result
		end
	end
	return nil
end

function Utils:GetConstants()
	return self:RequireModule("Constants")
end

function Utils:GetUtilities()
	return self:RequireModule("Utilities")
end

function Utils:GetAnimator()
	return self:RequireModule("Animator")
end

function Utils:GetStateModule()
	return self:RequireModule("StateModule")
end

function Utils:GetKillerModule(name)
	return self:RequireModule("Killer." .. name)
end

function Utils:GetWeaponModule(name)
	return self:RequireModule("Weapon." .. name)
end

function Utils:GetToolModule(name)
	return self:RequireModule("Tool." .. name)
end

-- Inventory
function Utils:GetInventory()
	local inventoryModule = self:RequireModule("Inventory")
	if inventoryModule and inventoryModule.content then
		return inventoryModule.content
	end
	return {}
end

function Utils:HasTool(name)
	local inventory = self:GetInventory()
	for _, tool in ipairs(inventory) do
		if tool.Name == name or tool.Name == "PAP" .. name then
			return tool
		end
	end
	return nil
end

-- Game state
function Utils:GetRound()
	local roundLabel = PlayerGui:FindFirstChild("GameScreen") and PlayerGui.GameScreen:FindFirstChild("Upgrades") and PlayerGui.GameScreen.Upgrades:FindFirstChild("Round")
	if roundLabel and roundLabel:IsA("TextLabel") then
		return tonumber(roundLabel.Text) or 1
	end
	return 1
end

function Utils:IsInGame()
	return self:GetLocalCharacter() ~= nil
end

function Utils:IsSpectating()
	local spectateModule = PlayerScripts:FindFirstChild("Spectate")
	if spectateModule then
		local ok, mod = pcall(function() return require(spectateModule) end)
		if ok and mod and mod.is_spectating then
			return mod.is_spectating
		end
	end
	return false
end

-- Camera
function Utils:GetCamera()
	return workspace.CurrentCamera
end

function Utils:SetCameraType(cameraType)
	workspace.CurrentCamera.CameraType = cameraType
end

function Utils:SetCameraCFrame(cframe)
	workspace.CurrentCamera.CFrame = cframe
end

-- Team check (no teams in this game, but for compatibility)
function Utils:IsTeammate(player)
	return false -- FFA game
end

-- Friend check
function Utils:IsFriend(player)
	return player:IsFriendsWith(LocalPlayer.UserId)
end

-- Distance from local player
function Utils:GetDistanceFromLocal(position)
	local root = self:GetLocalRootPart()
	if root then
		return (root.Position - position).Magnitude
	end
	return math.huge
end

function Utils:GetDistanceFromLocalModel(model)
	local root = model:FindFirstChild("HumanoidRootPart")
	if root then
		return self:GetDistanceFromLocal(root.Position)
	end
	return math.huge
end

-- World to viewport check
function Utils:IsVisible(worldPos, ignoreList)
	local camera = self:GetCamera()
	local origin = camera.CFrame.Position
	local direction = (worldPos - origin).Unit * (worldPos - origin).Magnitude

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignoreList or {self:GetLocalCharacter(), Workspace:FindFirstChild("Killers")}

	local result = workspace:Raycast(origin, direction, params)
	return result == nil or result.Instance:IsDescendantOf(Workspace:FindFirstChild("Characters to kill") or Instance.new("Folder"))
end

-- Cache all references
function Utils:CacheGameReferences()
	self:CacheRemotes()
	self:GetConstants()
	self:GetUtilities()
	self:GetAnimator()
	self:GetStateModule()

	-- Pre-cache killer modules
	local killers = {"Alien", "Granny", "Chucky", "Eyeless Jack", "Robot", "Sonic.exe", "Ghostface", "Ao Oni", "Zombie", "Captain Zombie", "Fuwatti", "Jason", "Jeff", "Leatherface", "Michael Myers", "Pennywise", "Pinhead", "Rake", "Fishface", "Slenderman", "Smile Dog", "Freddy Krueger", "Tails Doll", "Jack Torrance", "Wendigo", "Yeti"}
	for _, name in ipairs(killers) do
		self:GetKillerModule(name)
	end

	-- Pre-cache weapon modules
	local weapons = {"AN-94", "SVD", "M14", "M16A2/M203", "M1911", "MP5k", "RayGun", "AWP", "M4A1", "Desert Eagle", "MG42", "Crossbow", "AK-47", "P90", "DB Shotgun", "R870", "G36C", "FreezeGun", "M1014", "Colt Anaconda", "Flamethrower"}
	for _, name in ipairs(weapons) do
		self:GetWeaponModule(name)
	end

	print("[skat/utils] Cached game references")
end

-- Cleanup
function Utils:Cleanup()
	self.refs = {}
	self.remotes = {}
	self.modules = {}
end

return Utils