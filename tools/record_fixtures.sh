#!/bin/sh
# Records real answers of the three public services into Resources/fixtures, so that the automated tests
# and the demonstration data run without a network. Re-run to refresh them; the files keep the raw answers.
# Nominatim usage policy: at most one request per second, with an identifying User-Agent.
cd "$(dirname "$0")/../Resources/fixtures" || exit 1
UA="Expedition-Demo/1.0 (4D desktop sample application)"

# code|search query for OpenStreetMap|latitude|longitude for Open-Meteo (from the recorded Nominatim answer)
while IFS='|' read -r code query; do
	[ -z "$code" ] && continue
	curl -s -m 20 -H "User-Agent: $UA" -o "nominatim-$code.json" \
		"https://nominatim.openstreetmap.org/search?format=jsonv2&addressdetails=1&limit=5&q=$(printf '%s' "$query" | sed 's/ /+/g; s/,/%2C/g')"
	echo "nominatim $code: $(python3 -c "import json,sys;d=json.load(open('nominatim-$code.json'));print(len(d),'result(s); first:',d[0]['display_name'] if d else '-')" 2>/dev/null || echo 'no JSON')"
	sleep 1.2
done <<'EOF'
DOL|Cortina d'Ampezzo, Italy
VAT|Skaftafell, Iceland
LOF|Svolvær, Norway
TOR|Puerto Natales, Chile
ANN|Pokhara, Nepal
ATL|Imlil, Morocco
EOF

# Open-Meteo historical daily climate, five full years, at the coordinates of the first recorded Nominatim result.
for code in DOL VAT LOF TOR ANN ATL; do
	coords=$(python3 -c "import json;d=json.load(open('nominatim-$code.json'));print(d[0]['lat']+' '+d[0]['lon'])" 2>/dev/null)
	if [ -z "$coords" ]; then
		echo "open-meteo $code: no coordinates recorded, skipped"
		continue
	fi
	set -- $coords
	curl -s -m 60 -o "archive-$code.json" \
		"https://archive-api.open-meteo.com/v1/archive?latitude=$1&longitude=$2&start_date=2021-01-01&end_date=2025-12-31&daily=temperature_2m_mean,temperature_2m_min,precipitation_sum&timezone=UTC"
	echo "open-meteo $code at $1, $2: $(python3 -c "import json;d=json.load(open('archive-$code.json'));print(len(d['daily']['time']),'days')" 2>/dev/null || echo 'no JSON')"
done

# Nager.Date public holidays. Nepal has no data (HTTP 204): the application then reports that no calendar is known.
for country in IT IS NO CL MA NP; do
	for year in 2026 2027; do
		status=$(curl -s -m 20 -o "nager-$country-$year.json" -w "%{http_code}" "https://date.nager.at/api/v3/PublicHolidays/$year/$country")
		if [ "$status" = "200" ]; then
			echo "nager $country $year: $(python3 -c "import json;print(len(json.load(open('nager-$country-$year.json'))),'holidays')")"
		else
			rm -f "nager-$country-$year.json"
			echo "nager $country $year: HTTP $status, nothing recorded"
		fi
	done
done
