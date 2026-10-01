#!/usr/bin/env bash
# Prints every Swift file in the DayJar app with its line count and declared types.
# Run from anywhere inside the repo.
set -euo pipefail
root="$(git rev-parse --show-toplevel)/DayJar/DayJar"
cd "$root"
find . -name '*.swift' | sort | while read -r f; do
  lines=$(wc -l < "$f" | tr -d ' ')
  types=$(grep -oE '^(private |fileprivate |final )*(struct|class|enum|protocol|extension) [A-Za-z0-9_]+' "$f" \
          | awk '{print $NF}' | awk '!seen[$0]++' | paste -sd, - || true)
  printf '%-45s %5s  %s\n' "${f#./}" "$lines" "$types"
done
echo
echo "Xcode registration check (this project uses classic groups, not synced folders):"
pbx="../DayJar.xcodeproj/project.pbxproj"
diff_out=$(comm -3 \
  <(find . -name '*.swift' -exec basename {} \; | sort -u) \
  <(grep -oE 'path = "?[A-Za-z0-9_+ ]+\.swift' "$pbx" | sed -E 's/path = "?//' | sort -u) || true)
if [ -z "$diff_out" ]; then
  echo "  OK: every .swift file on disk is registered in project.pbxproj"
else
  echo "  Mismatch (left column = on disk only, indented = in pbxproj only):"
  echo "$diff_out" | sed 's/^/  /'
fi
