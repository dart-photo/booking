#!/usr/bin/env python3
"""Serves build/map3d/out and preview.html on this computer: http://127.0.0.1:8794/preview.html

The tiles are stored compressed, so they need the same header here as in the bucket.
"""
import functools
import http.server
import pathlib

ROOT = pathlib.Path(__file__).resolve().parents[3]


class Handler(http.server.SimpleHTTPRequestHandler):
    def translate_path(self, path):
        path = path.split('?')[0]
        if path == '/preview.html':
            return str(pathlib.Path(__file__).with_name('preview.html'))
        if path == '/offline-style.json':
            return str(ROOT / 'build/map3d/offline-style.json')
        if path == '/style.json':
            return str(ROOT / 'app_flutter/assets/map/style.json')
        return super().translate_path(path)

    def send_response(self, code, message=None):
        self.found = code == 200
        super().send_response(code, message)

    def end_headers(self):
        # Not on a 404: a phone would stop a download over a page it cannot unpack.
        if self.found and self.path.endswith('.pbf'):
            self.send_header('Content-Encoding', 'gzip')
        self.send_header('Access-Control-Allow-Origin', '*')
        self.send_header('Cache-Control', 'no-cache')
        super().end_headers()

    def log_message(self, *a):
        pass


if __name__ == '__main__':
    http.server.ThreadingHTTPServer(('127.0.0.1', 8794), functools.partial(Handler, directory=ROOT / 'build/map3d/out')).serve_forever()
