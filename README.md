# CS 480 Term Project: Youth Soccer Academy Database

CS 480 Database Systems, Fall 2026, UIC.

Team: Anthony Salgado, Romarcx Corpuz, Daniel Kolawole, Tio Oguntade

A MySQL database for a youth soccer academy that tracks players, parents, coaches, teams, matches, final scores, and per-match player stats.

## Repository layout

```
schema.sql      creates the soccer_academy database and all 10 tables (D3)
data.sql        sample data, 20+ rows in every main table (D3)
queries.sql     D4 queries (15 queries, tagged with the requirements they answer)
app.py          D5 front end: Flask app with four pages
db.py           small helper that runs parameterized SQL through PyMySQL
templates/      HTML pages for the front end
requirements.txt  Python packages for the front end
docs/           D1 to D4 PDFs
```

## Setup

Requires MySQL 8. Run as root or another user who can create databases and triggers.

```
mysql -u root -p < schema.sql
mysql -u root -p < data.sql
```

`schema.sql` drops and recreates the `soccer_academy` database, so both commands can be rerun at any time to reset the data.

To run the D4 queries and see their results:

```
mysql -u root -p < queries.sql
```

Quick check:

```
mysql -u root -p soccer_academy -e "SELECT COUNT(*) FROM player;"
```

This should return 80.

## Tables

team, player, player_position, parent, parent_phone, parent_of, coach, soccer_match, competes_in, plays_in

The table is named `soccer_match` because `MATCH` is a reserved word in MySQL.

## Front end (D5)

Requires Python 3.9 or newer and the MySQL database above (run `schema.sql` and `data.sql` first).

Install, from the repository folder:

```
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
```

Configure the connection with environment variables. These are the defaults, so set only the ones that differ on your machine (the password is almost always the one to set):

```
export DB_HOST=127.0.0.1
export DB_PORT=3306
export DB_USER=root
export DB_PASSWORD=your_mysql_password
export DB_NAME=soccer_academy
```

Run:

```
python app.py
```

Then open http://127.0.0.1:5000 in a browser.

The four features:

1. **Players** (`/players`): every player with team and positions, read live from MySQL.
2. **Search** (`/search`): players by name and/or team, using a parameterized `LIKE`.
3. **Report** (`/report`): league standings (D4 Query 13, built on the `match_results` view) and each team's top scorer (D4 Query 6).
4. **Add player** (`/players/new`): inserts a player with a team foreign key. A bad team ID or a missing field shows MySQL's own error on the page instead of crashing.

All SQL uses `%s` placeholders with parameters. There is no ORM.
