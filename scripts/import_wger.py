#!/usr/bin/env python3
"""Create a rights-preserving review candidate file from wger's public API.

Candidates are never publishable directly: an administrator must review and
normalize every record into catalogue.v1.json before the Firestore seed command
will accept it.
"""
from __future__ import annotations

import argparse
import html
import json
import re
import sys
import time
from html.parser import HTMLParser
from pathlib import Path
from urllib.error import HTTPError, URLError
from urllib.parse import urlencode
from urllib.request import Request, urlopen

API = "https://wger.de/api/v2/exerciseinfo/"


class TextExtractor(HTMLParser):
    def __init__(self) -> None:
        super().__init__()
        self.lines: list[str] = []
        self.current: list[str] = []

    def handle_data(self, data: str) -> None:
        text = " ".join(data.split())
        if text:
            self.current.append(text)

    def handle_endtag(self, tag: str) -> None:
        if tag in {"p", "li", "br", "div"}:
            self._flush()

    def _flush(self) -> None:
        text = " ".join(self.current).strip()
        if text and (not self.lines or text != self.lines[-1]):
            self.lines.append(text)
        self.current.clear()


def clean_description(value: str) -> list[str]:
    parser = TextExtractor()
    parser.feed(value or "")
    parser._flush()
    return [html.unescape(re.sub(r"\s+", " ", line)).strip() for line in parser.lines if len(line.strip()) > 2]


def get_json(url: str) -> dict:
    request = Request(url, headers={"Accept": "application/json", "User-Agent": "FitForgeAI-CatalogueImporter/1.0"})
    with urlopen(request, timeout=30) as response:
        return json.loads(response.read().decode("utf-8"))


def label(value: object) -> str:
    return str(value.get("name", "")).strip() if isinstance(value, dict) else ""


def fetch_candidates(limit: int, language: int) -> tuple[list[dict], list[dict]]:
    next_url = API + "?" + urlencode({"limit": min(limit, 100), "language": language})
    raw_records: list[dict] = []
    failures: list[dict] = []
    while next_url and len(raw_records) < limit:
        try:
            page = get_json(next_url)
        except (HTTPError, URLError, TimeoutError, json.JSONDecodeError) as error:
            raise RuntimeError(f"Could not read wger exercise records: {error}") from error
        for item in page.get("results", []):
            exercise = item.get("exercise", {})
            source_id = str(item.get("id") or exercise.get("id") or "")
            name = str(item.get("name") or exercise.get("name") or "").strip()
            muscles = [label(muscle) for muscle in item.get("muscles", []) if label(muscle)]
            equipment = [label(piece) for piece in item.get("equipment", []) if label(piece)]
            license_title = str(item.get("license_title") or "").strip()
            license_url = str(item.get("license_object_url") or "").strip()
            attribution = str(item.get("license_author") or "").strip()
            description = clean_description(str(item.get("description") or ""))
            if not source_id or not name or not muscles or not description or not license_title or not license_url:
                failures.append({"sourceId": source_id or None, "name": name or None, "reason": "missing identity, muscle, instructions, or individual license metadata"})
                continue
            raw_records.append({
                "candidateId": f"wger-{source_id}",
                "name": name,
                "aliases": [],
                "primaryMuscleCandidate": muscles[0],
                "secondaryMuscleCandidates": muscles[1:],
                "equipmentCandidates": equipment,
                "instructionsCandidate": description,
                "commonMistakes": [],
                "tips": [],
                "cautions": [],
                "alternatives": [],
                "difficulty": "REVIEW_REQUIRED",
                "movementPattern": "REVIEW_REQUIRED",
                "trackingType": "REVIEW_REQUIRED",
                "unilateral": None,
                "qualityReviewed": False,
                "source": f"https://wger.de/en/exercise/{source_id}",
                "license": license_title,
                "licenseUrl": license_url,
                "attribution": attribution,
                "authorHistory": item.get("author_history", []),
                "mediaExcluded": True,
            })
        next_url = page.get("next")
        if next_url:
            time.sleep(0.15)
    return raw_records, failures


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--limit", type=int, default=500)
    parser.add_argument("--language", type=int, default=2, help="wger language ID (2 is English on the public instance)")
    parser.add_argument("--output", type=Path, default=Path("assets/exercises/wger_candidates.v1.json"))
    args = parser.parse_args()
    if args.limit < 1 or args.limit > 2000:
        parser.error("--limit must be between 1 and 2000")
    try:
        candidates, rejected = fetch_candidates(args.limit, args.language)
    except RuntimeError as error:
        print(error, file=sys.stderr)
        return 2
    output = {
        "schemaVersion": 1,
        "source": "wger public exercise API",
        "sourceUrl": API,
        "notice": "Review candidates only. These records are not app catalogue entries; manually verify licenses and normalize all required fields.",
        "candidateCount": len(candidates),
        "rejectedCount": len(rejected),
        "candidates": candidates,
        "rejected": rejected,
    }
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(output, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"Wrote {len(candidates)} review candidates and {len(rejected)} rejected records to {args.output}.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
