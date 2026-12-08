extends Node


@export var intervalo_dia = 14.0   
@export var intervalo_noite = 6.0
@export var max_dia = 2           
@export var max_noite = 6
@export var dist_min = 500.0       
@export var dist_max = 700.0

const CENA_INIMIGO = "res://scenes/enemy.tscn"

var cena = null
var gm = null
var timer = 8.0   


func _ready():
	gm = get_node_or_null("/root/GameManager")

	if ResourceLoader.exists(CENA_INIMIGO):
		cena = load(CENA_INIMIGO)
	else:
		print("spawner: nao achei ", CENA_INIMIGO)


func _process(delta):
	if cena == null or gm == null or not gm.jogo_rodando:
		return

	timer -= delta
	if timer > 0:
		return

	var noite = gm.eh_noite()
	timer = intervalo_noite if noite else intervalo_dia

	var limite = max_noite if noite else max_dia

	
	var ativos = 0
	for v in get_tree().get_nodes_in_group("vampiro"):
		if v.estado != 0:
			ativos += 1

	if ativos >= limite:
		return

	var jogador = get_tree().get_first_node_in_group("player")
	if jogador == null:
		return

	nascer(jogador)


func nascer(jogador):
	var inimigo = cena.instantiate()
	inimigo.efemero = true         
	inimigo.estado = 1              # ja nasce ativo
	inimigo.distancia_visao = dist_max + 200.0

	get_tree().current_scene.add_child(inimigo)

	var dir = Vector2.from_angle(randf() * TAU)
	inimigo.global_position = jogador.global_position + dir * randf_range(dist_min, dist_max)
	
