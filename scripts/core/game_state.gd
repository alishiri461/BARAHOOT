extends Node
## Session state. Persistent profile data belongs in save services.
var session_id: String = ""
var is_paused: bool = false
func begin_session() -> void:
	session_id = str(Time.get_unix_time_from_system())
	is_paused = false
