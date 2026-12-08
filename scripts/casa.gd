extends Area2D

const Itens = preload("res://scripts/itens.gd")

@export var casa_id = "Casa_01"
@export var alcance = 60.0   # distancia de qualquer parte da casa em que da pra revistar

# minimo que aparece SEMPRE em cada casa
@export var min_estacas = 4
@export var min_comida = 3
@export var min_cura = 1
@export var min_municao = 7

var player_dentro = false
var itens = {}   # id -> quantidade


func _ready():
	gerar()

	var gm = get_node_or_null("/root/GameManager")
	if gm:
		gm.day_changed.connect(novo_dia)


func novo_dia(dia):
	# todo dia a casa ganha itens novos
	gerar()


func soma(id, n):
	if n <= 0:
		return
	itens[id] = itens.get(id, 0) + n


func gerar():
	itens.clear()

	# o minimo garantido
	soma("estaca", min_estacas)
	soma("municao", min_municao)
	for i in min_comida:
		soma(Itens.COMIDAS.pick_random(), 1)
	for i in min_cura:
		soma(Itens.CURAS.pick_random(), 1)

	# extras aleatorios por cima
	soma("estaca", randi_range(0, 2))
	soma("municao", randi_range(0, 5))
	for i in randi_range(0, 2):
		soma(Itens.COMIDAS.pick_random(), 1)
	for i in randi_range(0, 2):
		soma("agua", 1)
	if randi() % 2 == 0:
		soma(Itens.CURAS.pick_random(), 1)

	#print(casa_id, ": ", itens)


func inventario():
	return get_tree().get_first_node_in_group("inventario")


func achar_player():
	var p = get_tree().get_first_node_in_group("player")
	if p == null:
		p = get_tree().current_scene.get_node_or_null("Player")
	return p


func tocando(p):
	# a propria area de interacao da casa
	if overlaps_body(p):
		return true

	# qualquer parede da casa (qualquer forma) dentro de um circulo em volta do player
	var circulo = CircleShape2D.new()
	circulo.radius = alcance

	var consulta = PhysicsShapeQueryParameters2D.new()
	consulta.shape = circulo
	consulta.transform = Transform2D(0.0, p.global_position)
	consulta.collide_with_bodies = true
	consulta.collision_mask = 0xFFFFFFFF

	var achados = get_world_2d().direct_space_state.intersect_shape(consulta, 32)
	for a in achados:
		if a.collider is Node and is_ancestor_of(a.collider):
			return true

	return false


func _physics_process(delta):
	var p = achar_player()
	if p == null:
		return

	var perto = tocando(p)
	if perto == player_dentro:
		return

	player_dentro = perto
	var inv = inventario()
	if inv == null:
		return

	if perto:
		inv.mostrar_dica("E: revistar a casa")
	else:
		inv.mostrar_dica("")
		inv.fechar_casa(self)


func _unhandled_input(event):
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E:
		print(name, ": E | perto = ", player_dentro)

		if not player_dentro:
			return

		var inv = inventario()
		if inv:
			inv.alternar_casa(self)
		else:
			print(name, ": nao achei o inventario")
