#!/usr/bin/env python3
"""tools/latest-json.py – writes wirewalker-latest.json, the small file the built-in updater reads.

  python3 tools/latest-json.py VERSION TARBALL CHANGELOG > wirewalker-latest.json

Called by the release workflow (.github/workflows/release.yml) and by the tests. Refuses when the changelog's
top entry is not about VERSION – so a release can't go out with the wrong "what is new".
"""
import hashlib
import json
import re
import sys


def top_entry(changelog_text):
    """(version, notes) of the first '## X.Y.Z – title' section."""
    parts = re.split(r"^## ", changelog_text, flags=re.M)
    if len(parts) < 2:
        return "", ""
    head, _, body = parts[1].partition("\n")
    return head.split()[0], (head.strip() + "\n" + body.strip()).strip()


def main(version, tarball, changelog):
    with open(changelog, encoding="utf-8") as f:
        found, notes = top_entry(f.read())
    if found != version:
        sys.exit(f"CHANGELOG.md starts with {found or 'nothing'}, but the release is {version}")
    with open(tarball, "rb") as f:
        digest = hashlib.sha256(f.read()).hexdigest()
    print(json.dumps({"version": version, "sha256": digest, "notes": notes}, ensure_ascii=False, indent=1))


if __name__ == "__main__":
    if len(sys.argv) != 4:
        sys.exit(__doc__.strip())
    main(*sys.argv[1:])
