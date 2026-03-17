#!/bin/bash
# LinkedIn Activity Widget - Data Fetcher
# Reads tracker logs and produces JSON for the widget
# Configuration: config.json | Language: lang/*.json

WIDGET_DIR="$(cd "$(dirname "$0")" && pwd)"
CONFIG_FILE="$WIDGET_DIR/config.json"

# ── Read config (with defaults) ──────────────────────────────────────────────
read_config() {
  python3 -c "
import json, os
try:
  with open('$CONFIG_FILE') as f:
    cfg = json.load(f)
except:
  cfg = {}
print(cfg.get('$1', '$2'))
" 2>/dev/null
}

LANG=$(read_config "language" "en")
TRACKER_DIR=$(read_config "tracker_dir" "~/.linkedin-tracker")
TRACKER_DIR="${TRACKER_DIR/#\~/$HOME}"
ENV_FILE=$(read_config "token_env_file" "~/.claude/skills/linkedin-poster/.env")
ENV_FILE="${ENV_FILE/#\~/$HOME}"
POSTS_DIR=$(read_config "posts_dir" "~/Documents/linkedin-posts")
POSTS_DIR="${POSTS_DIR/#\~/$HOME}"

CACHE_FILE="$TRACKER_DIR/widget-cache.json"
PROFILE_CACHE="$TRACKER_DIR/profile-cache.json"
NETWORK_CACHE="$TRACKER_DIR/network-count.txt"

# ── Load language strings ────────────────────────────────────────────────────
LANG_FILE="$WIDGET_DIR/lang/${LANG}.json"
[ ! -f "$LANG_FILE" ] && LANG_FILE="$WIDGET_DIR/lang/en.json"

get_str() {
  python3 -c "
import json
try:
  with open('$LANG_FILE') as f:
    strings = json.load(f)
  val = strings.get('$1', '$2')
  # Handle template variables
  val = val.replace('{n}', '$3').replace('{date}', '$4')
  print(val)
except:
  print('$2')
" 2>/dev/null
}

# ── Load health score weights ────────────────────────────────────────────────
read_weight() {
  python3 -c "
import json
try:
  with open('$CONFIG_FILE') as f:
    cfg = json.load(f)
  print(cfg.get('health_score_weights', {}).get('$1', $2))
except:
  print($2)
" 2>/dev/null
}

W_POST_WEEK=$(read_weight "posted_this_week" 30)
W_POST_14=$(read_weight "posted_last_14_days" 10)
W_CONN_WEEK=$(read_weight "connections_this_week" 25)
W_CONN_TODAY=$(read_weight "connections_today" 15)
W_STREAK=$(read_weight "streak_3_plus" 10)
W_DIVERSE=$(read_weight "diverse_categories" 10)

# ── Date helpers ─────────────────────────────────────────────────────────────
TODAY=$(date +%Y-%m-%d)
DOW=$(date +%u)
WEEK_START=$(date -v -$((DOW - 1))d +%Y-%m-%d)

# ── Ensure tracker dir exists ────────────────────────────────────────────────
mkdir -p "$TRACKER_DIR"

# ── Parse all log files ───────────────────────────────────────────────────────
connections_today=0
connections_week=0
connections_total=0
skipped_total=0
cat_recruiters=0
cat_hiring=0
cat_peers=0
cat_recruiters_week=0
cat_hiring_week=0
cat_peers_week=0
streak=0
last_connection_name=""
last_connection_company=""
last_connection_category=""
declare -a active_dates=()

for logfile in "$TRACKER_DIR"/*.log; do
  [ -f "$logfile" ] || continue
  log_date=$(basename "$logfile" .log)
  [[ "$log_date" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]] || continue

  day_count=0
  is_this_week=0
  [[ "$log_date" > "$WEEK_START" || "$log_date" == "$WEEK_START" ]] && is_this_week=1

  while IFS= read -r line; do
    [ -z "$line" ] && continue

    status=$(echo "$line" | awk -F'|' '{print $NF}' | xargs)

    if [[ "$status" == "connected" ]] || [[ "$status" == with_note* ]]; then
      ((day_count++))
      ((connections_total++))
      [[ "$log_date" == "$TODAY" ]] && ((connections_today++))
      [[ "$is_this_week" -eq 1 ]] && ((connections_week++))

      # Extract category (field 6)
      category=$(echo "$line" | awk -F'|' '{gsub(/^[ \t]+|[ \t]+$/, "", $6); print $6}')

      # Normalize categories
      case "$category" in
        recruiter|recruiters) ((cat_recruiters++)); [[ "$is_this_week" -eq 1 ]] && ((cat_recruiters_week++)) ;;
        hiring-manager|hiring-managers|product-managers) ((cat_hiring++)); [[ "$is_this_week" -eq 1 ]] && ((cat_hiring_week++)) ;;
        peer|peers|ops-leaders) ((cat_peers++)); [[ "$is_this_week" -eq 1 ]] && ((cat_peers_week++)) ;;
      esac

      # Track last connection (from today only)
      if [[ "$log_date" == "$TODAY" ]]; then
        last_connection_name=$(echo "$line" | awk -F'|' '{gsub(/^[ \t]+|[ \t]+$/, "", $2); print $2}')
        last_connection_company=$(echo "$line" | awk -F'|' '{gsub(/^[ \t]+|[ \t]+$/, "", $4); print $4}')
        last_connection_category="$category"
      fi
    elif [[ "$status" == skipped* ]]; then
      ((skipped_total++))
    fi
  done < "$logfile"

  if [ "$day_count" -gt 0 ]; then
    active_dates+=("$log_date")
  fi
done

# ── Calculate streak ─────────────────────────────────────────────────────────
IFS=$'\n' sorted=($(sort -r <<<"${active_dates[*]}")); unset IFS

streak=0
expected=$(date +%Y-%m-%d)
for d in "${sorted[@]}"; do
  if [ "$d" == "$expected" ]; then
    ((streak++))
    expected=$(date -v -1d -j -f "%Y-%m-%d" "$expected" +%Y-%m-%d 2>/dev/null || date -d "$expected - 1 day" +%Y-%m-%d 2>/dev/null)
  else
    break
  fi
done

# ── Acceptance rate ──────────────────────────────────────────────────────────
total_attempts=$((connections_total + skipped_total))
if [ "$total_attempts" -gt 0 ]; then
  acceptance_rate=$((connections_total * 100 / total_attempts))
else
  acceptance_rate=0
fi

# ── Post data: browser cache > local logs ────────────────────────────────────
last_post_days=999
last_post_text=""
POST_CACHE="$TRACKER_DIR/last-post-cache.json"

# Layer 1: browser-scraped cache (most accurate)
if [ -f "$POST_CACHE" ]; then
  cached_date=$(python3 -c "import json; d=json.load(open('$POST_CACHE')); print(d.get('date',''))" 2>/dev/null)
  if [ -n "$cached_date" ]; then
    last_post_days=$(python3 -c "
import datetime
try:
  d = datetime.datetime.strptime('$cached_date','%Y-%m-%d')
  print((datetime.datetime.now()-d).days)
except: print(999)
" 2>/dev/null || echo "999")
    last_post_text=$(python3 -c "import json; d=json.load(open('$POST_CACHE')); print(d.get('text','')[:50])" 2>/dev/null)
  fi
fi

# Layer 2: local post logs (created by linkedin-poster skill)
if [ "$last_post_days" -eq 999 ] && [ -d "$POSTS_DIR" ]; then
  latest_post_file=$(ls "$POSTS_DIR"/*.md 2>/dev/null | sort -r | head -1)
  if [ -n "$latest_post_file" ]; then
    post_filename=$(basename "$latest_post_file" .md)
    post_date="${post_filename:0:10}"
    last_post_days=$(python3 -c "
import datetime
try:
  d = datetime.datetime.strptime('$post_date','%Y-%m-%d')
  print((datetime.datetime.now()-d).days)
except: print(999)
" 2>/dev/null || echo "999")
    last_post_text=$(grep -v '^#\|^---\|^\*\*\|^$' "$latest_post_file" 2>/dev/null | head -1 | cut -c1-50)
    [ -z "$last_post_text" ] && last_post_text=""
  fi
fi

# ── Profile data from LinkedIn API ───────────────────────────────────────────
profile_name=""
profile_photo=""

# Check cached profile first (refresh daily)
if [ -f "$PROFILE_CACHE" ]; then
  cache_date=$(python3 -c "
import json, os, datetime
try:
  mt = os.path.getmtime('$PROFILE_CACHE')
  d = datetime.datetime.fromtimestamp(mt).strftime('%Y-%m-%d')
  print(d)
except: print('')
" 2>/dev/null)
  if [ "$cache_date" == "$TODAY" ]; then
    profile_name=$(python3 -c "import json; d=json.load(open('$PROFILE_CACHE')); print(d.get('name',''))" 2>/dev/null)
    profile_photo=$(python3 -c "import json; d=json.load(open('$PROFILE_CACHE')); print(d.get('picture',''))" 2>/dev/null)
  fi
fi

# Fetch from API if no cache
if [ -z "$profile_name" ] && [ -f "$ENV_FILE" ]; then
  LINKEDIN_ACCESS_TOKEN=$(grep LINKEDIN_ACCESS_TOKEN "$ENV_FILE" | cut -d= -f2 | tr -d '"' | tr -d "'")
  if [ -n "$LINKEDIN_ACCESS_TOKEN" ] && [ "$LINKEDIN_ACCESS_TOKEN" != "your_access_token_here" ]; then
    api_profile=$(curl -s --max-time 5 \
      -H "Authorization: Bearer $LINKEDIN_ACCESS_TOKEN" \
      "https://api.linkedin.com/v2/userinfo" 2>/dev/null)
    if echo "$api_profile" | grep -q '"name"'; then
      profile_name=$(echo "$api_profile" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('name',''))" 2>/dev/null)
      profile_photo=$(echo "$api_profile" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('picture',''))" 2>/dev/null)
      # Cache it
      echo "$api_profile" > "$PROFILE_CACHE"
    fi
  fi
fi

# ── Career Health Score ───────────────────────────────────────────────────────
health_score=0
score_reasons=()

# +W_POST_WEEK posted this week
if [ "$last_post_days" -lt 7 ] 2>/dev/null; then
  health_score=$((health_score + W_POST_WEEK))
  reason_text=$(get_str "posted_this_week" "Posted this week")
  score_reasons+=("{\"icon\":\"good\",\"text\":\"$reason_text\"}")
else
  reason_text=$(get_str "not_posted_this_week" "Didn't post this week")
  score_reasons+=("{\"icon\":\"bad\",\"text\":\"$reason_text\"}")
fi

# +W_POST_14 posted in last 14 days
if [ "$last_post_days" -lt 14 ] 2>/dev/null; then
  health_score=$((health_score + W_POST_14))
  reason_text=$(get_str "posted_last_14_days" "Posted in last 14 days")
  score_reasons+=("{\"icon\":\"good\",\"text\":\"$reason_text\"}")
fi

# +W_CONN_WEEK sent connections this week (score only)
[ "$connections_week" -gt 0 ] && health_score=$((health_score + W_CONN_WEEK))

# +W_CONN_TODAY sent connections today (score only)
[ "$connections_today" -gt 0 ] && health_score=$((health_score + W_CONN_TODAY))

# +W_STREAK streak >= 3 days (score only)
[ "$streak" -ge 3 ] && health_score=$((health_score + W_STREAK))

# +W_DIVERSE diverse networking (score only)
if [ "$cat_recruiters_week" -gt 0 ] && [ "$cat_hiring_week" -gt 0 ] && [ "$cat_peers_week" -gt 0 ]; then
  health_score=$((health_score + W_DIVERSE))
fi

# Add negative reason for no connections
if [ "$connections_week" -eq 0 ]; then
  reason_text=$(get_str "no_connections_this_week" "No connections sent this week")
  score_reasons+=("{\"icon\":\"bad\",\"text\":\"$reason_text\"}")
fi

# ── LinkedIn network size (from cached browser scrape) ───────────────────────
network_count=0
network_cache_days=999
if [ -f "$NETWORK_CACHE" ]; then
  network_count=$(cat "$NETWORK_CACHE" | tr -d '[:space:]')
  network_cache_days=$(python3 -c "
import os, datetime
try:
  mt = os.path.getmtime('$NETWORK_CACHE')
  print((datetime.datetime.now() - datetime.datetime.fromtimestamp(mt)).days)
except: print(999)
" 2>/dev/null || echo "999")
fi
[ -z "$network_count" ] && network_count=0

# ── Post cache age ───────────────────────────────────────────────────────────
post_cache_days=999
if [ -f "$POST_CACHE" ]; then
  post_cache_days=$(python3 -c "
import os, datetime
try:
  mt = os.path.getmtime('$POST_CACHE')
  print((datetime.datetime.now() - datetime.datetime.fromtimestamp(mt)).days)
except: print(999)
" 2>/dev/null || echo "999")
fi

# ── Token expiry ─────────────────────────────────────────────────────────────
token_expires=""
token_days_left=999
if [ -f "$ENV_FILE" ]; then
  token_expires=$(grep '# Token expires' "$ENV_FILE" | grep -o '[0-9]\{4\}-[0-9]\{2\}-[0-9]\{2\}')
  if [ -n "$token_expires" ]; then
    token_days_left=$(python3 -c "
import datetime
try:
  d = datetime.datetime.strptime('$token_expires','%Y-%m-%d')
  print((d - datetime.datetime.now()).days)
except: print(999)
" 2>/dev/null || echo "999")
  fi
fi

# ── Build UI strings ─────────────────────────────────────────────────────────
ui_direction=$(get_str "direction" "ltr")
ui_cat1=$(get_str "cat1_label" "Recruiters")
ui_cat2=$(get_str "cat2_label" "Managers")
ui_cat3=$(get_str "cat3_label" "Peers")
ui_no_data=$(get_str "no_data" "NO DATA AVAILABLE")
ui_maint=$(get_str "maintenance" "maintenance")
ui_refresh=$(get_str "refresh_data" "Refresh data")
ui_update_network=$(get_str "update_network" "Update network count")
ui_update_post=$(get_str "update_post" "Update last post")
ui_renew_token=$(get_str "renew_token" "Renew LinkedIn token")
ui_activity=$(get_str "activity_label" "linkedin activity")
ui_conn_week=$(get_str "connections_this_week" "connections this week")
ui_score=$(get_str "score" "score")
ui_streak=$(get_str "streak_suffix" "d streak")
ui_today=$(get_str "today" "today")
ui_network=$(get_str "network" "network")
ui_accept=$(get_str "accept" "accept")

# Network cache status string
if [ "$network_cache_days" -eq 999 ]; then
  ui_network_status=$(get_str "never_updated" "Never updated")
elif [ "$network_cache_days" -eq 0 ]; then
  ui_network_status=$(get_str "updated_today" "Updated today")
elif [ "$network_cache_days" -eq 1 ]; then
  ui_network_status=$(get_str "updated_yesterday" "Updated yesterday")
else
  ui_network_status=$(get_str "updated_days_ago" "Updated {n} days ago" "$network_cache_days")
fi
[ "$network_cache_days" -gt 7 ] && ui_network_status="$ui_network_status$(get_str "update_needed" " - update needed")"

# Post cache status string
if [ "$post_cache_days" -eq 999 ]; then
  ui_post_status=$(get_str "never_updated" "Never updated")
elif [ "$post_cache_days" -eq 0 ]; then
  ui_post_status=$(get_str "updated_today" "Updated today")
elif [ "$post_cache_days" -eq 1 ]; then
  ui_post_status=$(get_str "updated_yesterday" "Updated yesterday")
else
  ui_post_status=$(get_str "updated_days_ago" "Updated {n} days ago" "$post_cache_days")
fi
[ "$post_cache_days" -gt 3 ] && ui_post_status="$ui_post_status$(get_str "update_needed" " - update needed")"

# Token status string
if [ -z "$token_expires" ]; then
  ui_token_status=$(get_str "not_configured" "Not configured")
elif [ "$token_days_left" -le 0 ]; then
  ui_token_status=$(get_str "token_expired" "Expired! ({date})" "" "$token_expires")
else
  ui_token_status=$(get_str "token_days_left" "In {n} days ({date})" "$token_days_left" "$token_expires")
fi

# Post display string
if [ "$last_post_days" -eq 999 ]; then
  post_display="-"
elif [ "$last_post_days" -eq 0 ]; then
  post_display=$(get_str "post_today" "Today")
elif [ "$last_post_days" -eq 1 ]; then
  post_display=$(get_str "post_yesterday" "Yesterday")
else
  post_display=$(get_str "post_days_ago" "{n} days ago" "$last_post_days")
fi

# ── Read connect button config ───────────────────────────────────────────────
connect_enabled=$(python3 -c "
import json
try:
  with open('$CONFIG_FILE') as f:
    cfg = json.load(f)
  print('true' if cfg.get('connect_button', {}).get('enabled', True) else 'false')
except: print('true')
" 2>/dev/null)

connect_label=$(python3 -c "
import json
try:
  with open('$CONFIG_FILE') as f:
    cfg = json.load(f)
  print(cfg.get('connect_button', {}).get('label', '+ Connect 25 people'))
except: print('+ Connect 25 people')
" 2>/dev/null)

connect_command=$(python3 -c "
import json, sys
try:
  with open('$CONFIG_FILE') as f:
    cfg = json.load(f)
  cmd = cfg.get('connect_button', {}).get('command', '')
  sys.stdout.write(cmd)
except: pass
" 2>/dev/null)

# ── Build JSON output ─────────────────────────────────────────────────────────
reasons_json=""
for i in "${!score_reasons[@]}"; do
  [ $i -gt 0 ] && reasons_json+=","
  reasons_json+="${score_reasons[$i]}"
done

# Escape special characters in strings for JSON
escape_json() {
  echo "$1" | python3 -c "import sys,json; print(json.dumps(sys.stdin.read().strip())[1:-1])" 2>/dev/null
}

safe_name=$(escape_json "$profile_name")
safe_photo=$(escape_json "$profile_photo")
safe_post_text=$(escape_json "$last_post_text")
safe_last_conn=$(escape_json "$last_connection_name")
safe_last_comp=$(escape_json "$last_connection_company")
safe_last_cat=$(escape_json "$last_connection_category")
safe_connect_cmd=$(escape_json "$connect_command")

# ── Scan for run summaries ───────────────────────────────────────────────────
summaries_json=""
summary_count=0
for sumfile in $(ls "$TRACKER_DIR"/*-summary.md 2>/dev/null | sort -r); do
  [ -f "$sumfile" ] || continue
  sum_date=$(basename "$sumfile" | grep -o '^[0-9]\{4\}-[0-9]\{2\}-[0-9]\{2\}')
  [ -z "$sum_date" ] && continue

  # Extract stats from the summary header
  sum_connected=$(grep -o '[0-9]* connected' "$sumfile" 2>/dev/null | head -1 | grep -o '[0-9]*')
  sum_reviewed=$(grep -o '[0-9]* reviewed\|Profiles reviewed: [0-9]*' "$sumfile" 2>/dev/null | head -1 | grep -o '[0-9]*' | tail -1)
  sum_cats=$(grep -o 'Categories:.*' "$sumfile" 2>/dev/null | head -1)
  sum_rec=$(echo "$sum_cats" | grep -o '[0-9]* recruiter' | grep -o '[0-9]*')
  sum_hm=$(echo "$sum_cats" | grep -o '[0-9]* hiring' | grep -o '[0-9]*')
  sum_peer=$(echo "$sum_cats" | grep -o '[0-9]* peer' | grep -o '[0-9]*')

  [ -z "$sum_connected" ] && sum_connected=0
  [ -z "$sum_reviewed" ] && sum_reviewed=0
  [ -z "$sum_rec" ] && sum_rec=0
  [ -z "$sum_hm" ] && sum_hm=0
  [ -z "$sum_peer" ] && sum_peer=0

  safe_sumpath=$(escape_json "$sumfile")

  [ $summary_count -gt 0 ] && summaries_json+=","
  summaries_json+="{\"date\":\"$sum_date\",\"file\":\"$safe_sumpath\",\"connected\":$sum_connected,\"reviewed\":$sum_reviewed,\"recruiters\":$sum_rec,\"hiring_managers\":$sum_hm,\"peers\":$sum_peer}"
  ((summary_count++))
done

json=$(cat <<EOF
{
  "health_score": $health_score,
  "connections_today": $connections_today,
  "connections_week": $connections_week,
  "connections_total": $connections_total,
  "streak": $streak,
  "last_post_days": $last_post_days,
  "last_post_display": "$post_display",
  "last_post_text": "$safe_post_text",
  "acceptance_rate": $acceptance_rate,
  "network_count": $network_count,
  "categories": {
    "recruiters": $cat_recruiters,
    "hiring_managers": $cat_hiring,
    "peers": $cat_peers,
    "recruiters_week": $cat_recruiters_week,
    "hiring_managers_week": $cat_hiring_week,
    "peers_week": $cat_peers_week
  },
  "last_connection": {
    "name": "$safe_last_conn",
    "company": "$safe_last_comp",
    "category": "$safe_last_cat"
  },
  "profile": {
    "name": "$safe_name",
    "photo": "$safe_photo"
  },
  "token_expires": "$token_expires",
  "token_days_left": $token_days_left,
  "network_cache_days": $network_cache_days,
  "post_cache_days": $post_cache_days,
  "score_reasons": [$reasons_json],
  "updated_at": "$(date '+%H:%M')",
  "week_start": "$WEEK_START",
  "today": "$TODAY",
  "ui": {
    "direction": "$ui_direction",
    "activity_label": "$ui_activity",
    "connections_this_week": "$ui_conn_week",
    "score_label": "$ui_score",
    "streak_suffix": "$ui_streak",
    "today_label": "$ui_today",
    "network_label": "$ui_network",
    "accept_label": "$ui_accept",
    "cat1_label": "$ui_cat1",
    "cat2_label": "$ui_cat2",
    "cat3_label": "$ui_cat3",
    "no_data": "$ui_no_data",
    "maintenance_title": "$ui_maint",
    "refresh_data": "$(escape_json "$ui_refresh")",
    "update_network": "$(escape_json "$ui_update_network")",
    "update_post": "$(escape_json "$ui_update_post")",
    "renew_token": "$(escape_json "$ui_renew_token")",
    "network_status": "$(escape_json "$ui_network_status")",
    "post_status": "$(escape_json "$ui_post_status")",
    "token_status": "$(escape_json "$ui_token_status")",
    "connect_enabled": $connect_enabled,
    "connect_label": "$(escape_json "$connect_label")",
    "connect_command": "$safe_connect_cmd",
    "run_history": "$(get_str "run_history" "Run History")",
    "view_summary": "$(get_str "view_summary" "View")"
  },
  "summaries": [$summaries_json]
}
EOF
)

echo "$json" > "$CACHE_FILE"
echo "$json"
