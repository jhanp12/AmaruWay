# AcelerometroGrafico.gd MIO
extends Node2D

# Referencias a las líneas
@onready var panel: Panel = $Panel
@onready var threshold_line: Line2D = $Panel/threshold_line
@onready var acel_z_line: Line2D = $Panel/acel_z_line
@onready var acel_y_line: Line2D = $Panel/acel_y_line
@onready var acel_x_line: Line2D = $Panel/acel_x_line

# Buffers para cada eje
var buffer_x = []
var buffer_y = []
var buffer_z = []
var index = 0

func _ready():
	# Configurar colores de las líneas
	acel_x_line.default_color = Color.RED
	acel_y_line.default_color = Color.GREEN
	acel_z_line.default_color = Color.BLUE
	threshold_line.default_color = Color(1, 0, 0, 0.7)  # Rojo semi-transparente
	
	# Configurar panel
	
	# Inicializar buffers
	init_buffers()
	
	# Conectar señales del sistema global
	Config.accel_updated.connect(_on_accel_updated)
	Config.threshold_changed.connect(_on_threshold_changed)
	
	# Actualizar línea de umbral inicial
	update_threshold_line()
	
	print("Gráfico del acelerómetro iniciado")

func init_buffers():
	buffer_x.resize(Config.MAX_POINTS)
	buffer_y.resize(Config.MAX_POINTS)
	buffer_z.resize(Config.MAX_POINTS)
	
	buffer_x.fill(0.0)
	buffer_y.fill(0.0)
	buffer_z.fill(0.0)

func _on_accel_updated(accel_data: Vector3):
	# Almacenar valores escalados en el buffer circular
	var center_y = Config.GRAPH_HEIGHT / 2.0
	
	buffer_x[index] = center_y + (accel_data.x * Config.SCALE)
	buffer_y[index] = center_y + (accel_data.y * Config.SCALE)
	buffer_z[index] = center_y + (accel_data.z * Config.SCALE)
	
	index = (index + 1) % Config.MAX_POINTS
	
	# Actualizar todas las líneas
	update_line(acel_x_line, buffer_x)
	update_line(acel_y_line, buffer_y)
	update_line(acel_z_line, buffer_z)

func _on_threshold_changed(_new_threshold: float):
	update_threshold_line()

func update_line(line: Line2D, buffer: Array):
	var points = PackedVector2Array()
	
	# Crear puntos desde el índice actual hacia adelante (datos más antiguos a la izquierda)
	for i in Config.MAX_POINTS:
		var buffer_index = (index + i) % Config.MAX_POINTS
		var y_value = clamp(buffer[buffer_index], 0, Config.GRAPH_HEIGHT)
		points.append(Vector2(i, y_value))
	
	line.points = points

func update_threshold_line():
	var points = PackedVector2Array()
	var center_y = Config.GRAPH_HEIGHT / 2.0
	var threshold_y = center_y + (Config.step_threshold * Config.SCALE)
	 
	# Línea horizontal del umbral
	for i in Config.MAX_POINTS:
		points.append(Vector2(i, threshold_y))
	
	threshold_line.points = points

func _draw():
	# Dibujar etiquetas y grid del gráfico
	draw_grid()
	draw_labels()

func draw_grid():
	var center_y = Config.GRAPH_HEIGHT / 2.0
	
	# Línea central (0g)
	draw_line(Vector2(0, center_y), Vector2(Config.MAX_POINTS, center_y), 
			  Color(0.5, 0.5, 0.5, 0.5), 1.0)
	
	# Líneas de +1g y -1g
	var one_g_offset = Config.SCALE * 1.0
	draw_line(Vector2(0, center_y - one_g_offset), 
			  Vector2(Config.MAX_POINTS, center_y - one_g_offset), 
			  Color(0.3, 0.3, 0.3, 0.3), 1.0)
	draw_line(Vector2(0, center_y + one_g_offset), 
			  Vector2(Config.MAX_POINTS, center_y + one_g_offset), 
			  Color(0.3, 0.3, 0.3, 0.3), 1.0)

func draw_labels():
	var font = ThemeDB.fallback_font
	var font_size = 12
	
	# Etiquetas de los ejes
	draw_string(font, Vector2(10, 20), "X", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.RED)
	draw_string(font, Vector2(30, 20), "Y", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.GREEN)
	draw_string(font, Vector2(50, 20), "Z", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.BLUE)
	
	# Etiqueta del umbral
	var threshold_text = "Umbral: %.1f" % Config.step_threshold
	draw_string(font, Vector2(Config.MAX_POINTS - 100, 20), threshold_text, 
				HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.RED)

# Función para limpiar gráfico
func clear_graph():
	init_buffers()
	index = 0
	update_line(acel_x_line, buffer_x)
	update_line(acel_y_line, buffer_y)
	update_line(acel_z_line, buffer_z)

# Función para pausar/reanudar actualización
var is_paused = false
func toggle_pause():
	is_paused = !is_paused
	if is_paused:
		Config.accel_updated.disconnect(_on_accel_updated)
	else:
		Config.accel_updated.connect(_on_accel_updated)
