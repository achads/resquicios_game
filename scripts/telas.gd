extends CanvasLayer

var gm = null
var inicio
var fim
var texto_fim
var tempo_morte = 0.0
var aberto_em = 0


func _ready():
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	gm = get_node_or_null("/root/GameManager")

	criar_inicio()
	criar_fim()

	if Engine.has_meta("iniciou"):
		inicio.visible = false
	else:
		get_tree().paused = true



func criar_tela(cor_fundo):
	var raiz = Control.new()
	raiz.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(raiz)
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var fundo = ColorRect.new()
	fundo.color = cor_fundo
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(fundo)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var centro = CenterContainer.new()
	raiz.add_child(centro)
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var caixa = VBoxContainer.new()
	caixa.add_theme_constant_override("separation", 18)
	centro.add_child(caixa)

	return [raiz, caixa]


func rotulo(caixa, texto, tamanho, cor = Color.WHITE):
	var l = Label.new()
	l.text = texto
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	caixa.add_child(l)
	return l


func botao(caixa, texto, acao):
	var b = Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(380, 64)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 28)
	b.pressed.connect(acao)
	caixa.add_child(b)
	return b


func espaco(caixa, altura):
	var e = Control.new()
	e.custom_minimum_size = Vector2(0, altura)
	caixa.add_child(e)


func criar_inicio():
	var t = criar_tela(Color(0, 0, 0, 0.9))
	inicio = t[0]
	var caixa = t[1]

	rotulo(caixa, "RESQUÍCIOS", 96, Color(0.85, 0.15, 0.15))
	rotulo(caixa, "Junte mantimentos de dia. Sobreviva à noite.", 28, Color(0.85, 0.85, 0.85))
	espaco(caixa, 24)

	var controles = "WASD / setas: andar\n"
	controles += "1: mãos livres  |  2: estaca  |  3: pistola\n"
	controles += "Botão esquerdo: atacar\n"
	controles += "E: revistar casa  |  G: mochila"
	rotulo(caixa, controles, 22, Color(0.7, 0.7, 0.7))
	espaco(caixa, 24)

	botao(caixa, "JOGAR  (Enter)", comecar)


func criar_fim():
	var t = criar_tela(Color(0.22, 0.0, 0.0, 0.85))
	fim = t[0]
	var caixa = t[1]

	rotulo(caixa, "VOCÊ MORREU", 88, Color(0.9, 0.15, 0.15))
	texto_fim = rotulo(caixa, "", 30, Color(0.9, 0.9, 0.9))
	espaco(caixa, 30)

	botao(caixa, "JOGAR DE NOVO  (Enter)", jogar_de_novo)
	botao(caixa, "MENU INICIAL", menu_inicial)

	fim.visible = false



func _input(ev):
	if not (ev is InputEventKey and ev.pressed and not ev.echo):
		return

	if inicio.visible:
		if ev.keycode == KEY_ENTER or ev.keycode == KEY_KP_ENTER or ev.keycode == KEY_SPACE:
			get_viewport().set_input_as_handled()
			comecar()
	elif fim.visible:
		# pequena folga pra nao reiniciar sem querer enquanto morre apertando teclas
		if Time.get_ticks_msec() - aberto_em < 600:
			return
		if ev.keycode == KEY_ENTER or ev.keycode == KEY_KP_ENTER:
			get_viewport().set_input_as_handled()
			jogar_de_novo()


func _process(delta):
	if gm == null or inicio.visible:
		return

	if gm.jogo_rodando:
		tempo_morte = 0.0
		return

	if not fim.visible:
		tempo_morte += delta
		if tempo_morte >= 1.2:
			mostrar_fim()


func comecar():
	Engine.set_meta("iniciou", true)
	inicio.visible = false
	get_tree().paused = false


func mostrar_fim():
	texto_fim.text = "Você chegou ao dia %d" % gm.dia_atual
	fim.modulate.a = 0.0
	fim.visible = true
	aberto_em = Time.get_ticks_msec()

	var t = create_tween()
	t.tween_property(fim, "modulate:a", 1.0, 0.8)


func jogar_de_novo():
	if gm:
		gm.reiniciar()
	else:
		get_tree().reload_current_scene()


func menu_inicial():
	
	Engine.remove_meta("iniciou")
	jogar_de_novo()
