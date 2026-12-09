# skat - Survive and Kill the Killers in Area 51 Toolkit

Internal Lua script hub for **Survive and Kill the Killers in Area 51 !!!** (Roblox place 155382109).

## Features

### ESP (Visual Only)
- **Players**: Boxes, skeletons, names, health, distance, tracers
- **Killers**: Boxes, skeletons, names, health, distance
- **Items**: Weapons, tools, collectibles
- **Doors**: Locked/unlocked status, cost
- **Perks**: Available/owned/locked, cost
- **Mystery Boxes**: Cost, current weapon
- **Power**: On/off status
- **Teleporter**: Cost, power requirement
- **Traps**: Cost, busy status

### Chams (Visual Only)
- Players, killers, weapons, viewmodel
- Visible/hidden colors, materials (ForceField, Neon, Glass, etc.)
- Wireframe option

### Radar (Visual Only)
- 2D minimap with players, killers, items
- Configurable position, size, range
- Rotation follows camera

### Aimbot
- FOV circle, smoothing (linear/exponential)
- Target players/killers
- Wall check, visibility check
- Prediction (linear/gravity)
- Humanize option
- Silent aim support

### Triggerbot
- Configurable key, delay, random delay
- Target players/killers
- Wall check, friend/forcefield ignore

### Auto
- **Doors**: Auto-buy when in range
- **Weapons**: Priority-based auto-buy, auto-PAP
- **Perks**: Priority-based, max perk limit
- **Mystery Box**: Auto-roll with stop-on weapons
- **Power**: Auto-turn on
- **Teleporter**: Auto-use at round threshold
- **Traps**: Auto-activate
- **Revive**: Auto-revive downed players

### Movement
- **Speed**: WalkSpeed/CFrame/Velocity methods
- **Fly**: BodyVelocity/CFrame/Velocity with vertical control
- **Noclip**: Toggle key
- **Infinite Jump**: Hold space
- **Godmode**: HealthChanged/StateEnabled/ForceField methods
- **No Fall Damage**

### Combat
- **Infinite Ammo**: Sets ammo to 9999
- **No Recoil**: Camera/Viewmodel/Both methods
- **No Spread**: Sets spread to 0
- **Rapid Fire**: Configurable rate multiplier
- **Instant Reload**: Near-zero reload time
- **Auto Reload**: Reloads when empty
- **Always Headshot**: SilentAim or HitboxExpansion
- **Bullet Tracers**: Custom color, lifetime
- **Hit Sound/Marker**: Customizable

### Unlock
- **Skins**: Unlock all killer skins
- **Killers**: Unlock all killers in Killer Mode
- **Weapons**: Make all weapons free (cost = 0)
- **Gamepasses**: Hook MarketplaceService to return owned

### Killer (Killer Mode Only)
- **ESP**: Survivors only
- **Aimbot**: Target survivors
- **Instant Kill**: Range-based
- **Ability Spam**: LockDoor, RageMode, Blackout (Juggernaut)
- **No Attack Cooldown**
- **Infinite Secondary**
- **Teleport to Target**

### Visual
- **Fullbright**: Brightness, ambient control
- **No Fog / No Shadows**
- **FOV Changer**
- **Third Person**: Toggle key, distance
- **Freelook**: Hold key
- **Crosshair**: Dot/Cross/Circle/Dynamic, customizable
- **Hitbox Visualizer**: Wireframe or highlight
- **Bullet Tracers / Impact Effects**
- **Remove Blur**
- **Show Hidden UI** (dev console, hidden GUIs)
- **Viewmodel Chams**

## Installation

### Loadstring (Executor)
```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/your-repo/skat/main/init.luau"))()
```

### Local File (Synapse X, Script-Ware, etc.)
1. Extract `skat` folder to your workspace/scripts folder
2. Run `init.luau`

## Configuration

Config is saved to `skat_config.json` in your workspace folder.

### Menu Key
- Default: **RightShift**
- Change in CONFIG tab

### Tabs
| Tab | Features |
|-----|----------|
| **ESP** | All ESP categories with colors, distances, toggles |
| **AIM** | Aimbot + Triggerbot settings |
| **AUTO** | Auto-buy/activate for everything |
| **MOVEMENT** | Speed, fly, noclip, godmode |
| **COMBAT** | Ammo, recoil, spread, fire rate, headshot |
| **UNLOCK** | Skins, killers, weapons, gamepasses |
| **KILLER** | Killer-mode only features |
| **VISUAL** | Fullbright, FOV, crosshair, hitbox viz |
| **CONFIG** | Save/Load/Reset config, menu keybind |

## Default Keybinds

| Feature | Key |
|---------|-----|
| Menu | RightShift |
| Aimbot | MouseButton2 (hold) |
| Triggerbot | MouseButton1 (hold) |
| Speed | LeftShift (hold) |
| Fly | F (hold) |
| Noclip | N (hold) |
| Third Person | V (toggle) |
| Freelook | LeftAlt (hold) |
| Killer Teleport | T (hold) |

## Requirements

- Roblox executor with Drawing API support (Synapse X, Script-Ware, Fluxus, etc.)
- `readfile`/`writefile` for config persistence
- `getconnections` for remote hooking (optional, enhances features)

## Game Compatibility

Tested on:
- **Survive and Kill the Killers in Area 51 !!!** v773 (place 155382109)
- Game modes: Endless Survival, Classic, Killer Mode, Juggernaut Mode, Infection, Area 51 Storming, Boss Rush, Killhouse

## Architecture

```
skat/
├── init.luau       # Entry point
├── config.luau     # JSON config management
├── math.luau       # Vector math, world-to-screen, prediction
├── utils.luau      # Game refs, remotes, module requires
├── hooks.luau      # Function/metatable/remote hooks
├── bytenet.luau    # ByteNet packet intercept/forge
├── esp.luau        # ESP drawings
├── chams.luau      # Material/color overrides
├── radar.luau      # 2D minimap
├── aimbot.luau     # Aimbot logic
├── triggerbot.luau # Triggerbot logic
├── auto.luau       # Auto-buy/activate
├── movement.luau   # Speed, fly, noclip, godmode
├── combat.luau     # Ammo, recoil, spread, fire rate
├── unlock.luau     # Unlock skins/killers/weapons/gamepasses
├── killer.luau     # Killer-mode features
├── visual.luau     # Fullbright, FOV, crosshair, hitbox viz
└── menu.luau       # ImGui-style tabbed menu
```

## Safety Notes

- **Visual-only features** (ESP, Chams, Radar, Crosshair, Hitbox Viz, Fullbright, FOV, Third Person, Freelook, Bullet Tracers, Impact Effects, Remove Blur, Show Hidden UI, Viewmodel Chams) are client-side only — no one else sees them.
- **Gameplay features** (Aimbot, Triggerbot, Auto, Movement, Combat, Unlock, Killer) send remotes/modify server-replicated state — use at your own risk.
- The game has no traditional anti-cheat but server validates purchases, health, position.
- Godmode via `HealthChanged`/`StateEnabled` is client-visual only; server still tracks real health.
- Infinite ammo/no recoil/no spread modify local weapon modules — may desync with server.

## Credits

Built for rin's bench. Hex-stained hands, dim bulb, yama on the compiler book.

## Disclaimer

For educational purposes only. Use in private servers. Not responsible for account actions.