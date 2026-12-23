extends Node
class_name DronGrabadorVideo

# ══════════════════════════════════════════════════════════════════════════════
# DronGrabadorVideo.gd — Grabación en tiempo real y Exportador AVI (MJPEG)
# 100% GDScript puro: graba secuencias de frames en user://dron_media/ y
# exporta archivos .avi (MJPEG) estándar reproducibles en Windows, Android, VLC.
# ══════════════════════════════════════════════════════════════════════════════

const MEDIA_DIR := "user://dron_media"
const VIDEOS_DIR := "user://dron_media/videos"
const FOTOS_DIR := "user://dron_media/fotos"
const MAX_FRAMES := 3600 # ~2 minutos a 30fps / ~2.5 min a 24fps

signal grabacion_iniciada(video_id: String)
signal grabacion_detenida(video_info: Dictionary)
signal foto_guardada(foto_info: Dictionary)
signal progreso_exportacion(porcentaje: float)

var esta_grabando: bool = false
var _video_id: String = ""
var _video_folder: String = ""
var _frames_folder: String = ""
var _fps: int = 24
var _target_width: int = 1280
var _target_height: int = 720
var _frame_count: int = 0
var _capture_accum: float = 0.0
var _start_msec: int = 0
var _meta_extra: Dictionary = {}
var _pending_tasks: Array[int] = []
var _thumb_saved: bool = false

func _ready() -> void:
	_asegurar_directorios()

static func _asegurar_directorios() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MEDIA_DIR))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(VIDEOS_DIR))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FOTOS_DIR))

func iniciar_grabacion(fps: int = 24, width: int = 1280, height: int = 720, meta_extra: Dictionary = {}) -> String:
	if esta_grabando:
		return _video_id
	_asegurar_directorios()

	var dt = Time.get_datetime_dict_from_system()
	_video_id = "VID_%04d%02d%02d_%02d%02d%02d" % [
		dt.get("year", 2026), dt.get("month", 1), dt.get("day", 1),
		dt.get("hour", 0), dt.get("minute", 0), dt.get("second", 0)
	]
	_video_folder = VIDEOS_DIR + "/" + _video_id
	_frames_folder = _video_folder + "/frames"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_frames_folder))

	_fps = clampi(fps, 12, 60)
	_target_width = width
	_target_height = height
	_frame_count = 0
	_capture_accum = 0.0
	_start_msec = Time.get_ticks_msec()
	_meta_extra = meta_extra.duplicate()
	_pending_tasks.clear()
	_thumb_saved = false
	esta_grabando = true

	emit_signal("grabacion_iniciada", _video_id)
	return _video_id

func procesar_frame(delta: float, viewport: Viewport) -> void:
	if not esta_grabando or not is_instance_valid(viewport):
		return
	if _frame_count >= MAX_FRAMES:
		detener_grabacion()
		return

	_capture_accum += delta
	var interval := 1.0 / float(_fps)
	if _capture_accum < interval:
		return
	_capture_accum = fmod(_capture_accum, interval)

	var tex := viewport.get_texture()
	if not tex:
		return
	var img := tex.get_image()
	if not img or img.is_empty():
		return

	_frame_count += 1
	var frame_idx := _frame_count
	var frame_path := ProjectSettings.globalize_path(_frames_folder + "/f_%05d.jpg" % frame_idx)
	var save_thumb := (not _thumb_saved) or (frame_idx == 15)
	if frame_idx == 15:
		_thumb_saved = true
	var thumb_path := ProjectSettings.globalize_path(_video_folder + "/thumb.jpg")
	var tw := _target_width
	var th := _target_height

	var task_id := WorkerThreadPool.add_task(func() -> void:
		if img.get_width() != tw or img.get_height() != th:
			img.resize(tw, th, Image.INTERPOLATE_CUBIC)
		img.save_jpg(frame_path, 0.93)
		if save_thumb:
			var thumb := img.duplicate() as Image
			thumb.resize(480, 270, Image.INTERPOLATE_BILINEAR)
			thumb.save_jpg(thumb_path, 0.85)
	)
	_pending_tasks.append(task_id)

	# Limpiar tareas ya completadas para no acumular IDs
	if _pending_tasks.size() > 16:
		var remaining: Array[int] = []
		for tid in _pending_tasks:
			if not WorkerThreadPool.is_task_completed(tid):
				remaining.append(tid)
			else:
				WorkerThreadPool.wait_for_task_completion(tid)
		_pending_tasks = remaining

func detener_grabacion() -> Dictionary:
	if not esta_grabando:
		return {}
	esta_grabando = false

	for tid in _pending_tasks:
		WorkerThreadPool.wait_for_task_completion(tid)
	_pending_tasks.clear()

	var duration_sec := maxf(0.1, float(Time.get_ticks_msec() - _start_msec) / 1000.0)
	var dt = Time.get_datetime_dict_from_system()
	var fecha_str := "%02d/%02d/%04d %02d:%02d" % [
		dt.get("day", 1), dt.get("month", 1), dt.get("year", 2026),
		dt.get("hour", 0), dt.get("minute", 0)
	]

	var meta := {
		"id": _video_id,
		"title": "Dron %s" % _video_id.replace("VID_", ""),
		"date": fecha_str,
		"fps": _fps,
		"width": _target_width,
		"height": _target_height,
		"frame_count": _frame_count,
		"duration_sec": snappedf(duration_sec, 0.1),
		"mode": _meta_extra.get("mode", "LIBRE"),
		"filter": _meta_extra.get("filter", "NATURAL"),
	}

	var f := FileAccess.open(_video_folder + "/meta.json", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(meta, "\t"))
		f.close()

	emit_signal("grabacion_detenida", meta)
	return meta

func capturar_foto(viewport: Viewport, meta_extra: Dictionary = {}) -> Dictionary:
	if not is_instance_valid(viewport):
		return {}
	_asegurar_directorios()

	var tex := viewport.get_texture()
	if not tex:
		return {}
	var img := tex.get_image()
	if not img or img.is_empty():
		return {}
	if img.get_format() != Image.FORMAT_RGB8 and img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)

	var dt = Time.get_datetime_dict_from_system()
	var foto_id := "IMG_%04d%02d%02d_%02d%02d%02d" % [
		dt.get("year", 2026), dt.get("month", 1), dt.get("day", 1),
		dt.get("hour", 0), dt.get("minute", 0), dt.get("second", 0)
	]
	var png_path := FOTOS_DIR + "/" + foto_id + ".png"
	img.save_png(ProjectSettings.globalize_path(png_path))

	var meta := {
		"id": foto_id,
		"path": png_path,
		"width": img.get_width(),
		"height": img.get_height(),
		"date": "%02d/%02d/%04d %02d:%02d" % [
			dt.get("day", 1), dt.get("month", 1), dt.get("year", 2026),
			dt.get("hour", 0), dt.get("minute", 0)
		],
		"mode": meta_extra.get("mode", "LIBRE"),
		"filter": meta_extra.get("filter", "NATURAL"),
	}
	var mf := FileAccess.open(FOTOS_DIR + "/" + foto_id + ".json", FileAccess.WRITE)
	if mf:
		mf.store_string(JSON.stringify(meta, "\t"))
		mf.close()

	emit_signal("foto_guardada", meta)
	return meta

# ══════════════════════════════════════════════════════════════════════════════
# LISTADO Y GESTIÓN DE MEDIA
# ══════════════════════════════════════════════════════════════════════════════

static func listar_videos() -> Array[Dictionary]:
	_asegurar_directorios()
	var res: Array[Dictionary] = []
	var d := DirAccess.open(VIDEOS_DIR)
	if not d:
		return res
	d.list_dir_begin()
	var entry := d.get_next()
	while entry != "":
		if d.current_is_dir() and not entry.begins_with("."):
			var meta_path := VIDEOS_DIR + "/" + entry + "/meta.json"
			if FileAccess.file_exists(meta_path):
				var f := FileAccess.open(meta_path, FileAccess.READ)
				if f:
					var parsed = JSON.parse_string(f.get_as_text())
					f.close()
					if parsed is Dictionary:
						parsed["folder"] = VIDEOS_DIR + "/" + entry
						parsed["thumb"] = VIDEOS_DIR + "/" + entry + "/thumb.jpg"
						res.append(parsed)
		entry = d.get_next()
	d.list_dir_end()
	res.sort_custom(func(a, b): return str(a.get("id", "")) > str(b.get("id", "")))
	return res

static func listar_fotos() -> Array[Dictionary]:
	_asegurar_directorios()
	var res: Array[Dictionary] = []
	var d := DirAccess.open(FOTOS_DIR)
	if not d:
		return res
	d.list_dir_begin()
	var entry := d.get_next()
	while entry != "":
		if not d.current_is_dir() and entry.ends_with(".png"):
			var id_base := entry.get_basename()
			var meta := {
				"id": id_base,
				"path": FOTOS_DIR + "/" + entry,
				"date": "",
				"filter": "NATURAL",
			}
			var json_path := FOTOS_DIR + "/" + id_base + ".json"
			if FileAccess.file_exists(json_path):
				var f := FileAccess.open(json_path, FileAccess.READ)
				if f:
					var parsed = JSON.parse_string(f.get_as_text())
					f.close()
					if parsed is Dictionary:
						meta = parsed
			res.append(meta)
		entry = d.get_next()
	d.list_dir_end()
	res.sort_custom(func(a, b): return str(a.get("id", "")) > str(b.get("id", "")))
	return res

static func eliminar_video(video_id: String) -> void:
	var folder := VIDEOS_DIR + "/" + video_id
	var frames := folder + "/frames"
	var fd := DirAccess.open(frames)
	if fd:
		fd.list_dir_begin()
		var n := fd.get_next()
		while n != "":
			if not fd.current_is_dir():
				fd.remove(n)
			n = fd.get_next()
		fd.list_dir_end()
	var vd := DirAccess.open(folder)
	if vd:
		vd.list_dir_begin()
		var n := vd.get_next()
		while n != "":
			vd.remove(n)
			n = vd.get_next()
		vd.list_dir_end()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(folder))

static func eliminar_foto(foto_id: String) -> void:
	var png_p := ProjectSettings.globalize_path(FOTOS_DIR + "/" + foto_id + ".png")
	var json_p := ProjectSettings.globalize_path(FOTOS_DIR + "/" + foto_id + ".json")
	if FileAccess.file_exists(png_p):
		DirAccess.remove_absolute(png_p)
	if FileAccess.file_exists(json_p):
		DirAccess.remove_absolute(json_p)

# ══════════════════════════════════════════════════════════════════════════════
# EXPORTADOR / DESCARGA AVI (MJPEG) PURO EN GDSCRIPT
# ══════════════════════════════════════════════════════════════════════════════

static func obtener_carpeta_descargas(es_foto: bool = false) -> String:
	var base := ""
	if OS.get_name() == "iOS":
		base = OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	elif es_foto:
		base = OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	else:
		base = OS.get_system_dir(OS.SYSTEM_DIR_MOVIES)
	if base.is_empty():
		base = OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS)
	if base.is_empty():
		base = OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	if base.is_empty():
		base = OS.get_system_dir(OS.SYSTEM_DIR_DESKTOP)
	if base.is_empty():
		base = ProjectSettings.globalize_path("user://")
	var dest := base.path_join("NuestraTierra_Dron")
	DirAccess.make_dir_recursive_absolute(dest)
	return dest

static func _exportar_a_galeria_android(src_abs_path: String, display_name: String, mime_type: String, is_video: bool) -> Dictionary:
	if OS.get_name() != "Android":
		return {"ok": false, "fallback": true}
	var godot_app = JavaClassWrapper.wrap("com.godot.game.GodotApp")
	if godot_app == null:
		return {"ok": false, "fallback": true}
	var res_str := str(godot_app.saveMediaToGallery(src_abs_path, display_name, mime_type, is_video))
	if res_str.begins_with("OK:"):
		var saved_path := res_str.substr(3)
		var folder_label := ("Movies" if is_video else "Pictures") + "/NuestraTierra_Dron"
		return {"ok": true, "path": saved_path, "dir": folder_label, "gallery": true}
	if res_str.begins_with("ERR_PERM:"):
		OS.request_permission("android.permission.WRITE_EXTERNAL_STORAGE")
		return {"ok": false, "error": "Concede el permiso de almacenamiento e intenta de nuevo"}
	return {"ok": false, "error": res_str.trim_prefix("ERR:")}

static func exportar_foto_a_dispositivo(foto_info: Dictionary) -> Dictionary:
	var src := ProjectSettings.globalize_path(str(foto_info.get("path", "")))
	if not FileAccess.file_exists(src):
		return {"ok": false, "error": "Archivo de foto no encontrado"}
	var bytes := FileAccess.get_file_as_bytes(src)
	var file_name := str(foto_info.get("id", "DronFoto")) + ".png"
	var size_kb := int(bytes.size() / 1024)

	if OS.get_name() == "Android":
		var android_res := _exportar_a_galeria_android(src, file_name, "image/png", false)
		if not android_res.get("fallback", false):
			if android_res.get("ok", false):
				android_res["size_kb"] = size_kb
			return android_res

	var dest_dir := obtener_carpeta_descargas(true)
	var dest_path := dest_dir.path_join(file_name)
	var out := FileAccess.open(dest_path, FileAccess.WRITE)
	if not out:
		return {"ok": false, "error": "No se pudo escribir en: " + dest_path}
	out.store_buffer(bytes)
	out.close()
	return {"ok": true, "path": dest_path, "dir": dest_dir, "size_kb": size_kb}

static func exportar_video_avi(video_info: Dictionary, progress_cb: Callable = Callable()) -> Dictionary:
	var video_id := str(video_info.get("id", ""))
	var folder := VIDEOS_DIR + "/" + video_id
	var frames_dir := folder + "/frames"
	var frame_count := int(video_info.get("frame_count", 0))
	var fps := maxi(1, int(video_info.get("fps", 24)))
	var width := maxi(64, int(video_info.get("width", 1280)))
	var height := maxi(64, int(video_info.get("height", 720)))

	# Recolectar rutas de frames existentes ordenadas
	var frame_files: Array[String] = []
	for i in range(1, frame_count + 50):
		var fp := frames_dir + "/f_%05d.jpg" % i
		if FileAccess.file_exists(fp):
			frame_files.append(fp)
		elif i > frame_count:
			break

	if frame_files.is_empty():
		return {"ok": false, "error": "No hay fotogramas para exportar"}

	var total := frame_files.size()
	var file_name := "NuestraTierra_" + video_id + ".avi"
	var use_android_gallery := (OS.get_name() == "Android")
	var dest_dir := ""
	var dest_path := ""
	if use_android_gallery:
		dest_path = ProjectSettings.globalize_path(folder + "/_export_tmp.avi")
	else:
		dest_dir = obtener_carpeta_descargas(false)
		dest_path = dest_dir.path_join(file_name)
	var out := FileAccess.open(dest_path, FileAccess.WRITE)
	if not out:
		return {"ok": false, "error": "Sin permiso de escritura en: " + (dest_dir if not dest_dir.is_empty() else dest_path)}

	# Calcular tamaños de frames primero para cabecera precisa
	var max_frame_bytes := 0
	var movi_data_size := 4 # "movi"
	var frame_sizes: PackedInt32Array = PackedInt32Array()
	frame_sizes.resize(total)
	for i in range(total):
		var f := FileAccess.open(frame_files[i], FileAccess.READ)
		var sz := f.get_length() if f else 0
		if f: f.close()
		frame_sizes[i] = sz
		if sz > max_frame_bytes:
			max_frame_bytes = sz
		var padded := sz + (sz % 2)
		movi_data_size += 8 + padded

	var idx1_size := total * 16
	# Tamaños fijos de cabecera RIFF AVI
	# strl = 4 ("strl") + 8+56 ("strh") + 8+40 ("strf") = 116
	var strl_size := 4 + 64 + 48
	# hdrl = 4 ("hdrl") + 8+56 ("avih") + 8+strl_size = 192
	var hdrl_size := 4 + 64 + 8 + strl_size
	var riff_size := 4 + (8 + hdrl_size) + (8 + movi_data_size) + (8 + idx1_size)

	out.big_endian = false
	# RIFF header
	out.store_buffer("RIFF".to_ascii_buffer())
	out.store_32(riff_size)
	out.store_buffer("AVI ".to_ascii_buffer())

	# LIST hdrl
	out.store_buffer("LIST".to_ascii_buffer())
	out.store_32(hdrl_size)
	out.store_buffer("hdrl".to_ascii_buffer())

	# avih (56 bytes)
	out.store_buffer("avih".to_ascii_buffer())
	out.store_32(56)
	out.store_32(int(1000000.0 / float(fps))) # dwMicroSecPerFrame
	out.store_32(max_frame_bytes * fps)        # dwMaxBytesPerSec
	out.store_32(0)                            # dwPaddingGranularity
	out.store_32(0x10)                         # dwFlags (AVIF_HASINDEX)
	out.store_32(total)                        # dwTotalFrames
	out.store_32(0)                            # dwInitialFrames
	out.store_32(1)                            # dwStreams
	out.store_32(max_frame_bytes)              # dwSuggestedBufferSize
	out.store_32(width)                        # dwWidth
	out.store_32(height)                       # dwHeight
	for _r in range(4):
		out.store_32(0)

	# LIST strl
	out.store_buffer("LIST".to_ascii_buffer())
	out.store_32(strl_size)
	out.store_buffer("strl".to_ascii_buffer())

	# strh (56 bytes)
	out.store_buffer("strh".to_ascii_buffer())
	out.store_32(56)
	out.store_buffer("vids".to_ascii_buffer())
	out.store_buffer("MJPG".to_ascii_buffer())
	out.store_32(0)          # dwFlags
	out.store_16(0)          # wPriority
	out.store_16(0)          # wLanguage
	out.store_32(0)          # dwInitialFrames
	out.store_32(1)          # dwScale
	out.store_32(fps)        # dwRate
	out.store_32(0)          # dwStart
	out.store_32(total)      # dwLength
	out.store_32(max_frame_bytes)
	out.store_32(0xFFFFFFFF) # dwQuality
	out.store_32(0)          # dwSampleSize
	out.store_16(0)          # rcFrame.left
	out.store_16(0)          # rcFrame.top
	out.store_16(width)      # rcFrame.right
	out.store_16(height)     # rcFrame.bottom

	# strf BITMAPINFOHEADER (40 bytes)
	out.store_buffer("strf".to_ascii_buffer())
	out.store_32(40)
	out.store_32(40)                # biSize
	out.store_32(width)             # biWidth
	out.store_32(height)            # biHeight
	out.store_16(1)                 # biPlanes
	out.store_16(24)                # biBitCount
	out.store_buffer("MJPG".to_ascii_buffer()) # biCompression
	out.store_32(width * height * 3)# biSizeImage
	out.store_32(0)
	out.store_32(0)
	out.store_32(0)
	out.store_32(0)

	# LIST movi
	out.store_buffer("LIST".to_ascii_buffer())
	out.store_32(movi_data_size)
	out.store_buffer("movi".to_ascii_buffer())

	var offsets: PackedInt32Array = PackedInt32Array()
	offsets.resize(total)
	var cur_offset := 4 # relativo al inicio de "movi" data
	var dc_tag := "00dc".to_ascii_buffer()

	for i in range(total):
		var jpg_bytes := FileAccess.get_file_as_bytes(frame_files[i])
		var sz := jpg_bytes.size()
		offsets[i] = cur_offset
		out.store_buffer(dc_tag)
		out.store_32(sz)
		out.store_buffer(jpg_bytes)
		if sz % 2 == 1:
			out.store_8(0)
			cur_offset += 8 + sz + 1
		else:
			cur_offset += 8 + sz
		if progress_cb.is_valid() and (i % 10 == 0 or i == total - 1):
			progress_cb.call(float(i + 1) / float(total))

	# idx1
	out.store_buffer("idx1".to_ascii_buffer())
	out.store_32(idx1_size)
	for i in range(total):
		out.store_buffer(dc_tag)
		out.store_32(0x10) # AVIIF_KEYFRAME
		out.store_32(offsets[i])
		out.store_32(frame_sizes[i])

	var file_size := out.get_position()
	out.close()

	if use_android_gallery:
		var android_res := _exportar_a_galeria_android(dest_path, file_name, "video/x-msvideo", true)
		if not android_res.get("fallback", false):
			if FileAccess.file_exists(dest_path):
				DirAccess.remove_absolute(dest_path)
			if android_res.get("ok", false):
				android_res["size_kb"] = int(file_size / 1024)
				android_res["frames"] = total
			return android_res
		# Fallback si no existe el puente Java
		dest_dir = obtener_carpeta_descargas(false)
		var fallback_path := dest_dir.path_join(file_name)
		var err := DirAccess.copy_absolute(dest_path, fallback_path)
		if FileAccess.file_exists(dest_path):
			DirAccess.remove_absolute(dest_path)
		if err != OK:
			return {"ok": false, "error": "Sin permiso de escritura en: " + dest_dir}
		dest_path = fallback_path

	return {
		"ok": true,
		"path": dest_path,
		"dir": dest_dir,
		"size_kb": int(file_size / 1024),
		"frames": total,
	}
