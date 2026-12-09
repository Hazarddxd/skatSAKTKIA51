--[[
	skat/hooks.luau - Function hooks, metatable hooks, remote hooks
]]

local Hooks = {}
Hooks.__index = Hooks

Hooks.active_hooks = {}
Hooks.metatable_hooks = {}
Hooks.remote_hooks = {}

-- Function hooking
function Hooks:HookFunction(func, replacement)
	if not func or type(func) ~= "function" then return nil end

	local original = func
	local hooked = false

	local hook = {
		original = original,
		replacement = replacement,
		active = false,
		Enable = function(self)
			if not self.active then
				self.active = true
				hooked = true
			end
		end,
		Disable = function(self)
			if self.active then
				self.active = false
				hooked = false
			end
		end,
		IsActive = function(self)
			return self.active
		end,
		CallOriginal = function(self, ...)
			return self.original(...)
		end,
	}

	-- Replace the function in its environment
	local function findAndReplace(tbl, key, value)
		for k, v in pairs(tbl) do
			if v == func then
				tbl[k] = function(...)
					if hook.active then
						return replacement(original, ...)
					end
					return original(...)
				end
				return true
			elseif type(v) == "table" then
				if findAndReplace(v, key, value) then return true end
			end
		end
		return false
	end

	-- Try to find in globals
	findAndReplace(getgenv(), "func", replacement)

	table.insert(self.active_hooks, hook)
	return hook
end

-- Metatable hooking (for __index, __newindex, __call, etc.)
function Hooks:HookMetatable(obj, metamethod, replacement)
	local mt = getmetatable(obj)
	if not mt then return nil end

	local original = mt[metamethod]
	if not original then return nil end

	local hook = {
		object = obj,
		metamethod = metamethod,
		original = original,
		replacement = replacement,
		active = false,
		Enable = function(self)
			if not self.active then
				mt[metamethod] = function(...)
					if self.active then
						return self.replacement(self.original, ...)
					end
					return self.original(...)
				end
				self.active = true
			end
		end,
		Disable = function(self)
			if self.active then
				mt[metamethod] = self.original
				self.active = false
			end
		end,
		CallOriginal = function(self, ...)
			return self.original(...)
		end,
	}

	self.metatable_hooks[obj] = self.metatable_hooks[obj] or {}
	self.metatable_hooks[obj][metamethod] = hook

	return hook
end

-- Hook __index for property reads
function Hooks:HookIndex(obj, propertyName, replacement)
	return self:HookMetatable(obj, "__index", function(original, self, key)
		if key == propertyName and self == obj then
			return replacement(original, self, key)
		end
		return original(self, key)
	end)
end

-- Hook __newindex for property writes
function Hooks:HookNewIndex(obj, propertyName, replacement)
	return self:HookMetatable(obj, "__newindex", function(original, self, key, value)
		if key == propertyName and self == obj then
			return replacement(original, self, key, value)
		end
		return original(self, key, value)
	end)
end

-- RemoteEvent hooking
function Hooks:HookRemoteEvent(remoteEvent, callback)
	if not remoteEvent or not remoteEvent:IsA("RemoteEvent") then return nil end

	local originalFireServer = remoteEvent.FireServer
	local originalFireClient = remoteEvent.FireClient
	local originalFireAllClients = remoteEvent.FireAllClients

	local hook = {
		remote = remoteEvent,
		callback = callback,
		active = false,
		Enable = function(self)
			if not self.active then
				remoteEvent.FireServer = function(self_, ...)
					local args = {...}
					local result = {self.callback("FireServer", args, originalFireServer, self_, ...)}
					if #result > 0 then
						return unpack(result)
					end
					return originalFireServer(self_, ...)
				end
				self.active = true
			end
		end,
		Disable = function(self)
			if self.active then
				remoteEvent.FireServer = originalFireServer
				remoteEvent.FireClient = originalFireClient
				remoteEvent.FireAllClients = originalFireAllClients
				self.active = false
			end
		end,
		CallOriginal = function(self, method, ...)
			if method == "FireServer" then
				return originalFireServer(self.remote, ...)
			elseif method == "FireClient" then
				return originalFireClient(self.remote, ...)
			elseif method == "FireAllClients" then
				return originalFireAllClients(self.remote, ...)
			end
		end,
	}

	self.remote_hooks[remoteEvent] = hook
	return hook
end

-- RemoteFunction hooking
function Hooks:HookRemoteFunction(remoteFunction, callback)
	if not remoteFunction or not remoteFunction:IsA("RemoteFunction") then return nil end

	local originalInvokeServer = remoteFunction.InvokeServer
	local originalInvokeClient = remoteFunction.InvokeClient

	local hook = {
		remote = remoteFunction,
		callback = callback,
		active = false,
		Enable = function(self)
			if not self.active then
				remoteFunction.InvokeServer = function(self_, ...)
					local args = {...}
					local result = {self.callback("InvokeServer", args, originalInvokeServer, self_, ...)}
					if #result > 0 then
						return unpack(result)
					end
					return originalInvokeServer(self_, ...)
				end
				self.active = true
			end
		end,
		Disable = function(self)
			if self.active then
				remoteFunction.InvokeServer = originalInvokeServer
				remoteFunction.InvokeClient = originalInvokeClient
				self.active = false
			end
		end,
		CallOriginal = function(self, method, ...)
			if method == "InvokeServer" then
				return originalInvokeServer(self.remote, ...)
			elseif method == "InvokeClient" then
				return originalInvokeClient(self.remote, ...)
			end
		end,
	}

	self.remote_hooks[remoteFunction] = hook
	return hook
end

-- Hook OnClientEvent
function Hooks:HookOnClientEvent(remoteEvent, callback)
	if not remoteEvent or not remoteEvent:IsA("RemoteEvent") then return nil end

	local connections = {}

	local hook = {
		remote = remoteEvent,
		callback = callback,
		active = false,
		Enable = function(self)
			if not self.active then
				-- Wrap existing connections
				for _, conn in ipairs(getconnections(remoteEvent.OnClientEvent)) do
					local originalFunc = conn.Function
					conn:Disable()
					table.insert(connections, {
						connection = conn,
						original = originalFunc,
					})
					conn.Function = function(...)
						local args = {...}
						local result = {self.callback(args, originalFunc, ...)}
						if #result > 0 then
							return unpack(result)
						end
						return originalFunc(...)
					end
					conn:Enable()
				end
				self.active = true
			end
		end,
		Disable = function(self)
			if self.active then
				for _, data in ipairs(connections) do
					data.connection.Function = data.original
				end
				connections = {}
				self.active = false
			end
		end,
	}

	self.remote_hooks[remoteEvent .. "_OnClientEvent"] = hook
	return hook
end

-- ModuleScript hooking (require)
function Hooks:HookModule(moduleScript, callback)
	if not moduleScript or not moduleScript:IsA("ModuleScript") then return nil end

	local originalRequire = require
	local cachedModule = nil

	local hook = {
		module = moduleScript,
		callback = callback,
		active = false,
		Enable = function(self)
			if not self.active then
				cachedModule = require(moduleScript)
				self.active = true
			end
		end,
		Disable = function(self)
			if self.active then
				self.active = false
			end
		end,
		GetModule = function(self)
			return cachedModule
		end,
		CallOriginal = function(self)
			return cachedModule
		end,
	}

	return hook
end

-- Humanoid hooking
function Hooks:HookHumanoid(humanoid, callbacks)
	callbacks = callbacks or {}
	local hooks = {}

	if callbacks.HealthChanged then
		local conn = humanoid.HealthChanged:Connect(function(health)
			callbacks.HealthChanged(health)
		end)
		table.insert(hooks, conn)
	end

	if callbacks.StateChanged then
		local conn = humanoid.StateChanged:Connect(function(old, new)
			callbacks.StateChanged(old, new)
		end)
		table.insert(hooks, hooks, conn)
	end

	if callbacks.Died then
		local conn = humanoid.Died:Connect(function()
			callbacks.Died()
		end)
		table.insert(hooks, conn)
	end

	return {
		connections = hooks,
		DisconnectAll = function(self)
			for _, conn in ipairs(self.connections) do
				conn:Disconnect()
			end
		end,
	}
end

-- Camera hooking
function Hooks:HookCamera(callbacks)
	callbacks = callbacks or {}
	local hooks = {}

	if callbacks.CFrameChanged then
		local camera = workspace.CurrentCamera
		local lastCFrame = camera.CFrame
		local conn = game:GetService("RunService").RenderStepped:Connect(function()
			if camera.CFrame ~= lastCFrame then
				callbacks.CFrameChanged(camera.CFrame, lastCFrame)
				lastCFrame = camera.CFrame
			end
		end)
		table.insert(hooks, conn)
	end

	if callbacks.FieldOfViewChanged then
		local camera = workspace.CurrentCamera
		local lastFOV = camera.FieldOfView
		local conn = camera:GetPropertyChangedSignal("FieldOfView"):Connect(function()
			if camera.FieldOfView ~= lastFOV then
				callbacks.FieldOfViewChanged(camera.FieldOfView, lastFOV)
				lastFOV = camera.FieldOfView
			end
		end)
		table.insert(hooks, conn)
	end

	return {
		connections = hooks,
		DisconnectAll = function(self)
			for _, conn in ipairs(self.connections) do
				conn:Disconnect()
			end
		end,
	}
end

-- Input hooking
function Hooks:HookInput(callbacks)
	callbacks = callbacks or {}
	local hooks = {}
	local UserInputService = game:GetService("UserInputService")

	if callbacks.InputBegan then
		local conn = UserInputService.InputBegan:Connect(function(input, gameProcessed)
			callbacks.InputBegan(input, gameProcessed)
		end)
		table.insert(hooks, conn)
	end

	if callbacks.InputEnded then
		local conn = UserInputService.InputEnded:Connect(function(input, gameProcessed)
			callbacks.InputEnded(input, gameProcessed)
		end)
		table.insert(hooks, conn)
	end

	if callbacks.InputChanged then
		local conn = UserInputService.InputChanged:Connect(function(input, gameProcessed)
			callbacks.InputChanged(input, gameProcessed)
		end)
		table.insert(hooks, conn)
	end

	return {
		connections = hooks,
		DisconnectAll = function(self)
			for _, conn in ipairs(self.connections) do
				conn:Disconnect()
			end
		end,
	}
end

-- Initialize common hooks
function Hooks:Initialize()
	print("[skat/hooks] Initialized")
end

-- Cleanup all hooks
function Hooks:Cleanup()
	for _, hook in ipairs(self.active_hooks) do
		hook:Disable()
	end

	for obj, methods in pairs(self.metatable_hooks) do
		for _, hook in pairs(methods) do
			hook:Disable()
		end
	end

	for _, hook in pairs(self.remote_hooks) do
		hook:Disable()
	end

	self.active_hooks = {}
	self.metatable_hooks = {}
	self.remote_hooks = {}

	print("[skat/hooks] Cleaned up")
end

return Hooks