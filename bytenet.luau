--[[
	skat/bytenet.luau - ByteNet packet intercept/forge
	ByteNet is the custom networking layer used by the game
	NOTE: This RemoteEvent does not expose FireServer reliably; only OnClientEvent is hooked.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")

local ByteNet = {}
ByteNet.__index = ByteNet

ByteNet.packets = {}
ByteNet.intercepted = {}
ByteNet.forge_queue = {}
ByteNet.log_enabled = false

-- Packet structure (based on ReplicatedStorage.ByteNet)
ByteNet.packet_types = {
	-- Reliable packets
	["WeaponFire"] = {id = 1, reliable = true},
	["WeaponHit"] = {id = 2, reliable = true},
	["PlayerDamage"] = {id = 3, reliable = true},
	["PlayerDeath"] = {id = 4, reliable = true},
	["PerkPurchase"] = {id = 5, reliable = true},
	["DoorPurchase"] = {id = 6, reliable = true},
	["WeaponPurchase"] = {id = 7, reliable = true},
	["TrapActivate"] = {id = 8, reliable = true},
	["TeleporterUse"] = {id = 9, reliable = true},
	["MysteryBoxRoll"] = {id = 10, reliable = true},
	["PackAPunch"] = {id = 11, reliable = true},
	["PowerToggle"] = {id = 12, reliable = true},
	["RevivePlayer"] = {id = 13, reliable = true},
	["UpgradePickup"] = {id = 14, reliable = true},
	["GamepassPurchase"] = {id = 15, reliable = true},
	["SkinEquip"] = {id = 16, reliable = true},
	["LoadoutChange"] = {id = 17, reliable = true},
	["RoundStart"] = {id = 18, reliable = true},
	["RoundEnd"] = {id = 19, reliable = true},
	["GameOver"] = {id = 20, reliable = true},
	["KillerAbility"] = {id = 21, reliable = true},
	["KillerAttack"] = {id = 22, reliable = true},
	["KillerTargetAttack"] = {id = 23, reliable = true},
	["KillerSecondary"] = {id = 24, reliable = true},
	["SyncPosition"] = {id = 25, reliable = false},
	["SyncState"] = {id = 26, reliable = false},
}

-- Initialize ByteNet monitoring
function ByteNet:Initialize()
	self.reliableRemote = ReplicatedStorage:FindFirstChild("ByteNetReliable")
	self.unreliableRemote = ReplicatedStorage:FindFirstChild("ByteNetUnreliable")

	-- ONLY hook OnClientEvent for inbound packet logging
	-- FireServer is not hooked here because this RemoteEvent uses custom invocation
	if self.reliableRemote and self.reliableRemote:IsA("RemoteEvent") then
		self:HookOnClientEventOnly(self.reliableRemote, true)
	end

	-- Unreliable: server->client only, OnClientEvent only
	if self.unreliableRemote and self.reliableRemote:IsA("RemoteEvent") then
		self:HookOnClientEventOnly(self.unreliableRemote, false)
	end

	-- Try to load packet definitions from ByteNet module
	self:LoadPacketDefinitions()

	print("[skat/bytenet] Initialized")
end

function ByteNet:LoadPacketDefinitions()
	local byteNetModule = ReplicatedStorage:FindFirstChild("ByteNet")
	if byteNetModule then
		local ok, module = pcall(function() return require(byteNetModule) end)
		if ok and module then
			-- Try to extract packet definitions
			if module.packets then
				for name, def in pairs(module.packets) do
					self.packet_types[name] = def
				end
			end
			if module.namespaces then
				for name, ns in pairs(module.namespaces) do
					if ns.packets then
						for pname, def in pairs(ns.packets) do
							self.packet_types[name .. "." .. pname] = def
						end
					end
				end
			end
		end
	end
end

-- Hook only OnClientEvent (inbound packets)
-- FireServer is NOT hooked on this RemoteEvent
function ByteNet:HookOnClientEventOnly(remote, isReliable)
	if not remote or not remote:IsA("RemoteEvent") then return end

	local reliable = isReliable

	local connections = {}
	local raw_conns = getconnections(remote.OnClientEvent) or {}
	for _, conn in ipairs(raw_conns) do
		-- some executors don't provide conn.Function; skip those
		if conn.Function then
			local originalFunc = conn.Function
			conn:Disable()
			table.insert(connections, {connection = conn, original = originalFunc})
			conn.Function = function(...)
				local args = {...}
				local packetData = self:ParsePacket(args, reliable)

				if packetData then
					self:OnPacketReceived(packetData, reliable)

					-- Check for intercept (outbound forge would go here)
					if self.intercepted[packetData.name] then
						local intercept = self.intercepted[packetData.name]
						if intercept.callback_receive then
							local result = intercept.callback_receive(packetData, originalFunc, ...)
							if result == false then
								return
							elseif result then
								return originalFunc(unpack(result))
							end
						end
					end
				end

				return originalFunc(...)
			end
			conn:Enable()
		end
	end
	-- store connections for potential cleanup
	self.client_connections = self.client_connections or {}
	table.insert(self.client_connections, {remote = remote, connections = connections})
end

function ByteNet:ParsePacket(args, isReliable)
	-- ByteNet packets typically have: [namespace, packetName, data...]
	-- or: [packetId, data...]
	if #args < 1 then return nil end

	local first = args[1]
	local packetData = {
		raw = args,
		reliable = isReliable,
		timestamp = tick(),
	}

	if type(first) == "string" then
		-- String-based: [namespace, packetName, ...data]
		packetData.namespace = first
		packetData.name = args[2] or "unknown"
		packetData.data = {}
		for i = 3, #args do
			table.insert(packetData.data, args[i])
		end
		packetData.fullName = packetData.namespace .. "." .. packetData.name
	elseif type(first) == "number" then
		-- ID-based: [packetId, ...data]
		packetData.id = first
		packetData.data = {}
		for i = 2, #args do
			table.insert(packetData.data, args[i])
		end
		-- Try to find name from ID
		for name, def in pairs(self.packet_types) do
			if def.id == first then
				packetData.name = name
				break
			end
		end
		packetData.fullName = packetData.name or ("id_" .. first)
	else
		packetData.name = "unknown"
		packetData.data = args
	end

	return packetData
end

function ByteNet:OnPacketSent(packetData, isReliable)
	if self.log_enabled then
		print(string.format("[ByteNet TX] %s (reliable=%s): %s",
			packetData.fullName, tostring(isReliable), HttpService:JSONEncode(packetData.data)))
	end

	table.insert(self.packets, {
		direction = "sent",
		data = packetData,
	})

	-- Keep only last 1000 packets
	if #self.packets > 1000 then
		table.remove(self.packets, 1)
	end
end

function ByteNet:OnPacketReceived(packetData, isReliable)
	if self.log_enabled then
		print(string.format("[ByteNet RX] %s (reliable=%s): %s",
			packetData.fullName, tostring(isReliable), HttpService:JSONEncode(packetData.data)))
	end

	table.insert(self.packets, {
		direction = "received",
		data = packetData,
	})

	if #self.packets > 1000 then
		table.remove(self.packets, 1)
	end
end

-- Intercept packets (outbound)
function ByteNet:Intercept(packetName, callback, callbackReceive)
	self.intercepted[packetName] = {
		callback = callback,
		callback_receive = callbackReceive,
	}
	-- Note: Outbound intercept not active since FireServer not hooked;
	-- callback will only trigger if forge is used directly
	print("[skat/bytenet] Intercepting: " .. packetName)
end

function ByteNet:StopIntercept(packetName)
	self.intercepted[packetName] = nil
end

-- Forge packets (FireServer passthrough without pre-interception)
-- These will fire the remote; OnClientEvent hooks may log them
function ByteNet:ForgePacket(packetName, data, reliable)
	reliable = reliable ~= false
	local remote = reliable and self.reliableRemote or self.unreliableRemote

	if not remote then
		warn("[skat/bytenet] No remote for " .. (reliable and "reliable" or "unreliable"))
		return false
	end

	-- Find packet definition
	local def = self.packet_types[packetName]
	local args = {}

	if def and def.id then
		-- ID-based
		table.insert(args, def.id)
	else
		-- String-based: parse namespace
		local parts = string.split(packetName, ".")
		if #parts >= 2 then
			table.insert(args, parts[1]) -- namespace
			table.insert(args, parts[2]) -- packet name
		else
			table.insert(args, "Gameplay") -- default namespace
			table.insert(args, packetName)
		end
	end

	-- Add data
	if data then
		for _, v in ipairs(data) do
			table.insert(args, v)
		end
	end

	-- Fire (passthrough; OnClientEvent hooks may log)
	remote:FireServer(unpack(args))
	return true
end

-- Queue forge for next frame (batched)
function ByteNet:QueueForge(packetName, data, reliable)
	table.insert(self.forge_queue, {
		packetName = packetName,
		data = data,
		reliable = reliable,
	})
end

function ByteNet:ProcessForgeQueue()
	for _, item in ipairs(self.forge_queue) do
		self:ForgePacket(item.packetName, item.data, item.reliable)
	end
	self.forge_queue = {}
end

-- Convenience methods for common packets
function ByteNet:BuyWeapon(weaponName)
	return self:ForgePacket("WeaponPurchase", {weaponName})
end

function ByteNet:BuyPerk(perkName)
	return self:ForgePacket("PerkPurchase", {perkName})
end

function ByteNet:BuyDoor(doorModel)
	return self:ForgePacket("DoorPurchase", {doorModel})
end

function ByteNet:ActivateTrap(trapModel)
	return self:ForgePacket("TrapActivate", {trapModel})
end

function ByteNet:UseTeleporter()
	return self:ForgePacket("TeleporterUse", {})
end

function ByteNet:RollMysteryBox(boxModel)
	return self:ForgePacket("MysteryBoxRoll", {boxModel})
end

function ByteNet:PackAPunchWeapon(weaponModel)
	return self:ForgePacket("PackAPunch", {weaponModel})
end

function ByteNet:TogglePower()
	return self:ForgePacket("PowerToggle", {})
end

function ByteNet:RevivePlayer(targetPlayer)
	return self:ForgePacket("RevivePlayer", {targetPlayer})
end

function ByteNet:PickupUpgrade(upgradeName)
	return self:ForgePacket("UpgradePickup", {upgradeName})
end

function ByteNet:PurchaseGamepass(gamepassId)
	return self:ForgePacket("GamepassPurchase", {gamepassId})
end

function ByteNet:EquipSkin(skinName)
	return self:ForgePacket("SkinEquip", {skinName})
end

function ByteNet:ChangeLoadout(loadoutName)
	return self:ForgePacket("LoadoutChange", {loadoutName})
end

function ByteNet:UseKillerAbility(abilityName)
	return self:ForgePacket("KillerAbility", {abilityName})
end

function ByteNet:KillerAttack(target)
	return self:ForgePacket("KillerAttack", {target})
end

function ByteNet:KillerTargetAttack(target, hitPosition)
	return self:ForgePacket("KillerTargetAttack", {target, hitPosition})
end

function ByteNet:KillerSecondary(target)
	return self:ForgePacket("KillerSecondary", {target})
end

-- Get recent packets
function ByteNet:GetRecentPackets(count, direction)
	count = count or 50
	local result = {}
	local start = math.max(1, #self.packets - count + 1)

	for i = start, #self.packets do
		local pkt = self.packets[i]
		if not direction or pkt.direction == direction then
			table.insert(result, pkt)
		end
	end

	return result
end

-- Clear packet log
function ByteNet:ClearLog()
	self.packets = {}
end

-- Enable/disable logging
function ByteNet:SetLogging(enabled)
	self.log_enabled = enabled
end

-- Cleanup
function ByteNet:Cleanup()
	-- Restore original FireServer if needed
	self.intercepted = {}
	self.forge_queue = {}
	self.packets = {}
	self.client_connections = {}
	print("[skat/bytenet] Cleaned up")
end

return ByteNet