#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
mkdir -p dist
# Explicit allowlist prevents accidental inclusion of credentials, SDKs and caches.
tar --exclude='*/xtool' --exclude='*/.build' --exclude='*/.swiftpm' --exclude='*/.bsp' --exclude='*/__pycache__' --exclude='*.pyc' --exclude='*.p12' --exclude='*.mobileprovision' --exclude='*.xip' --exclude='*.ipa' \
  -czf dist/Trainer-source.tar.gz \
  README.md .gitignore .swift-version Package.swift xtool.yml Info.plist package.json package-lock.json \
  Sources Tests Assets docs scripts milestones Trainer-Research-Brief.md \
  backend/pyproject.toml backend/requirements.lock backend/README.md backend/.env.example backend/trainer backend/tests backend/scripts backend/deploy supabase/migrations
sha256sum dist/Trainer-source.tar.gz > dist/Trainer-source.tar.gz.sha256
printf '%s\n' 'Created dist/Trainer-source.tar.gz and SHA-256 file. Apple credentials and SDKs are not included.'
