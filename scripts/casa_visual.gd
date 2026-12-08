extends Node2D

@export var textura: Texture2D
@export var escala = 1.0
@export var tamanho_colisao = Vector2(96, 64)
@export var pos_colisao = Vector2(0, 0)


func _ready():
	if textura:
		var s = Sprite2D.new()
		s.texture = textura
		s.scale = Vector2(escala, escala)
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(s)

	# parede da casa, o player nao atravessa
	var corpo = StaticBody2D.new()
	var forma = CollisionShape2D.new()
	var ret = RectangleShape2D.new()
	ret.size = tamanho_colisao
	forma.shape = ret
	forma.position = pos_colisao
	corpo.add_child(forma)
	add_child(corpo)
