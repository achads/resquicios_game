extends Area2D

signal ritual_triggered(shelter_name, current_day)

@export var shelter_id = "Abrigo_01"
@export var interact_action = "ui_accept"

var player_dentro = false
var usado = false


func _ready():
	body_entered.connect(entrou)
	body_exited.connect(saiu)


func _process(delta):
	# so ativa uma vez
	if player_dentro and not usado and Input.is_action_just_pressed(interact_action):
		ativar_ritual()


func entrou(body):
	if body.name == "Player" or body.is_in_group("player"):
		player_dentro = true
		var gm = get_node_or_null("/root/GameManager")
		if gm:
			gm.no_abrigo = true
		print("Entrou na área de ", shelter_id)

func _unhandled_input(event):
	# G guarda a comida da mochila no estoque
	if player_dentro and event is InputEventKey and event.pressed and event.keycode == KEY_G:
		var gm = get_node_or_null("/root/GameManager")
		if gm and gm.comida > 0:
			print("Guardou ", gm.comida, " no abrigo")
			gm.guardar_comida()

func saiu(body):
	if body.name == "Player" or body.is_in_group("player"):
		player_dentro = false
		var gm = get_node_or_null("/root/GameManager")
		if gm:
			gm.no_abrigo = false


func ativar_ritual():
	usado = true
	var dia = 1

	var gm = get_node_or_null("/root/GameManager")
	if gm != null:
		dia = gm.dia_atual
		gm.inverter_papeis(shelter_id, dia)

	ritual_triggered.emit(shelter_id, dia)
	print("Ritual ativado em ", shelter_id, " no Dia ", dia)
