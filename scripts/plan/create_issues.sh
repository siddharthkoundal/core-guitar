#!/usr/bin/env bash
# Create the roadmap's GitHub labels, milestones and issues from scripts/plan/issues.json.
#
# Idempotent: labels, milestones and issues are matched by exact name/title (labels
# case-insensitively, as GitHub does) and skipped if they already exist, so a second
# run creates nothing.
#
# Usage: scripts/plan/create_issues.sh [--dry-run] [--show-bodies] [--repo OWNER/NAME]
#   --dry-run      read-only: list what would be created; create nothing
#   --show-bodies  also print the body of each issue that would be or was created
#   --repo         target repository (default: the current gh repository)
#
# Requires: gh (authenticated) and jq.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
DATA="$SCRIPT_DIR/issues.json"
DRY_RUN=0
SHOW_BODIES=0
REPO=""

usage() { sed -n '2,13p' "$0" | sed 's/^# \{0,1\}//'; }

while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY_RUN=1 ;;
    --show-bodies) SHOW_BODIES=1 ;;
    --repo)
      [ $# -ge 2 ] || { echo "--repo needs OWNER/NAME" >&2; exit 2; }
      REPO="$2"; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown argument: $1" >&2; usage >&2; exit 2 ;;
  esac
  shift
done

for tool in gh jq; do
  command -v "$tool" >/dev/null 2>&1 || { echo "$tool is required" >&2; exit 1; }
done
[ -n "$REPO" ] || REPO="$(gh repo view --json nameWithOwner --jq .nameWithOwner)"

has_line() { printf '%s\n' "$2" | grep -Fxq -- "$1"; }
has_line_ci() { printf '%s\n' "$2" | grep -Fxiq -- "$1"; }

# ---------------------------------------------------------------- validate data
problems="$(jq -r '
  (.labels | map(.name)) as $labels
  | (.milestones | map(.title)) as $milestones
  | (.roadmap_sections | keys) as $sections
  | (.issues | map(.title) | group_by(.)[] | select(length > 1) | "duplicate issue title: \(.[0])"),
    (.issues[] | select(.milestone as $m | ($milestones | any(.[]; . == $m)) | not)
      | "unknown milestone in \"\(.title)\": \(.milestone)"),
    (.issues[] | .title as $t | (.links // [])[] | select(startswith("#")) | ltrimstr("#")
      | select(. as $s | ($sections | any(.[]; . == $s)) | not)
      | "unknown roadmap anchor in \"\($t)\": #\(.)"),
    (.issues[] | select(.body == null and (.goal == null or .tasks == null))
      | "issue needs either body or goal + tasks: \(.title)")
' "$DATA")"

while IFS= read -r path; do
  [ -e "$ROOT/$path" ] || problems="${problems}${problems:+$'\n'}linked path does not exist: $path"
done < <(jq -r '[.issues[].links // [] | .[] | select(startswith("#") | not)] | unique[]' "$DATA")

echo "Repository: $REPO$([ "$DRY_RUN" = 1 ] && echo ' (dry run: nothing will be created)')"

existing_labels="$(gh label list --repo "$REPO" --limit 1000 --json name --jq '.[].name')"
existing_milestones="$(gh api --paginate "repos/$REPO/milestones?state=all&per_page=100" --jq '.[].title')"
existing_issues="$(gh issue list --repo "$REPO" --state all --limit 5000 --json title --jq '.[].title')"

while IFS= read -r label; do
  has_line_ci "$label" "$existing_labels" \
    || problems="${problems}${problems:+$'\n'}label is neither in issues.json nor on GitHub: $label"
done < <(jq -r '(.labels | map(.name)) as $d | [.issues[].labels[]] | unique[]
  | select(. as $l | ($d | any(.[]; . == $l)) | not)' "$DATA")

if [ -n "$problems" ]; then
  echo "issues.json has problems:" >&2
  printf '%s\n' "$problems" | sed 's/^/  /' >&2
  exit 1
fi

if [ "$DRY_RUN" = 1 ]; then NEW="WOULD CREATE"; NEW_COUNT_WORD="to create"; else NEW="CREATED"; NEW_COUNT_WORD="created"; fi

# ---------------------------------------------------------------- labels
labels_new=0; labels_existing=0
# Fields are joined with the ASCII unit separator: tabs would collapse empty fields under read.
while IFS=$'\x1f' read -r name color description <&3; do
  if has_line_ci "$name" "$existing_labels"; then
    labels_existing=$((labels_existing + 1))
    printf '%-13s label      %s\n' "EXISTS" "$name"
    continue
  fi
  if [ "$DRY_RUN" = 0 ]; then
    gh label create "$name" --repo "$REPO" --color "$color" --description "$description" </dev/null >/dev/null
  fi
  labels_new=$((labels_new + 1))
  printf '%-13s label      %s\n' "$NEW" "$name"
done 3< <(jq -r '.labels[] | [.name, .color, .description // ""] | join("\u001f")' "$DATA")

# ---------------------------------------------------------------- milestones
milestones_new=0; milestones_existing=0
while IFS=$'\x1f' read -r title due description <&3; do
  if has_line "$title" "$existing_milestones"; then
    milestones_existing=$((milestones_existing + 1))
    printf '%-13s milestone  %s\n' "EXISTS" "$title"
    continue
  fi
  if [ "$DRY_RUN" = 0 ]; then
    # GitHub keeps only the date part of due_on (stored as 00:00:00Z).
    gh api --method POST "repos/$REPO/milestones" --silent \
      -f title="$title" -f description="$description" -f due_on="${due}T00:00:00Z" </dev/null
  fi
  milestones_new=$((milestones_new + 1))
  printf '%-13s milestone  %s (due %s)\n' "$NEW" "$title" "$due"
done 3< <(jq -r '.milestones[] | [.title, .due_on, .description // ""] | join("\u001f")' "$DATA")

# ---------------------------------------------------------------- issues
RENDER='
def link($root):
  if startswith("#") then "[Roadmap — \($root.roadmap_sections[ltrimstr("#")])](\($root.roadmap_url)\(.))"
  else "[`\(.)`](\($root.repo_blob_url)/\(.))" end;
. as $root | .issues[$i] as $x
| if $x.body then $x.body else
    ([ "## Goal", "", $x.goal ]
     + (if $x.dates then [ "", "_Dates: \($x.dates)_" ] else [] end)
     + [ "", "## Tasks", "" ] + ($x.tasks | map("- [ ] " + .))
     + [ "", "## Exit criteria", "" ]
     + ((($x.exit_criteria // []) + (if $x.kind == "week" then $root.week_exit_criteria else [] end)) | map("- [ ] " + .))
     + [ "", "## Metric to record", "", ($x.metric // $root.default_metric) ]
     + [ "", "## Links", "" ] + (($x.links // []) | map("- " + link($root)))
     + [ "", "_Generated from `scripts/plan/issues.json`._", "" ])
    | join("\n")
  end'

body_file="$(mktemp)"
trap 'rm -f "$body_file"' EXIT

issues_new=0; issues_existing=0
count="$(jq '.issues | length' "$DATA")"
i=0
while [ "$i" -lt "$count" ]; do
  title="$(jq -r --argjson i "$i" '.issues[$i].title' "$DATA")"
  milestone="$(jq -r --argjson i "$i" '.issues[$i].milestone' "$DATA")"
  labels="$(jq -r --argjson i "$i" '.issues[$i].labels | join(",")' "$DATA")"
  i=$((i + 1))

  if has_line "$title" "$existing_issues"; then
    issues_existing=$((issues_existing + 1))
    printf '%-13s issue      %s\n' "EXISTS" "$title"
    continue
  fi

  jq -r --argjson i "$((i - 1))" "$RENDER" "$DATA" > "$body_file"
  url=""
  if [ "$DRY_RUN" = 0 ]; then
    url="$(gh issue create --repo "$REPO" --title "$title" --body-file "$body_file" \
      --milestone "$milestone" --label "$labels" </dev/null)"
    existing_issues="$existing_issues"$'\n'"$title"
    sleep 1 # stay well under GitHub's secondary rate limit for content creation
  fi
  issues_new=$((issues_new + 1))
  printf '%-13s issue      %s  [%s; %s]%s\n' "$NEW" "$title" "$milestone" "$labels" "${url:+  $url}"
  if [ "$SHOW_BODIES" = 1 ]; then
    sed 's/^/    | /' "$body_file"
  fi
done

echo
echo "Summary: labels $labels_new $NEW_COUNT_WORD, $labels_existing existing;" \
  "milestones $milestones_new $NEW_COUNT_WORD, $milestones_existing existing;" \
  "issues $issues_new $NEW_COUNT_WORD, $issues_existing existing."
