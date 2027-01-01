#!/usr/bin/env python3
"""Puts build/map3d/out into the public bucket, the files the app reads first at the very end.

    python publish.py --url https://media.example.com/map3d            only checks and counts
    python publish.py --url https://media.example.com/map3d --upload

--url is where the folder will be reachable; builds of the app get the same address as MAP_3D_URL. The account comes
from DARTNOW_R2_ENDPOINT, DARTNOW_R2_BUCKET, DARTNOW_R2_ACCESS_KEY_ID and DARTNOW_R2_SECRET_ACCESS_KEY.
"""
import argparse
import json
import os
import sys
import urllib.parse
import urllib.request
from concurrent.futures import ThreadPoolExecutor

from config import WORK

OUT = WORK / 'out'
LIBERTY = 'https://tiles.openfreemap.org/styles/liberty'
FOREVER, SHORT = 'public, max-age=31536000, immutable', 'public, max-age=300'
NAMES = [f'DARTNOW_R2_{k}' for k in ('ENDPOINT', 'BUCKET', 'ACCESS_KEY_ID', 'SECRET_ACCESS_KEY')]


def offline_style(liberty, index, url):
    """What an offline region downloads: the base map's sources, icons and fonts, and our tiles."""
    style = dict(liberty, sources=dict(liberty['sources']))
    for c in index['cities']:
        style['sources'][f"b3d-{c['id']}"] = dict(type='vector', tiles=[f"{url}/{c['tiles']}"], bounds=c['bounds'],
                                                  minzoom=index['minzoom'], maxzoom=index['maxzoom'])
    return style


def plan(url, index, style):
    """[(key, bytes or path, headers)], tiles first."""
    prefix = urllib.parse.urlparse(url).path.strip('/')

    def key(name):
        return f'{prefix}/{name}' if prefix else name
    release = {c['tiles'].split('/')[0] for c in index['cities']}
    tiles = [(key(str(p.relative_to(OUT))), p, dict(ContentType='application/x-protobuf', ContentEncoding='gzip', CacheControl=FOREVER))
             for r in sorted(release) for p in sorted((OUT / r).rglob('*.pbf'))]
    first = dict(ContentType='application/json; charset=utf-8', CacheControl=SHORT)
    return tiles, [(key('offline-style.json'), json.dumps(style, ensure_ascii=False, separators=(',', ':')).encode(), first),
                   (key('index.json'), json.dumps(index, ensure_ascii=False).encode(), first)]


def main():
    a = argparse.ArgumentParser()
    a.add_argument('--url', required=True)
    a.add_argument('--upload', action='store_true')
    a = a.parse_args()
    url = a.url.rstrip('/')
    index = json.loads((OUT / 'index.json').read_text())
    with urllib.request.urlopen(urllib.request.Request(LIBERTY, headers={'User-Agent': 'map3d'}), timeout=30) as r:
        liberty = json.load(r)
    tiles, last = plan(url, index, offline_style(liberty, index, url))
    if not tiles:
        sys.exit('no tiles: run build.py first')
    print(f'{len(tiles)} tiles, {sum(p.stat().st_size for _, p, _ in tiles) / 1e6:.0f} MB, first {tiles[0][0]}')
    missing = [n for n in NAMES if not os.environ.get(n)]
    if missing:
        print('not set: ' + ', '.join(missing))
    if not a.upload:
        return
    if missing:
        sys.exit(1)
    import boto3
    from botocore.config import Config
    endpoint, bucket, key_id, secret = (os.environ[n] for n in NAMES)
    s3 = boto3.client('s3', endpoint_url=endpoint, aws_access_key_id=key_id, aws_secret_access_key=secret, region_name='auto',
                      config=Config(max_pool_connections=16, retries=dict(max_attempts=5)))

    def put(item):
        key, body, headers = item
        s3.put_object(Bucket=bucket, Key=key, Body=body if isinstance(body, bytes) else body.read_bytes(), **headers)
    with ThreadPoolExecutor(16) as ex:
        list(ex.map(put, tiles))
    # A phone that reads the index finds every tile it names.
    for item in last:
        put(item)
    print('uploaded')


if __name__ == '__main__':
    main()
