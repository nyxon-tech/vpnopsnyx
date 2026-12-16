#!/usr/bin/env python3
"""Dependency-free structural and secret-safety checks for VPNOpsNyx."""

from __future__ import annotations

import ipaddress
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ERRORS: list[str] = []
SKIP = {".git", ".claude", "graft", "reports", "node_modules"}


def fail(message: str) -> None:
    ERRORS.append(message)


def files(pattern: str):
    for path in sorted(ROOT.rglob(pattern)):
        if path.is_file() and not SKIP & set(path.relative_to(ROOT).parts):
            yield path


for path in files("*.json"):
    try:
        json.loads(path.read_text(encoding="utf-8"))
    except (OSError, UnicodeError, json.JSONDecodeError) as exc:
        fail(f"invalid JSON: {path.relative_to(ROOT)}: {exc}")

skill = ROOT / "SKILL.md"
skill_text = skill.read_text(encoding="utf-8")
frontmatter = re.match(r"\A---\n(.*?)\n---\n", skill_text, re.DOTALL)
if not frontmatter:
    fail("SKILL.md has no YAML frontmatter")
else:
    header = frontmatter.group(1)
    for key in ("name:", "description:", "license:", "metadata:"):
        if key not in header:
            fail(f"SKILL.md frontmatter is missing {key}")
    if "name: vpnopsnyx" not in header:
        fail("SKILL.md name must remain vpnopsnyx")

required = [
    "README.md",
    "README.fa.md",
    "README.ru.md",
    "README.zh-CN.md",
    "agents/openai.yaml",
    "metadata.json",
    "guides/panels/README.md",
    "guides/tunnels/README.md",
    "guides/direct/README.md",
    "guides/clients/README.md",
    "guides/security/README.md",
    "guides/server/README.md",
]
for relative in required:
    if not (ROOT / relative).is_file():
        fail(f"missing required file: {relative}")

secret_patterns = {
    "private key": re.compile(r"-----BEGIN (?:RSA |EC |OPENSSH )?PRIVATE KEY-----"),
    "GitHub token": re.compile(r"\b(?:ghp|github_pat)_[A-Za-z0-9_]{20,}\b"),
    "AWS access key": re.compile(r"\bAKIA[0-9A-Z]{16}\b"),
    "generic bearer token": re.compile(r"\bBearer\s+[A-Za-z0-9._~-]{24,}\b", re.I),
}

# Public addresses that may appear in text. Everything else public is treated as a leaked server address.
PUBLIC_OK = {
    "1.0.0.1", "1.1.1.1", "8.8.4.4", "8.8.8.8", "9.9.9.9",  # public resolvers
    "77.88.8.8", "223.5.5.5", "119.29.29.29", "114.114.114.114",  # public resolvers in Russia and China
    "188.114.98.0", "188.114.99.0",  # Cloudflare anycast
    "185.199.108.133",  # GitHub, named only to say "do not pin it"
    "5.1.1.10",  # an Amnezia VPN app version, not an address
}
DOC_NETS = [ipaddress.ip_network(n) for n in ("192.0.2.0/24", "198.51.100.0/24", "203.0.113.0/24")]
ADDRESS = re.compile(r"(?<![\w.])(?:\d{1,3}\.){3}\d{1,3}(?![\w.]*\d)")

for path in files("*"):
    if path.suffix.lower() in {".png", ".jpg", ".jpeg", ".webp"}:
        continue
    try:
        text = path.read_text(encoding="utf-8")
    except UnicodeDecodeError:
        continue
    for label, pattern in secret_patterns.items():
        if pattern.search(text):
            fail(f"possible {label}: {path.relative_to(ROOT)}")
    if path.suffix == ".svg":
        continue
    for value in set(ADDRESS.findall(text)):
        try:
            address = ipaddress.ip_address(value)
        except ValueError:
            continue
        if address.is_global and value not in PUBLIC_OK and not any(address in net for net in DOC_NETS):
            fail(f"public address {value} in {path.relative_to(ROOT)}: use a documentation address")

# Every relative link and every script path named in the docs must exist.
LINK = re.compile(r"\]\(([^)\s]+)\)|(?:src|href|srcset)=\"([^\"]+)\"")
SCRIPT = re.compile(r"scripts/(?:node|relay|panel|local)/[\w-]+\.(?:sh|py)")
for path in files("*.md"):
    text = path.read_text(encoding="utf-8")
    prose = re.sub(r"```.*?```", "", text, flags=re.DOTALL)
    for match in LINK.finditer(prose):
        target = (match.group(1) or match.group(2)).split("#")[0]
        if target and not re.match(r"[a-z][a-z0-9+.-]*:", target) and not (path.parent / target).exists():
            fail(f"broken link {target} in {path.relative_to(ROOT)}")
    for script in set(SCRIPT.findall(text)):
        if not (ROOT / script).is_file():
            fail(f"missing script {script} named in {path.relative_to(ROOT)}")

if ERRORS:
    print("VPNOpsNyx validation failed:", file=sys.stderr)
    for error in ERRORS:
        print(f"- {error}", file=sys.stderr)
    raise SystemExit(1)

print("VPNOpsNyx validation passed")
