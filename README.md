# CS 480 Term Project: Youth Soccer Academy Database

CS 480 Database Systems, Fall 2026, UIC.

Team: Anthony Salgado, Romarcx Corpuz, Daniel Kolawole, Tio Oguntade

A MySQL database for a youth soccer academy that tracks players, parents, coaches, teams, matches, final scores, and per-match player stats.

## Repository layout

```
schema.sql      creates the soccer_academy database and all 10 tables (D3)
data.sql        sample data, 20+ rows in every main table (D3)
queries.sql     D4 queries (coming in M4)
docs/           D1 to D5 PDFs
```

## Setup

Requires MySQL 8. Run as root or another user who can create databases and triggers.

```
mysql -u root -p < schema.sql
mysql -u root -p < data.sql
```

`schema.sql` drops and recreates the `soccer_academy` database, so both commands can be rerun at any time to reset the data.

Quick check:

```
mysql -u root -p soccer_academy -e "SELECT COUNT(*) FROM player;"
```

This should return 80.

## Tables

team, player, player_position, parent, parent_phone, parent_of, coach, soccer_match, competes_in, plays_in

The table is named `soccer_match` because `MATCH` is a reserved word in MySQL.
