class_name WebSocketPeer
extends RefCounted

const STATE_CONNECTING := 0
const STATE_OPEN := 1
const STATE_CLOSING := 2
const STATE_CLOSED := 3

func connect_to_url(_url: String, _tls = null) -> int:
	return ERR_UNAVAILABLE

func poll() -> void:
	pass

func close(_code: int = 1000, _reason: String = "") -> void:
	pass

func get_ready_state() -> int:
	return STATE_CLOSED

func get_available_packet_count() -> int:
	return 0

func get_packet() -> PackedByteArray:
	return PackedByteArray()

func send_text(_message: String) -> int:
	return ERR_UNAVAILABLE

func send(_data: PackedByteArray, _write_mode: int = 0) -> int:
	return ERR_UNAVAILABLE
