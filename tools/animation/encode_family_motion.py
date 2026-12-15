"""Encode the 49 rendered Blender poses as a seamless 6-second ping-pong loop."""
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

frames = Path(sys.argv[1])
output = Path(sys.argv[2]).resolve()
output.parent.mkdir(parents=True, exist_ok=True)
indices = list(range(1, 50)) + list(range(48, 1, -1))
with tempfile.TemporaryDirectory() as temp:
    for n, i in enumerate(indices, 1):
        shutil.copyfile(frames / f'{i:04d}.png', Path(temp) / f'{n:04d}.png')
    subprocess.run([
        'ffmpeg', '-y', '-framerate', '16', '-i', str(Path(temp) / '%04d.png'),
        '-c:v', 'libx264', '-preset', 'medium', '-crf', '20',
        '-pix_fmt', 'yuv420p', '-movflags', '+faststart', str(output)
    ], check=True)
