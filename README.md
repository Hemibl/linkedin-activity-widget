# LinkedIn Activity Widget for Übersicht

A desktop widget that tracks your LinkedIn networking activity - connections, posting cadence, and overall career health score.

![Dark theme widget](https://img.shields.io/badge/theme-dark-1a1a2e?style=flat-square) ![macOS](https://img.shields.io/badge/platform-macOS-333?style=flat-square) ![Übersicht](https://img.shields.io/badge/Übersicht-widget-2dd4bf?style=flat-square)

## Features

- **Health Score** - Composite score based on posting and networking activity
- **Connection Tracking** - Daily, weekly, and total connections with streak tracking
- **Category Breakdown** - Track connections by type (recruiters, managers, peers)
- **Acceptance Rate** - Monitor your connection request success rate
- **Post Tracking** - Days since last LinkedIn post
- **Token Management** - OAuth token expiry warnings
- **Drag & Drop** - Position the widget anywhere on your desktop
- **Multi-language** - English and Hebrew (RTL) support
- **Fully Configurable** - All settings in a single `config.json`

## Requirements

- **macOS** with [Übersicht](http://tracesof.net/uebersicht/) installed
- **Python 3** (pre-installed on macOS)
- **bash** (pre-installed on macOS)
- **LinkedIn OAuth Token** (optional, for profile photo)

## Installation

### 1. Install Übersicht

Download from [tracesof.net/uebersicht](http://tracesof.net/uebersicht/) or:

```bash
brew install --cask ubersicht
```

### 2. Clone the widget

```bash
cd "$HOME/Library/Application Support/Übersicht/widgets"
git clone https://github.com/YOUR_USERNAME/linkedin-activity.git
```

### 3. Run setup

```bash
cd linkedin-activity
bash setup.sh
```

The setup wizard will ask for:
- **Language** (English or Hebrew)
- **Tracker directory** (where connection logs are stored)
- **LinkedIn OAuth token** (optional, for profile photo)
- **Connect button** (enable/disable)

## Configuration

All settings are in `config.json`:

```json
{
  "language": "en",
  "refresh_interval_ms": 3600000,
  "tracker_dir": "~/.linkedin-tracker",
  "token_env_file": "~/.linkedin-tracker/.env",
  "posts_dir": "~/Documents/linkedin-posts",
  "connect_button": {
    "enabled": false,
    "label": "+ Connect 25 people",
    "command": "your-custom-command-here"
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
```

### Language

Set `"language"` to `"en"` (English) or `"he"` (Hebrew/RTL). Add your own language by creating a file in `lang/` based on `lang/en.json`.

### Health Score Weights

Customize what contributes to your health score by adjusting the weights (out of 100 total):

| Factor | Default Weight |
|--------|---------------|
| Posted this week | 30 |
| Posted in last 14 days | 10 |
| Sent connections this week | 25 |
| Sent connections today | 15 |
| Streak of 3+ days | 10 |
| Diverse category networking | 10 |

### Connect Button

The connect button can run any shell command. Set `"enabled": false` to hide it entirely. The default command opens Terminal and runs a Claude Code skill, but you can customize it to anything.

## Connection Log Format

Connection logs are stored as daily files in the tracker directory:

```
~/.linkedin-tracker/2026-03-17.log
```

Each line is pipe-separated:

```
timestamp | name | title | company | url | category | status
```

Example:
```
14:30 | Jane Smith | VP Engineering | Acme Corp | linkedin.com/in/janesmith | hiring-manager | connected
14:35 | Bob Jones | Talent Acquisition | BigCo | linkedin.com/in/bobjones | recruiter | connected
```

### Categories

Built-in categories (customizable in config):
- `recruiter` / `recruiters`
- `hiring-manager` / `hiring-managers` / `product-managers`
- `peer` / `peers` / `ops-leaders`

### Status Values

- `connected` - Connection request sent successfully
- `with_note` - Connection sent with a note
- `skipped` - Person was skipped (counted for acceptance rate)

## LinkedIn OAuth Token

The token enables your profile photo and name in the widget header.

1. Go to [LinkedIn OAuth Token Generator](https://www.linkedin.com/developers/tools/oauth/token-generator)
2. Select the `openid` and `profile` scopes
3. Copy the generated token
4. Either run `bash setup.sh` or manually create a `.env` file:

```bash
# In your tracker directory or wherever token_env_file points to:
LINKEDIN_ACCESS_TOKEN=your_token_here
# Token expires: 2026-05-17
```

Tokens expire after 60 days. The widget will warn you when it's close to expiry.

## Post Tracking

The widget tracks your last LinkedIn post from two sources:

1. **Post cache** - `~/.linkedin-tracker/last-post-cache.json` (updated by the scrape script)
2. **Local posts** - Markdown files in `~/Documents/linkedin-posts/` (e.g., `2026-03-17-post-title.md`)

To manually update the post cache:
```bash
bash scrape-last-post.sh 2026-03-17 "My post text preview..."
```

## File Structure

```
linkedin-activity/
├── config.json          # User configuration
├── index.jsx            # Widget UI (React/JSX)
├── fetch-data.sh        # Data aggregation script
├── scrape-last-post.sh  # Post cache utility
├── setup.sh             # First-time setup wizard
├── lang/
│   ├── en.json          # English strings
│   └── he.json          # Hebrew strings
└── README.md            # This file
```

## Adding a New Language

1. Copy `lang/en.json` to `lang/xx.json` (your language code)
2. Translate all values (keep the keys as-is)
3. Set `"direction"` to `"rtl"` or `"ltr"` as needed
4. Update `config.json`: `"language": "xx"`

## Troubleshooting

**Widget shows "NO DATA AVAILABLE"**
- Make sure the tracker directory exists: `mkdir -p ~/.linkedin-tracker`
- Check that `fetch-data.sh` runs: `bash fetch-data.sh`
- Look for errors in the output

**Profile photo not showing**
- Verify your OAuth token is valid and not expired
- Check the `.env` file path in `config.json`
- Try refreshing from the maintenance panel (gear icon)

**Widget not appearing**
- Make sure Übersicht is running
- Check Übersicht preferences for the widgets directory
- Try refreshing all widgets from the Übersicht menu bar

## License

MIT
