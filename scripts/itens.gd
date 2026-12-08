extends RefCounted


const DADOS = {
	"estaca": {"nome": "Estaca", "arq": "Estaca.png"},
	"municao": {"nome": "Municao", "arq": "Ammo-crate_Blue.png"},
	"enlatado": {"nome": "Enlatado", "arq": "canned_food.png", "tipo": "comida", "valor": 40},
	"sopa": {"nome": "Sopa", "arq": "Canned-soup.png", "tipo": "comida", "valor": 40},
	"chips_v": {"nome": "Salgadinho", "arq": "Chips-pack_Red.png", "tipo": "comida", "valor": 25},
	"chips_a": {"nome": "Salgadinho", "arq": "Chips-pack_Yellow.png", "tipo": "comida", "valor": 25},
	"agua": {"nome": "Agua", "arq": "water_bottle.png", "tipo": "comida", "valor": 30},
	"bandagem": {"nome": "Bandagem", "arq": "bandage.png", "tipo": "cura", "valor": 25},
	"medkit": {"nome": "Kit medico", "arq": "medkit.png", "tipo": "cura", "valor": 50}
}

# ordem em que aparecem na mochila
const ORDEM = ["estaca", "municao", "enlatado", "sopa", "chips_v", "chips_a", "agua", "bandagem", "medkit"]

# sorteio das casas
const COMIDAS = ["enlatado", "sopa", "chips_v", "chips_a"]
const CURAS = ["bandagem", "medkit"]
