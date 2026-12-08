extends CanvasLayer

@onready var label = $StatusLabel

const ESC = 4

var nomes_periodo = ["Manhã", "Tarde", "Noite"]
var cache = {}

var barra_vida
var barra_fome
var icone_bala
var texto_bala


func _ready():
	
	barra_vida = criar_barra("HP-Bar.png", "HP.png", Vector2(10, 4), Vector2(16, 16))
	barra_fome = criar_barra("Hunger-Bar.png", "Hunger.png", Vector2(11, 6), Vector2(16, 72))

	# icone da municao c/ quantidade
	var tex = pegar_tex("Pistol-Bullet.png")
	icone_bala = TextureRect.new()
	icone_bala.texture = tex
	icone_bala.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icone_bala.scale = Vector2(ESC, ESC)
	icone_bala.position = Vector2(16, 130)
	add_child(icone_bala)

	var larg = 16
	if tex:
		larg = tex.get_width()

	texto_bala = Label.new()
	texto_bala.add_theme_font_size_override("font_size", 32)
	texto_bala.position = Vector2(16 + larg * ESC + 12, 126)
	add_child(texto_bala)

	label.position = Vector2(260, 16)

	# mochila e inventario da casa e spawner de inimigos
	add_child(load("res://scripts/inventario.gd").new())
	add_child(load("res://scripts/spawner.gd").new())
	
	add_child(load("res://scripts/telas.gd").new())


func limpar(s):
	
	return s.to_lower().replace("-", "").replace("_", "").replace(" ", "")


func achar(nome, pasta):
	
	var dir = DirAccess.open(pasta)
	if dir == null:
		return ""

	dir.list_dir_begin()
	var f = dir.get_next()
	while f != "":
		if f.begins_with("."):
			f = dir.get_next()
			continue

		var caminho = pasta.path_join(f)
		if dir.current_is_dir():
			var r = achar(nome, caminho)
			if r != "":
				dir.list_dir_end()
				return r
		else:
			var base = f.trim_suffix(".import")
			if limpar(base) == limpar(nome):
				dir.list_dir_end()
				return pasta.path_join(base)

		f = dir.get_next()

	dir.list_dir_end()
	return ""


func pegar_tex(nome):
	if cache.has(nome):
		return cache[nome]

	var caminho = achar(nome, "res://")
	if caminho == "":
		print("hud: nao achei ", nome)
		return null

	var tex = load(caminho)
	cache[nome] = tex
	return tex


func criar_barra(frame, fill, offset, pos):
	var b = TextureProgressBar.new()
	b.texture_over = pegar_tex(frame)
	b.texture_progress = pegar_tex(fill)
	b.texture_progress_offset = offset
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	b.scale = Vector2(ESC, ESC)
	b.position = pos
	b.min_value = 0
	b.max_value = 100
	b.value = 100
	add_child(b)
	return b


func _process(delta):
	var gm = get_node_or_null("/root/GameManager")
	if gm == null:
		return

	barra_vida.max_value = gm.vida_max
	barra_vida.value = gm.vida
	barra_fome.max_value = gm.fome_max
	barra_fome.value = gm.fome

	texto_bala.text = "x %d" % gm.municao

	var linha1 = "Dia %d | %s | %.0fs" % [gm.dia_atual, nomes_periodo[gm.periodo], max(0.0, gm.tempo_restante)]
	var linha2 = "Estacas: %d | G: mochila" % gm.estacas

	if not gm.jogo_rodando:
		linha2 = "VOCE MORREU no dia %d (R pra reiniciar)" % gm.dia_atual

	label.text = linha1 + "\n" + linha2
