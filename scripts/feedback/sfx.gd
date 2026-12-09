class_name Sfx
extends Node
## Simple procedural sound effects (no audio files). Sounds are synthesised
## once at startup into AudioStreamWAV buffers.
## iOS Safari only allows audio after the first touch; Godot's web runtime
## resumes its AudioContext on the first input event, so the first tap unlocks it.
## Note: on iPhone/iPad the hardware silent switch / silent mode mutes web audio.

@export var enabled: bool = true
@export_range(-40.0, 6.0, 0.5) var volume_db: float = -6.0
@export_range(8000, 48000, 1) var mix_rate: int = 22050
## Pitch range of the hit sound: soft hits play at the low end, hard hits at the high end.
@export_range(0.5, 2.0, 0.01) var hit_pitch_min: float = 0.9
@export_range(0.5, 3.0, 0.01) var hit_pitch_max: float = 1.5

var _streams: Dictionary = {}  # name -> AudioStreamWAV
var _players: Dictionary = {}  # name -> AudioStreamPlayer


func _ready() -> void:
	_add("hit", _tone([[660.0, 0.06]], 0.55, true))
	_add("wall", _tone([[330.0, 0.045]], 0.4, true))
	_add("score", _tone([[523.0, 0.09], [784.0, 0.16]], 0.5, false))
	_add("win", _tone([[523.0, 0.11], [659.0, 0.11], [784.0, 0.11], [1047.0, 0.32]], 0.5, false))
	_add("tap", _tone([[880.0, 0.03]], 0.3, true))


func play_hit(strength: float) -> void:
	_play("hit", lerpf(hit_pitch_min, hit_pitch_max, clampf(strength, 0.0, 1.0)))


func play_wall(_strength: float) -> void:
	_play("wall", 1.0)


func play_score() -> void:
	_play("score", 1.0)


func play_win() -> void:
	_play("win", 1.0)


func play_tap() -> void:
	_play("tap", 1.0)


func _play(sound: String, pitch: float) -> void:
	if not enabled or not _players.has(sound):
		return
	var player: AudioStreamPlayer = _players[sound]
	player.pitch_scale = pitch
	player.play()


func _add(sound: String, stream: AudioStreamWAV) -> void:
	var player := AudioStreamPlayer.new()
	player.name = "Sfx_" + sound
	player.stream = stream
	player.volume_db = volume_db
	player.max_polyphony = 4
	add_child(player)
	_players[sound] = player
	_streams[sound] = stream


## Builds a 16-bit mono buffer from a list of [frequency_hz, seconds] notes.
## `square` = square wave (punchy "blip"), otherwise a soft triangle-ish tone.
func _tone(notes: Array, amplitude: float, square: bool) -> AudioStreamWAV:
	var data := PackedByteArray()
	for note: Array in notes:
		var freq: float = note[0]
		var frames: int = int(float(note[1]) * mix_rate)
		for i: int in frames:
			var t: float = float(i) / mix_rate
			var phase: float = fmod(t * freq, 1.0)
			var wave: float = (1.0 if phase < 0.5 else -1.0) if square else (4.0 * absf(phase - 0.5) - 1.0)
			var attack: float = minf(float(i) / (0.004 * mix_rate), 1.0)
			var decay: float = 1.0 - float(i) / frames
			var sample: int = int(clampf(wave * amplitude * attack * decay * decay, -1.0, 1.0) * 32767.0)
			data.append(sample & 0xFF)
			data.append((sample >> 8) & 0xFF)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = mix_rate
	stream.stereo = false
	stream.data = data
	return stream
