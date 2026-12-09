"""Streams the Mac screen and system audio to the TV's old browser as HLS.

The TV browser (QtWebKit 2.x on an MStar MIPS chip) plays HLS with H.264 video
and MP2 audio through its hardware decoder; MSE does not render on it.

Video: ffmpeg avfoundation. Its native screen timestamps start with a bogus
gap, which makes HLS/MP4 muxers duplicate frames forever, so video uses
wallclock timestamps reset to zero.

Audio: sox reads the BlackHole loopback device. ffmpeg's avfoundation audio
input drops buffers and produces audible clicks; sox does not. Audio keeps a
sample-count clock (N/SR) so no resampling or padding is applied.

The Mac screen is about 16:10 and the TV is 16:9. TV_GORUNTU picks the fit:
kirp (default) keeps the centre 16:9 band, which is exactly the picture of a
fullscreen 16:9 video; sigdir shows the whole screen with side bars; ger
stretches the whole screen to fill the TV.

Only one capture may run at a time: concurrent avfoundation screen captures
stall each other, so every viewer shares this single HLS output.
"""
import http.server
import os
import shutil
import signal
import subprocess
import sys
import threading
import time
import urllib.parse

ROOT = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(ROOT, 'hls')
PORT = 8000

# Homebrew lives in /opt/homebrew on Apple Silicon and /usr/local on Intel Macs.
os.environ['PATH'] = '/opt/homebrew/bin:/usr/local/bin:' + os.environ.get('PATH', '')
SOX_BIN = shutil.which('sox') or 'sox'
FFMPEG_BIN = shutil.which('ffmpeg') or 'ffmpeg'

FIT = {
    'kirp': 'crop=iw:trunc(iw*9/32)*2:0:trunc((ih-iw*9/16)/4)*2,scale=1280:720',
    'sigdir': 'scale=1280:720:force_original_aspect_ratio=decrease,pad=1280:720:(ow-iw)/2:(oh-ih)/2',
    'ger': 'scale=1280:720',
}
FIT_FILTER = FIT.get(os.environ.get('TV_GORUNTU', 'kirp'), FIT['kirp'])

SOX = [SOX_BIN, '-q', '-t', 'coreaudio', 'BlackHole 2ch',
       '-t', 'raw', '-r', '48000', '-c', '2', '-b', '16', '-e', 'signed-integer', '-']

FFMPEG = [FFMPEG_BIN, '-nostdin', '-hide_banner', '-loglevel', 'error',
          '-thread_queue_size', '1024', '-use_wallclock_as_timestamps', '1',
          '-f', 'avfoundation', '-capture_cursor', '1', '-framerate', '30', '-i', 'Capture screen 0:none',
          '-thread_queue_size', '4096', '-f', 's16le', '-ar', '48000', '-ac', '2', '-i', 'pipe:0',
          '-map', '0:v', '-map', '1:a',
          # Mac screen is 16:10; stretched to fill the 16:9 TV instead of pillarboxing.
          '-vf', 'setpts=PTS-STARTPTS,' + FIT_FILTER + ',setsar=1,format=yuv420p',
          '-af', 'asetpts=N/SR/TB',
          '-r', '30', '-c:v', 'libx264', '-preset', 'veryfast', '-tune', 'zerolatency',
          '-profile:v', 'main', '-level', '3.1',
          '-b:v', '3M', '-maxrate', '4M', '-bufsize', '2M',
          '-g', '60', '-keyint_min', '60', '-sc_threshold', '0',
          '-c:a', 'mp2', '-b:a', '192k', '-ar', '48000', '-ac', '2',
          '-f', 'hls', '-hls_time', '2', '-hls_list_size', '5',
          '-hls_flags', 'delete_segments+omit_endlist',
          os.path.join(OUT, 'live.m3u8')]

children = []
stopping = False


def clear_output():
    os.makedirs(OUT, exist_ok=True)
    for name in os.listdir(OUT):
        os.remove(os.path.join(OUT, name))


def capture_loop():
    while not stopping:
        sox = subprocess.Popen(SOX, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
        ff = subprocess.Popen(FFMPEG, stdin=sox.stdout, stderr=subprocess.DEVNULL)
        sox.stdout.close()
        children[:] = [sox, ff]
        ff.wait()
        sox.kill()
        if not stopping:
            log('capture exited (%s), restarting' % ff.returncode)
            time.sleep(1)


def shutdown(*_):
    global stopping
    stopping = True
    for p in children:
        try:
            p.kill()
        except OSError:
            pass
    sys.exit(0)


def log(msg):
    print(time.strftime('%H:%M:%S'), msg, flush=True)


class Handler(http.server.BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass

    def send_bytes(self, data, ctype):
        self.send_response(200)
        self.send_header('Content-Type', ctype)
        self.send_header('Cache-Control', 'no-cache')
        self.send_header('Content-Length', str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def do_GET(self):
        path = self.path.split('?')[0]
        if self.path.startswith('/r?'):
            report = dict(urllib.parse.parse_qsl(self.path[3:]))
            report.pop('n', None)
            log('%s %s' % (self.client_address[0], report))
            self.send_response(204)
            self.end_headers()
            return
        if path in ('/', '/index.html'):
            with open(os.path.join(ROOT, 'screen.html'), 'rb') as f:
                self.send_bytes(f.read(), 'text/html')
            return
        if path.startswith('/hls/'):
            name = os.path.basename(path)
            try:
                with open(os.path.join(OUT, name), 'rb') as f:
                    data = f.read()
            except OSError:
                self.send_response(404)
                self.end_headers()
                return
            ctype = 'application/vnd.apple.mpegurl' if name.endswith('.m3u8') else 'video/mp2t'
            self.send_bytes(data, ctype)
            return
        self.send_response(404)
        self.end_headers()


if __name__ == '__main__':
    signal.signal(signal.SIGTERM, shutdown)
    signal.signal(signal.SIGINT, shutdown)
    clear_output()
    threading.Thread(target=capture_loop, daemon=True).start()
    log('serving on port %d' % PORT)
    http.server.ThreadingHTTPServer(('0.0.0.0', PORT), Handler).serve_forever()
