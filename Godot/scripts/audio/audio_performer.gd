## Port de AudioPerformer + AudioHandler + AudioPlayer (Resources/SoundPlayers).
## Cada "sound player" tiene un AudioStreamPlayer propio; los one-shots usan polifonía.
extends Node

enum AudioType { SFX, MUSIC }

const PLAYERS := {
	"Beep": {"clips": ["res://assets/audio/sfx/text_beep.wav"], "volume": 0.5, "pitch": Vector2(1.0, 1.05), "loop": true, "simultaneous": 15},
	"CarNoise": {"clips": ["res://assets/audio/sfx/car_noise.ogg"], "volume": 1.0, "pitch": Vector2(1, 1), "loop": true, "simultaneous": 3},
	"MainTheme": {"clips": ["res://assets/audio/music/rainy_day_intensity_1.ogg"], "volume": 1.0, "pitch": Vector2(1, 1), "loop": true, "simultaneous": 3},
	"MenuTheme": {"clips": ["res://assets/audio/music/club_dizzy_intensity_1.ogg"], "volume": 1.0, "pitch": Vector2(1, 1), "loop": true, "simultaneous": 3},
	"MoriTheme": {"clips": ["res://assets/audio/music/thoughtful_sunday_intensity_1.ogg"], "volume": 1.0, "pitch": Vector2(1, 1), "loop": true, "simultaneous": 3},
	"noise": {"clips": ["res://assets/audio/sfx/noise.wav"], "volume": 1.0, "pitch": Vector2(1, 1), "loop": false, "simultaneous": 3},
	"impact": {"clips": ["res://assets/audio/sfx/impact_anvil.wav"], "volume": 1.0, "pitch": Vector2(1, 1), "loop": false, "simultaneous": 3},
	"paper": {"clips": ["res://assets/audio/sfx/paper.wav"], "volume": 1.0, "pitch": Vector2(1, 1), "loop": false, "simultaneous": 3},
	"windRiser": {"clips": ["res://assets/audio/sfx/riser_wind.wav"], "volume": 1.0, "pitch": Vector2(1, 1), "loop": false, "simultaneous": 3},
}

class SoundPlayer:
	var name: String
	var clips: Array[AudioStream] = []
	var local_volume: float = 1.0
	var pitch_range: Vector2 = Vector2.ONE
	var loop: bool = false
	var audio_type: int = 0
	var play_index: int = 0
	var pitch_center: float = 1.0
	var source: AudioStreamPlayer
	var one_shot: AudioStreamPlayer
	var tween: Tween

	func next_clip() -> AudioStream:
		if clips.is_empty():
			return null
		var clip := clips[play_index if play_index < clips.size() else 0]
		play_index = (play_index + 1) % clips.size()
		return clip

var _players: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for player_name in PLAYERS:
		var cfg: Dictionary = PLAYERS[player_name]
		var sp := SoundPlayer.new()
		sp.name = player_name
		for path in cfg.clips:
			sp.clips.append(load(path))
		sp.local_volume = cfg.volume
		sp.pitch_range = cfg.pitch
		sp.loop = cfg.loop
		sp.source = AudioStreamPlayer.new()
		sp.source.name = player_name
		sp.source.volume_db = linear_to_db(sp.local_volume)
		sp.source.finished.connect(_on_finished.bind(sp))
		add_child(sp.source)
		sp.one_shot = AudioStreamPlayer.new()
		sp.one_shot.name = player_name + "_OneShot"
		sp.one_shot.max_polyphony = cfg.simultaneous
		sp.one_shot.volume_db = linear_to_db(sp.local_volume)
		add_child(sp.one_shot)
		_players[player_name] = sp

func _player(player_name: String) -> SoundPlayer:
	var sp: SoundPlayer = _players.get(player_name)
	if sp == null:
		push_warning("SoundPlayer desconocido: %s" % player_name)
	return sp

func _on_finished(sp: SoundPlayer) -> void:
	if sp.loop and sp.source.stream != null and sp.source.has_meta("looping"):
		sp.source.play()

## AudioPlayer.Play(): one-shot con pitch aleatorio.
func play(player_name: String) -> void:
	var sp := _player(player_name)
	if sp == null:
		return
	# AudioPlayer.SetPitchCenter (rama Rig-tests): pitch = centro + aleatorio(rango) - 1
	sp.one_shot.pitch_scale = maxf(sp.pitch_center + randf_range(sp.pitch_range.x, sp.pitch_range.y) - 1.0, 0.01)
	sp.one_shot.stream = sp.next_clip()
	sp.one_shot.play()

## AudioPlayer.PlayMusic(): reproducción continua (con loop si el player lo tiene).
func play_music(player_name: String) -> void:
	var sp := _player(player_name)
	if sp == null:
		return
	var clip := sp.next_clip()
	if clip != null and sp.source.stream != clip:
		sp.source.stream = clip
	if sp.loop:
		sp.source.set_meta("looping", true)
	sp.source.play()

func stop(player_name: String) -> void:
	var sp := _player(player_name)
	if sp == null:
		return
	if sp.tween:
		sp.tween.kill()
	sp.source.remove_meta("looping")
	sp.source.stop()
	sp.one_shot.stop()

func stop_all() -> void:
	for player_name in _players:
		stop(player_name)

func set_pitch(player_name: String, pitch: float) -> void:
	var sp := _player(player_name)
	if sp:
		sp.source.pitch_scale = maxf(absf(pitch), 0.01)

## AudioPlayer.SetPitchCenter: desplaza el pitch de los one-shots (<pitch:Beep/1.2>).
func set_pitch_center(player_name: String, center: float) -> void:
	var sp := _player(player_name)
	if sp:
		sp.pitch_center = center

func set_volume(player_name: String, volume: float) -> void:
	var sp := _player(player_name)
	if sp:
		sp.source.volume_db = linear_to_db(maxf(volume * sp.local_volume, 0.0001))

func set_type_volume(type: AudioType, volume: float) -> void:
	for player_name in _players:
		if _players[player_name].audio_type == type:
			set_volume(player_name, volume)

func fade_in(player_name: String, time: float) -> void:
	var sp := _player(player_name)
	if sp == null:
		return
	if sp.tween:
		sp.tween.kill()
	sp.source.volume_db = -80.0
	play_music(player_name)
	sp.tween = create_tween()
	sp.tween.tween_property(sp.source, "volume_db", linear_to_db(sp.local_volume), time)

func fade_out(player_name: String, time: float) -> void:
	var sp := _player(player_name)
	if sp == null:
		return
	if sp.tween:
		sp.tween.kill()
	sp.tween = create_tween()
	sp.tween.tween_property(sp.source, "volume_db", -80.0, time)
	sp.tween.tween_callback(func() -> void:
		stop(player_name)
		sp.source.volume_db = linear_to_db(sp.local_volume))
