extends Node

signal day_changed(new_day)
signal periodo_changed(novo_periodo)
signal role_reversal_changed(is_reversed, shelter_name, day_triggered)
signal morreu()

enum Periodo { MANHA, TARDE, NOITE }

@export var duracao_periodo = 20.0
@export var vida_max = 100.0
@export var fome_max = 100.0
@export var perda_fome = 0.8
@export var dano_fome = 2.0
@export var fome_por_comida = 30.0
@export var limite_mochila = 3
@export var estacas_iniciais = 10
@export var municao_inicial = 6

var dia_atual = 1
var periodo = Periodo.MANHA
var tempo_restante = 0.0
var jogo_rodando = true
var papeis_invertidos = false
var itens = {}

var vida = 0.0
var fome = 0.0
var comida = 0    # mochila
var estoque = 0   # guardado no abrigo
var no_abrigo = false
var estacas = 0
var municao = 0


func _ready():
	tempo_restante = duracao_periodo
	vida = vida_max
	fome = fome_max
	estacas = estacas_iniciais
	municao = municao_inicial
	day_changed.emit(dia_atual)
	periodo_changed.emit(periodo)
	#print("tempo inicial: ", tempo_restante)


func _process(delta):
	# jogo parado nao conta tempo
	if not jogo_rodando:
		return

	tempo_restante -= delta
	if tempo_restante <= 0:
		proximo_periodo()

	# fome vai caindo, sem comida a vida cai
	fome -= perda_fome * delta
	if fome <= 0:
		fome = 0
		levar_dano(dano_fome * delta)


func proximo_periodo():
	tempo_restante = duracao_periodo

	if periodo == Periodo.NOITE:
		# amanheceu, dia novo
		periodo = Periodo.MANHA
		dia_atual += 1
		day_changed.emit(dia_atual)
		print("Dia ", dia_atual, " iniciado.")
	else:
		periodo += 1

	periodo_changed.emit(periodo)


func eh_noite():
	return periodo == Periodo.NOITE


func levar_dano(qtd):
	if not jogo_rodando:
		return
	vida -= qtd
	if vida <= 0:
		vida = 0
		jogo_rodando = false
		print("Voce morreu no dia ", dia_atual)
		morreu.emit()

func qtd_item(id):
	if id == "estaca":
		return estacas
	if id == "municao":
		return municao
	return itens.get(id, 0)


func dar_item(id, n):
	if id == "estaca":
		estacas += n
	elif id == "municao":
		municao += n
	else:
		itens[id] = itens.get(id, 0) + n


func tirar_item(id, n):
	if id == "estaca":
		estacas = max(estacas - n, 0)
	elif id == "municao":
		municao = max(municao - n, 0)
	else:
		itens[id] = max(itens.get(id, 0) - n, 0)


func comer():
	# come da mochila, ou do estoque se estiver no abrigo
	if comida > 0:
		comida -= 1
	elif no_abrigo and estoque > 0:
		estoque -= 1
	else:
		return

	fome = min(fome + fome_por_comida, fome_max)


func pegar_comida(qtd):
	# devolve quanto coube na mochila
	var espaco = limite_mochila - comida
	var pegou = min(qtd, espaco)
	comida += pegou
	return pegou


func guardar_comida():
	estoque += comida
	comida = 0
	
func usar_estaca():
	if estacas <= 0:
		return false
	estacas -= 1
	return true


func usar_municao():
	if municao <= 0:
		return false
	municao -= 1
	return true


func reiniciar():
	dia_atual = 1
	periodo = Periodo.MANHA
	tempo_restante = duracao_periodo
	jogo_rodando = true
	papeis_invertidos = false
	vida = vida_max
	fome = fome_max
	comida = 0
	estoque = 0
	estacas = estacas_iniciais
	municao = municao_inicial
	itens = {}
	no_abrigo = false
	get_tree().reload_current_scene()


func inverter_papeis(abrigo, dia):
	# so inverte uma vez
	# TODO: ver se precisa voltar ao normal no dia seguinte
	if papeis_invertidos:
		return

	papeis_invertidos = true
	role_reversal_changed.emit(papeis_invertidos, abrigo, dia)
	print("Inversão de papéis ativada no abrigo ", abrigo, " durante o dia ", dia, ".")
