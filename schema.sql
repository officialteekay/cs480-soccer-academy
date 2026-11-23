-- CS 480 Term Project, D3: Youth Soccer Academy
-- Run on a clean MySQL 8 server: mysql -u root -p < schema.sql

DROP DATABASE IF EXISTS soccer_academy;
CREATE DATABASE soccer_academy CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE soccer_academy;

-- R6
CREATE TABLE team (
    team_id INT AUTO_INCREMENT,
    name    VARCHAR(50) NOT NULL,
    PRIMARY KEY (team_id)
);

-- R1, R8 (plays_for is 1:N, so team_id lives here, NOT NULL because every player has exactly one team)
CREATE TABLE player (
    player_id     INT AUTO_INCREMENT,
    first_name    VARCHAR(40) NOT NULL,
    last_name     VARCHAR(40) NOT NULL,
    date_of_birth DATE        NOT NULL,
    team_id       INT         NOT NULL,
    PRIMARY KEY (player_id),
    FOREIGN KEY (team_id) REFERENCES team (team_id) ON DELETE RESTRICT
);

-- R2 (multivalued attribute)
CREATE TABLE player_position (
    player_id INT,
    position  VARCHAR(20),
    PRIMARY KEY (player_id, position),
    FOREIGN KEY (player_id) REFERENCES player (player_id) ON DELETE CASCADE,
    CHECK (position IN ('goalkeeper', 'defender', 'midfielder', 'winger', 'striker'))
);

-- R3
CREATE TABLE parent (
    parent_id INT AUTO_INCREMENT,
    name      VARCHAR(80)  NOT NULL,
    email     VARCHAR(100) NOT NULL,
    PRIMARY KEY (parent_id)
);

-- R4 (multivalued attribute)
CREATE TABLE parent_phone (
    parent_id INT,
    phone     VARCHAR(20),
    PRIMARY KEY (parent_id, phone),
    FOREIGN KEY (parent_id) REFERENCES parent (parent_id) ON DELETE CASCADE
);

-- R10, R11 (M:N)
CREATE TABLE parent_of (
    parent_id INT,
    player_id INT,
    PRIMARY KEY (parent_id, player_id),
    FOREIGN KEY (parent_id) REFERENCES parent (parent_id) ON DELETE CASCADE,
    FOREIGN KEY (player_id) REFERENCES player (player_id) ON DELETE CASCADE
);

-- R5, R12 (coaches is 1:N, so team_id lives here, NOT NULL because every coach has exactly one team)
CREATE TABLE coach (
    coach_id INT AUTO_INCREMENT,
    name     VARCHAR(80)  NOT NULL,
    email    VARCHAR(100) NOT NULL,
    phone    VARCHAR(20)  NOT NULL,
    team_id  INT          NOT NULL,
    PRIMARY KEY (coach_id),
    FOREIGN KEY (team_id) REFERENCES team (team_id) ON DELETE RESTRICT
);

-- R7 (named soccer_match because MATCH is a reserved word in MySQL)
CREATE TABLE soccer_match (
    match_id   INT AUTO_INCREMENT,
    match_date DATE         NOT NULL,
    location   VARCHAR(80)  NOT NULL,
    PRIMARY KEY (match_id)
);

-- R14, R15, R16 (M:N with relationship attribute final_score)
CREATE TABLE competes_in (
    team_id     INT,
    match_id    INT,
    final_score INT NOT NULL,
    PRIMARY KEY (team_id, match_id),
    FOREIGN KEY (team_id)  REFERENCES team (team_id)          ON DELETE RESTRICT,
    FOREIGN KEY (match_id) REFERENCES soccer_match (match_id) ON DELETE CASCADE,
    CHECK (final_score >= 0)
);

-- R17, R18, R19 (M:N with relationship attributes for the stats)
CREATE TABLE plays_in (
    player_id         INT,
    match_id          INT,
    goals             INT NOT NULL DEFAULT 0,
    assists           INT NOT NULL DEFAULT 0,
    passes_completed  INT NOT NULL DEFAULT 0,
    tackles_completed INT NOT NULL DEFAULT 0,
    PRIMARY KEY (player_id, match_id),
    FOREIGN KEY (player_id) REFERENCES player (player_id)       ON DELETE CASCADE,
    FOREIGN KEY (match_id)  REFERENCES soccer_match (match_id)  ON DELETE CASCADE,
    CHECK (goals >= 0 AND assists >= 0 AND passes_completed >= 0 AND tackles_completed >= 0)
);

-- R14: a match cannot have more than two teams. The primary key already stops the same team twice.
DELIMITER //
CREATE TRIGGER competes_in_max_two_insert
BEFORE INSERT ON competes_in
FOR EACH ROW
BEGIN
    IF (SELECT COUNT(*) FROM competes_in WHERE match_id = NEW.match_id) >= 2 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'R14: this match already has two teams';
    END IF;
END//

CREATE TRIGGER competes_in_max_two_update
BEFORE UPDATE ON competes_in
FOR EACH ROW
BEGIN
    IF NEW.match_id <> OLD.match_id
       AND (SELECT COUNT(*) FROM competes_in WHERE match_id = NEW.match_id) >= 2 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'R14: this match already has two teams';
    END IF;
END//
DELIMITER ;
