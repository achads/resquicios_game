extends CharacterBody2D

@export var move_speed = 220.0
@export var alcance_estaca = 45.0
@export var alcance_tiro = 350.0
@export var fps_corrida = 10.0
@export var largura_tiro = 30.0

@onready var anim = $BodyAnim
@onready var braco = $ArmAnim
@onready var golpe_anim = $Attack

var lado_ordem = ""

# pastas dos sprites (se mudar de lugar, mexe aqui)
const PASTA_CORPO = "res://assets/player/run/"
const PASTA_BRACO = "res://assets/player/run/arms/"
const PASTA_BASTAO = "res://assets/player/weapons/bat/"
const PASTA_PISTOLA = "res://assets/player/weapons/pistol/"
const PASTA_BASTAO_ATAQUE = "res://assets/player/weapons/bat/bat_attack/"

# nome da animacao -> arquivo (o numero depois de Sheet e a qtd de frames)
const ARQ_CORPO = {
	"run_down": "Character_down_run-Sheet6.png",
	"run_up": "Character_up_run-Sheet6.png",
	"run_right": "Character_side_run-Sheet6.png",
	"run_left": "Character_side-left_run-Sheet6.png"
}
const ARQ_MAOS = {
	"run_down": "Hands_down_run-Sheet6.png",
	"run_up": "Hands_Up_run-Sheet6.png",
	"run_right": "Hands_Side_run-Sheet6.png",
	"run_left": "Hands_side-left_run-Sheet6.png"
}
const ARQ_BASTAO_RUN = {
	"run_down": "Bat_down_idle-and-run-Sheet6.png",
	"run_up": "Bat_up_idle-and-run-Sheet6.png",
	"run_right": "Bat_side_idle-and-run-Sheet6.png",
	"run_left": "Bat_side-left_idle-and-run-Sheet6.png"
}
const ARQ_BASTAO_ATAQUE = {
	"ataque_down": "Bat_down_attack-Sheet4.png",
	"ataque_up": "Bat_up_attack-Sheet4.png",
	"ataque_right": "Bat_side_attack-Sheet4.png",
	"ataque_left": "Bat_side-left_attack-Sheet4.png"
}
const ARQ_PISTOLA = {
	"run_down": "Pistol_down_idle-and-run-Sheet6.png",
	"run_up": "Pistol_up_idle-and-run-Sheet6.png",
	"run_right": "Pistol_side_idle-and-run-Sheet6.png",
	"run_left": "Pistol_side-left_idle-and-run-Sheet6.png"
}

var frames = {}
var arma = "livre"
var atacando = false
var base_braco = Vector2.ZERO

var nearby_interactable = null
var ultima_anim = "run_down"
var cooldown_tiro = 0.0

# posicao do braco por arma e lado, somada a posicao do ArmAnim na cena
# as folhas das armas sao recortadas, entao se ficar torto mexe aqui
var pos_braco = {
	"livre": {"down": Vector2(0, 0), "up": Vector2(0, 0), "right": Vector2(0, 0), "left": Vector2(0, 0)},
	"estaca": {"down": Vector2(-3, 1), "up": Vector2(1, 1), "right": Vector2(-3, 1), "left": Vector2(3, 1)},
	"pistola": {"down": Vector2(0, 24), "up": Vector2(0, -44), "right": Vector2(24, 0), "left": Vector2(-24, 0)}
}
var pos_ataque = {
	"estaca": {"down": Vector2(-5, 8), "up": Vector2(0, 1), "right": Vector2(-1, 1), "left": Vector2(1, 1)},
	"pistola": {"down": Vector2(0, 6), "up": Vector2(0, 0), "right": Vector2(0, 0), "left": Vector2(0, 0)}
}


func _ready():
	
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	add_to_group("player")

	# a posicao do ArmAnim na cena e a base de tudo
	base_braco = braco.position
	golpe_anim.scale = braco.scale

	montar_frames()

	golpe_anim.visible = false
	golpe_anim.animation_finished.connect(fim_golpe)
	equipar("livre")

func achar_ataque(lado):
	var dir = DirAccess.open(PASTA_BASTAO_ATAQUE)
	if dir == null:
		print("pasta nao existe: ", PASTA_BASTAO_ATAQUE)
		return ""

	for f in dir.get_files():
		var n = f.trim_suffix(".import")
		var m = n.to_lower()
		if not m.ends_with(".png"):
			continue

		# aceita varios nomes pro golpe
		var eh_golpe = m.contains("attack") or m.contains("atack") or m.contains("hit") or m.contains("swing")
		if not eh_golpe:
			continue

		if lado == "down" and m.contains("down"):
			return n
		if lado == "up" and m.contains("up"):
			return n
		if lado == "right" and m.contains("side") and not m.contains("left"):
			return n
		if lado == "left" and m.contains("left"):
			return n

	print("sem ataque de ", lado, ". arquivos em ", PASTA_BASTAO_ATAQUE, ": ", dir.get_files())
	return ""


func montar_frames():
	# corpo
	var corpo = novo_frames()
	for nome in ARQ_CORPO:
		adicionar(corpo, nome, PASTA_CORPO + ARQ_CORPO[nome], fps_corrida, true)
	anim.sprite_frames = corpo

	# maos livres
	var maos = novo_frames()
	for nome in ARQ_MAOS:
		adicionar(maos, nome, PASTA_BRACO + ARQ_MAOS[nome], fps_corrida, true)
	frames["livre"] = maos

	# bastao (correr + golpe)
	var bastao = novo_frames()
	for nome in ARQ_BASTAO_RUN:
		adicionar(bastao, nome, PASTA_BASTAO + ARQ_BASTAO_RUN[nome], fps_corrida, true)

	for lado in ["down", "up", "right", "left"]:
		var arq = achar_ataque(lado)
		if arq != "":
			adicionar(bastao, "ataque_" + lado, PASTA_BASTAO_ATAQUE + arq, 10.0, false)

	frames["estaca"] = bastao

	# pistola (por enquanto so pra baixo)
	var pistola = novo_frames()
	for nome in ARQ_PISTOLA:
		adicionar(pistola, nome, PASTA_PISTOLA + ARQ_PISTOLA[nome], fps_corrida, true)
	frames["pistola"] = pistola


func novo_frames():
	var sf = SpriteFrames.new()
	sf.remove_animation("default")
	return sf


func qtd_frames(caminho):
	# pega o numero que vem depois de "Sheet" no nome do arquivo
	var re = RegEx.new()
	re.compile("Sheet(\\d+)")
	var m = re.search(caminho)
	if m == null:
		return 1
	return int(m.get_string(1))


func adicionar(sf, nome, caminho, fps, repetir):
	if not ResourceLoader.exists(caminho):
		print("nao achei: ", caminho)
		return

	var tex = load(caminho)
	var n = qtd_frames(caminho)
	var larg = int(tex.get_width() / float(n))
	#print(nome, ": ", n, " frames de ", larg, "x", tex.get_height())

	sf.add_animation(nome)
	sf.set_animation_speed(nome, fps)
	sf.set_animation_loop(nome, repetir)

	# corta a folha em n pedacos iguais
	for i in n:
		var recorte = AtlasTexture.new()
		recorte.atlas = tex
		recorte.region = Rect2(i * larg, 0, larg, tex.get_height())
		sf.add_frame(nome, recorte)


func equipar(nova):
	arma = nova
	print("equipou: ", arma)
	# TODO: mostrar a arma equipada no hud


func _physics_process(delta):
	cooldown_tiro -= delta

	# morto nao anda
	var gm = get_node_or_null("/root/GameManager")
	if gm != null and not gm.jogo_rodando:
		velocity = Vector2.ZERO
		move_and_slide()
		animar(Vector2.ZERO)
		return

	var dir = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")

	# wasd alem das setas
	if Input.is_key_pressed(KEY_A):
		dir.x -= 1.0
	if Input.is_key_pressed(KEY_D):
		dir.x += 1.0
	if Input.is_key_pressed(KEY_W):
		dir.y -= 1.0
	if Input.is_key_pressed(KEY_S):
		dir.y += 1.0

	# se apertar seta e wasd junto passa de 1
	if dir.length() > 1.0:
		dir = dir.normalized()

	velocity = dir * move_speed
	move_and_slide()

	animar(dir)

func ordem_braco(lado):
	# de costas (up) a arma fica atras do corpo
	var i = anim.get_index()
	if lado == "up":
		move_child(braco, i)
		move_child(golpe_anim, i)
	else:
		move_child(braco, get_child_count() - 1)
		move_child(golpe_anim, get_child_count() - 1)

func _unhandled_input(event):
	var gm = get_node_or_null("/root/GameManager")

	if event.is_action_pressed("ui_accept") and nearby_interactable != null:
		if nearby_interactable.has_method("interact"):
			nearby_interactable.interact(self)

	# R reinicia depois de morrer
	if event is InputEventKey and event.pressed and event.keycode == KEY_R:
		if gm and not gm.jogo_rodando:
			gm.reiniciar()
		return

	# morto nao faz mais nada
	if gm == null or not gm.jogo_rodando:
		return

	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_E:
			gm.comer()
		elif event.keycode == KEY_1:
			equipar("livre")
		elif event.keycode == KEY_2:
			equipar("estaca")
		elif event.keycode == KEY_3:
			equipar("pistola")

	# clique usa o que ta equipado
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		atacar(gm)


func atacar(gm):
	var inv = get_tree().get_first_node_in_group("inventario")
	if inv and inv.aberto:
		return
		
	if atacando:
		print("atacando travado")
		return

	if arma == "estaca":
		cravar_estaca(gm)
	elif arma == "pistola":
		atirar(gm)



func cravar_estaca(gm):
	if gm.estacas <= 0:
		print("sem estaca")
		return

	tocar_ataque("ataque")

	var alvo = null
	var menor = alcance_estaca

	for v in get_tree().get_nodes_in_group("vampiro"):
		var d = global_position.distance_to(v.global_position)
		print("vampiro a ", d, " estado ", v.estado)
		if d < menor:
			menor = d
			alvo = v

	if alvo == null:
		print("ninguem no alcance (", alcance_estaca, ")")
		return

	if not alvo.pode_estacar():
		print("tem que atordoar ele antes")
		return

	gm.usar_estaca()
	alvo.morrer()


func atirar(gm):
	if cooldown_tiro > 0:
		return

	if not gm.usar_municao():
		print("sem municao")
		return

	cooldown_tiro = 0.4
	var dir = (get_global_mouse_position() - global_position).normalized()

	# vira pro lado que ta mirando
	virar_para(dir)
	tocar_ataque("tiro")

	var fim = global_position + dir * alcance_tiro
	var alvo = null
	var menor = alcance_tiro + 1.0

	# acha o inimigo mais perto que esta em cima da linha do tiro
	for v in get_tree().get_nodes_in_group("vampiro"):
		var ponto = Geometry2D.get_closest_point_to_segment(v.global_position, global_position, fim)
		var fora = v.global_position.distance_to(ponto)
		var d = global_position.distance_to(v.global_position)
		print("vampiro a ", d, " | fora da linha: ", fora)
		if fora <= largura_tiro and d < menor:
			menor = d
			alvo = v

	if alvo:
		fim = alvo.global_position
		print("tiro acertou: ", alvo.name)
		alvo.atordoar(global_position)
	else:
		print("tiro nao acertou nada")

	desenhar_tiro(global_position, fim)


func desenhar_tiro(de, ate):
	# TODO: trocar por sprite de bala
	var linha = Line2D.new()
	linha.top_level = true
	linha.width = 2.0
	linha.default_color = Color(1, 0.9, 0.4)
	linha.add_point(de)
	linha.add_point(ate)
	get_tree().current_scene.add_child(linha)

	var t = linha.create_tween()
	t.tween_property(linha, "modulate:a", 0.0, 0.12)
	t.tween_callback(linha.queue_free)


func tocar_ataque(tipo):
	var lado = ultima_anim.substr(4)
	var nome = tipo + "_" + lado
	var q = frames[arma]

	# sem sprite desse ataque ainda, so faz a logica
	if q == null or not q.has_animation(nome):
		return

	atacando = true
	braco.visible = false
	golpe_anim.sprite_frames = q
	golpe_anim.position = base_braco + pos_ataque[arma][lado]
	golpe_anim.visible = true
	golpe_anim.play(nome)


func fim_golpe():
	atacando = false
	golpe_anim.visible = false
	braco.visible = true


func piscar():
	# fica vermelho um instante quando leva dano
	modulate = Color(1, 0.3, 0.3)
	var t = create_tween()
	t.tween_property(self, "modulate", Color(1, 1, 1), 0.3)


func virar_para(dir):
	if abs(dir.x) > abs(dir.y):
		if dir.x > 0.0:
			ultima_anim = "run_right"
		else:
			ultima_anim = "run_left"
	else:
		if dir.y > 0.0:
			ultima_anim = "run_down"
		else:
			ultima_anim = "run_up"


func animar(dir):
	if anim == null or anim.sprite_frames == null:
		return

	# sem sprite desse lado, nao faz nada
	if not anim.sprite_frames.has_animation(ultima_anim):
		return

	if dir.length() <= 0.01:
		# parado
		anim.animation = ultima_anim
		anim.stop()
		anim.frame = 0
	else:
		virar_para(dir)
		if anim.animation != ultima_anim or not anim.is_playing():
			anim.play(ultima_anim)

	animar_braco()


func animar_braco():
	# durante o ataque a animacao do golpe manda
	if atacando:
		return

	var lado = ultima_anim.substr(4)
	
	if lado != lado_ordem:
		lado_ordem = lado
		ordem_braco(lado)

	# se a arma ainda nao tem sprite desse lado, mostra as maos livres
	var tipo = arma
	if not frames[tipo].has_animation(ultima_anim):
		tipo = "livre"

	# nem as maos livres tem esse lado (arquivo faltando), esconde o braco
	if not frames[tipo].has_animation(ultima_anim):
		braco.visible = false
		return

	braco.visible = true

	if braco.sprite_frames != frames[tipo]:
		braco.sprite_frames = frames[tipo]

	braco.position = base_braco + pos_braco[tipo][lado]
	braco.animation = ultima_anim

	# o braco nao anima sozinho, copia o frame do corpo
	braco.frame = anim.frame
