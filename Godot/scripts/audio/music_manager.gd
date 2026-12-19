## Port del AudioChannel "MusicChannel" de la rama Rig-tests (antes SimpleAudioManager).
## Al cambiar de canción hace fade out de la actual y fade in de la nueva (fadeTime 0.5 s).
## Loop simple, sin "reverb tail" (se deja el mecanismo por si se quiere volver a usar).
## Unity admite pitch negativo (audio al revés); aquí se emula con una versión invertida del clip.
extends Node

const SONGS := {
	"MainTheme": {"clips": ["res://assets/audio/music/rainy_day_intensity_1.ogg"], "reverb_tail": 0.0},
	"MoriTheme": {"clips": ["res://assets/audio/music/thoughtful_sunday_intensity_1.ogg"], "reverb_tail": 0.0},
	"MenuTheme": {"clips": ["res://assets/audio/music/club_dizzy_intensity_1.ogg"], "reverb_tail": 0.0},
	"CarNoise": {"clips": ["res://assets/audio/sfx/car_noise.ogg"], "reverb_tail": 0.0},
}
const REVERSED_DIR := "res://assets/audio/music/reversed/"

@export var loop_current_song := true
@export var max_volume := 1.0
@export var default_song_blend_duration := 0.5
@export var default_intensity_blend_duration := 1.0

var _pool: Array[AudioStreamPlayer] = []
var _current: AudioStreamPlayer
var _current_song := ""
var _current_intensity := 0
var _loop_at := -1.0  # posición (s) en la que arranca la siguiente vuelta
var _pitch := 1.0
var _paused := false
var _fades: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func _process(_delta: float) -> void:
	if _current == null or _paused or _loop_at < 0.0:
		return
	if _current.get_playback_position() >= _loop_at:
		_loop_at = -1.0
		if loop_current_song:
			# La pista anterior sigue sonando hasta su final (reverb tail).
			_play(_current_song, _current_intensity, 0.0, -1.0, 0.01)

# --- API pública (equivale a SimpleAudioManagerHandler) ---------------------

func play_song(song_name: String) -> void:
	_play(song_name, _current_intensity, 0.0, default_song_blend_duration, default_song_blend_duration)

func set_intensity(intensity: int) -> void:
	if _current == null or not SONGS.has(_current_song):
		return
	var clips: Array = SONGS[_current_song].clips
	if clips.size() > maxi(intensity, 0):
		_play(_current_song, maxi(intensity, 0), _current.get_playback_position(), default_intensity_blend_duration, default_intensity_blend_duration)

func stop_song(fade_out_duration: float = 0.0) -> void:
	if _current == null:
		return
	_fade(_current, _current.volume_linear, 0.0, fade_out_duration)

func pause(value: bool) -> void:
	_paused = value
	if _current:
		_current.stream_paused = value

## Pitch < 0 => reproduce la versión invertida del clip (como Unity con pitch negativo).
func set_pitch(pitch: float) -> void:
	_pitch = pitch
	if _current == null:
		return
	var want_reversed := pitch < 0.0
	var is_reversed: bool = _current.get_meta("reversed", false)
	if want_reversed != is_reversed:
		var normal: AudioStream = _current.get_meta("normal_stream")
		var reversed: AudioStream = _current.get_meta("reversed_stream", null)
		if reversed != null:
			var pos := _current.get_playback_position()
			var length := _current.stream.get_length()
			_current.stream = reversed if want_reversed else normal
			_current.set_meta("reversed", want_reversed)
			_current.play(clampf(length - pos, 0.0, length))
			_loop_at = -1.0 if want_reversed else _compute_loop_at(0.0)
	_current.pitch_scale = maxf(absf(pitch), 0.01)

# --- Internos ---------------------------------------------------------------

func _compute_loop_at(start_time: float) -> float:
	var tail: float = SONGS[_current_song].reverb_tail
	if tail <= 0.0:
		return -1.0  # loop simple: se relanza en _on_source_finished
	var length := _current.stream.get_length()
	return maxf(length - tail, start_time + 0.05)

func _play(song_name: String, intensity: int, start_time: float, blend_out: float, blend_in: float) -> void:
	if not SONGS.has(song_name):
		push_warning("Canción desconocida: %s" % song_name)
		return
	var clips: Array = SONGS[song_name].clips
	intensity = clampi(intensity, 0, clips.size() - 1)
	if _current != null:
		var end_volume := _current.volume_linear if blend_out < 0.0 else 0.0
		var fade_time: float = SONGS[_current_song].reverb_tail if blend_out < 0.0 else blend_out
		_fade(_current, _current.volume_linear, end_volume, fade_time)
	var next := _next_source()
	_current = next
	_current_song = song_name
	_current_intensity = intensity
	var path: String = clips[intensity]
	var normal: AudioStream = load(path)
	var rev_path := REVERSED_DIR + path.get_file()
	next.set_meta("normal_stream", normal)
	next.set_meta("reversed_stream", load(rev_path) if ResourceLoader.exists(rev_path) else null)
	next.set_meta("reversed", false)
	next.stream = normal
	next.name = song_name
	next.pitch_scale = 1.0
	next.stream_paused = false
	next.volume_linear = 0.0
	next.play(start_time)
	_loop_at = _compute_loop_at(start_time)
	_fade(next, 0.0, max_volume, blend_in)
	if _pitch != 1.0:
		set_pitch(_pitch)

func _next_source() -> AudioStreamPlayer:
	for p in _pool:
		if not p.playing and p != _current:
			return p
	var p := AudioStreamPlayer.new()
	p.bus = "Master"
	p.finished.connect(_on_source_finished.bind(p))
	add_child(p)
	_pool.append(p)
	return p

func _fade(source: AudioStreamPlayer, from: float, to: float, duration: float) -> void:
	if _fades.has(source) and is_instance_valid(_fades[source]):
		(_fades[source] as Tween).kill()
	duration = maxf(duration, 0.0)
	var t := create_tween()
	t.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_fades[source] = t
	source.volume_linear = from
	if duration > 0.0:
		t.tween_property(source, "volume_linear", to, duration).set_trans(Tween.TRANS_SINE)
	else:
		t.tween_property(source, "volume_linear", to, 0.0)
	t.tween_callback(func() -> void:
		if source.volume_linear <= 0.0001 or is_equal_approx(from, to):
			if source == _current:
				for s in _pool:
					s.stop()
				_current = null
				_loop_at = -1.0
			source.stop())

func _on_source_finished(source: AudioStreamPlayer) -> void:
	if source == _current and loop_current_song and not _paused and not _current.get_meta("reversed", false):
		source.play()
