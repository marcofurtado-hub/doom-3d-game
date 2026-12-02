--!strict
-- Every tunable number of the game lives here.
local Config = {}

Config.GAME_NAME = "FIM DO MUNDO ARENA"

-- Fichas (tokens) ------------------------------------------------------------
Config.START_TOKENS = 3            -- a new player starts with this many
Config.FREE_TOKEN_CAP = 3          -- the free recharge only refills up to this
Config.TOKEN_REGEN_SECONDS = 20 * 60
Config.PVP_ENTRY_COST = 1          -- each PvP round costs one token to enter
-- Create a Developer Product in the Creator Hub (Monetization > Developer Products)
-- and paste its ID here. While it is 0 the buy button explains that purchases are off.
Config.TOKEN_PRODUCT_ID = 0
Config.TOKEN_PRODUCT_AMOUNT = 3

-- Rounds ---------------------------------------------------------------------
Config.INTERMISSION = 15
Config.PVE_WAVES = 3
Config.PVE_TIME_LIMIT = 300
Config.PVP_DURATION = 150
Config.PVP_KILL_TARGET = 15
Config.MIN_PLAYERS_PVP = 2
Config.RESPAWN_TIME = 3

-- Weapons (hitscan, checked on the server) -----------------------------------
export type Weapon = { id: number, name: string, damage: number, rate: number, pellets: number,
	spread: number, range: number, auto: boolean, kick: number, sound: string }
Config.WEAPONS = {
	{ id = 1, name = "PISTOLA", damage = 24, rate = 0.22, pellets = 1, spread = 0.008, range = 450, auto = false, kick = 0.6, sound = "pistol" },
	{ id = 2, name = "ESCOPETA", damage = 11, rate = 0.85, pellets = 9, spread = 0.075, range = 180, auto = false, kick = 2.2, sound = "shotgun" },
	{ id = 3, name = "METRALHADORA", damage = 10, rate = 0.085, pellets = 1, spread = 0.028, range = 380, auto = true, kick = 0.35, sound = "chain" },
} :: { Weapon }
Config.HEADSHOT_MULT = 1.6

-- Monsters (PvE) -------------------------------------------------------------
Config.MONSTERS = {
	capetinha = { name = "Capetinha", hp = 70, speed = 17, damage = 10, reach = 5, scale = 1.0, kind = "melee", score = 10 },
	brutamonte = { name = "Brutamonte", hp = 170, speed = 21, damage = 20, reach = 6, scale = 1.15, kind = "melee", score = 25 },
	olhudo = { name = "Olhudo", hp = 120, speed = 11, damage = 14, reach = 0, scale = 1.0, kind = "ranged", fireEvery = 2.4, score = 30 },
	chefao = { name = "CHEFÃO", hp = 1800, speed = 13, damage = 30, reach = 11, scale = 2.6, kind = "boss", fireEvery = 4, score = 200 },
}

-- Sounds: upload the files in roblox/assets (Creator Hub > Audio) and paste the IDs
-- as "rbxassetid://123456". Empty strings simply play nothing.
Config.SOUNDS = {
	pistol = "", shotgun = "", chain = "",
	hit = "", headshot = "",
	monsterDeath = "", explode = "", thunder = "",
}
Config.MUSIC = ""

return Config
