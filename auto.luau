--[[
	skat/auto.luau - Auto-buy doors, weapons, perks, mystery box, power, teleporter, traps
]]

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Auto = {}
Auto.__index = Auto

Auto.last_actions = {}

function Auto:Initialize()
	print("[skat/auto] Initialized")
end

function Auto:Update(deltaTime)
	local config = _G.skat_config and _G.skat_config.auto
	if not config or not config.enabled then return end

	self:AutoDoors(config.doors)
	self:AutoWeapons(config.weapons)
	self:AutoPerks(config.perks)
	self:AutoMysteryBox(config.mystery_box)
	self:AutoPower(config.power)
	self:AutoTeleporter(config.teleporter)
	self:AutoTraps(config.traps)
	self:AutoRevive(config.revive)
end

function Auto:CanAfford(cost)
	local points = Players.LocalPlayer:FindFirstChild("leaderstats") and Players.LocalPlayer.leaderstats:FindFirstChild("Points")
	return points and points.Value >= cost
end

function Auto:FireBuy(remote, ...)
	remote:FireServer(...)
end

-- Auto Doors
function Auto:AutoDoors(config)
	if not config or not config.enabled then return end
	if config.only_when_power_on then
		local powerOn = ReplicatedStorage:FindFirstChild("PowerOn")
		if powerOn and not powerOn.Value then return end
	end

	for _, doorData in ipairs(Workspace:FindFirstChild("Doors") and Workspace.Doors:GetDescendants() or {}) do
		if doorData.Name ~= "Open" or not doorData:IsA("BasePart") then continue end
		if doorData.Material ~= Enum.Material.Plastic then continue end

		local doorModel = doorData.Parent
		local costObj = doorModel and doorModel:FindFirstChild("Cost")
		local cost = costObj and costObj.Value or 0

		if cost > (config.max_cost or 10000) then continue end
		if not self:CanAfford(cost) then continue end

		local key = "door_" .. doorModel:GetFullName()
		local now = tick()
		if self.last_actions[key] and now - self.last_actions[key] < 1 then continue end

		local prompt = doorData:FindFirstChild("ProximityPrompt")
		if prompt then
			prompt:InputHoldBegin()
			task.wait(0.1)
			prompt:InputHoldEnd()
			self.last_actions[key] = now
		end
	end
end

-- Auto Weapons
function Auto:AutoWeapons(config)
	if not config or not config.enabled then return end

	local priority = config.priority or {}
	local bought = {}

	for _, weaponName in ipairs(priority) do
		if bought[weaponName] then continue end

		for _, weapon in ipairs(Workspace:FindFirstChild("Weapons") and Workspace.Weapons:GetChildren() or {}) do
			if not weapon:IsA("Model") then continue end
			if weapon.Name ~= weaponName then continue end

			local hitbox = weapon:FindFirstChild("Hitbox")
			if not hitbox then continue end

			local prompt = hitbox:FindFirstChild("ProximityPrompt")
			if not prompt then continue end

			local costObj = weapon:FindFirstChild("Cost")
			local cost = costObj and costObj.Value or 0

			if cost > (config.max_cost or 50000) then continue end
			if not self:CanAfford(cost) then continue end

			-- Check if already have or PAP version
			local hasTool = false
			local backpack = Players.LocalPlayer:FindFirstChild("Backpack")
			if backpack then
				for _, tool in ipairs(backpack:GetChildren()) do
					if tool.Name == weaponName or tool.Name == "PAP" .. weaponName then
						hasTool = true
						break
					end
				end
			end

			if hasTool and not config.auto_pap then continue end

			local key = "weapon_" .. weaponName
			local now = tick()
			if self.last_actions[key] and now - self.last_actions[key] < 2 then continue end

			prompt:InputHoldBegin()
			task.wait(0.1)
			prompt:InputHoldEnd()
			self.last_actions[key] = now
			bought[weaponName] = true
			break
		end
	end
end

-- Auto Perks
function Auto:AutoPerks(config)
	if not config or not config.enabled then return end
	if config.only_when_power_on then
		local powerOn = ReplicatedStorage:FindFirstChild("PowerOn")
		if powerOn and not powerOn.Value then return end
	end

	local priority = config.priority or {}
	local maxPerks = config.max_perks or 4
	local currentPerkCount = 0

	local perksFolder = Players.LocalPlayer:FindFirstChild("Perks")
	if perksFolder then
		for _, bv in ipairs(perksFolder:GetChildren()) do
			if bv:IsA("BoolValue") and bv.Value then currentPerkCount = currentPerkCount + 1 end
		end
	end

	if currentPerkCount >= maxPerks then return end

	for _, perkName in ipairs(priority) do
		if currentPerkCount >= maxPerks then break end

		local perk = Workspace:FindFirstChild("Perks") and Workspace.Perks:FindFirstChild(perkName)
		if not perk then continue end

		local range = perk:FindFirstChild("Range")
		if not range then continue end

		local prompt = range:FindFirstChild("ProximityPrompt")
		if not prompt or not prompt.Enabled then continue end

		local costObj = perk:FindFirstChild("Cost")
		local cost = costObj and costObj.Value or 0

		if not self:CanAfford(cost) then continue end

		-- Check if already owned
		local owned = perksFolder and perksFolder:FindFirstChild(perkName)
		if owned and owned.Value then continue end

		local key = "perk_" .. perkName
		local now = tick()
		if self.last_actions[key] and now - self.last_actions[key] < 2 then continue end

		prompt:InputHoldBegin()
		task.wait(0.1)
		prompt:InputHoldEnd()
		self.last_actions[key] = now
		currentPerkCount = currentPerkCount + 1
	end
end

-- Auto Mystery Box
function Auto:AutoMysteryBox(config)
	if not config or not config.enabled then return end
	if not config.auto_roll then return end

	local boxes = Workspace:FindFirstChild("Mystery Box") and Workspace["Mystery Box"]:GetChildren() or {}
	for _, box in ipairs(boxes) do
		if box.Name ~= "Box" then continue end

		local front = box:FindFirstChild("Front")
		if not front then continue end

		local prompt = front:FindFirstChild("ProximityPrompt")
		if not prompt or not prompt.Enabled then continue end

		local costObj = box:FindFirstChild("Cost")
		local cost = costObj and costObj.Value or 0

		if cost > (config.max_cost_per_roll or 1000) then continue end
		if not self:CanAfford(cost) then continue end

		-- Check roll limit
		local key = "mysterybox_" .. tostring(box)
		local rolls = self.last_actions[key .. "_rolls"] or 0
		if rolls >= (config.max_rolls or 10) then continue end

		-- Check stop-on weapons
		local chosenWeapon = box:FindFirstChild("ChosenWeapon")
		if chosenWeapon and chosenWeapon.Value ~= "" then
			for _, stopWeapon in ipairs(config.stop_on or {}) do
				if string.find(chosenWeapon.Value, stopWeapon) then
					return -- Got desired weapon
				end
			end
		end

		prompt:InputHoldBegin()
		task.wait(0.1)
		prompt:InputHoldEnd()
		self.last_actions[key .. "_rolls"] = rolls + 1
		task.wait(1) -- Wait for animation
	end
end

-- Auto Power
function Auto:AutoPower(config)
	if not config or not config.enabled then return end
	if not config.auto_turn_on then return end

	local powerOn = ReplicatedStorage:FindFirstChild("PowerOn")
	if powerOn and powerOn.Value then return end

	-- Find power switch
	local powerSwitch = Workspace.AREA51 and Workspace.AREA51:FindFirstChild("PowerRoom") and Workspace.AREA51.PowerRoom:FindFirstChild("PowerSwitch")
	if not powerSwitch then return end

	local prompt = powerSwitch:FindFirstChild("ProximityPrompt")
	if not prompt then return end

	local key = "power_switch"
	local now = tick()
	if self.last_actions[key] and now - self.last_actions[key] < 5 then return end

	prompt:InputHoldBegin()
	task.wait(0.1)
	prompt:InputHoldEnd()
	self.last_actions[key] = now
end

-- Auto Teleporter
function Auto:AutoTeleporter(config)
	if not config or not config.enabled then return end
	if not config.auto_use then return end

	local round = 1
	local roundLabel = Players.LocalPlayer:FindFirstChild("PlayerGui") and Players.LocalPlayer.PlayerGui:FindFirstChild("GameScreen") and Players.LocalPlayer.PlayerGui.GameScreen:FindFirstChild("Upgrades") and Players.LocalPlayer.PlayerGui.GameScreen.Upgrades:FindFirstChild("Round")
	if roundLabel and roundLabel:IsA("TextLabel") then
		round = tonumber(roundLabel.Text) or 1
	end

	if round < (config.min_round or 10) then return end

	local powerOn = ReplicatedStorage:FindFirstChild("PowerOn")
	if not powerOn or not powerOn.Value then return end

	local teleporter = Workspace.AREA51 and Workspace.AREA51:FindFirstChild("TeleporterRoom") and Workspace.AREA51.TeleporterRoom:FindFirstChild("Teleporter")
	if not teleporter then return end

	local middle = teleporter:FindFirstChild("Control Panels") and teleporter["Control Panels"]:FindFirstChild("Middle")
	local teleportButton = middle and middle:FindFirstChild("Teleport")
	local prompt = teleportButton and teleportButton:FindFirstChild("ProximityPrompt")
	if not prompt or not prompt.Enabled then return end

	local costObj = middle and middle:FindFirstChild("Cost")
	local cost = costObj and costObj.Value or 0

	if not self:CanAfford(cost) then return end

	local key = "teleporter"
	local now = tick()
	if self.last_actions[key] and now - self.last_actions[key] < 10 then return end

	prompt:InputHoldBegin()
	task.wait(0.1)
	prompt:InputHoldEnd()
	self.last_actions[key] = now
end

-- Auto Traps
function Auto:AutoTraps(config)
	if not config or not config.enabled then return end
	if not config.auto_activate then return end
	if config.only_when_power_on then
		local powerOn = ReplicatedStorage:FindFirstChild("PowerOn")
		if powerOn and not powerOn.Value then return end
	end

	for _, trap in ipairs(Workspace:FindFirstChild("Traps") and Workspace.Traps:GetChildren() or {}) do
		if not trap:IsA("Model") then continue end
		if trap:FindFirstChild("Busy") and trap.Busy.Value then continue end

		local costObj = trap:FindFirstChild("Cost")
		local cost = costObj and costObj.Value or 0

		if cost > (config.max_cost or 5000) then continue end
		if not self:CanAfford(cost) then continue end

		local activators = trap:FindFirstChild("Activators")
		if not activators then continue end

		for _, activator in ipairs(activators:GetChildren()) do
			local click = activator:FindFirstChild("Click")
			local main = click and click:FindFirstChild("Main")
			local prompt = main and main:FindFirstChild("ProximityPrompt")
			if not prompt or not prompt.Enabled then continue end

			local key = "trap_" .. trap.Name .. "_" .. activator.Name
			local now = tick()
			if self.last_actions[key] and now - self.last_actions[key] < 3 then continue end

			prompt:InputHoldBegin()
			task.wait(0.1)
			prompt:InputHoldEnd()
			self.last_actions[key] = now
		end
	end
end

-- Auto Revive
function Auto:AutoRevive(config)
	if not config or not config.enabled then return end
	if not config.auto_revive then return end

	local localChar = Workspace:FindFirstChild("Characters to kill") and Workspace["Characters to kill"]:FindFirstChild(Players.LocalPlayer.Name)
	local localRoot = localChar and localChar:FindFirstChild("HumanoidRootPart")
	if not localRoot then return end

	for _, player in ipairs(Players:GetPlayers()) do
		if player == Players.LocalPlayer then continue end

		local char = Workspace:FindFirstChild("Characters to kill") and Workspace["Characters to kill"]:FindFirstChild(player.Name)
		if not char then continue end

		local humanoid = char:FindFirstChildOfClass("Humanoid")
		if not humanoid or humanoid.Health > 0 then continue end

		-- Check if downed (has Reviving value)
		local reviving = char:FindFirstChild("Reviving")
		if not reviving then continue end

		local rootPart = char:FindFirstChild("HumanoidRootPart")
		if not rootPart then continue end

		local distance = (localRoot.Position - rootPart.Position).Magnitude
		if distance > (config.range or 50) then continue end

		-- Find revive prompt
		local prompt = rootPart:FindFirstChild("RevivePrompt") or char:FindFirstChild("RevivePrompt")
		if not prompt then
			-- Check for proximity prompt on the downed player
			for _, descendant in ipairs(char:GetDescendants()) do
				if descendant:IsA("ProximityPrompt") and string.find(descendant.Name:lower(), "revive") then
					prompt = descendant
					break
				end
			end
		end

		if prompt and prompt.Enabled then
			local key = "revive_" .. player.Name
			local now = tick()
			if self.last_actions[key] and now - self.last_actions[key] < 2 then continue end

			prompt:InputHoldBegin()
			task.wait(0.1)
			prompt:InputHoldEnd()
			self.last_actions[key] = now
		end
	end
end

function Auto:Cleanup()
	self.last_actions = {}
	print("[skat/auto] Cleaned up")
end

return Auto