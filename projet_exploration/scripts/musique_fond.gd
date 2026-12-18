extends AudioStreamPlayer


func _ready() -> void:
	var musique := stream as AudioStreamMP3
	if musique == null:
		push_error("La musique de fond doit être au format MP3.")
		return
	musique.loop = true
	play()
