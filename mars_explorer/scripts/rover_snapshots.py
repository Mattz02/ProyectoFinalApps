"""Validate pinned NASA MMGIS assets offline; --fetch restores exact bytes only."""

import argparse
from collections import Counter
from hashlib import sha256
import json
import math
from pathlib import Path
import urllib.request

ROOT = Path(__file__).resolve().parents[1]
MAX_BYTES = 12 * 1024 * 1024
CODES = {"perseverance": "M20", "curiosity": "MSL"}
KINDS = {"traverse", "waypoints"}


class _NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *args, **kwargs):
        return None


def _download(url):
    request = urllib.request.Request(url, headers={"Accept-Encoding": "identity"})
    with urllib.request.build_opener(_NoRedirect).open(request, timeout=20) as response:
        if response.status != 200 or response.headers.get_content_type() not in {
            "application/json", "application/geo+json",
        }:
            raise ValueError(f"Expected a JSON HTTP 200 for {url}")
        return response.read(MAX_BYTES + 1)


def _position(point):
    if (
        len(point) not in (2, 3)
        or any(type(number) not in (int, float) or not math.isfinite(number) for number in point)
        or not -180 <= point[0] < 180
        or not -90 <= point[1] <= 90
    ):
        raise ValueError("Invalid Mars coordinate")


def _verify(entry, data):
    digest = sha256(data).hexdigest()
    if len(data) > MAX_BYTES or len(data) != entry["bytes"] or digest != entry["sha256"]:
        raise ValueError(
            f"{entry['rover']}/{entry['kind']} does not match the pinned snapshot "
            f"at {entry['url']}: expected {entry['bytes']} bytes and SHA-256 "
            f"{entry['sha256']}, received {len(data)} bytes and SHA-256 {digest}. "
            "Do not update the manifest automatically; obtain the pinned copy "
            "or review a new snapshot before retrying."
        )
    root = json.loads(data)
    features = root["features"]
    if root["type"] != "FeatureCollection" or len(features) != entry["featureCount"]:
        raise ValueError("Wrong feature collection or count")
    types = Counter()
    segment_count = 0
    ids = set()
    for feature in features:
        if feature["type"] != "Feature":
            raise ValueError("Invalid feature")
        geometry = feature["geometry"]
        kind, positions = geometry["type"], geometry["coordinates"]
        types[kind] += 1
        if entry["kind"] == "waypoints":
            if kind != "Point":
                raise ValueError("Waypoint is not a point")
            _position(positions)
            props = feature["properties"]
            source_id = props["RMC"]
            if not isinstance(source_id, str) or not source_id or source_id in ids:
                raise ValueError("Missing or duplicate source waypoint ID")
            ids.add(source_id)
            if positions[:2] != [props["lon"], props["lat"]]:
                raise ValueError("Geometry axis order disagrees with waypoint fields")
        else:
            if kind not in {"LineString", "MultiLineString"}:
                raise ValueError("Traverse is not a line")
            segments = [positions] if kind == "LineString" else positions
            if not segments or any(len(segment) < 2 for segment in segments):
                raise ValueError("Empty traverse segment")
            segment_count += len(segments)
            for segment in segments:
                for point in segment:
                    _position(point)
    if types != entry["geometry"] or segment_count != entry.get("segmentCount", 0):
        raise ValueError("Geometry histogram or independent segment count differs")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--fetch", action="store_true", help="Restore only if all pinned hashes match")
    args = parser.parse_args()
    manifest = json.loads((ROOT / "assets/manifest.json").read_bytes())
    entries = manifest["datasets"]
    pairs = {(entry["rover"], entry["kind"]) for entry in entries}
    if (
        manifest["schemaVersion"] != 1
        or manifest["longitudeConvention"] != "east [-180,180)"
        or len(entries) != 4
        or pairs != {(rover, kind) for rover in CODES for kind in KINDS}
    ):
        raise ValueError("Unexpected snapshot manifest")
    ready = []
    for entry in entries:
        rover, kind = entry["rover"], entry["kind"]
        code = CODES[rover]
        name = f"{code}_{kind}.json"
        path = f"assets/data/{rover}/{name}"
        url = f"https://mars.nasa.gov/mmgis-maps/{code}/Layers/json/{name}"
        if entry["path"] != path or entry["url"] != url:
            raise ValueError(f"Unexpected source for {rover}/{kind}")
        target = ROOT / path
        if args.fetch:
            data = _download(url)
        else:
            with target.open("rb") as stream:
                data = stream.read(MAX_BYTES + 1)
        _verify(entry, data)
        ready.append((target, data))
        print(f"{rover}/{kind}: {entry['featureCount']} features, {len(data)} bytes, SHA-256 OK")
    if args.fetch:
        # Never replace pinned snapshots with a newer version from the live URLs.
        for path, _ in ready:
            for candidate in (path, *path.parents):
                if candidate == ROOT:
                    break
                if candidate.is_symlink():
                    raise ValueError(f"Refusing symlink in restore path: {candidate}")
        for path, data in ready:
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(data)


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, KeyError, TypeError) as error:
        raise SystemExit(f"NASA snapshot validation failed: {error}") from None
