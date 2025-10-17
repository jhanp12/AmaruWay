extends Control

# Referencias a los paneles principales
@onready var rutas_panel: Control = $"../rutas_panel"
@onready var ui_botones: Control = $"."
@onready var v_box_container: VBoxContainer = $"../../VBoxContainer"

# Referencias a elementos de configuración
@onready var label: Label = $"../../Label"
@onready var distance_label: Label = $"../../distance_label"
@onready var acelerometro_grafico: Node2D = $"../../AcelerometroGrafico"

# Referencias a botones principales
@onready var back_button: Button = $Panel/back_button
@onready var config_button: Button = $Panel/config_button
@onready var rutas_button: Button = $Panel/rutas_button

# REFERENCIAS DIRECTAS A LOS BOTONES DE RUTAS
@onready var button: Button = $"../rutas_panel/Panel/Button"
@onready var button_2: Button = $"../rutas_panel/Panel/Button2"
@onready var button_3: Button = $"../rutas_panel/Panel/Button3"
@onready var button_4: Button = $"../rutas_panel/Panel/Button4"
@onready var button_5: Button = $"../rutas_panel/Panel/Button5"
@onready var button_6: Button = $"../rutas_panel/Panel/Button6"
@onready var button_7: Button = $"../rutas_panel/Panel/Button7"

# REFERENCIAS A LOS SONIDOS DE LOS BOTONES
@onready var sound_1: AudioStreamPlayer2D = $"../rutas_panel/Panel/Button/Sound1"
@onready var sound_2: AudioStreamPlayer2D = $"../rutas_panel/Panel/Button2/Sound2"
@onready var sound_3: AudioStreamPlayer2D = $"../rutas_panel/Panel/Button3/Sound3"
@onready var sound_4: AudioStreamPlayer2D = $"../rutas_panel/Panel/Button4/Sound4"
@onready var sound_5: AudioStreamPlayer2D = $"../rutas_panel/Panel/Button5/Sound5"
@onready var sound_6: AudioStreamPlayer2D = $"../rutas_panel/Panel/Button6/Sound6"
@onready var sound_7: AudioStreamPlayer2D = $"../rutas_panel/Panel/Button7/Sound7"

@onready var button_izquierda: Button = $"../UiControles/ButtonIzquierda"
@onready var button_derecha: Button = $"../UiControles/ButtonDerecha"

# Estado de los paneles
var config_panel_visible: bool = false
var rutas_panel_visible: bool = false
var rotating_left = false
var rotating_right = false

# Referencia al player para controlar el movimiento
var player: CharacterBody2D

func _ready():
	# Encontrar referencia al player
	player = find_player_in_scene()
	
	# Configurar estado inicial de los paneles
	setup_initial_visibility()
	
	# Conectar señales de los botones principales
	connect_main_buttons()
	
	# Conectar botones de rutas directamente
	connect_route_buttons()
	
	print("UI Manager inicializado correctamente")

func find_player_in_scene() -> CharacterBody2D:
	# Buscar el nodo del player en la escena
	var scene_root = get_tree().current_scene
	return find_player_recursive(scene_root)

func find_player_recursive(node: Node) -> CharacterBody2D:
	# Si el nodo tiene el script Npc.gd, es nuestro player
	if node is CharacterBody2D and node.has_method("take_step"):
		return node as CharacterBody2D
	
	# Buscar recursivamente en los hijos
	for child in node.get_children():
		var result = find_player_recursive(child)
		if result:
			return result
	
	return null

func setup_initial_visibility():
	# Asegurar que el panel de rutas esté oculto inicialmente
	if rutas_panel:
		rutas_panel.visible = false
		rutas_panel_visible = false

func connect_main_buttons():
	# Conectar botón Back
	if back_button:
		back_button.pressed.connect(_on_back_button_pressed)
	
	# Conectar botón Config
	if config_button:
		config_button.pressed.connect(_on_config_button_pressed)
	
	# Conectar botón Rutas
	if rutas_button:
		rutas_button.pressed.connect(_on_rutas_button_pressed)
	
	if button_izquierda:
		button_izquierda.button_down.connect(_on_rotate_left_start)
		button_izquierda.button_up.connect(_on_rotate_left_stop)
	
	if button_derecha:
		button_derecha.button_down.connect(_on_rotate_right_start) 
		button_derecha.button_up.connect(_on_rotate_right_stop)

# CONEXIÓN DIRECTA DE BOTONES DE RUTAS
func connect_route_buttons():
	# Conectar cada botón directamente a su marker correspondiente
	# Nota: Los índices dependen del orden alfabético de los markers en la escena
	if button:
		button.pressed.connect(func(): go_to_marker_with_sound("Marker1", sound_1))
		print("Button conectado -> Marker1")
		
	if button_2:
		button_2.pressed.connect(func(): go_to_marker_with_sound("Marker2", sound_2))
		print("Button2 conectado -> Marker2")
		
	if button_3:
		button_3.pressed.connect(func(): go_to_marker_with_sound("Marker3", sound_3))
		print("Button3 conectado -> Marker3")
		
	if button_4:
		button_4.pressed.connect(func(): go_to_marker_with_sound("Marker4", sound_4))
		print("Button4 conectado -> Marker4")
		
	if button_5:
		button_5.pressed.connect(func(): go_to_marker_with_sound("Marker5", sound_5))
		print("Button5 conectado -> Marker5")
		
	if button_6:
		button_6.pressed.connect(func(): go_to_marker_with_sound("Marker6", sound_6))
		print("Button6 conectado -> Marker6")
		
	if button_7:
		button_7.pressed.connect(func(): go_to_marker_with_sound("Marker7", sound_7))
		print("Button7 conectado -> Marker7")

# FUNCIÓN PARA IR A MARKER CON SONIDO
func go_to_marker_with_sound(marker_name: String, sound_player: AudioStreamPlayer2D):
	print("=== BOTÓN PRESIONADO ===")
	print("Marker solicitado: ", marker_name)
	
	# Reproducir sonido del botón
	if sound_player:
		sound_player.play()
		print("Sonido reproducido para: ", marker_name)
	else:
		print("Warning: No se encontró reproductor de sonido")
	
	print("======================")
	
	# Enviar comando al player
	if player and player.has_method("go_to_marker_by_name"):
		player.go_to_marker_by_name(marker_name)
		print("Comando enviado: go_to_marker_by_name(", marker_name, ")")
	else:
		print("Error: No se encontró referencia al player o método go_to_marker_by_name")
	
	# Ocultar panel de rutas automáticamente
	rutas_panel_visible = false
	if rutas_panel:
		rutas_panel.visible = false
	
	print("Panel de rutas ocultado")

# Callbacks para botones principales
func _on_back_button_pressed():
	get_tree().change_scene_to_file("res://Scenes/Ui_1.tscn")

func _on_config_button_pressed():
	# Toggle del panel de configuración
	config_panel_visible = !config_panel_visible
	
	# Actualizar visibilidad de todos los elementos de configuración
	if v_box_container:
		v_box_container.visible = config_panel_visible
	if label:
		label.visible = config_panel_visible
	if distance_label:
		distance_label.visible = config_panel_visible
	if acelerometro_grafico:
		acelerometro_grafico.visible = config_panel_visible
	
	var state = "mostrado" if config_panel_visible else "oculto"
	print("Panel de configuración ", state)

func _on_rutas_button_pressed():
	# Toggle del panel de rutas
	rutas_panel_visible = !rutas_panel_visible
	
	if rutas_panel:
		rutas_panel.visible = rutas_panel_visible
	
	var state = "mostrado" if rutas_panel_visible else "oculto"
	print("Panel de rutas ", state)

# Funciones auxiliares para debug y control externo
func show_config_panel():
	config_panel_visible = true
	_update_config_visibility()

func hide_config_panel():
	config_panel_visible = false
	_update_config_visibility()

func show_rutas_panel():
	rutas_panel_visible = true
	if rutas_panel:
		rutas_panel.visible = true

func hide_rutas_panel():
	rutas_panel_visible = false
	if rutas_panel:
		rutas_panel.visible = false

func _update_config_visibility():
	if v_box_container:
		v_box_container.visible = config_panel_visible
	if label:
		label.visible = config_panel_visible
	if distance_label:
		distance_label.visible = config_panel_visible
	if acelerometro_grafico:
		acelerometro_grafico.visible = config_panel_visible

# Función para obtener estado actual de los paneles
func get_panels_state() -> Dictionary:
	return {
		"config_visible": config_panel_visible,
		"rutas_visible": rutas_panel_visible,
		"available_routes": 7
	}

# Funciones de rotación
func _on_rotate_left_start():
	rotating_left = true
	
func _on_rotate_left_stop():
	rotating_left = false
	
func _on_rotate_right_start():
	rotating_right = true
	
func _on_rotate_right_stop():
	rotating_right = false
