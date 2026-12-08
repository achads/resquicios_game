extends Area2D

const Itens = preload("res://scripts/itens.gd")

@export var casa_id = "Casa_01"

# minimo que aparece SEMPRE em cada casa
@export var min_estacas = 4
@export var min_comida = 3
@export var min_cura = 1
@export var min_municao = 7

var player_dentro = false
var itens = {}   


func _ready():
	body_entered.connect(entrou)
	body_exited.connect(saiu)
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

	


func inventario():
	return get_tree().get_first_node_in_group("inventario")


func entrou(body):
	if body.name == "Player" or body.is_in_group("player"):
		player_dentro = true
		var inv = inventario()
		if inv:
			inv.mostrar_dica("E: revistar a casa")


func saiu(body):
	if body.name == "Player" or body.is_in_group("player"):
		player_dentro = false
		var inv = inventario()
		if inv:
			inv.mostrar_dica("")
			inv.fechar_casa(self)


func _unhandled_input(event):
	if not player_dentro:
		return

	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E:
		var inv = inventario()
		if inv:
			inv.alternar_casa(self)
		else:
			print("casa: nao achei o inventario")
