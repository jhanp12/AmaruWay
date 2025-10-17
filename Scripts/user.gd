# Npc.gd - Tu código original con solo la detección corregida
extends CharacterBody2D

# Configuración de movimiento realista
const PIXELS_PER_METER = 3545   # Escala: 100 píxeles = 1 metro
const STEP_LENGTH_METERS = 0.7  # Longitud promedio de un paso en metros (70 cm)
var STEP_DISTANCE = STEP_LENGTH_METERS * PIXELS_PER_METER  # 3545 píxeles por paso

var cooldown = 0.0
var step_count = 0
var is_mobile = false
var should_move = false
var total_distance = 0.0  # Distancia total recorrida en metros

# Variables para pathfinding
var markers = []  # Array de nodos marker
var current_target_marker = null
var current_marker_index = 0
var target_marker_index = 0  # Marker objetivo seleccionado
var arrival_threshold = 50.0  # Distancia mínima para considerar que llegó al marker

# Variables para dibujar el path
var navigation_path = []  # Puntos del camino de navegación
var show_path = false  # Si mostrar o no la línea

# Variables para el sprite guía
const GUIDE_DISTANCE = 100.0  # Distancia del sprite guía al player sobre la ruta
var guide_sprite: Sprite2D = null

# Referencias a nodos UI
@onready var label: Label = $Label
@onready var distance_label: Label = $distance_label
@onready var threshold_label: Label = $VBoxContainer/HBoxContainer/ThresholdLabel
@onready var threshold_slider: HSlider = $VBoxContainer/ThresholdSlider
@onready var navigation_agent: NavigationAgent2D = $navigation_agent
@onready var sprite_2d: Sprite2D = $Sprite2D
const ROTATION_SPEED_PER_SECOND = PI 

func _ready():
	# Detectar plataforma
	is_mobile = OS.has_feature("mobile") or OS.has_feature("iOS") or OS.has_feature("Android")
	
	# Inicializar markers
	setup_markers()
	
	# Configurar sprite guía
	setup_guide_sprite()
	
	# Configurar UI inicial
	update_step_label()
	update_distance_label()
	update_threshold_ui()
	
	# Conectar señales del sistema global
	Config.step_detected.connect(_on_step_detected)
	Config.threshold_changed.connect(_on_threshold_changed)
	
	# Conectar slider si existe
	if threshold_slider:
		threshold_slider.min_value = 0.1
		threshold_slider.max_value = 5.0
		threshold_slider.step = 0.1
		threshold_slider.value = Config.step_threshold
		threshold_slider.value_changed.connect(_on_threshold_slider_changed)
	
	# Configurar NavigationAgent2D
	if navigation_agent:
		call_deferred("_setup_navigation")
	
	print("Player iniciado - Modo: ", "Móvil" if is_mobile else "PC")
	print("Longitud de paso: ", STEP_LENGTH_METERS, " metros (", STEP_DISTANCE, " píxeles)")
	print("Markers encontrados: ", markers.size())

func setup_guide_sprite():
	guide_sprite = get_node_or_null("GuideSprite")
	
	if guide_sprite:
		guide_sprite.visible = false
		print("Sprite guía encontrado y configurado")
	else:
		print("Warning: No se encontró GuideSprite como hijo del player")

func setup_markers():
	var scene_root = get_tree().current_scene
	find_markers_recursive(scene_root)
	
	markers.sort_custom(func(a, b): return a.name < b.name)
	
	var marker0 = null
	for marker in markers:
		if marker.name == "Marker0":
			marker0 = marker
			break
	
	if marker0:
		global_position = marker0.global_position
		current_marker_index = 0
		print("Posicionado en Marker0: ", marker0.global_position)
	elif markers.size() > 0:
		global_position = markers[0].global_position
		current_marker_index = 0
		print("Marker0 no encontrado, usando: ", markers[0].name)
	else:
		print("ERROR: No se encontraron markers en la escena")
	
func find_markers_recursive(node: Node):
	if node.name.begins_with("Marker") and node is Node2D:
		markers.append(node)
	
	for child in node.get_children():
		find_markers_recursive(child)

func _setup_navigation():
	if navigation_agent:
		navigation_agent.path_desired_distance = 20
		navigation_agent.target_desired_distance = 4.0
		navigation_agent.max_speed = STEP_DISTANCE
		navigation_agent.avoidance_enabled = false

func update_navigation_path():
	if navigation_agent and current_target_marker:
		navigation_path = navigation_agent.get_current_navigation_path()
		queue_redraw()

func update_guide_sprite_position():
	if not guide_sprite or not current_target_marker or navigation_path.size() < 2:
		if guide_sprite:
			guide_sprite.visible = false
		return
	
	guide_sprite.visible = true
	
	var target_position = find_position_on_path(GUIDE_DISTANCE)
	
	if target_position != Vector2.ZERO:
		var local_pos = to_local(target_position)
		guide_sprite.position = local_pos
	else:
		guide_sprite.visible = false

func find_position_on_path(distance: float) -> Vector2:
	if navigation_path.size() < 2:
		return Vector2.ZERO
	
	var player_pos = global_position
	var accumulated_distance = 0.0
	
	var closest_segment_index = 0
	var min_distance_to_path = INF
	
	for i in range(navigation_path.size() - 1):
		var segment_start = navigation_path[i]
		var segment_end = navigation_path[i + 1]
		
		var distance_to_segment = distance_point_to_line(player_pos, segment_start, segment_end)
		
		if distance_to_segment < min_distance_to_path:
			min_distance_to_path = distance_to_segment
			closest_segment_index = i
	
	accumulated_distance = 0.0
	
	var projected_position = project_point_to_line(player_pos, navigation_path[closest_segment_index], navigation_path[closest_segment_index + 1])
	
	for i in range(closest_segment_index, navigation_path.size() - 1):
		var current_point = navigation_path[i]
		var next_point = navigation_path[i + 1]
		
		var start_point = current_point
		if i == closest_segment_index:
			start_point = projected_position
		
		var segment_distance = start_point.distance_to(next_point)
		
		if accumulated_distance + segment_distance >= distance:
			var remaining_distance = distance - accumulated_distance
			var segment_progress = remaining_distance / segment_distance
			
			return start_point.lerp(next_point, segment_progress)
		
		accumulated_distance += segment_distance
	
	if navigation_path.size() > 0:
		return navigation_path[-1]
	
	return Vector2.ZERO

func distance_point_to_line(point: Vector2, line_start: Vector2, line_end: Vector2) -> float:
	var line_vec = line_end - line_start
	var point_vec = point - line_start
	
	if line_vec.length_squared() == 0:
		return point_vec.length()
	
	var projection = point_vec.dot(line_vec) / line_vec.length_squared()
	projection = clamp(projection, 0.0, 1.0)
	
	var closest_point = line_start + projection * line_vec
	return point.distance_to(closest_point)

func project_point_to_line(point: Vector2, line_start: Vector2, line_end: Vector2) -> Vector2:
	var line_vec = line_end - line_start
	var point_vec = point - line_start
	
	if line_vec.length_squared() == 0:
		return line_start
	
	var projection = point_vec.dot(line_vec) / line_vec.length_squared()
	projection = clamp(projection, 0.0, 1.0)
	
	return line_start + projection * line_vec

func _physics_process(delta):
	# IMPORTANTE: Siempre actualizar el acelerómetro independientemente del estado
	Config.update_accelerometer()
	
	velocity = Vector2.ZERO
	
	if is_mobile:
		process_mobile_input(delta)
	else:
		process_pc_input(delta)
	
	if should_move:
		move_towards_target()
		should_move = false
	
	if current_target_marker != null:
		update_navigation_path()
	
	if cooldown > 0:
		cooldown -= delta
	else:
		cooldown = 0
	
	move_and_slide()
	
	var ui_manager = get_node("UIB/ui_botones")  # Ajusta el path
	if ui_manager:
		if ui_manager.rotating_left:
			sprite_2d.rotation -= ROTATION_SPEED_PER_SECOND * delta
		if ui_manager.rotating_right:
			sprite_2d.rotation += ROTATION_SPEED_PER_SECOND * delta
			
	# Rotación continua mientras se mantiene la tecla
	if Input.is_action_pressed("ui_left") or Input.is_key_pressed(KEY_Q):
		sprite_2d.rotation -= ROTATION_SPEED_PER_SECOND * delta
		
	if Input.is_action_pressed("ui_right") or Input.is_key_pressed(KEY_E):
		sprite_2d.rotation += ROTATION_SPEED_PER_SECOND * delta

func move_towards_target():
	if current_target_marker == null:
		return
		
	if navigation_agent.is_navigation_finished():
		arrive_at_marker()
		return
	
	var next_path_position = navigation_agent.get_next_path_position()
	var direction = (next_path_position - global_position).normalized()
	
	velocity = direction * STEP_DISTANCE
	
	total_distance += STEP_LENGTH_METERS
	update_distance_label()
	
	call_deferred("update_guide_sprite_after_movement")
	
	if navigation_agent.is_target_reached():
		arrive_at_marker()

func update_guide_sprite_after_movement():
	if navigation_agent and current_target_marker:
		navigation_path = navigation_agent.get_current_navigation_path()
	
	update_guide_sprite_position()

func arrive_at_marker():
	if current_target_marker == null:
		return
		
	global_position = current_target_marker.global_position
	current_marker_index = target_marker_index
	current_target_marker = null
	
	show_path = false
	navigation_path.clear()
	if guide_sprite:
		guide_sprite.visible = false
	queue_redraw()
	
	print("Llegó al marker: ", markers[current_marker_index].name)

func set_target_marker(marker_index: int):
	if marker_index < 0 or marker_index >= markers.size():
		print("Error: Índice de marker inválido: ", marker_index)
		return
		
	if marker_index == current_marker_index:
		print("Ya estás en el marker: ", markers[marker_index].name)
		return
	
	# CORRECCIÓN: Limpiar el objetivo anterior antes de establecer uno nuevo
	if current_target_marker != null:
		print("Cambiando ruta de ", current_target_marker.name, " a ", markers[marker_index].name)
	
	target_marker_index = marker_index
	current_target_marker = markers[marker_index]
	
	if navigation_agent:
		navigation_agent.target_position = current_target_marker.global_position
		show_path = true
		# Forzar recalculo inmediato del path
		call_deferred("update_navigation_path")
	
	print("Nuevo objetivo establecido: ", current_target_marker.name)
	update_step_label()  # Actualizar UI inmediatamente


func process_mobile_input(_delta):
	# CORRECCIÓN PRINCIPAL: Solo detect_step() y cooldown, igual al ejemplo
	if Config.detect_step() and cooldown <= 0:
		take_step()

func process_pc_input(_delta):
	pass

func take_step():
	if current_target_marker == null:
		print("No hay marker objetivo establecido. Usa go_to_marker(index)")
		return
		
	should_move = true
	cooldown = Config.COOLDOWN_TIME
	step_count += 1
	
	Config.step_detected.emit(step_count)
	
	update_step_label()
	
	var step_sound = get_node_or_null("../StepSound")
	if step_sound:
		step_sound.play()
	
	if is_mobile:
		Input.vibrate_handheld(50)
	
	print("Paso hacia: ", current_target_marker.name, " - Total pasos: ", step_count)
	
func update_step_label():
	if label:
		var target_name = current_target_marker.name if current_target_marker else "Ninguno"
		label.text = "Pasos: %d | Objetivo: %s" % [step_count, target_name]
		
func update_distance_label():
	if distance_label:
		distance_label.text = "Distancia: %.1f m" % total_distance
		
func update_threshold_ui():
	if threshold_label:
		threshold_label.text = "Sensibilidad: %.1f" % Config.step_threshold
	if threshold_slider:
		threshold_slider.value = Config.step_threshold

func _on_step_detected(_count: int):
	pass

func _on_threshold_changed(new_threshold: float):
	update_threshold_ui()

func _on_threshold_slider_changed(value: float):
	Config.set_threshold(value)

func start_calibration():
	print("Iniciando calibración del umbral...")
	Config.calibrate_threshold()

func _unhandled_input(event):
	# Solo procesar eventos si NO son de mobile
	if not is_mobile:
		# Verificar si el clic es en un área vacía (no en UI)
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			# Solo tomar paso si el cooldown está listo
			if cooldown <= 0:
				take_step()
	
	# Manejo de teclas (esto no interfiere con UI)
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_1:
				go_to_marker(1)
			KEY_2:
				go_to_marker(2)
			KEY_3:
				go_to_marker(3)
			KEY_4:
				go_to_marker(4)
			KEY_5:
				go_to_marker(5)
			KEY_6:
				go_to_marker(6)
			KEY_7:
				go_to_marker(7)

func _draw():
	if show_path and navigation_path.size() > 1:
		var points = PackedVector2Array()
		
		for point in navigation_path:
			points.append(to_local(point))
		
		for i in range(points.size() - 1):
			draw_line(points[i], points[i + 1], Color.GREEN, 5.0)

func get_current_marker_name() -> String:
	if current_marker_index < markers.size():
		return markers[current_marker_index].name
	return "Desconocido"

func get_available_markers() -> Array:
	var marker_names = []
	for marker in markers:
		marker_names.append(marker.name)
	return marker_names

func is_moving_to_target() -> bool:
	return current_target_marker != null
# AGREGAR ESTAS FUNCIONES AL FINAL DE TU NPC.GD

# Nueva función para ir a marker por nombre (más precisa)
func go_to_marker_by_name(marker_name: String):
	print("=== BUSCANDO MARKER POR NOMBRE ===")
	print("Marker solicitado: ", marker_name)
	
	# Buscar el marker por nombre
	var found_index = -1
	for i in range(markers.size()):
		if markers[i].name == marker_name:
			found_index = i
			break
	
	if found_index == -1:
		print("Error: No se encontró marker con nombre: ", marker_name)
		return
	
	print("Marker encontrado en índice: ", found_index)
	go_to_marker(found_index)

# Nueva función para verificar el objetivo establecido
func get_target_marker_index() -> int:
	return target_marker_index

# Función mejorada para establecer objetivo con debug
func go_to_marker(marker_index: int):
	print("=== ESTABLECIENDO NUEVO OBJETIVO ===")
	print("Marker solicitado: ", marker_index)
	print("Marker actual: ", current_marker_index)
	
	# Validar índice
	if marker_index < 0 or marker_index >= markers.size():
		print("Error: Índice de marker inválido: ", marker_index)
		return
		
	if marker_index == current_marker_index:
		print("Ya estás en el marker: ", markers[marker_index].name)
		return
	
	# Limpiar objetivo anterior
	if current_target_marker != null:
		print("Cancelando ruta anterior a: ", current_target_marker.name)
	
	# Establecer nuevo objetivo
	target_marker_index = marker_index
	current_target_marker = markers[marker_index]
	
	print("Nuevo objetivo establecido: ", current_target_marker.name)
	print("Posición del objetivo: ", current_target_marker.global_position)
	
	# Configurar navegación
	if navigation_agent:
		navigation_agent.target_position = current_target_marker.global_position
		show_path = true
		call_deferred("update_navigation_path")
	
	# Actualizar UI inmediatamente
	update_step_label()
	
	print("===================================")
