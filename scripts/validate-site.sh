#!/bin/bash
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
expected_pages=(
  "index.html"
  "privacy/index.html"
  "terms/index.html"
  "support/index.html"
  "accessibility/index.html"
  "artwork-rights/index.html"
  "404.html"
)

expected_links=(
  "/"
  "/privacy/"
  "/terms/"
  "/support/"
  "/accessibility/"
  "/artwork-rights/"
)

for page in "${expected_pages[@]}"; do
  path="${root}/${page}"
  [[ -f "${path}" ]] || { echo "Missing page: ${page}" >&2; exit 1; }

  grep -q '<html lang="en">' "${path}" || { echo "${page}: missing language declaration" >&2; exit 1; }
  grep -q '<meta name="viewport"' "${path}" || { echo "${page}: missing viewport metadata" >&2; exit 1; }
  grep -q '<title>' "${path}" || { echo "${page}: missing title" >&2; exit 1; }
  grep -q 'Skip to content\|Page not found' "${path}" || { echo "${page}: missing skip link or 404 heading" >&2; exit 1; }
done

for link in "${expected_links[@]}"; do
  target="${root}${link}"
  if [[ "${link}" == "/" ]]; then
    target="${root}/index.html"
  else
    target="${target}/index.html"
  fi
  [[ -f "${target}" ]] || { echo "Broken required route: ${link}" >&2; exit 1; }
done

required_text=(
  "shoshanadean@gmail.com"
  "WatchConnectivity"
  "iCloud and CloudKit"
  "no advertising"
  "GitHub Pages"
)

for text in "${required_text[@]}"; do
  grep -R -Fq "${text}" "${root}" --include='*.html' ||
    { echo "Required policy text is missing: ${text}" >&2; exit 1; }
done

expected_icon_hash="85340d97d9355fa2e638cc04b27e57699f3ec53bf215aaa67b21908bc25aecf6"
actual_icon_hash="$(shasum -a 256 "${root}/assets/muse-icon.png" | awk '{print $1}')"
[[ "${actual_icon_hash}" == "${expected_icon_hash}" ]] ||
  { echo "Approved Muse icon integrity check failed." >&2; exit 1; }

grep -Fq 'https://deanshoshana.github.io/muse-art-watch-site/privacy/' "${root}/privacy/index.html"
grep -Fq 'https://deanshoshana.github.io/muse-art-watch-site/terms/' "${root}/terms/index.html"
grep -Fq 'https://deanshoshana.github.io/muse-art-watch-site/support/' "${root}/support/index.html"
grep -Fq 'https://deanshoshana.github.io/muse-art-watch-site/accessibility/' "${root}/accessibility/index.html"

if grep -R -Eqi 'google-analytics|googletagmanager|facebook pixel|segment\.com|mixpanel|hotjar' "${root}" --include='*.html' --include='*.js'; then
  echo "Tracking or analytics reference found." >&2
  exit 1
fi

if grep -R -Eqi '<script|<iframe|<form' "${root}" --include='*.html'; then
  echo "Unexpected active or data-entry element found." >&2
  exit 1
fi

echo "Muse public site validation passed."
