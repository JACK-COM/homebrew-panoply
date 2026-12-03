#!/usr/bin/env bash
# Name each guide page a release has moved past:  scripts/guides-behind.sh locket 0.4.1
#
# docs/<piece>/REVIEWED holds one line per page, "<page> X.Y.Z", naming the version its
# author last read that page against. The stamps live apart from the pages so that moving
# one never touches a page someone is editing. A page with no line, or a line naming another
# version, is printed. It only warns: whether a page is stale is a reader's call, so re-read
# the page and move its stamp by hand, never by script.
set -uo pipefail

piece="${1:?usage: $0 <piece> X.Y.Z}"; version="${2:?usage: $0 <piece> X.Y.Z}"
dir="$(cd "$(dirname "$0")/.." && pwd)/docs/$piece"
[[ -d "$dir" ]] || exit 0

behind=()
for page in "$dir"/*.md; do
  [[ -e "$page" ]] || continue
  name="$(basename "$page")"
  stamp=""
  [[ -f "$dir/REVIEWED" ]] && stamp="$(awk -v p="$name" '$1 == p { print $2; exit }' "$dir/REVIEWED")"
  [[ "$stamp" == "$version" ]] || behind+=("docs/$piece/$name (${stamp:-no stamp})")
done

if (( ${#behind[@]} )); then
  echo "guides last reviewed before $version; re-read each, then move its line in docs/$piece/REVIEWED:"
  printf '  %s\n' "${behind[@]}"
fi
exit 0
