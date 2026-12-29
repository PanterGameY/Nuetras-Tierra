extends "res://codigo/entidades/vehiculo/automoviles_fisicas/controlador_llantas_auto.gd"

## Puente de montaje para Toyota / Prolet Hiage:
## Reasigna las 4 ruedas de Hiage.glb como hijas directas de cada RayCast3D
## (Rueda_DI, Rueda_DD, Rueda_TI, Rueda_TD) antes de que _ready() ejecute.

var _ruedas_montadas: bool = false
var _coche_ref: Node = null
var _pivote_freno: Node3D = null
var _pivote_acelerador: Node3D = null
var _pivote_palanca: Node3D = null
var _vp_espejo_izq: SubViewport = null
var _vp_espejo_der: SubViewport = null
var _cam_espejo_izq: Camera3D = null
var _cam_espejo_der: Camera3D = null
var _cam_mgr_ref: Node = null
var _xf_cam_izq := Transform3D(Basis(Vector3.UP, PI - deg_to_rad(8.0)), Vector3(-1.14, 1.51, -1.96))
var _xf_cam_der := Transform3D(Basis(Vector3.UP, PI + deg_to_rad(8.0)), Vector3(1.14, 1.51, -1.96))
var _player_puerta: AudioStreamPlayer3D = null
var _player_baul: AudioStreamPlayer3D = null
var _st_puerta_abrir: AudioStream = null
var _st_puerta_cerrar: AudioStream = null
var _st_baul_abrir: AudioStream = null
var _st_baul_cerrar: AudioStream = null
var _activo_prev: bool = false
var _baul_prev: bool = false


func _enter_tree() -> void:
	if Engine.is_editor_hint() or _ruedas_montadas:
		return
	_montar_ruedas_desde_modelo()


func _montar_ruedas_desde_modelo() -> void:
	var coche := get_parent()
	if not coche:
		return
	var modelo := coche.get_node_or_null("HiageModel")
	if not modelo:
		return
	if modelo is RigidBody3D:
		(modelo as RigidBody3D).freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
		(modelo as RigidBody3D).freeze = true

	var mapa_ruedas := {
		"Wheel_Front_Left": "Rueda_DI",
		"Wheel_Front_Right": "Rueda_DD",
		"Wheel_Rear_Left": "Rueda_TI",
		"Wheel_Rear_Right": "Rueda_TD",
	}

	for nombre_origen in mapa_ruedas.keys():
		var nodo_rueda := modelo.find_child(nombre_origen, true, false)
		var raycast := get_node_or_null(mapa_ruedas[nombre_origen])
		if nodo_rueda and raycast and nodo_rueda.get_parent() != raycast:
			nodo_rueda.get_parent().remove_child(nodo_rueda)
			raycast.add_child(nodo_rueda)
			var reposo := float(raycast.get("largo_reposo")) if "largo_reposo" in raycast else 0.28
			nodo_rueda.position = Vector3(0.0, -reposo, 0.0)
			nodo_rueda.rotation = Vector3.ZERO
			nodo_rueda.visible = true

	_coche_ref = coche
	_configurar_volante(modelo)
	_configurar_pedales_y_palanca(modelo)
	_aplicar_materiales_y_visibilidad(modelo, coche)
	_configurar_espejos_subviewport(modelo, coche)
	_configurar_sonidos_hiage(coche)
	_ruedas_montadas = true
	print("[HiageSetup] Ruedas, volante, cristales y materiales configurados correctamente.")


func _aplicar_materiales_y_visibilidad(modelo: Node, coche: Node) -> void:
	var mat_carroceria := load("res://materiales/Vehiculos/Carroceria.tres") as Material
	var mat_plastico := load("res://modelos3d/vehiculos/materiales/basicos/plastico_negro.tres") as Material
	var mat_cromo := load("res://shaders/cromado_realista.tres") as Material

	# Cristales translúcidos (visibles desde adentro y afuera, sin oscurecimiento negro)
	var mat_cristal := StandardMaterial3D.new()
	mat_cristal.resource_name = "caucho_cristal_hiage"
	mat_cristal.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_cristal.albedo_color = Color(0.14, 0.22, 0.26, 0.26)
	mat_cristal.roughness = 0.04
	mat_cristal.metallic = 0.18
	mat_cristal.cull_mode = BaseMaterial3D.CULL_DISABLED
	for gname in ["windscreen_ok", "windscreen_ok_001", "windscreen_ok.001"]:
		var g := modelo.find_child(gname, true, false) as MeshInstance3D
		if g:
			g.material_override = mat_cristal

	# Texturas de interior (protegidas con prefijo "caucho_" para que CustomizerComponent no las pinte de blanco)
	var tex_asientos := load("res://modelos3d/vehiculos/automoviles/toyota-hiace/texturas/interior/Hiage_Image_0.jpg") as Texture2D
	var mat_asientos := StandardMaterial3D.new()
	mat_asientos.resource_name = "caucho_interior_asientos"
	if tex_asientos:
		mat_asientos.albedo_texture = tex_asientos
		mat_asientos.albedo_color = Color(0.85, 0.85, 0.88, 1.0)
	else:
		mat_asientos.albedo_color = Color(0.24, 0.24, 0.27, 1.0)
	mat_asientos.roughness = 0.85
	mat_asientos.cull_mode = BaseMaterial3D.CULL_DISABLED
	var nodo_asientos := modelo.find_child("Asientos_Delanteros", true, false) as MeshInstance3D
	if nodo_asientos:
		nodo_asientos.material_override = mat_asientos

	var tex_interior := load("res://modelos3d/vehiculos/automoviles/toyota-hiace/texturas/interior/Hiage_Interior.png") as Texture2D
	var mat_interior := StandardMaterial3D.new()
	mat_interior.resource_name = "caucho_interior_tablero"
	if tex_interior:
		mat_interior.albedo_texture = tex_interior
		mat_interior.albedo_color = Color(0.88, 0.88, 0.90, 1.0)
	else:
		mat_interior.albedo_color = Color(0.22, 0.23, 0.25, 1.0)
	mat_interior.roughness = 0.78
	mat_interior.cull_mode = BaseMaterial3D.CULL_DISABLED
	for iname in ["chassis_022", "chassis.022", "chassis_023", "chassis.023", "chassis_024", "chassis.024"]:
		var im := modelo.find_child(iname, true, false) as MeshInstance3D
		if im:
			im.material_override = mat_interior

	var mat_plastico_int := StandardMaterial3D.new()
	mat_plastico_int.resource_name = "caucho_interior_plastico"
	mat_plastico_int.albedo_color = Color(0.11, 0.11, 0.13, 1.0)
	mat_plastico_int.roughness = 0.68
	mat_plastico_int.cull_mode = BaseMaterial3D.CULL_DISABLED
	for nname in ["negro_013", "negro.013", "Volante"]:
		var nm := modelo.find_child(nname, true, false) as MeshInstance3D
		if nm:
			nm.material_override = mat_plastico_int

	var mat_cabina_base := StandardMaterial3D.new()
	mat_cabina_base.resource_name = "caucho_interior_cabina"
	mat_cabina_base.albedo_color = Color(0.13, 0.13, 0.15, 1.0)
	mat_cabina_base.roughness = 0.82
	mat_cabina_base.cull_mode = BaseMaterial3D.CULL_DISABLED

	# Carrocería pintable principal (bodega, pedales, palanca y espejos OEM usan sus texturas PNG embebidas en Hiage.glb)
	if mat_carroceria:
		var ch := modelo.find_child("chassis", true, false) as MeshInstance3D
		if ch and ch.get_surface_override_material_count() > 4:
			ch.set_surface_override_material(4, mat_carroceria)
		var boot := modelo.find_child("boot_ok_003", true, false) as MeshInstance3D
		if boot:
			var bsc := boot.get_surface_override_material_count()
			if bsc > 1:
				boot.set_surface_override_material(1, mat_carroceria)
			if bsc > 2:
				boot.set_surface_override_material(2, mat_plastico_int)
			if bsc > 3:
				boot.set_surface_override_material(3, mat_cristal)
		for dname in ["door_lf_ok", "door_rf_ok"]:
			var d := modelo.find_child(dname, true, false) as MeshInstance3D
			if d:
				var dsc := d.get_surface_override_material_count()
				if dsc > 0:
					d.set_surface_override_material(0, mat_carroceria)
				if dsc > 1 and mat_cromo:
					d.set_surface_override_material(1, mat_cromo)
				if dsc > 2:
					d.set_surface_override_material(2, mat_plastico_int)
				if dsc > 3:
					d.set_surface_override_material(3, mat_cabina_base)
		for cname in ["Bomper_Del_Mod_1_Deportivo_Aero", "Bomper_Tras_Mod_1_Deportivo_Difusor", "Bodykit_Lat_Mod_1_Widebody_Aero_GT", "Acc_1_Aleron_Trasero_Deportivo_GT", "Acc_2_Visera_Parabrisas_Exterior", "Espejos_Mod_1_Deportivos_Aero_GT"]:
			var m := modelo.find_child(cname, true, false) as MeshInstance3D
			if m:
				m.material_override = mat_carroceria

	# Plástico negro para piezas offroad / comerciales / accesorios
	if mat_plastico:
		for pname in [
			"Bomper_Del_Mod_2_Offroad_Bullbar", "Bomper_Del_Mod_3_Urbano_Comercial",
			"Bomper_Tras_Mod_2_Carga_Estribo_Remolque", "Bomper_Tras_Mod_3_Offroad_Tactico",
			"Parrilla_Mod_1_Deportiva_GT", "Parrilla_Mod_2_Offroad_Tactica",
			"Espejos_Mod_2_Carga_Remolque_DobleLuna",
			"Parrilla_Techo_Mod_1_Carga_Industrial", "Parrilla_Techo_Mod_2_Offroad_Canasta",
			"Bodykit_Lat_Mod_2_Offroad_RockSliders_Flares", "Bodykit_Lat_Mod_3_Comercial_Paneles_Estribo",
			"Acc_3_Snorkel_Admision_4x4", "Acc_4_Escalera_Trasera_Techo", "Acc_5_Louvers_Paneles_Laterales"
		]:
			var pm := modelo.find_child(pname, true, false) as MeshInstance3D
			if pm:
				pm.material_override = mat_plastico

	# Rines cromados
	if mat_cromo:
		for rname in ["Rim_Front_Left", "Rim_Front_Right", "Rim_Rear_Left", "Rim_Rear_Right"]:
			var rm := coche.find_child(rname, true, false) as MeshInstance3D
			if rm:
				rm.material_override = mat_cromo

	# Ocultar malla fantasma y modificaciones por defecto hasta que CustomizerComponent las active
	for hidden_name in [
		"door_lf_ok_002", "door_lf_ok.002",
		"Bomper_Del_Mod_1_Deportivo_Aero", "Bomper_Del_Mod_2_Offroad_Bullbar", "Bomper_Del_Mod_3_Urbano_Comercial",
		"Bomper_Tras_Mod_1_Deportivo_Difusor", "Bomper_Tras_Mod_2_Carga_Estribo_Remolque", "Bomper_Tras_Mod_3_Offroad_Tactico",
		"Parrilla_Mod_1_Deportiva_GT", "Parrilla_Mod_2_Offroad_Tactica",
		"Espejos_Mod_1_Deportivos_Aero_GT", "Espejos_Mod_2_Carga_Remolque_DobleLuna",
		"Parrilla_Techo_Mod_1_Carga_Industrial", "Parrilla_Techo_Mod_2_Offroad_Canasta",
		"Bodykit_Lat_Mod_1_Widebody_Aero_GT", "Bodykit_Lat_Mod_2_Offroad_RockSliders_Flares", "Bodykit_Lat_Mod_3_Comercial_Paneles_Estribo",
		"Acc_1_Aleron_Trasero_Deportivo_GT", "Acc_2_Visera_Parabrisas_Exterior", "Acc_3_Snorkel_Admision_4x4",
		"Acc_4_Escalera_Trasera_Techo", "Acc_5_Louvers_Paneles_Laterales"
	]:
		var hn := modelo.find_child(hidden_name, true, false) as Node3D
		if hn:
			hn.visible = false


func _configurar_volante(modelo: Node) -> void:
	var volante := modelo.find_child("Volante", true, false) as Node3D
	if not volante:
		return
	var script_vol := load("res://modelos3d/vehiculos/volantes/volante_visual.gd")
	if script_vol and volante.get_script() != script_vol:
		volante.set_script(script_vol)
	volante.set("espacio_eje", 0) # LOCAL
	volante.set("tipo_eje", 3)    # PERSONALIZADO
	volante.set("ejes_de_giro", Vector3(0.0, 0.67301, 0.73963).normalized())


func _transform_relativo_a(nodo: Node3D, ancestro: Node) -> Transform3D:
	var xf := nodo.transform
	var curr := nodo.get_parent()
	while curr and curr != ancestro:
		if curr is Node3D:
			xf = (curr as Node3D).transform * xf
		curr = curr.get_parent()
	return xf


func _crear_pivote_control(modelo: Node, nombre_pivote: String, pos_pivote: Vector3, pares_nombres: Array) -> Node3D:
	var piv := Node3D.new()
	piv.name = nombre_pivote
	piv.position = pos_pivote
	modelo.add_child(piv)
	for par in pares_nombres:
		var nodo := modelo.find_child(par[0], true, false) as Node3D
		if not nodo:
			nodo = modelo.find_child(par[1], true, false) as Node3D
		if nodo and nodo.get_parent() != piv:
			var xf_modelo := _transform_relativo_a(nodo, modelo)
			nodo.get_parent().remove_child(nodo)
			piv.add_child(nodo)
			nodo.transform = Transform3D(Basis.IDENTITY, -pos_pivote) * xf_modelo
	return piv


func _configurar_pedales_y_palanca(modelo: Node) -> void:
	_pivote_freno = _crear_pivote_control(modelo, "Pivote_Pedal_Freno", Vector3(-0.394, 0.740, -2.349), [["cromo_005", "cromo.005"], ["negro_016", "negro.016"]])
	_pivote_acelerador = _crear_pivote_control(modelo, "Pivote_Pedal_Acelerador", Vector3(-0.263, 0.740, -2.349), [["cromo_006", "cromo.006"], ["negro_017", "negro.017"]])
	_pivote_palanca = _crear_pivote_control(modelo, "Pivote_Palanca_Cambios", Vector3(-0.150, 0.600, -1.980), [["cromo_008", "cromo.008"], ["negro_023", "negro.023"]])


func _configurar_sonidos_hiage(coche: Node) -> void:
	var sonidos := coche.get_node_or_null("Motor/Sonidos")
	if not sonidos:
		return
	var base := "res://modelos3d/vehiculos/automoviles/toyota-hiace/sonidos/"
	# No sobreescribir sonido_ralenti ni sonido_aceleracion: usan motor_loop1.mp3 desde hiage.tscn
	var mapa_loops := {
		"sonido_encender": [base + "hiage_encender.ogg", false],
		"sonido_apagar": [base + "hiage_apagar.ogg", false],
		"sonido_bocina": [base + "hiage_bocina.ogg", true],
		"sonido_direccional": [base + "hiage_direccional.ogg", false],
		"sonido_cambio": [base + "hiage_cambio.ogg", false],
	}
	for prop in mapa_loops.keys():
		var path: String = mapa_loops[prop][0]
		var debe_loop: bool = mapa_loops[prop][1]
		if ResourceLoader.exists(path):
			var st := load(path)
			if st:
				if "loop" in st:
					st.set("loop", debe_loop)
				sonidos.set(prop, st)

	_st_puerta_abrir = load(base + "hiage_puerta_abrir.ogg") if ResourceLoader.exists(base + "hiage_puerta_abrir.ogg") else null
	_st_puerta_cerrar = load(base + "hiage_puerta_cerrar.ogg") if ResourceLoader.exists(base + "hiage_puerta_cerrar.ogg") else null
	_st_baul_abrir = load(base + "hiage_baul_abrir.ogg") if ResourceLoader.exists(base + "hiage_baul_abrir.ogg") else null
	_st_baul_cerrar = load(base + "hiage_baul_cerrar.ogg") if ResourceLoader.exists(base + "hiage_baul_cerrar.ogg") else null

	_player_puerta = AudioStreamPlayer3D.new()
	_player_puerta.name = "SonidoPuertaHiage"
	_player_puerta.position = Vector3(-0.95, 1.2, -1.1)
	_player_puerta.unit_size = 8.0
	_player_puerta.volume_db = -2.0
	coche.add_child(_player_puerta)

	_player_baul = AudioStreamPlayer3D.new()
	_player_baul.name = "SonidoBaulHiage"
	_player_baul.position = Vector3(0.0, 1.2, 2.4)
	_player_baul.unit_size = 8.0
	_player_baul.volume_db = -1.0
	coche.add_child(_player_baul)

	_activo_prev = bool(coche.get("activo"))
	_baul_prev = bool(coche.get("_baul_abierto"))


func _actualizar_sonidos_puertas(activo_veh: bool) -> void:
	if activo_veh != _activo_prev:
		_activo_prev = activo_veh
		if is_instance_valid(_player_puerta):
			_player_puerta.stream = _st_puerta_cerrar if activo_veh else _st_puerta_abrir
			if _player_puerta.stream:
				_player_puerta.play()
	if is_instance_valid(_coche_ref):
		var baul_abierto := bool(_coche_ref.get("_baul_abierto"))
		if baul_abierto != _baul_prev:
			_baul_prev = baul_abierto
			if is_instance_valid(_player_baul):
				_player_baul.stream = _st_baul_abrir if baul_abierto else _st_baul_cerrar
				if _player_baul.stream:
					_player_baul.play()


func _configurar_espejos_subviewport(modelo: Node, coche: Node) -> void:
	var mesh_izq := modelo.find_child("espejo_izquierdo_3", true, false) as MeshInstance3D
	var mesh_der := modelo.find_child("Espejo_derecho_3", true, false) as MeshInstance3D
	if mesh_izq:
		var par := _crear_subviewport_espejo("Espejo_Izq", coche, mesh_izq)
		_vp_espejo_izq = par[0] as SubViewport
		_cam_espejo_izq = par[1] as Camera3D
	if mesh_der:
		var par := _crear_subviewport_espejo("Espejo_Der", coche, mesh_der)
		_vp_espejo_der = par[0] as SubViewport
		_cam_espejo_der = par[1] as Camera3D


func _crear_subviewport_espejo(nombre: String, coche: Node, mesh: MeshInstance3D) -> Array:
	var vp := SubViewport.new()
	vp.name = "VP_" + nombre
	vp.size = Vector2i(224, 126)
	vp.msaa_3d = SubViewport.MSAA_DISABLED
	vp.positional_shadow_atlas_size = 0
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	coche.add_child(vp)

	var cam := Camera3D.new()
	cam.name = "Cam_" + nombre
	cam.fov = 50.0
	cam.far = 350.0
	cam.set_cull_mask_value(2, false)
	vp.add_child(cam)

	mesh.set_layer_mask_value(1, false)
	mesh.set_layer_mask_value(2, true)
	var mat := StandardMaterial3D.new()
	mat.resource_name = "caucho_espejo_subviewport_" + nombre
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = vp.get_texture()
	mat.uv1_scale = Vector3(-1.0, 1.0, 1.0)
	mat.uv1_offset = Vector3(1.0, 0.0, 0.0)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.material_override = mat
	return [vp, cam]


var _espejo_tick: float = 0.0

func _actualizar_espejos_subviewport(activo_veh: bool, delta: float = 0.016) -> void:
	var sm := get_node_or_null("/root/SettingsManager")
	var calidad_g: int = int(sm.get("current_calidad")) if sm and "current_calidad" in sm else 1
	if calidad_g <= 1:
		if is_instance_valid(_vp_espejo_izq):
			_vp_espejo_izq.render_target_update_mode = SubViewport.UPDATE_DISABLED
		if is_instance_valid(_vp_espejo_der):
			_vp_espejo_der.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	if not is_instance_valid(_cam_mgr_ref) and is_instance_valid(_coche_ref):
		_cam_mgr_ref = _coche_ref.get_node_or_null("CameraManager")
	var cam_idx: int = int(_cam_mgr_ref.get("indice_actual")) if is_instance_valid(_cam_mgr_ref) and _cam_mgr_ref.get("indice_actual") != null else 0
	var render_activo: bool = activo_veh and cam_idx == 1
	if not render_activo:
		if is_instance_valid(_vp_espejo_izq):
			_vp_espejo_izq.render_target_update_mode = SubViewport.UPDATE_DISABLED
		if is_instance_valid(_vp_espejo_der):
			_vp_espejo_der.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	# Throttle ~12 FPS con UPDATE_ONCE en vez de UPDATE_ALWAYS cada frame
	_espejo_tick += delta
	if _espejo_tick < 0.083:
		return
	_espejo_tick = 0.0
	if _coche_ref is Node3D:
		var xf_veh := (_coche_ref as Node3D).global_transform
		if is_instance_valid(_cam_espejo_izq):
			_cam_espejo_izq.global_transform = xf_veh * _xf_cam_izq
		if is_instance_valid(_cam_espejo_der):
			_cam_espejo_der.global_transform = xf_veh * _xf_cam_der
	if is_instance_valid(_vp_espejo_izq):
		_vp_espejo_izq.render_target_update_mode = SubViewport.UPDATE_ONCE
	if is_instance_valid(_vp_espejo_der):
		_vp_espejo_der.render_target_update_mode = SubViewport.UPDATE_ONCE


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or not _ruedas_montadas:
		return
	var activo_veh: bool = is_instance_valid(_coche_ref) and bool(_coche_ref.get("activo"))
	_actualizar_espejos_subviewport(activo_veh, delta)
	_actualizar_sonidos_puertas(activo_veh)
	var gas: float = 0.0
	var freno: float = 0.0
	var marcha: String = "N"
	if activo_veh and is_instance_valid(InputVehiculo):
		gas = clampf(float(InputVehiculo.gas), 0.0, 1.0)
		freno = clampf(float(InputVehiculo.freno), 0.0, 1.0)
		marcha = str(InputVehiculo.marcha)

	var vel := clampf(delta * 12.0, 0.0, 1.0)
	if is_instance_valid(_pivote_acelerador):
		_pivote_acelerador.rotation.x = lerpf(_pivote_acelerador.rotation.x, deg_to_rad(22.0) * gas, vel)
	if is_instance_valid(_pivote_freno):
		_pivote_freno.rotation.x = lerpf(_pivote_freno.rotation.x, deg_to_rad(20.0) * freno, vel)

	if is_instance_valid(_pivote_palanca):
		var obj_x: float = 0.0
		var obj_z: float = 0.0
		match marcha:
			"R":
				obj_x = deg_to_rad(-9.0)
				obj_z = deg_to_rad(5.0)
			"D":
				obj_x = deg_to_rad(9.0)
				obj_z = deg_to_rad(-3.0)
			_:
				obj_x = 0.0
				obj_z = 0.0
		_pivote_palanca.rotation.x = lerpf(_pivote_palanca.rotation.x, obj_x, vel)
		_pivote_palanca.rotation.z = lerpf(_pivote_palanca.rotation.z, obj_z, vel)
