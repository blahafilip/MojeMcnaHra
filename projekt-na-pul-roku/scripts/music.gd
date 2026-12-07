extends AudioStreamPlayer


func _ready() -> void:
	play_track(stream as AudioStreamWAV)


func play_track(track: AudioStreamWAV) -> void:
	track.loop_begin = 0
	track.loop_end = roundi(track.get_length() * track.mix_rate)
	track.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream = track
	play()
