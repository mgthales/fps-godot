extends Node

const SAMPLE_RATE := 22050
var _sounds: Dictionary = {}

func _ready() -> void:
    randomize()

func play_sound(sound_name: String, world_position: Variant = null, volume_db: float = 0.0) -> void:
    if not _sounds.has(sound_name):
        _sounds[sound_name] = _build_sound(sound_name)
    var stream: AudioStreamWAV = _sounds[sound_name]
    if stream == null:
        return

    if world_position is Vector3:
        var player := AudioStreamPlayer3D.new()
        player.stream = stream
        player.volume_db = volume_db
        player.unit_size = 8.0
        player.max_distance = 55.0
        player.global_position = world_position
        add_child(player)
        player.finished.connect(player.queue_free)
        player.play()
    else:
        var player := AudioStreamPlayer.new()
        player.stream = stream
        player.volume_db = volume_db
        add_child(player)
        player.finished.connect(player.queue_free)
        player.play()

func _build_sound(sound_name: String) -> AudioStreamWAV:
    var duration := 0.22
    match sound_name:
        "gunshot", "enemy_fire":
            duration = 0.32
        "reload":
            duration = 0.72
        "hit":
            duration = 0.16
        "footstep":
            duration = 0.12
        "jump":
            duration = 0.24
        "death":
            duration = 0.55
        "empty":
            duration = 0.09

    var frames := int(SAMPLE_RATE * duration)
    var data := PackedByteArray()
    data.resize(frames * 2)
    var phase := 0.0
    var phase_2 := 0.0

    for i in range(frames):
        var t := float(i) / SAMPLE_RATE
        var sample := 0.0
        var noise := randf_range(-1.0, 1.0)

        match sound_name:
            "gunshot", "enemy_fire":
                var envelope := exp(-t * 15.0)
                var low := sin(TAU * 72.0 * t) * exp(-t * 19.0)
                var crack := noise * exp(-t * 38.0)
                sample = (crack * 0.72 + low * 0.62) * envelope
            "reload":
                var click_a := exp(-pow((t - 0.12) / 0.025, 2.0))
                var click_b := exp(-pow((t - 0.43) / 0.035, 2.0))
                sample = noise * (click_a * 0.38 + click_b * 0.5)
                sample += sin(TAU * 920.0 * t) * (click_a + click_b) * 0.22
            "hit":
                var envelope := exp(-t * 24.0)
                sample = noise * envelope * 0.45 + sin(TAU * 180.0 * t) * envelope * 0.45
            "footstep":
                var envelope := exp(-t * 31.0)
                sample = (noise * 0.22 + sin(TAU * 58.0 * t) * 0.72) * envelope
            "jump":
                var envelope := sin(PI * minf(t / duration, 1.0))
                sample = (noise * 0.28 + sin(TAU * (180.0 - 90.0 * t / duration) * t) * 0.35) * envelope
            "death":
                var frequency := lerpf(150.0, 48.0, t / duration)
                sample = sin(TAU * frequency * t) * (1.0 - t / duration) * 0.55
                sample += noise * exp(-t * 8.0) * 0.12
            "empty":
                var envelope := exp(-t * 48.0)
                sample = (sin(TAU * 1250.0 * t) * 0.35 + noise * 0.12) * envelope
            _:
                sample = 0.0

        sample = clampf(sample, -0.95, 0.95)
        data.encode_s16(i * 2, int(sample * 32767.0))

    var stream := AudioStreamWAV.new()
    stream.format = AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate = SAMPLE_RATE
    stream.stereo = false
    stream.data = data
    return stream
