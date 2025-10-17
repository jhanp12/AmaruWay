# Config.gd - Autoload para configuración global MIO
extends Node

# Configuración del acelerómetro
const SMOOTH_FACTOR = 0.15  # Factor de suavizado unificado
const SCALE = 20.0  # Escala para visualización
var step_threshold = 1.8  # Umbral dinámico para detección de pasos
const COOLDOWN_TIME = 0.4  # Tiempo mínimo entre pasos
const MIN_STEP_INTERVAL = 0.3  # Mínimo 300ms entre pasos válidos
const MAX_STEP_INTERVAL = 2.0  # Máximo 2s para considerar paso válido
const MAX_POINTS = 300
const GRAPH_HEIGHT = 200

# Variables compartidas del acelerómetro
var current_accel = Vector3.ZERO
var smooth_accel = Vector3.ZERO
var last_accel = Vector3.ZERO

# Variables específicas para detección solo en eje Z
var last_z_value = 0.0
var smooth_z = 0.0

# Señales para comunicación entre sistemas
signal step_detected(step_count: int)
signal threshold_changed(new_threshold: float)
signal accel_updated(accel_data: Vector3)

func _ready():
	# Detectar plataforma
	if OS.has_feature("mobile") or OS.has_feature("iOS") or OS.has_feature("Android"):
		print("Dispositivo móvil detectado - Acelerómetro activo")
	else:
		print("PC detectado - Usar clic del mouse para simular pasos")

func update_accelerometer():
	current_accel = Input.get_accelerometer()
	
	# Aplicar suavizado uniforme para visualización
	smooth_accel.x = lerp(smooth_accel.x, current_accel.x, SMOOTH_FACTOR)
	smooth_accel.y = lerp(smooth_accel.y, current_accel.y, SMOOTH_FACTOR)
	smooth_accel.z = lerp(smooth_accel.z, current_accel.z, SMOOTH_FACTOR)
	
	# Suavizado específico para detección de pasos (solo eje Z)
	smooth_z = lerp(smooth_z, current_accel.z, SMOOTH_FACTOR)
	
	# Emitir señal con datos actualizados para gráfico
	accel_updated.emit(smooth_accel)

func detect_step() -> bool:
	# Solo usar el eje Z para detección de pasos
	var z_diff = abs(smooth_z - last_z_value)
	last_z_value = smooth_z
	
	# Detectar picos significativos en el eje Z
	return z_diff > step_threshold

func set_threshold(new_threshold: float):
	step_threshold = new_threshold
	threshold_changed.emit(new_threshold)
	print("Nuevo umbral establecido: ", step_threshold)

# Función de calibración mejorada (solo eje Z)
func calibrate_threshold():
	var readings = []
	print("Iniciando calibración - Camina 10 pasos normales...")
	
	# Resetear valores para calibración limpia
	last_z_value = 0.0
	smooth_z = 0.0
	
	for i in 10:
		await get_tree().create_timer(1.0).timeout
		update_accelerometer()
		var z_diff = abs(smooth_z - last_z_value)
		readings.append(z_diff)
		print("Paso ", i + 1, " - Diferencia Z: ", z_diff)
		last_z_value = smooth_z
	
	# Usar percentil 80 para evitar valores extremos
	readings.sort()
	var percentile_80_index = int(readings.size() * 0.8)
	var calibrated_threshold = readings[percentile_80_index] * 0.9
	
	set_threshold(calibrated_threshold)
	print("Calibración completada - Nuevo umbral Z: ", step_threshold)
