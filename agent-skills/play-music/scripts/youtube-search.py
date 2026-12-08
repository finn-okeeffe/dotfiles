"""Search YouTube and print the top video results, one per line:
video ID <tab> length <tab> channel <tab> title

Usage: uv run --no-project python -I scripts/youtube-search.py "<query>" [count]
"""
import json
import re
import sys
import urllib.parse
import urllib.request


def find_videos(node, found):
    if isinstance(node, dict):
        renderer = node.get("videoRenderer")
        if renderer and "videoId" in renderer:
            found.append(renderer)
        for value in node.values():
            find_videos(value, found)
    elif isinstance(node, list):
        for value in node:
            find_videos(value, found)


def text_of(field):
    if not isinstance(field, dict):
        return ""
    if "simpleText" in field:
        return field["simpleText"]
    return "".join(run.get("text", "") for run in field.get("runs", []))


def main():
    if len(sys.argv) < 2:
        sys.exit('usage: youtube-search.py "<query>" [count]')
    query = sys.argv[1]
    count = int(sys.argv[2]) if len(sys.argv) > 2 else 8
    url = "https://www.youtube.com/results?" + urllib.parse.urlencode(
        {"search_query": query, "hl": "en"}
    )
    request = urllib.request.Request(
        url, headers={"User-Agent": "Mozilla/5.0", "Accept-Language": "en"}
    )
    with urllib.request.urlopen(request, timeout=20) as response:
        page = response.read().decode("utf-8", "replace")
    match = re.search(r"var ytInitialData = (\{.*?\});</script>", page, re.S)
    if not match:
        sys.exit("No search results found in the YouTube page; its layout may have changed.")
    found = []
    find_videos(json.loads(match.group(1)), found)
    seen = set()
    for renderer in found:
        video_id = renderer["videoId"]
        if video_id in seen:
            continue
        seen.add(video_id)
        length = text_of(renderer.get("lengthText")) or "live"
        channel = text_of(renderer.get("ownerText"))
        title = text_of(renderer.get("title"))
        print(f"{video_id}\t{length}\t{channel}\t{title}")
        if len(seen) >= count:
            break


if __name__ == "__main__":
    main()
