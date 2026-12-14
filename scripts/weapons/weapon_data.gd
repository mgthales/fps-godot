extends RefCounted

# Fonte única dos atributos das armas.
# Dispersão e recuo em radianos / graus conforme o sufixo.
#   hip / ads      : meio-ângulo do cone de dispersão no quadril e mirando (rad)
#   bloom          : dispersão somada a cada disparo (rad)
#   kick / drift   : recuo vertical e horizontal por disparo (graus)
#   ads_fov        : campo de visão ao mirar
#   ads_time       : tempo para levantar a mira (s)
#   eye            : distância do olho até a mira no modelo

const WEAPONS := {
	"PISTOLA": {
		"damage": 34.0, "pellets": 1, "fire_rate": 0.18, "auto": false,
		"magazine": 15, "range": 65.0, "reload": 1.2,
		"hip": 0.014, "ads": 0.005, "bloom": 0.011,
		"kick": 1.3, "drift": 0.35, "ads_fov": 68.0, "ads_time": 0.13, "eye": 0.75,
		"sound_db": -3.0,
	},
	"SMG": {
		"damage": 19.0, "pellets": 1, "fire_rate": 0.068, "auto": true,
		"magazine": 35, "range": 75.0, "reload": 1.5,
		"hip": 0.020, "ads": 0.009, "bloom": 0.004,
		"kick": 0.55, "drift": 0.38, "ads_fov": 65.0, "ads_time": 0.15, "eye": 0.62,
		"sound_db": -4.0,
	},
	"RIFLE": {
		"damage": 27.0, "pellets": 1, "fire_rate": 0.105, "auto": true,
		"magazine": 30, "range": 120.0, "reload": 1.8,
		"hip": 0.016, "ads": 0.0025, "bloom": 0.0055,
		"kick": 0.85, "drift": 0.30, "ads_fov": 55.0, "ads_time": 0.18, "eye": 0.62,
		"sound_db": 0.0,
	},
	"SHOTGUN": {
		"damage": 9.0, "pellets": 8, "fire_rate": 0.82, "auto": false,
		"magazine": 8, "range": 32.0, "reload": 2.2,
		"hip": 0.055, "ads": 0.042, "bloom": 0.006,
		"kick": 4.0, "drift": 0.8, "ads_fov": 68.0, "ads_time": 0.18, "eye": 0.92,
		"sound_db": 3.0,
	},
	"SNIPER": {
		"damage": 85.0, "pellets": 1, "fire_rate": 1.25, "auto": false,
		"magazine": 5, "range": 220.0, "reload": 2.6,
		"hip": 0.060, "ads": 0.0005, "bloom": 0.02,
		"kick": 3.6, "drift": 0.5, "ads_fov": 24.0, "ads_time": 0.28, "eye": 0.45,
		"scope": true, "sound_db": 3.0,
	},
}
