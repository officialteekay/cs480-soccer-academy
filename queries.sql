-- CS 480 Term Project, D4: Youth Soccer Academy queries
-- Run after schema.sql and data.sql: mysql -u root -p < queries.sql
USE soccer_academy;

-- Query 1 (Q1, R19): rank every player in the academy by total goals plus assists
WITH totals AS (
    SELECT p.player_id, p.first_name, p.last_name, t.name AS team,
           COALESCE(SUM(pi.goals), 0) AS goals,
           COALESCE(SUM(pi.assists), 0) AS assists
    FROM player p
    JOIN team t ON t.team_id = p.team_id
    LEFT JOIN plays_in pi ON pi.player_id = p.player_id
    GROUP BY p.player_id, p.first_name, p.last_name, t.name
)
SELECT RANK() OVER (ORDER BY goals + assists DESC) AS academy_rank,
       first_name, last_name, team, goals, assists, goals + assists AS goals_plus_assists
FROM totals
ORDER BY academy_rank, last_name;

-- Query 2 (Q2, R8): first and last names of all players on a specific team
SELECT p.first_name, p.last_name
FROM player p
JOIN team t ON t.team_id = p.team_id
WHERE t.name = 'U12 Lions'
ORDER BY p.last_name, p.first_name;

-- Query 3 (Q3, R14, R16): for a specific match, the competing teams, the location, and each final score
SELECT m.match_id, m.match_date, m.location, t.name AS team, c.final_score
FROM soccer_match m
JOIN competes_in c ON c.match_id = m.match_id
JOIN team t ON t.team_id = c.team_id
WHERE m.match_id = 1
ORDER BY c.final_score DESC;

-- Query 4 (Q4, R3, R4, R10): names, emails, and phone numbers of the parents of a specific player
SELECT p.first_name, p.last_name, par.name AS parent, par.email,
       GROUP_CONCAT(ph.phone ORDER BY ph.phone SEPARATOR ', ') AS phones
FROM player p
JOIN parent_of po ON po.player_id = p.player_id
JOIN parent par ON par.parent_id = po.parent_id
JOIN parent_phone ph ON ph.parent_id = par.parent_id
WHERE p.player_id = 29
GROUP BY p.player_id, p.first_name, p.last_name, par.parent_id, par.name, par.email;

-- Query 5 (Q5, R19): total passes and tackles completed by a specific player in a specific match
SELECT p.first_name, p.last_name, m.match_date, m.location,
       pi.passes_completed, pi.tackles_completed
FROM plays_in pi
JOIN player p ON p.player_id = pi.player_id
JOIN soccer_match m ON m.match_id = pi.match_id
WHERE pi.player_id = 54 AND pi.match_id = 16;

-- Query 6 (R8, R19): each team's top scorer, ties included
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
ORDER BY r.team_id, r.last_name;

-- Query 7 (R15, R16): each team's matches in date order with a running total of goals scored
SELECT t.name AS team, m.match_date, c.final_score,
       ROW_NUMBER() OVER (PARTITION BY c.team_id ORDER BY m.match_date, m.match_id) AS match_no,
       SUM(c.final_score) OVER (PARTITION BY c.team_id ORDER BY m.match_date, m.match_id) AS running_goals
FROM competes_in c
JOIN team t ON t.team_id = c.team_id
JOIN soccer_match m ON m.match_id = c.match_id
ORDER BY c.team_id, match_no;

-- Query 8 (R12, R13): teams that are managed by more than one coach
SELECT t.name AS team, COUNT(*) AS coaches,
       GROUP_CONCAT(c.name ORDER BY c.coach_id SEPARATOR ', ') AS coach_names
FROM team t
JOIN coach c ON c.team_id = t.team_id
GROUP BY t.team_id, t.name
HAVING COUNT(*) > 1
ORDER BY t.team_id;

-- Query 9 (R19): players who average more than 20 completed passes over at least two matches
SELECT p.first_name, p.last_name, COUNT(*) AS matches,
       ROUND(AVG(pi.passes_completed), 1) AS avg_passes
FROM player p
JOIN plays_in pi ON pi.player_id = p.player_id
GROUP BY p.player_id, p.first_name, p.last_name
HAVING COUNT(*) >= 2 AND AVG(pi.passes_completed) > 20
ORDER BY avg_passes DESC;

-- Query 10 (R18, R15): players who have not played in any match yet, kept by a LEFT JOIN
SELECT p.first_name, p.last_name, t.name AS team
FROM player p
JOIN team t ON t.team_id = p.team_id
LEFT JOIN plays_in pi ON pi.player_id = p.player_id
WHERE pi.player_id IS NULL
ORDER BY t.team_id, p.last_name;

-- Query 11 (R19): players whose season goals are above the average for players who have played
SELECT p.first_name, p.last_name, SUM(pi.goals) AS goals
FROM player p
JOIN plays_in pi ON pi.player_id = p.player_id
GROUP BY p.player_id, p.first_name, p.last_name
HAVING SUM(pi.goals) > (
    SELECT AVG(season_goals)
    FROM (SELECT SUM(goals) AS season_goals FROM plays_in GROUP BY player_id) AS per_player
)
ORDER BY goals DESC, p.last_name;

-- Query 12 (R14, R16): view with one row per match, both teams, both scores, and the winner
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
JOIN team t2 ON t2.team_id = c2.team_id;

SELECT * FROM match_results ORDER BY match_date, match_id;

-- Query 13 (R15, R16): standings table built from the match_results view, 3 points for a win and 1 for a draw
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
ORDER BY points DESC, goals_for - goals_against DESC, team;

-- Query 14 (R8, R10, R19): add a new player through the team foreign key, then delete the player and show what ON DELETE CASCADE removed
INSERT INTO player (first_name, last_name, date_of_birth, team_id)
VALUES ('Jordan', 'Mbeki', '2015-04-02', (SELECT team_id FROM team WHERE name = 'U12 Lions'));
SET @new_player = LAST_INSERT_ID();
INSERT INTO player_position (player_id, position) VALUES (@new_player, 'winger');
INSERT INTO parent_of (parent_id, player_id) VALUES (1, @new_player);
INSERT INTO plays_in (player_id, match_id, goals, assists, passes_completed, tackles_completed)
SELECT @new_player, MIN(c.match_id), 0, 0, 7, 1
FROM competes_in c JOIN team t ON t.team_id = c.team_id WHERE t.name = 'U12 Lions';

SELECT 'before delete' AS moment,
       (SELECT COUNT(*) FROM player WHERE player_id = @new_player) AS player_rows,
       (SELECT COUNT(*) FROM player_position WHERE player_id = @new_player) AS position_rows,
       (SELECT COUNT(*) FROM parent_of WHERE player_id = @new_player) AS parent_links,
       (SELECT COUNT(*) FROM plays_in WHERE player_id = @new_player) AS stat_rows;

DELETE FROM player WHERE player_id = @new_player;

SELECT 'after delete' AS moment,
       (SELECT COUNT(*) FROM player WHERE player_id = @new_player) AS player_rows,
       (SELECT COUNT(*) FROM player_position WHERE player_id = @new_player) AS position_rows,
       (SELECT COUNT(*) FROM parent_of WHERE player_id = @new_player) AS parent_links,
       (SELECT COUNT(*) FROM plays_in WHERE player_id = @new_player) AS stat_rows;

-- Query 15 (R14, R16, R17, R19): record a whole new match in one transaction so it is never saved with only one team or with no players
START TRANSACTION;
INSERT INTO soccer_match (match_date, location) VALUES ('2026-11-21', 'Union Park Field 2');
SET @new_match = LAST_INSERT_ID();
INSERT INTO competes_in (team_id, match_id, final_score) VALUES
    ((SELECT team_id FROM team WHERE name = 'U12 Lions'), @new_match, 2),
    ((SELECT team_id FROM team WHERE name = 'U12 Tigers'), @new_match, 1);
INSERT INTO plays_in (player_id, match_id, goals, assists, passes_completed, tackles_completed) VALUES
    (34, @new_match, 2, 0, 16, 2),
    (35, @new_match, 0, 1, 12, 4),
    (38, @new_match, 1, 0, 14, 3),
    (39, @new_match, 0, 0, 9, 6);
COMMIT;

SELECT * FROM match_results WHERE match_id = @new_match;
