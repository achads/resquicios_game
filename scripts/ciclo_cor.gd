extends CanvasModulate


var pontos = [
	[0.0, Color(1.0, 1.0, 1.0)],     
	[0.55, Color(1.0, 1.0, 1.0)],
	[1.0, Color(1.0, 0.93, 0.7)],    
	[1.5, Color(1.0, 0.75, 0.48)], 
	[1.95, Color(1.0, 0.52, 0.42)],  
	[2.2, Color(0.33, 0.36, 0.58)],  
	[2.8, Color(0.30, 0.33, 0.55)],
	[3.0, Color(1.0, 1.0, 1.0)]      
]

var gm = null


func _ready():
	gm = get_node_or_null("/root/GameManager")
	color = Color(1, 1, 1)


func _process(delta):
	if gm == null:
		return

	var prog = 1.0 - gm.tempo_restante / gm.duracao_periodo
	prog = clampf(prog, 0.0, 1.0)

	color = cor_em(gm.periodo + prog)


func cor_em(t):
	# acha entre quais dois pontos o momento esta e mistura as cores
	for i in range(1, pontos.size()):
		var a = pontos[i - 1]
		var b = pontos[i]
		if t <= b[0]:
			var f = (t - a[0]) / (b[0] - a[0])
			return a[1].lerp(b[1], f)

	return pontos[pontos.size() - 1][1]
