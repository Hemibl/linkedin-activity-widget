#!/bin/bash
# LinkedIn Activity Widget - First-time Setup
# Run: bash setup.sh

set -e

WIDGET_DIR="$(cd "$(dirname "$0")" && pwd)"
CONFIG_FILE="$WIDGET_DIR/config.json"

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  LinkedIn Activity Widget - Setup"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# ── Step 1: Language ─────────────────────────────────────────────────────────
echo "Step 1: Language"
echo "  [1] English (default)"
echo "  [2] Hebrew (עברית)"
printf "Choose [1/2]: "
read -r lang_choice
case "$lang_choice" in
  2) LANG="he" ;;
  *) LANG="en" ;;
esac
echo "  → $LANG"
echo ""

# ── Step 2: Tracker directory ────────────────────────────────────────────────
DEFAULT_TRACKER="$HOME/.linkedin-tracker"
echo "Step 2: Tracker directory"
echo "  This is where connection logs and cache files are stored."
printf "  Path [$DEFAULT_TRACKER]: "
read -r tracker_input
TRACKER_DIR="${tracker_input:-$DEFAULT_TRACKER}"

# Create it
mkdir -p "$TRACKER_DIR"
echo "  → Created: $TRACKER_DIR"
echo ""

# ── Step 3: LinkedIn OAuth Token ─────────────────────────────────────────────
echo "Step 3: LinkedIn API Token (optional)"
echo "  This enables your profile photo and name in the widget."
echo "  Get a token at: https://www.linkedin.com/developers/tools/oauth/token-generator"
echo "  (Select the 'openid' and 'profile' scopes)"
echo ""
printf "  Paste your token (or press Enter to skip): "
read -r token_input

TOKEN_DIR="$TRACKER_DIR"
TOKEN_FILE="$TOKEN_DIR/.env"

if [ -n "$token_input" ]; then
  printf "  Token expiry date (YYYY-MM-DD, or Enter to skip): "
  read -r expiry_input

  cat > "$TOKEN_FILE" <<EOF
LINKEDIN_ACCESS_TOKEN=$token_input
# Token expires: ${expiry_input:-unknown}
EOF
  echo "  → Token saved to $TOKEN_FILE"

  # Update config to point to this location
  TOKEN_PATH="$TOKEN_FILE"
else
  echo "  → Skipped (widget will work without profile photo)"
  TOKEN_PATH=""
fi
echo ""

# ── Step 4: Connect button ──────────────────────────────────────────────────
echo "Step 4: Connect button"
echo "  The widget can include a button to trigger a networking command."
echo "  This requires Claude Code with the linkedin-networker skill."
printf "  Enable connect button? [y/N]: "
read -r connect_choice
case "$connect_choice" in
  y|Y|yes|Yes) CONNECT_ENABLED="true" ;;
  *) CONNECT_ENABLED="false" ;;
esac
echo ""

# ── Step 5: Write config ────────────────────────────────────────────────────
# Use relative path with ~ for portability
TRACKER_REL="${TRACKER_DIR/#$HOME/\~}"
TOKEN_REL="${TOKEN_PATH/#$HOME/\~}"
[ -z "$TOKEN_PATH" ] && TOKEN_REL="~/.linkedin-tracker/.env"

cat > "$CONFIG_FILE" <<EOF
{
  "language": "$LANG",
  "refresh_interval_ms": 3600000,
  "tracker_dir": "$TRACKER_REL",
  "token_env_file": "$TOKEN_REL",
  "posts_dir": "~/Documents/linkedin-posts",
  "categories": {
    "cat1": { "key": "recruiters", "match": ["recruiter", "recruiters"] },
    "cat2": { "key": "hiring_managers", "match": ["hiring-manager", "hiring-managers", "product-managers"] },
    "cat3": { "key": "peers", "match": ["peer", "peers", "ops-leaders"] }
  },
  "connect_button": {
    "enabled": $CONNECT_ENABLED,
    "label": "+ Connect 25 people",
    "command": "osascript -e 'tell application \"Terminal\"' -e 'activate' -e 'do script \"claude \\\\\"/linkedin-networker all 25\\\\\"\"' -e 'end tell'"
  },
  "health_score_weights": {
    "posted_this_week": 30,
    "posted_last_14_days": 10,
    "connections_this_week": 25,
    "connections_today": 15,
    "streak_3_plus": 10,
    "diverse_categories": 10
  }
}
EOF

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  Setup complete!"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "  Config saved to: $CONFIG_FILE"
echo "  Tracker dir:     $TRACKER_DIR"
echo ""
echo "  Next steps:"
echo "  1. Make sure Übersicht is running"
echo "  2. The widget should appear in the bottom-right corner"
echo "  3. Drag it to reposition"
echo "  4. Click the gear icon for maintenance options"
echo ""
echo "  To log connections, create files in $TRACKER_DIR/"
echo "  Format: YYYY-MM-DD.log with pipe-separated fields:"
echo "  timestamp | name | title | company | url | category | status"
echo ""
