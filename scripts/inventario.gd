extends CanvasLayer

const Itens = preload("res://scripts/itens.gd")

# medidas do Inventory_2.png (143x91): 18 espacos de 17x17
const LARG = 143
const ALT = 91
const TAM_SLOT = 17
const COLS_X = [8, 30, 52, 74, 96, 118]
const LINS_Y = [13, 36, 60]
const ESPACO = 24

var gm = null
var esc = 3
var aberto = false
var casa = null          # casa aberta (null = so a mochila)
var selecionado = ""
var cache = {}

var tela
var painel_casa
var painel_jogador
var slots_casa = []
var slots_jogador = []
var alvo_jogador = {"id": "", "dono": "jogador"}
var info
var dica


func _ready():
	layer = 10
	add_to_group("inventario")
	gm = get_node_or_null("/root/GameManager")

	# escala inteira que cabe duas telas lado a lado
	var vp = get_viewport().get_visible_rect().size
	esc = clampi(int(minf((vp.x - ESPACO) / (LARG * 2.0), (vp.y - 120.0) / ALT)), 1, 4)

	tela = Control.new()
	tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tela.visible = false
	add_child(tela)

	painel_casa = criar_painel("casa", "Casa", slots_casa)
	painel_jogador = criar_painel("jogador", "Mochila", slots_jogador)

	# soltar em qualquer parte da mochila tambem vale
	painel_jogador.set_drag_forwarding(arrastar.bind(alvo_jogador), pode_soltar.bind(alvo_jogador), soltar.bind(alvo_jogador))

	info = Label.new()
	info.add_theme_font_size_override("font_size", 20)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.custom_minimum_size = Vector2(LARG * esc, 0)
	tela.add_child(info)

	# dica na parte de baixo da tela (ex: "E: revistar")
	dica = Label.new()
	dica.add_theme_font_size_override("font_size", 24)
	dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dica.position = Vector2(0, vp.y - 60)
	dica.size = Vector2(vp.x, 40)
	add_child(dica)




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
		print("inventario: nao achei ", nome)
		return null

	var tex = load(caminho)
	cache[nome] = tex
	return tex




func criar_painel(dono, titulo, slots):
	var raiz = Control.new()
	raiz.size = Vector2(LARG, ALT) * esc
	tela.add_child(raiz)

	var fundo = TextureRect.new()
	fundo.texture = pegar_tex("Inventory_2.png")
	fundo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fundo.stretch_mode = TextureRect.STRETCH_SCALE
	fundo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fundo.size = Vector2(LARG, ALT) * esc
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(fundo)

	var t = Label.new()
	t.text = titulo
	t.position = Vector2(0, -32)
	t.add_theme_font_size_override("font_size", 24)
	raiz.add_child(t)

	for y in LINS_Y:
		for x in COLS_X:
			slots.append(criar_slot(raiz, dono, Vector2(x, y) * esc))

	return raiz


func criar_slot(pai, dono, pos):
	var no = Control.new()
	no.position = pos
	no.size = Vector2(TAM_SLOT, TAM_SLOT) * esc
	pai.add_child(no)

	var sel = ColorRect.new()
	sel.color = Color(1, 0.9, 0.3, 0.3)
	sel.size = no.size
	sel.visible = false
	sel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	no.add_child(sel)

	var icone = TextureRect.new()
	icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icone.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icone.size = no.size
	icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	no.add_child(icone)

	var qtd = Label.new()
	qtd.size = no.size
	qtd.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	qtd.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	qtd.add_theme_font_size_override("font_size", 18)
	qtd.add_theme_color_override("font_outline_color", Color.BLACK)
	qtd.add_theme_constant_override("outline_size", 5)
	qtd.mouse_filter = Control.MOUSE_FILTER_IGNORE
	no.add_child(qtd)

	var s = {"no": no, "icone": icone, "qtd": qtd, "sel": sel, "id": "", "dono": dono}
	no.gui_input.connect(clique.bind(s))
	no.set_drag_forwarding(arrastar.bind(s), pode_soltar.bind(s), soltar.bind(s))
	return s




func _input(ev):
	if not (ev is InputEventKey and ev.pressed and not ev.echo):
		return

	if ev.keycode == KEY_G:
		alternar_mochila()
		get_viewport().set_input_as_handled()
	elif aberto and (ev.keycode == KEY_ENTER or ev.keycode == KEY_KP_ENTER or ev.keycode == KEY_SPACE):
		usar(selecionado)
	elif aberto and ev.keycode == KEY_ESCAPE:
		fechar()


func _process(delta):
	# morreu, fecha tudo
	if aberto and gm and not gm.jogo_rodando:
		fechar()


func alternar_mochila():
	if gm == null or not gm.jogo_rodando:
		return

	if aberto and casa == null:
		fechar()
	else:
		abrir(null)


func alternar_casa(c):
	if gm == null or not gm.jogo_rodando:
		return

	if aberto and casa == c:
		fechar()
	else:
		abrir(c)


func fechar_casa(c):
	# o player saiu de perto da casa
	if aberto and casa == c:
		fechar()


func abrir(c):
	casa = c
	aberto = true
	painel_casa.visible = (c != null)
	tela.visible = true
	posicionar()
	atualizar()


func fechar():
	aberto = false
	casa = null
	tela.visible = false


func mostrar_dica(texto):
	dica.text = texto


func posicionar():
	var vp = get_viewport().get_visible_rect().size
	var larg = LARG * esc
	var alt = ALT * esc
	var y = (vp.y - alt) / 2.0

	if casa != null:
		var x = (vp.x - (larg * 2 + ESPACO)) / 2.0
		painel_casa.position = Vector2(x, y)
		painel_jogador.position = Vector2(x + larg + ESPACO, y)
	else:
		painel_jogador.position = Vector2((vp.x - larg) / 2.0, y)

	info.position = Vector2(painel_jogador.position.x, y + alt + 12)




func atualizar():
	if gm == null:
		return

	if selecionado != "" and gm.qtd_item(selecionado) <= 0:
		selecionado = ""

	# mochila do jogador
	var lista = []
	for id in Itens.ORDEM:
		var n = gm.qtd_item(id)
		if n > 0:
			lista.append([id, n])
	preencher(slots_jogador, lista)

	# itens da casa
	if casa != null:
		var lc = []
		for id in casa.itens:
			lc.append([id, casa.itens[id]])
		preencher(slots_casa, lc)

	info.text = texto_info()


func preencher(slots, lista):
	for i in slots.size():
		var s = slots[i]

		if i < lista.size():
			s.id = lista[i][0]
			s.icone.texture = pegar_tex(Itens.DADOS[s.id].arq)
			s.qtd.text = str(lista[i][1])
		else:
			s.id = ""
			s.icone.texture = null
			s.qtd.text = ""

		s.sel.visible = (s.dono == "jogador" and s.id != "" and s.id == selecionado)


func texto_info():
	if selecionado == "":
		if casa != null:
			return "Arraste um item da casa pra mochila (ou duplo clique). E fecha."
		return "Clique num item pra selecionar. Duplo clique ou Enter usa. G fecha."

	var d = Itens.DADOS[selecionado]
	var t = "%s x%d" % [d.nome, gm.qtd_item(selecionado)]

	if d.has("tipo"):
		if d.tipo == "cura":
			t += " | cura %d de vida" % d.valor
		else:
			t += " | recupera %d (vida primeiro, depois fome)" % d.valor

	return t




func selecionar(id):
	selecionado = id
	atualizar()


func pegar(id):
	
	if casa == null:
		return

	var n = casa.itens.get(id, 0)
	if n <= 0:
		return

	gm.dar_item(id, n)
	casa.itens.erase(id)
	print("pegou ", n, " de ", id)
	atualizar()


func usar(id):
	if id == "" or gm == null or not gm.jogo_rodando:
		return

	var d = Itens.DADOS[id]
	if not d.has("tipo"):
		info.text = "Esse item nao se usa por aqui (2 = estaca, 3 = pistola)"
		return

	if gm.qtd_item(id) <= 0:
		return

	var pontos = d.valor
	var vida_cheia = gm.vida >= gm.vida_max
	var fome_cheia = gm.fome >= gm.fome_max

	if d.tipo == "cura":
		if vida_cheia:
			info.text = "A vida ja esta cheia"
			return
		gm.vida = min(gm.vida + pontos, gm.vida_max)
	else:
		if vida_cheia and fome_cheia:
			info.text = "Nao precisa comer agora"
			return
		# a vida vem primeiro, o que sobrar vai pra fome
		var pra_vida = min(pontos, gm.vida_max - gm.vida)
		gm.vida += pra_vida
		gm.fome = min(gm.fome + (pontos - pra_vida), gm.fome_max)

	gm.tirar_item(id, 1)
	print("usou ", id)
	atualizar()



func clique(ev, s):
	if not (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT):
		return

	if s.id == "":
		return

	if s.dono == "casa":
		# duplo clique tambem pega (alternativa pra arrastar)
		if ev.double_click:
			pegar(s.id)
	else:
		selecionar(s.id)
		if ev.double_click:
			usar(s.id)


func arrastar(pos, s):
	# so da pra arrastar o que esta na casa
	if s.dono != "casa" or s.id == "":
		return null

	var prev = TextureRect.new()
	prev.texture = s.icone.texture
	prev.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	prev.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	prev.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	prev.custom_minimum_size = Vector2(TAM_SLOT, TAM_SLOT) * esc
	prev.modulate = Color(1, 1, 1, 0.85)
	s.no.set_drag_preview(prev)

	return {"id": s.id}


func pode_soltar(pos, data, s):
	return s.dono == "jogador" and data is Dictionary and data.has("id")


func soltar(pos, data, s):
	pegar(data.id)
