"""Youth Soccer Academy front end (D5): list, search, report, insert form.
All SQL is parameterized. Run with: python app.py"""
import pymysql
from flask import Flask, render_template, request

import db

app = Flask(__name__)

# D4 Query 12: the match_results view. Created here too so the app works
# straight after schema.sql and data.sql, without running queries.sql first.
MATCH_RESULTS_VIEW = """
CREATE OR REPLACE VIEW match_results AS
SELECT m.match_id, m.match_date, m.location,
       t1.name AS team_a, c1.final_score AS score_a,
       t2.name AS team_b, c2.final_score AS score_b,
       CASE WHEN c1.final_score > c2.final_score THEN t1.name
            WHEN c2.final_score > c1.final_score THEN t2.name
            ELSE 'Draw' END AS winner
FROM soccer_match m
JOIN competes_in c1 ON c1.match_id = m.match_id
JOIN competes_in c2 ON c2.match_id = m.match_id AND c1.team_id < c2.team_id
JOIN team t1 ON t1.team_id = c1.team_id
JOIN team t2 ON t2.team_id = c2.team_id
"""

# Base list of players with their team and positions (joins player, team, player_position).
PLAYER_SELECT = """
SELECT p.player_id, p.first_name, p.last_name, p.date_of_birth, t.name AS team,
       COALESCE(GROUP_CONCAT(pp.position ORDER BY pp.position SEPARATOR ', '), '') AS positions
FROM player p
JOIN team t ON t.team_id = p.team_id
LEFT JOIN player_position pp ON pp.player_id = p.player_id
"""
PLAYER_GROUP = " GROUP BY p.player_id, p.first_name, p.last_name, p.date_of_birth, t.name "

# D4 Query 13: standings built from the match_results view.
STANDINGS = """
WITH sides AS (
    SELECT team_a AS team, score_a AS scored, score_b AS allowed FROM match_results
    UNION ALL
    SELECT team_b, score_b, score_a FROM match_results
)
SELECT team, COUNT(*) AS played,
       SUM(scored > allowed) AS wins, SUM(scored = allowed) AS draws, SUM(scored < allowed) AS losses,
       SUM(scored) AS goals_for, SUM(allowed) AS goals_against,
       3 * SUM(scored > allowed) + SUM(scored = allowed) AS points
FROM sides
GROUP BY team
ORDER BY points DESC, goals_for - goals_against DESC, team
"""

# D4 Query 6: each team's top scorer, ties included (window function, PARTITION BY team).
TOP_SCORERS = """
WITH scorer AS (
    SELECT p.team_id, p.first_name, p.last_name, SUM(pi.goals) AS goals
    FROM player p
    JOIN plays_in pi ON pi.player_id = p.player_id
    GROUP BY p.team_id, p.player_id, p.first_name, p.last_name
),
ranked AS (
    SELECT s.*, RANK() OVER (PARTITION BY s.team_id ORDER BY s.goals DESC) AS team_rank
    FROM scorer s
)
SELECT t.name AS team, r.first_name, r.last_name, r.goals
FROM ranked r
JOIN team t ON t.team_id = r.team_id
WHERE r.team_rank = 1 AND r.goals > 0
ORDER BY r.team_id, r.last_name
"""


def teams():
    return db.query("SELECT team_id, name FROM team ORDER BY team_id")


@app.route("/")
def index():
    return render_template("index.html")


# Feature 1: list page, read live from MySQL.
@app.route("/players")
def players():
    rows = db.query(PLAYER_SELECT + PLAYER_GROUP + "ORDER BY p.player_id")
    return render_template("players.html", rows=rows)


# Feature 2: search / filter with a parameterized LIKE and an optional team filter.
@app.route("/search")
def search():
    name = request.args.get("name", "").strip()
    team_id = request.args.get("team_id", "").strip()
    rows = None
    if name or team_id:
        where, params = [], []
        if name:
            where.append("(p.first_name LIKE %s OR p.last_name LIKE %s)")
            params += [f"%{name}%", f"%{name}%"]
        if team_id:
            where.append("p.team_id = %s")
            params.append(team_id)
        sql = PLAYER_SELECT + " WHERE " + " AND ".join(where) + PLAYER_GROUP + "ORDER BY p.last_name, p.first_name"
        rows = db.query(sql, tuple(params))
    return render_template("search.html", rows=rows, name=name, team_id=team_id, teams=teams())


# Feature 3: report from D4 (view + CTE + GROUP BY, and a window function).
@app.route("/report")
def report():
    db.execute(MATCH_RESULTS_VIEW)
    return render_template(
        "report.html",
        standings=db.query(STANDINGS),
        scorers=db.query(TOP_SCORERS),
    )


# Feature 4: insert form. A foreign key to team; the database's own error is shown.
@app.route("/players/new", methods=["GET", "POST"])
def new_player():
    message, error, form = None, None, {}
    if request.method == "POST":
        form = {k: request.form.get(k, "").strip() for k in ("first_name", "last_name", "date_of_birth", "team_id", "position")}
        try:
            def work(cur):
                cur.execute(
                    "INSERT INTO player (first_name, last_name, date_of_birth, team_id) VALUES (%s, %s, %s, %s)",
                    (form["first_name"] or None, form["last_name"] or None, form["date_of_birth"] or None, form["team_id"] or None),
                )
                player_id = cur.lastrowid
                if form["position"]:
                    cur.execute("INSERT INTO player_position (player_id, position) VALUES (%s, %s)", (player_id, form["position"]))
                return player_id

            new_id = db.transaction(work)
            message = f"Added player {new_id}: {form['first_name']} {form['last_name']}."
            form = {}
        except pymysql.MySQLError as exc:
            code, text = exc.args[0], exc.args[1] if len(exc.args) > 1 else str(exc)
            error = f"MySQL error {code}: {text}"
    return render_template("new_player.html", message=message, error=error, form=form, teams=teams())


@app.errorhandler(pymysql.MySQLError)
def database_error(exc):
    return render_template("error.html", error=str(exc)), 500


if __name__ == "__main__":
    app.run(debug=True)
