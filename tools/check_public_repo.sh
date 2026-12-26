#!/usr/bin/env sh
set -eu

required_files="
project.godot
scenes/Main.tscn
scripts/main.gd
README.md
LICENSE
CONTRIBUTING.md
SECURITY.md
docs/architecture.md
docs/asset_policy.md
docs/community_outreach.md
docs/codex_usage_plan.md
docs/demo_media.md
docs/impact_and_maintenance.md
docs/ios_export.md
docs/reviewer_summary.md
docs/testing.md
"

for path in $required_files; do
  if [ ! -f "$path" ]; then
    echo "Missing required file: $path" >&2
    exit 1
  fi
done

tracked=$(git ls-files -- .godot/ build/ tmp/ backups/)
if [ -n "$tracked" ]; then
  printf '%s\n' "$tracked" >&2
  echo "Generated or local-only directories are tracked." >&2
  exit 1
fi

scan_identifiers() {
  pattern='Apple Development:|Apple Distribution:|DEVELOPMENT_TEAM|PROVISIONING_PROFILE|66CMC28P94|4JNXTG2SYH|yuki4180|denso3150|icloud'
  if command -v rg >/dev/null 2>&1; then
    # Include ignored files and binary assets, but never print matching secrets.
    # Match grep -R traversal. BSD grep skips symlinks, GNU grep follows them.
    set --
    case "$(grep --version 2>/dev/null)" in
      *"GNU grep"*) set -- --follow ;;
    esac
    rg --no-config --hidden --no-ignore --text --encoding none "$@" -l \
      -g '!check_public_repo.sh' -g '!.git/' -g '!.godot/' -g '!.godot-user/' \
      -g '!build/' -g '!tmp/' -g '!backups/' "$pattern" .
  else
    grep -RlE --exclude=check_public_repo.sh \
      --exclude-dir=.git --exclude-dir=.godot --exclude-dir=.godot-user \
      --exclude-dir=build --exclude-dir=tmp --exclude-dir=backups "$pattern" .
  fi
}

if scan_identifiers; then
  echo "Potential private signing or personal identifier found." >&2
  exit 1
else
  status=$?
  # Only exit code 1 means that the scan completed with no matches.
  if [ "$status" -ne 1 ]; then
    echo "Could not complete the identifier scan." >&2
    exit "$status"
  fi
fi

echo "Public repository checks passed."
