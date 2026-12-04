@tool
extends EditorPlugin

var _exporter: EditorExportPlugin = null


func _enter_tree() -> void:
	_exporter = _VersionExporter.new()
	add_export_plugin(_exporter)


func _exit_tree() -> void:
	if _exporter:
		remove_export_plugin(_exporter)
		_exporter = null


class _VersionExporter extends EditorExportPlugin:
	func _get_name() -> String:
		return "VersionExportSync"

	func _export_begin(features: PackedStringArray, _is_debug: bool, _path: String, _flags: int) -> void:
		var version := _leer_version_preset(features)
		if not version.is_empty():
			add_file("res://version_export.txt", version.to_utf8_buffer(), false)

	func _leer_version_preset(features: PackedStringArray) -> String:
		var cfg := ConfigFile.new()
		if cfg.load("res://export_presets.cfg") != OK:
			return str(ProjectSettings.get_setting("application/config/version", ""))

		var plataforma_obj := ""
		if features.has("android"):
			plataforma_obj = "Android"
		elif features.has("ios"):
			plataforma_obj = "iOS"
		elif features.has("windows"):
			plataforma_obj = "Windows Desktop"
		elif features.has("macos"):
			plataforma_obj = "macOS"

		var fallback_version := ""
		for sec in cfg.get_sections():
			if sec.ends_with(".options"):
				continue
			var plat := str(cfg.get_value(sec, "platform", ""))
			var opt_sec := sec + ".options"
			if not cfg.has_section(opt_sec):
				continue
			var v := _extraer_version_opciones(cfg, opt_sec)
			if not v.is_empty() and fallback_version.is_empty():
				fallback_version = v
			if not plataforma_obj.is_empty() and plat == plataforma_obj and not v.is_empty():
				return v

		if not fallback_version.is_empty():
			return fallback_version
		return str(ProjectSettings.get_setting("application/config/version", ""))

	func _extraer_version_opciones(cfg: ConfigFile, opt_sec: String) -> String:
		for clave in ["version/name", "application/short_version", "application/file_version", "application/product_version"]:
			var val := str(cfg.get_value(opt_sec, clave, "")).strip_edges()
			if not val.is_empty():
				return val
		return ""
