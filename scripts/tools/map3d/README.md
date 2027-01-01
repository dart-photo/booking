# 3D buildings of Hà Nội and TP.HCM

The base map (OpenFreeMap) knows the height of few buildings in Vietnam and draws the rest 5 m high. These scripts make
map tiles for the inner parts of both cities with a height for every building, the mapped trees, and 14 famous places
modelled by hand. The app draws them on the scene maps when it is built with `--dart-define=MAP_3D_URL=<folder>`; without
it, or when the folder does not answer, the base map stays as it was.

```bash
uv venv build/map3d/venv && uv pip install --python build/map3d/venv/bin/python -r scripts/tools/map3d/requirements.txt
cd scripts/tools/map3d && P=../../../build/map3d/venv/bin/python
$P -m unittest test_map3d       # no download
$P fetch.py                     # about 250 MB into build/map3d; keeps what is already there
$P build.py                     # about a minute; --only hn:6504/3606 builds one block again
$P serve.py                     # http://127.0.0.1:8794/preview.html?at=10.7798,106.6990&z=17&b=-40
$P publish.py --url https://<media domain>/map3d            # checks; add --upload to send
```

On the Android emulator the local server is `MAP_3D_URL=http://10.0.2.2:8794` (debug builds only).

## What is in a tile

Zoom 14 and 15, layer `building` (`h` top, `b` bottom, `c` own colour, `r` roof slab) and, at 15, layer `tree` (`t` trunk),
all in metres. A height comes from OpenStreetMap, else from the number of floors, else from Google (not above 95 m, where
its data ends), else it is 4 m. Every building lies in the tile of its centre, uncut.

They are plain `z/x/y` files and not one PMTiles archive because MapLibre Native neither caches PMTiles nor downloads them
for offline use.

## A new release of the data

Change `OVERTURE` in `config.py`, delete `build/map3d/<city>/*.parquet`, then fetch, build, look at the preview and publish.
Tiles get the release in their address, so phones never mix two releases. Look at the landmarks too: they are placed by
hand in `landmarks.py`.

## Bucket

`publish.py` reads `DARTNOW_R2_ENDPOINT`, `DARTNOW_R2_BUCKET`, `DARTNOW_R2_ACCESS_KEY_ID` and `DARTNOW_R2_SECRET_ACCESS_KEY`
from the environment. The bucket must answer in public under `--url`. Tiles are kept for a year, `index.json` for five minutes
and it is sent last. A tile that does not exist must be a plain 404: a download for offline
use asks both cities for every place. To switch the 3D buildings off for every phone, delete `index.json`.

## Licences

- Buildings, building parts and trees: Overture Maps, partly OpenStreetMap, under the ODbL.
- Heights: Google Open Buildings 2.5D Temporal, CC BY 4.0, from Copernicus Sentinel data 2016–2023.

The app names all of them in the map credits. The ODbL also asks that the changed data, or the way to make it, is
available to everybody: these scripts are in a public repository and the tiles are public. Do not add private data to them.
