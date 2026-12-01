#!/usr/bin/env python3
"""Builds website/videos.js from content/videos.txt.

Lines in content/videos.txt (page and topic can be 'auto', see classify()):

    https://youtu.be/XXXXXXXXXXX | healing | triggers        one video
    playlist: https://youtube.com/playlist?list=PL... | auto | auto

Single videos are checked through YouTube's oEmbed endpoint (no key needed).
Playlists use the YouTube Data API, which needs a free key in the
YOUTUBE_API_KEY environment variable (a GitHub secret when run by the Action).
Every title, creator and thumbnail comes from YouTube itself: nothing is typed
or guessed by hand. Only the topic is chosen by the rules below (or by you).

Run locally:   python tools/build_catalog.py
"""
import json
import os
import re
import sys
import urllib.error
import urllib.parse
import urllib.request
from collections import Counter
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "content" / "videos.txt"
OUTPUT = ROOT / "website" / "videos.js"
API_BASE = "https://www.googleapis.com/youtube/v3"

PAGES = {"discovery", "healing"}
TOPICS = {
    "understanding", "triggers", "body", "inner_child", "relationships",
    "family", "narcissistic_abuse", "addiction", "rebuilding",
}

ID_PATTERNS = [
    r"youtu\.be/([\w-]{11})",
    r"[?&]v=([\w-]{11})",
    r"/(?:live|shorts|embed|v)/([\w-]{11})",
]

# 'auto' mode: each video is filed by keywords in ITS OWN title (then its
# playlist's title). First matching rule wins. Anything unmatched goes to
# "understanding". These are plain keyword matches, not generated text, and
# you can override any playlist by giving it an explicit page/topic.
TOPIC_RULES = [
    ("narcissistic_abuse", ["narcissis", "gaslight", "abusive partner", "toxic relationship"]),
    ("family", ["no-contact", "no contact", "estrange", "dysfunctional famil", "parents", "mother", "father", "sibling", "family"]),
    ("inner_child", ["inner child", "parts work", "reparent", "re-parent", "internal family"]),
    ("triggers", ["trigger", "flashback", "emotional regulation", "dysregulat", "panic", "overwhelm"]),
    ("body", ["nervous system", "somatic", "polyvagal", "vagus", "breath", "body"]),
    ("addiction", ["addict", "substance", "alcohol", "coping mechanism"]),
    ("relationships", ["relationship", "attachment", "codepend", "boundar", "people pleas", "people-pleas", "trust"]),
    ("rebuilding", ["recover", "heal", "rebuild", "identity", "self-worth", "self worth", "reclaim", "moving forward", "reconnect"]),
]
HEALING_WORDS = [
    "heal", "recover", "how to", "tools", "practice", "exercise", "steps",
    "regulat", "reparent", "re-parent", "rebuild", "coping", "ways to", "technique",
]


class ApiError(Exception):
    pass


def classify(*texts):
    """Returns (page, topic) from keywords in the given texts, most specific text first."""
    for text in texts:
        low = (text or "").lower()
        for topic, words in TOPIC_RULES:
            if any(w in low for w in words):
                page = "healing" if any(w in low for w in HEALING_WORDS) else "discovery"
                return page, topic
    low = " ".join(t or "" for t in texts).lower()
    return ("healing" if any(w in low for w in HEALING_WORDS) else "discovery"), "understanding"


def extract_id(url):
    for pattern in ID_PATTERNS:
        match = re.search(pattern, url)
        if match:
            return match.group(1)
    return None


def extract_playlist_id(url):
    match = re.search(r"[?&]list=([\w-]+)", url)
    return match.group(1) if match else None


# ---------------------------------------------------------------- single videos

def fetch_oembed(video_id):
    """Returns (data, None) on success or (None, reason) on failure."""
    watch_url = f"https://www.youtube.com/watch?v={video_id}"
    query = urllib.parse.urlencode({"url": watch_url, "format": "json"})
    request = urllib.request.Request(
        f"https://www.youtube.com/oembed?{query}",
        headers={"User-Agent": "reva-catalog-builder"},
    )
    try:
        with urllib.request.urlopen(request, timeout=20) as response:
            return json.loads(response.read().decode("utf-8")), None
    except urllib.error.HTTPError as error:
        reasons = {
            401: "the owner has switched embedding off",
            403: "access forbidden",
            404: "video not found or private",
        }
        return None, reasons.get(error.code, f"HTTP {error.code}")
    except Exception as error:  # network problems, bad JSON, timeouts
        return None, f"could not reach YouTube ({error})"


# -------------------------------------------------------------------- playlists

def api_get(path, params, api_key):
    query = urllib.parse.urlencode({**params, "key": api_key})
    request = urllib.request.Request(
        f"{API_BASE}/{path}?{query}", headers={"User-Agent": "reva-catalog-builder"}
    )
    try:
        with urllib.request.urlopen(request, timeout=30) as response:
            return json.loads(response.read().decode("utf-8"))
    except urllib.error.HTTPError as error:
        try:
            message = json.loads(error.read().decode("utf-8"))["error"]["message"]
        except Exception:
            message = f"HTTP {error.code}"
        raise ApiError(message)
    except Exception as error:
        raise ApiError(f"could not reach YouTube ({error})")


def fetch_playlist(playlist_id, api_key, get=api_get):
    """Returns {'title': str, 'videos': [...]} with only public videos, in playlist order."""
    info = get("playlists", {"part": "snippet", "id": playlist_id}, api_key)
    if not info.get("items"):
        raise ApiError("playlist not found (check the full link was copied), or it is private")
    title = info["items"][0]["snippet"]["title"].strip()

    ordered_ids, token = [], None
    while True:
        params = {"part": "contentDetails", "playlistId": playlist_id, "maxResults": 50}
        if token:
            params["pageToken"] = token
        page = get("playlistItems", params, api_key)
        for item in page.get("items", []):
            video_id = item.get("contentDetails", {}).get("videoId")
            if video_id and video_id not in ordered_ids:
                ordered_ids.append(video_id)
        token = page.get("nextPageToken")
        if not token:
            break

    details = {}
    for start in range(0, len(ordered_ids), 50):
        chunk = ordered_ids[start:start + 50]
        data = get("videos", {"part": "snippet,status", "id": ",".join(chunk)}, api_key)
        for video in data.get("items", []):  # private and deleted videos are not returned
            details[video["id"]] = video

    videos = []
    for position, video_id in enumerate(ordered_ids, start=1):
        video = details.get(video_id)
        if not video or video.get("status", {}).get("privacyStatus") != "public":
            continue
        snippet = video["snippet"]
        videos.append({
            "id": video_id,
            "title": snippet.get("title", "").strip(),
            "creator": snippet.get("channelTitle", "").strip(),
            "creatorUrl": f"https://www.youtube.com/channel/{snippet.get('channelId', '')}",
            "position": position,
            "embeddable": bool(video.get("status", {}).get("embeddable", True)),
        })
    return {"title": title, "videos": videos}


# ----------------------------------------------------------------------- parsing

def parse_lines(text):
    entries, problems = [], []
    for number, raw in enumerate(text.splitlines(), start=1):
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        parts = [p.strip() for p in line.split("|")]
        if len(parts) != 3:
            problems.append(f"line {number}: expected 'link | page | topic'")
            continue
        link, page, topic = parts[0], parts[1].lower(), parts[2].lower()
        is_playlist = link.lower().startswith("playlist:")
        if is_playlist:
            link = link[len("playlist:"):].strip()

        video_id = None if is_playlist else extract_id(link)
        playlist_id = extract_playlist_id(link) if (is_playlist or not video_id) else None

        if page not in PAGES | {"auto"}:
            problems.append(f"line {number}: page must be discovery, healing or auto, got '{page}'")
        elif topic not in TOPICS | {"auto"}:
            problems.append(f"line {number}: unknown topic '{topic}'")
        elif video_id:
            entries.append({"kind": "video", "id": video_id, "page": page, "topic": topic, "url": link})
        elif playlist_id:
            entries.append({"kind": "playlist", "id": playlist_id, "page": page, "topic": topic, "url": link})
        else:
            problems.append(f"line {number}: no YouTube video or playlist id in '{link}'")
    return entries, problems


def load_previous():
    """Previously verified entries, so a network blip never drops a video."""
    if not OUTPUT.exists():
        return []
    match = re.search(r"=\s*(\{.*\});?\s*$", OUTPUT.read_text(encoding="utf-8"), re.S)
    if not match:
        return []
    try:
        return json.loads(match.group(1)).get("videos", [])
    except Exception:
        return []


def resolve(entry, title, series=None):
    """Applies 'auto' to a single video's page/topic."""
    page, topic = entry["page"], entry["topic"]
    if page == "auto" or topic == "auto":
        auto_page, auto_topic = classify(title, series)
        page = auto_page if page == "auto" else page
        topic = auto_topic if topic == "auto" else topic
    return page, topic


# ------------------------------------------------------------------------- build

def build(fetch=fetch_oembed, playlist_fetch=fetch_playlist, api_key=None):
    if api_key is None:
        api_key = os.environ.get("YOUTUBE_API_KEY", "").strip()

    entries, problems = parse_lines(SOURCE.read_text(encoding="utf-8"))
    previous = load_previous()
    previous_by_id = {v["id"]: v for v in previous}
    videos, notes, summaries, seen = [], [], [], set()

    def add(video):
        if video["id"] in seen:
            return False
        seen.add(video["id"])
        videos.append(video)
        return True

    for entry in entries:
        if entry["kind"] == "video":
            data, reason = fetch(entry["id"])
            if data is None and entry["id"] in previous_by_id:
                old = dict(previous_by_id[entry["id"]])
                add(old)
                notes.append(f"{entry['url']}  (kept previous details: {reason})")
            elif data is None:
                notes.append(f"{entry['url']}  (skipped: {reason})")
            else:
                title = data.get("title", "").strip()
                page, topic = resolve(entry, title)
                add({
                    "id": entry["id"],
                    "title": title,
                    "creator": data.get("author_name", "").strip(),
                    "creatorUrl": data.get("author_url", "").strip(),
                    "embeddable": True,
                    "page": page,
                    "topic": topic,
                })
            continue

        # playlist ------------------------------------------------------------
        carried = [v for v in previous if v.get("playlistId") == entry["id"]]
        if not api_key:
            for old in carried:
                add(old)
            notes.append(
                f"playlist {entry['id']}  (not refreshed: no YOUTUBE_API_KEY set; "
                f"kept {len(carried)} earlier video(s))"
            )
            continue
        try:
            playlist = playlist_fetch(entry["id"], api_key)
        except ApiError as error:
            for old in carried:
                add(old)
            notes.append(f"playlist {entry['id']}  (not refreshed: {error}; kept {len(carried)} earlier video(s))")
            continue

        counts, creators = Counter(), set()
        for item in playlist["videos"]:
            page, topic = resolve(entry, item["title"], playlist["title"])
            if add({
                "id": item["id"],
                "title": item["title"],
                "creator": item["creator"],
                "creatorUrl": item["creatorUrl"],
                "embeddable": item["embeddable"],
                "page": page,
                "topic": topic,
                "series": playlist["title"],
                "playlistId": entry["id"],
                "position": item["position"],
            }):
                counts[f"{page}/{topic}"] += 1
                creators.add(item["creator"])
        summaries.append((playlist["title"], ", ".join(sorted(creators)), counts))

    payload = {
        "generated": datetime.now(timezone.utc).strftime("%Y-%m-%d %H:%M UTC"),
        "videos": videos,
    }
    OUTPUT.write_text(
        "// Generated by tools/build_catalog.py from content/videos.txt. Do not edit by hand.\n"
        "window.REVA_VIDEOS = " + json.dumps(payload, ensure_ascii=False, separators=(",", ":")) + ";\n",
        encoding="utf-8",
    )

    print(f"{len(videos)} video(s) in the catalog.\n")
    print("Playlists (check the creator and title of each one):")
    for title, creators, counts in summaries:
        total = sum(counts.values())
        print(f"  - {title}  |  {creators}  |  {total} videos  ->  "
              + ", ".join(f"{k} x{n}" for k, n in counts.most_common()))
    singles = [v for v in videos if not v.get("series")]
    if singles:
        print("\nSingle videos:")
        for v in singles:
            print(f"  [{v['page']:9}/{v['topic']:18}] {v['creator']}  |  {v['title']}")
    if notes or problems:
        print("\nNeeds attention:")
        for message in notes + problems:
            print(f"  ! {message}")
    return len(problems)


if __name__ == "__main__":
    sys.exit(1 if build() else 0)
