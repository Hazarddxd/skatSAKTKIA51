--[[
	skat/config.luau - Configuration management with JSON persistence
]]

local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local Config = {}
Config.__index = Config

-- Default configuration
Config.defaults = {
	-- Global
	enabled = true,
	menu_key = "RightShift",
	menu_open = false,

	-- ESP
	esp = {
		enabled = true,
		players = {
			enabled = true,
			boxes = true,
			skeletons = true,
			names = true,
			health = true,
			distance = true,
			tracers = true,
			team_check = false,
			color_enemy = {1, 0, 0, 1},
			color_friendly = {0, 1, 0, 1},
			color_local = {0, 0, 1, 1},
			max_distance = 5000,
		},
		killers = {
			enabled = true,
			boxes = true,
			skeletons = true,
			names = true,
			health = true,
			distance = true,
			color = {1, 0.5, 0, 1},
			max_distance = 5000,
		},
		items = {
			enabled = true,
			weapons = true,
			tools = true,
			collectibles = true,
			color = {0, 1, 1, 1},
			max_distance = 2000,
		},
		doors = {
			enabled = true,
			color_locked = {1, 0, 0, 1},
			color_unlocked = {0, 1, 0, 1},
			show_cost = true,
			max_distance = 1000,
		},
		perks = {
			enabled = true,
			color_available = {0, 1, 0, 1},
			color_owned = {1, 1, 0, 1},
			color_locked = {1, 0, 0, 1},
			show_cost = true,
			max_distance = 1000,
		},
		mystery_boxes = {
			enabled = true,
			color = {1, 0, 1, 1},
			show_cost = true,
			max_distance = 2000,
		},
		power = {
			enabled = true,
			color_on = {0, 1, 0, 1},
			color_off = {1, 0, 0, 1},
			max_distance = 5000,
		},
		teleporter = {
			enabled = true,
			color = {1, 1, 0, 1},
			show_cost = true,
			max_distance = 5000,
		},
		traps = {
			enabled = true,
			color = {1, 0.5, 0, 1},
			show_cost = true,
			max_distance = 1000,
		},
		font_size = 14,
		line_thickness = 1,
	},

	-- Chams
	chams = {
		enabled = false,
		players = {
			enabled = false,
			visible_color = {0, 1, 0, 0.5},
			hidden_color = {1, 0, 0, 0.5},
			material = "ForceField",
			wireframe = false,
		},
		killers = {
			enabled = false,
			visible_color = {1, 0.5, 0, 0.5},
			hidden_color = {1, 0, 0, 0.5},
			material = "Neon",
			wireframe = false,
		},
		weapons = {
			enabled = false,
			color = {0, 1, 1, 0.5},
			material = "Glass",
			wireframe = false,
		},
		viewmodel = {
			enabled = false,
			color = {0, 1, 0, 0.5},
			material = "ForceField",
			wireframe = false,
		},
	},

	-- Radar
	radar = {
		enabled = false,
		position = {20, 20},
		size = {200, 200},
		range = 5000,
		rotation = true,
		show_players = true,
		show_killers = true,
		show_items = true,
		show_local = true,
		background_color = {0, 0, 0, 0.5},
		border_color = {1, 1, 1, 1},
		player_color = {0, 1, 0, 1},
		killer_color = {1, 0, 0, 1},
		item_color = {0, 1, 1, 1},
		local_color = {0, 0, 1, 1},
	},

	-- Aimbot
	aimbot = {
		enabled = false,
		key = "MouseButton2",
		hold_key = true,
		fov = 100,
		fov_circle = true,
		fov_color = {1, 0, 0, 0.5},
		smoothing = 0.1,
		smoothing_method = "linear", -- linear, exponential
		target_part = "Head", -- Head, HumanoidRootPart, Closest
		target_players = true,
		target_killers = true,
		target_npcs = false,
		team_check = false,
		wall_check = true,
		visibility_check = true,
		prediction = true,
		prediction_method = "linear", -- linear, gravity
		bullet_speed = 1000,
		max_distance = 5000,
		ignore_friends = true,
		ignore_forcefield = true,
		ignore_dead = true,
		humanize = false,
		humanize_factor = 0.1,
	},

	-- Triggerbot
	triggerbot = {
		enabled = false,
		key = "MouseButton1",
		hold_key = true,
		delay = 0,
		delay_random = 0,
		target_players = true,
		target_killers = true,
		team_check = false,
		wall_check = true,
		ignore_friends = true,
		ignore_forcefield = true,
	},

	-- Auto
	auto = {
		enabled = false,
		doors = {
			enabled = false,
			auto_buy = true,
			max_cost = 10000,
			only_when_power_on = true,
		},
		weapons = {
			enabled = false,
			auto_buy = true,
			auto_pap = true,
			priority = {"RayGun", "MG42", "AWP", "SVD", "AN-94", "AK-47", "M14", "M16A2/M203", "M4A1", "P90", "R870", "G36C", "FreezeGun", "M1014", "Colt Anaconda", "Flamethrower", "M1911", "Desert Eagle", "MP5k", "DB Shotgun", "Crossbow"},
			max_cost = 50000,
		},
		perks = {
			enabled = false,
			auto_buy = true,
			priority = {"Juggernog", "Quick Revive", "Speed Cola", "Double Tap", "Deadshot Daiquiri", "Stamin-Up", "Electric Cherry", "Who's Who"},
			max_perks = 4,
			only_when_power_on = true,
		},
		mystery_box = {
			enabled = false,
			auto_roll = false,
			max_rolls = 10,
			max_cost_per_roll = 1000,
			stop_on = {"RayGun", "MG42", "AWP", "SVD", "AN-94"},
		},
		power = {
			enabled = false,
			auto_turn_on = true,
		},
		teleporter = {
			enabled = false,
			auto_use = false,
			min_round = 10,
		},
		traps = {
			enabled = false,
			auto_activate = true,
			max_cost = 5000,
			only_when_power_on = true,
		},
		revive = {
			enabled = false,
			auto_revive = true,
			range = 50,
		},
	},

	-- Movement
	movement = {
		enabled = false,
		speed = {
			enabled = false,
			speed = 50,
			key = "LeftShift",
			method = "WalkSpeed", -- WalkSpeed, CFrame, Velocity
		},
		fly = {
			enabled = false,
			speed = 100,
			key = "F",
			method = "BodyVelocity", -- BodyVelocity, CFrame, Velocity
			vertical_speed = 50,
		},
		noclip = {
			enabled = false,
			key = "N",
		},
		infinite_jump = {
			enabled = false,
		},
		godmode = {
			enabled = false,
			method = "HealthChanged", -- HealthChanged, StateEnabled, ForceField
		},
		no_fall_damage = {
			enabled = false,
		},
	},

	-- Combat
	combat = {
		enabled = false,
		infinite_ammo = {
			enabled = false,
		},
		no_recoil = {
			enabled = false,
			method = "Camera", -- Camera, Viewmodel, Both
		},
		no_spread = {
			enabled = false,
		},
		rapid_fire = {
			enabled = false,
			rate_multiplier = 3,
		},
		instant_reload = {
			enabled = false,
		},
		auto_reload = {
			enabled = false,
		},
		always_headshot = {
			enabled = false,
			method = "SilentAim", -- SilentAim, HitboxExpansion
		},
		bullet_tracers = {
			enabled = false,
			color = {1, 1, 0, 1},
			lifetime = 2,
		},
		hit_sound = {
			enabled = false,
			sound_id = "rbxassetid://131058102",
			volume = 1,
		},
		hit_marker = {
			enabled = false,
			color = {1, 1, 1, 1},
			size = 10,
			duration = 0.3,
		},
	},

	-- Unlock
	unlock = {
		enabled = false,
		skins = {
			enabled = false,
			all = true,
		},
		killers = {
			enabled = false,
			all = true,
		},
		weapons = {
			enabled = false,
			all = true,
		},
		gamepasses = {
			enabled = false,
			all = true,
		},
	},

	-- Killer
	killer = {
		enabled = false,
		esp = {
			enabled = false,
			survivors_only = true,
			boxes = true,
			skeletons = true,
			names = true,
			health = true,
			distance = true,
			color = {0, 1, 0, 1},
			max_distance = 5000,
		},
		aimbot = {
			enabled = false,
			key = "MouseButton2",
			fov = 150,
			smoothing = 0.05,
			target_part = "HumanoidRootPart",
			prediction = true,
			wall_check = true,
		},
		instant_kill = {
			enabled = false,
			range = 100,
		},
		ability_spam = {
			enabled = false,
			lockdoor = false,
			ragemode = false,
			blackout = false,
		},
		no_attack_cooldown = {
			enabled = false,
		},
		infinite_secondary = {
			enabled = false,
		},
		teleport_to_target = {
			enabled = false,
			key = "T",
		},
	},

	-- Visual
	visual = {
		enabled = false,
		fullbright = {
			enabled = false,
			brightness = 2,
			ambient = {1, 1, 1},
		},
		no_fog = {
			enabled = false,
		},
		no_shadows = {
			enabled = false,
		},
		fov_changer = {
			enabled = false,
			fov = 120,
		},
		third_person = {
			enabled = false,
			distance = 10,
			key = "V",
		},
		freelook = {
			enabled = false,
			key = "LeftAlt",
		},
		crosshair = {
			enabled = false,
			type = "dot", -- dot, cross, circle, dynamic
			color = {1, 1, 1, 1},
			size = 5,
			gap = 3,
			thickness = 2,
		},
		hitbox_visualizer = {
			enabled = false,
			color = {1, 0, 0, 0.5},
			show_head = true,
			show_torso = true,
			show_limbs = true,
			wireframe = true,
		},
		bullet_tracers = {
			enabled = false,
			color = {1, 1, 0, 1},
			lifetime = 3,
		},
		impact_effects = {
			enabled = false,
			color = {1, 0, 0, 1},
			size = 0.5,
		},
		remove_blur = {
			enabled = false,
		},
		show_hidden_ui = {
			enabled = false,
		},
		viewmodel_chams = {
			enabled = false,
			color = {0, 1, 0, 0.5},
			material = "ForceField",
		},
	},

	-- ByteNet
	bytenet = {
		enabled = false,
		log_packets = false,
		intercept = {
			enabled = false,
			packets = {},
		},
		forge = {
			enabled = false,
			packets = {},
		},
	},
}

-- Current config (merged with defaults)
Config.current = {}

-- Config file path
Config.file_path = "skat_config.json"

function Config:Load()
	local success, content = pcall(function()
		return readfile(self.file_path)
	end)

	if success and content then
		local ok, decoded = pcall(function()
			return HttpService:JSONDecode(content)
		end)
		if ok and decoded then
			self.current = self:Merge(self.defaults, decoded)
			print("[skat/config] Loaded config from " .. self.file_path)
			return
		end
	end

	-- Use defaults
	self.current = self:DeepCopy(self.defaults)
	print("[skat/config] Using default config")
end

function Config:Save()
	local success, encoded = pcall(function()
		return HttpService:JSONEncode(self.current)
	end)

	if success then
		writefile(self.file_path, encoded)
		print("[skat/config] Saved config to " .. self.file_path)
	else
		warn("[skat/config] Failed to encode config: " .. tostring(encoded))
	end
end

function Config:Get(path)
	local keys = string.split(path, ".")
	local value = self.current
	for _, key in ipairs(keys) do
		if type(value) == "table" and value[key] ~= nil then
			value = value[key]
		else
			return nil
		end
	end
	return value
end

function Config:Set(path, value)
	local keys = string.split(path, ".")
	local tbl = self.current
	for i = 1, #keys - 1 do
		local key = keys[i]
		if type(tbl[key]) ~= "table" then
			tbl[key] = {}
		end
		tbl = tbl[key]
	end
	tbl[keys[#keys]] = value
end

function Config:Merge(defaults, user)
	local result = self:DeepCopy(defaults)
	for key, value in pairs(user) do
		if type(value) == "table" and type(result[key]) == "table" then
			result[key] = self:Merge(result[key], value)
		else
			result[key] = value
		end
	end
	return result
end

function Config:DeepCopy(tbl)
	local copy = {}
	for key, value in pairs(tbl) do
		if type(value) == "table" then
			copy[key] = self:DeepCopy(value)
		else
			copy[key] = value
		end
	end
	return copy
end

function Config:Reset()
	self.current = self:DeepCopy(self.defaults)
	self:Save()
end

-- Export defaults for menu initialization
Config.defaults = Config.defaults

return Config