#!/bin/bash
# Scrape last post date from LinkedIn profile
# Called by linkedin-networker after each run, or manually
# Usage: bash scrape-last-post.sh <post_date> [post_text]
# Example: bash scrape-last-post.sh 2026-03-15 "My latest post about AI..."

TRACKER_DIR="$HOME/.linkedin-tracker"
POST_CACHE="$TRACKER_DIR/last-post-cache.json"

post_date="${1:-}"
post_text="${2:-}"

if [ -z "$post_date" ]; then
  echo "Usage: $0 <YYYY-MM-DD> [post_text]"
  exit 1
fi

# Validate date format
if ! [[ "$post_date" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]]; then
  echo "Error: date must be YYYY-MM-DD"
  exit 1
fi

# Escape text for JSON
safe_text=$(python3 -c "import sys,json; print(json.dumps(sys.stdin.read().strip())[1:-1])" <<< "$post_text" 2>/dev/null)

cat > "$POST_CACHE" <<EOF
{
  "date": "$post_date",
  "text": "$safe_text",
  "scraped_at": "$(date '+%Y-%m-%d %H:%M')"
}
EOF

echo "Saved: last post on $post_date"
