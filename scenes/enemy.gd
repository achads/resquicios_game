extends CharacterBody2D

enum Estado { DORMENTE, ATIVO, ATORDOADO }

@export var velocidade = 135.0
@export var distancia_visao = 320.0
@export var alcance_ataque = 40.0
@export var dano = 10.0
@export var tempo_atordoado = 2.0
@export var forca_empurrao = 280.0

@onready var sprite = get_node_or_null("Sprite2D")
@onready var label = get_node_or_null("RoleLabel")

# sprites dos inimigos (se mudar de lugar, mexe aqui)
const PASTA_INIMIGO = "res://assets/enemies/"
const QTD_FRAMES = 6
const ARQ_INIMIGO = {
	"walk_down": "Zombie_Small_Down_walk-Sheet6.png",
	"walk_up": "Zombie_Small_Up_Walk-Sheet6.png",
	"walk_right": "Zombie_Small_Side_Walk-Sheet6.png",
	"walk_left": "Zombie_Small_Side-left_Walk-Sheet6.png"
}

var anim = null
var estado = Estado.DORMENTE
var jogador = null
var gm = null
var timer_stun = 0.0
var cooldown_ataque = 0.0
var empurrao = Vector2.ZERO
var ultima_anim = "walk_down"
var efemero = false


func _ready():
	add_to_group("vampiro")

	# acha o AnimatedSprite2D mesmo se o nome for outro
	for filho in get_children():
		if filho is AnimatedSprite2D:
			anim = filho
			break

	# se a cena nao tem nenhum, cria um
	if anim == null:
		print("inimigo sem AnimatedSprite2D, criando um")
		anim = AnimatedSprite2D.new()
		add_child(anim)

	montar_frames()

	gm = get_node_or_null("/root/GameManager")
	if gm:
		gm.periodo_changed.connect(mudar_periodo)
		# se ja comecou de noite
		if gm.eh_noite():
			estado = Estado.ATIVO

	jogador = get_tree().current_scene.get_node_or_null("Player")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	
		
	mudar_cor()


func montar_frames():
	var sf = SpriteFrames.new()
	sf.remove_animation("default")

	for nome in ARQ_INIMIGO:
		var caminho = PASTA_INIMIGO + ARQ_INIMIGO[nome]
		if not ResourceLoader.exists(caminho):
			print("nao achei: ", caminho)
			continue

		var tex = load(caminho)
		var larg = int(tex.get_width() / float(QTD_FRAMES))

		sf.add_animation(nome)
		sf.set_animation_speed(nome, 8.0)
		sf.set_animation_loop(nome, true)

		# corta a folha em pedacos iguais
		for i in QTD_FRAMES:
			var recorte = AtlasTexture.new()
			recorte.atlas = tex
			recorte.region = Rect2(i * larg, 0, larg, tex.get_height())
			sf.add_frame(nome, recorte)

	anim.sprite_frames = sf

	# comeca parado olhando pra baixo
	if sf.has_animation(ultima_anim):
		anim.animation = ultima_anim
		anim.frame = 0
	#print("inimigo frames: ", sf.get_animation_names())


func mudar_periodo(novo):
	# 0 = manha, 1 = tarde, 2 = noite
	if novo == 2:
		if estado == Estado.DORMENTE:
			estado = Estado.ATIVO
	elif novo == 0:
		# TODO: de manha quem ta na rua devia sumir
		estado = Estado.DORMENTE

	mudar_cor()


func mudar_cor():
	var c = Color(0.6, 0.6, 0.9)
	var texto = "Dormente"

	if estado == Estado.ATIVO:
		c = Color(1.0, 0.35, 0.35)
		texto = "Ativo"
	elif estado == Estado.ATORDOADO:
		c = Color(1.0, 0.9, 0.4)
		texto = "Atordoado"

	if label:
		label.text = texto
	if sprite:
		sprite.modulate = c
	if anim:
		anim.modulate = c


func _physics_process(delta):
	# sem player nao faz nada
	if jogador == null:
		return
		
	if gm and not gm.jogo_rodando:
		velocity = Vector2.ZERO
		animar()
		return

	cooldown_ataque -= delta

	var dir = jogador.global_position - global_position
	var dist = dir.length()
	var vel = Vector2.ZERO

	if estado == Estado.ATIVO:
		if dist < distancia_visao and dist > alcance_ataque:
			vel = dir.normalized() * velocidade
		if dist <= alcance_ataque and cooldown_ataque <= 0:
			atacar()
	elif estado == Estado.ATORDOADO:
		timer_stun -= delta
		# o empurrao vai perdendo forca
		empurrao = empurrao.move_toward(Vector2.ZERO, 700 * delta)
		vel = empurrao
		if timer_stun <= 0:
			estado = Estado.ATIVO
			mudar_cor()

	velocity = vel
	move_and_slide()

	animar()


func atacar():
	cooldown_ataque = 1.0
	if gm:
		gm.levar_dano(dano)
	if jogador.has_method("piscar"):
		jogador.piscar()
	#print("mordeu o player")


func atordoar(de_onde):
	# dormente nao reage a tiro
	if estado == Estado.DORMENTE:
		return

	estado = Estado.ATORDOADO
	timer_stun = tempo_atordoado
	empurrao = (global_position - de_onde).normalized() * forca_empurrao
	mudar_cor()


func pode_estacar():
	return true


func morrer():
	print("vampiro morreu")
	# TODO: avisar o gm pra contar os dormentes que sobraram
	queue_free()


func animar():
	if anim == null or anim.sprite_frames == null:
		return

	# parado
	if velocity.length() <= 0.1:
		anim.stop()
		anim.frame = 0
		return

	if abs(velocity.x) > abs(velocity.y):
		if velocity.x > 0:
			ultima_anim = "walk_right"
		else:
			ultima_anim = "walk_left"
	else:
		if velocity.y > 0:
			ultima_anim = "walk_down"
		else:
			ultima_anim = "walk_up"

	# sem sprite desse lado, nao faz nada
	if not anim.sprite_frames.has_animation(ultima_anim):
		return

	if anim.animation != ultima_anim or not anim.is_playing():
		anim.play(ultima_anim)
