#!/bin/bash
# Convert a LinkedIn summary markdown file to styled HTML and open in browser
# Usage: bash view-summary.sh <path-to-summary.md>

SUMMARY_FILE="$1"

if [ ! -f "$SUMMARY_FILE" ]; then
  echo "File not found: $SUMMARY_FILE"
  exit 1
fi

DATE=$(basename "$SUMMARY_FILE" | grep -o '^[0-9]\{4\}-[0-9]\{2\}-[0-9]\{2\}')
[ -z "$DATE" ] && DATE="Summary"

OUTPUT="/tmp/linkedin-summary-${DATE}.html"

python3 <<PYEOF
import re, html, sys

with open("$SUMMARY_FILE", "r") as f:
    md = f.read()

# Parse markdown tables to HTML tables
def md_table_to_html(match):
    lines = match.group(0).strip().split('\n')
    if len(lines) < 3:
        return match.group(0)

    headers = [c.strip() for c in lines[0].split('|')[1:-1]]
    rows = []
    for line in lines[2:]:
        if not line.strip():
            continue
        cells = [c.strip() for c in line.split('|')[1:-1]]
        rows.append(cells)

    h = '<table><thead><tr>'
    for hdr in headers:
        h += f'<th>{html.escape(hdr)}</th>'
    h += '</tr></thead><tbody>'
    for row in rows:
        h += '<tr>'
        for cell in row:
            h += f'<td>{html.escape(cell)}</td>'
        h += '</tr>'
    h += '</tbody></table>'
    return h

# Process content
content = md

# Convert tables
content = re.sub(r'(\|[^\n]+\|\n\|[-| :]+\|\n(?:\|[^\n]+\|\n?)*)', md_table_to_html, content)

# Convert headers
content = re.sub(r'^### (.+)$', r'<h3>\1</h3>', content, flags=re.MULTILINE)
content = re.sub(r'^## (.+)$', r'<h2>\1</h2>', content, flags=re.MULTILINE)

# Convert bold
content = re.sub(r'\*\*(.+?)\*\*', r'<strong>\1</strong>', content)

# Convert remaining lines to paragraphs
lines = content.split('\n')
processed = []
for line in lines:
    line = line.strip()
    if not line or line.startswith('<'):
        processed.append(line)
    else:
        processed.append(f'<p>{line}</p>')

body = '\n'.join(processed)

page = f"""<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>LinkedIn Run Summary - {html.escape("$DATE")}</title>
<style>
  * {{ margin: 0; padding: 0; box-sizing: border-box; }}
  body {{
    font-family: -apple-system, 'SF Pro Display', 'Segoe UI', sans-serif;
    background: #0a0e1a;
    color: #e2e8f0;
    padding: 40px;
    max-width: 900px;
    margin: 0 auto;
    line-height: 1.6;
  }}
  h2 {{
    font-size: 28px;
    font-weight: 800;
    color: #2dd4bf;
    margin: 0 0 8px;
    padding-bottom: 8px;
    border-bottom: 2px solid #1e293b;
  }}
  h3 {{
    font-size: 16px;
    font-weight: 600;
    color: #a8b8cc;
    margin: 24px 0 12px;
    text-transform: uppercase;
    letter-spacing: 0.05em;
  }}
  p {{
    margin: 6px 0;
    color: #a8b8cc;
    font-size: 14px;
  }}
  p strong {{ color: #e2e8f0; }}
  table {{
    width: 100%;
    border-collapse: collapse;
    margin: 12px 0 24px;
    font-size: 13px;
  }}
  thead th {{
    background: #111827;
    color: #2dd4bf;
    font-weight: 600;
    text-align: left;
    padding: 10px 12px;
    border-bottom: 2px solid #1e293b;
    font-size: 11px;
    text-transform: uppercase;
    letter-spacing: 0.08em;
  }}
  tbody td {{
    padding: 8px 12px;
    border-bottom: 1px solid #1e293b;
    color: #e2e8f0;
  }}
  tbody tr:hover {{ background: #111827; }}
  tbody tr:nth-child(even) {{ background: rgba(17,24,39,0.4); }}

  /* Category colors */
  tbody td:nth-child(5) {{ font-weight: 600; font-size: 11px; }}

  .badge {{
    display: inline-block;
    padding: 2px 8px;
    border-radius: 100px;
    font-size: 11px;
    font-weight: 600;
  }}
  .meta {{
    display: flex;
    gap: 16px;
    flex-wrap: wrap;
    margin: 16px 0;
  }}
  .meta-item {{
    background: #111827;
    border: 1px solid #1e293b;
    border-radius: 10px;
    padding: 12px 16px;
    display: flex;
    flex-direction: column;
    align-items: center;
    min-width: 100px;
  }}
  .meta-value {{
    font-family: 'SF Mono', monospace;
    font-size: 24px;
    font-weight: 700;
    color: #2dd4bf;
  }}
  .meta-label {{
    font-size: 10px;
    color: #6b7a8d;
    text-transform: uppercase;
    letter-spacing: 0.1em;
    margin-top: 4px;
  }}
  .back-link {{
    display: inline-block;
    margin-bottom: 24px;
    color: #6b7a8d;
    font-size: 12px;
    text-decoration: none;
  }}
</style>
</head>
<body>
{body}
<script>
  // Color-code category cells
  document.querySelectorAll('tbody td').forEach(td => {{
    const t = td.textContent.trim().toLowerCase();
    if (t === 'recruiter' || t === 'recruiters') {{
      td.style.color = '#60a5fa';
    }} else if (t === 'hiring-manager' || t === 'hiring-managers') {{
      td.style.color = '#2dd4bf';
    }} else if (t === 'peer' || t === 'peers') {{
      td.style.color = '#c084fc';
    }}
  }});
</script>
</body>
</html>"""

with open("$OUTPUT", "w") as f:
    f.write(page)

PYEOF

open "$OUTPUT"
