extends Control

@onready var button: Button = $UI2/Button
@onready var button_2: Button = $UI2/Button2
@onready var comenzar: Button = $UI1/Comenzar
@onready var animation_player: AnimationPlayer = $AnimationPlayer

func _ready():
	# Conectar cada botón a su función específica
	if button:
		button.pressed.connect(_on_button_pressed)
	if button_2:
		button_2.pressed.connect(_on_button_2_pressed)
	if comenzar:
		comenzar.pressed.connect(_on_comenzar_pressed)

func _on_button_pressed():
	# Primer botón va a main.tscn
	get_tree().change_scene_to_file("res://Scenes/main.tscn")

func _on_button_2_pressed():
	# Segundo botón va a main2.tscn
	get_tree().change_scene_to_file("res://Scenes/main2.tscn")

func _on_comenzar_pressed():
	# Reproducir la animación "anim"
	if animation_player:
		animation_player.play("anim")
		print("Animación 'anim' reproducida")
