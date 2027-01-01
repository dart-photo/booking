"""The cities, the sources and the folders of the 3D map data."""
import pathlib

ROOT = pathlib.Path(__file__).resolve().parents[3]
WORK = ROOT / 'build/map3d'  # /build is not in git

# west, south, east, north. Inside a box the app draws this data and hides the base map's buildings.
CITIES = {
    'hn': (105.70, 20.93, 105.95, 21.12),
    'hcm': (106.55, 10.68, 106.87, 10.90),
}
EPSG = 32648  # UTM zone of both cities, in metres
BLOCK_Z = 13  # a city is worked on in blocks of this zoom
TILE_Z = (14, 15)

OVERTURE = 's3://overturemaps-us-west-2/release/2026-12-16.0'
GOOGLE = 'https://storage.googleapis.com/open-buildings-temporal-data/v1/manifests/31_EPSG_32648_2023_06_30.json'
GOOGLE_RES_M = 2.0
# Google's own cut between "building" and "no building".
GOOGLE_PRESENCE = .34

CREDIT = '© OpenStreetMap contributors, Overture Maps Foundation, Google Open Buildings 2.5D Temporal (CC BY 4.0)'
