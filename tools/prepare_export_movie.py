"""Run from project root with blender --background --factory-startup --python-exit-code 1 --python tools/prepare_export_movie.py."""
from hashlib import sha256
from pathlib import Path

import bpy


root = Path.cwd()
master = root / "docs/animation/tower-of-arcana-opening.mp4"
original = root / "dialog/vn/opening.ogv"
# This cut follows the current authored 131 s movie, including the full replay.
if (sha256(master.read_bytes()).hexdigest() != "926412de39b17300572f4c835f288368d23d614816a02a418fb57a1da9ff2a0b"
        or sha256(original.read_bytes()).hexdigest() != "3b03190106f2e1b90d31048472ae05a1b65b0285e6e8380a4ed3171e53769e38"):
    raise ValueError("Opening changed. Review the edit and timing before preparing another copy.")

cache = root / "exported"
cache.mkdir(exist_ok=True)
(cache / ".gdignore").touch()
scene = bpy.context.scene
render = scene.render
render.resolution_x, render.resolution_y = 896, 504
render.resolution_percentage = 100
render.fps, render.fps_base = 24, 1
scene.frame_start, scene.frame_end = 1, 3144
scene.view_settings.view_transform = "Standard"
scene.view_settings.look = "None"
seq = scene.sequence_editor_create()
video = seq.strips.new_movie("Opening", str(master), 1, 1)
video.transform.scale_x = render.resolution_x / video.elements[0].orig_width
video.transform.scale_y = render.resolution_y / video.elements[0].orig_height
seq.strips.new_sound("SFX", str(master), 2, 1)
render.use_sequencer = True
render.image_settings.media_type = "VIDEO"
codec = render.ffmpeg
codec.format, codec.codec = "OGG", "THEORA"
codec.constant_rate_factor = "NONE"
codec.video_bitrate, codec.gopsize = 560, 48
codec.maxrate, codec.buffersize = 1400, 4096
codec.audio_codec, codec.audio_bitrate = "VORBIS", 96
codec.audio_mixrate, codec.audio_channels = 48000, "STEREO"
temporary = cache / "opening.partial.ogv"
render.filepath, render.use_file_extension = str(temporary), False
if "FINISHED" not in bpy.ops.render.render(animation=True):
    raise RuntimeError("Opening encode failed")
temporary.replace(cache / "opening.ogv")
(cache / "opening.sha256").write_text(sha256((cache / "opening.ogv").read_bytes()).hexdigest())
