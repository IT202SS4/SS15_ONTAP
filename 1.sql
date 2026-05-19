CREATE DATABASE f1_championship;
USE f1_championship;

-- Bảng teams
CREATE TABLE teams (
    team_id INT AUTO_INCREMENT PRIMARY KEY,
    team_name VARCHAR(100) NOT NULL,
    hq_country VARCHAR(50) NOT NULL,
    budget_cap DECIMAL(15,2) NOT NULL,
    current_rank INT DEFAULT 0
);

-- Bảng drivers
CREATE TABLE drivers (
    driver_id INT AUTO_INCREMENT PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    driver_number INT UNIQUE NOT NULL,
    nationality VARCHAR(50) NOT NULL,
    annual_salary DECIMAL(12,2) NOT NULL,
    team_id INT,
    FOREIGN KEY (team_id) REFERENCES teams(team_id)
);

-- Bảng constructors_championship
CREATE TABLE constructors_championship (
    championship_id INT AUTO_INCREMENT PRIMARY KEY,
    season_year YEAR NOT NULL,
    team_id INT,
    total_points DECIMAL(5,1) DEFAULT 0.0,
    FOREIGN KEY (team_id) REFERENCES teams(team_id)
);

-- Bảng races
CREATE TABLE races (
    race_id INT AUTO_INCREMENT PRIMARY KEY,
    race_name VARCHAR(100) NOT NULL,
    circuit_name VARCHAR(100) NOT NULL,
    race_date DATETIME NOT NULL,
    race_status VARCHAR(30) DEFAULT 'Scheduled'
);

-- Bảng race_results
CREATE TABLE race_results (
    result_id INT AUTO_INCREMENT PRIMARY KEY,
    driver_id INT,
    race_id INT,
    grid_position INT NOT NULL,
    finish_position INT,
    points_earned DECIMAL(4,1) DEFAULT 0.0,
    fastest_lap_speed DECIMAL(5,2) DEFAULT 0.00,
    FOREIGN KEY (driver_id) REFERENCES drivers(driver_id),
    FOREIGN KEY (race_id) REFERENCES races(race_id)
);

-- Teams
INSERT INTO teams(team_name,hq_country,budget_cap,current_rank) VALUES
('Red Bull Racing','Austria',500000000,1),
('Mercedes','Germany',480000000,2),
('Ferrari','Italy',470000000,3),
('McLaren','UK',450000000,4),
('Aston Martin','UK',430000000,5);

-- Drivers
INSERT INTO drivers(full_name,driver_number,nationality,annual_salary,team_id) VALUES
('Max Verstappen',1,'Dutch',25000000,1),
('Lewis Hamilton',44,'British',30000000,2),
('Charles Leclerc',16,'Monaco',20000000,3),
('Lando Norris',4,'British',15000000,4),
('Fernando Alonso',14,'Spanish',12000000,5);

-- Constructors Championship
INSERT INTO constructors_championship(season_year,team_id,total_points) VALUES
(2026,1,120.0),
(2026,2,110.0),
(2026,3,95.0),
(2026,4,80.0),
(2026,5,70.0);

-- Races
INSERT INTO races(race_name,circuit_name,race_date,race_status) VALUES
('Bahrain GP','Sakhir Circuit','2026-03-10 15:00:00','Finished'),
('Monaco GP','Monte Carlo','2026-05-20 14:00:00','Scheduled'),
('Silverstone GP','Silverstone Circuit','2026-07-15 16:00:00','Scheduled'),
('Suzuka GP','Suzuka Circuit','2026-09-05 13:00:00','Scheduled'),
('Monza GP','Monza Circuit','2026-10-01 14:00:00','Scheduled');

-- Race Results (ví dụ Bahrain GP)
INSERT INTO race_results(driver_id,race_id,grid_position,finish_position,points_earned,fastest_lap_speed) VALUES
(1,1,2,1,26.0,241.50), 
(2,1,1,2,18.0,239.00),
(3,1,3,3,15.0,238.00),
(4,1,4,NULL,0.0,0.00),
(5,1,5,4,12.0,237.50);

-- cau 2
SET SQL_SAFE_UPDATES = 1;
UPDATE drivers
SET annual_salary = annual_salary * 1.10
WHERE nationality = 'British'
AND driver_id IN (
    SELECT driver_id
    FROM race_results
    GROUP BY driver_id
    HAVING AVG(points_earned) > 15.0
);


DELETE FROM race_results
WHERE finish_position > 20;

-- phan3
-- Câu 1
SELECT full_name, driver_number, nationality
FROM drivers
WHERE annual_salary > 20000000 OR nationality = 'Dutch';

-- Câu 2
SELECT team_name, hq_country
FROM teams
WHERE current_rank BETWEEN 1 AND 3
AND (hq_country LIKE 'M%' OR hq_country LIKE 'G%');

-- Câu 3
SELECT race_id, race_name, race_date
FROM races
ORDER BY race_date DESC
LIMIT 2 OFFSET 2;

-- phan 4
-- Câu 1
SELECT d.full_name, t.team_name,
       SUM(rr.points_earned) AS total_points,
       MAX(rr.fastest_lap_speed) AS fastest_lap
FROM drivers d
JOIN teams t ON d.team_id = t.team_id
JOIN race_results rr ON d.driver_id = rr.driver_id
GROUP BY d.driver_id;

-- Câu 2
SELECT t.team_name, SUM(rr.points_earned) AS team_total_points
FROM teams t
JOIN drivers d ON t.team_id = d.team_id
JOIN race_results rr ON d.driver_id = rr.driver_id
GROUP BY t.team_id
HAVING SUM(rr.points_earned) > 50;

-- Câu 3
SELECT driver_id, full_name, annual_salary
FROM drivers
WHERE annual_salary = (
    SELECT MAX(annual_salary) FROM drivers
);

-- phan 5
-- Composite Index
CREATE INDEX idx_driver_perf
ON race_results(finish_position, points_earned);

-- View
CREATE VIEW view_team_financials AS
SELECT t.team_name,
       COUNT(d.driver_id) AS total_drivers,
       SUM(d.annual_salary) AS total_salary
FROM teams t
JOIN drivers d ON t.team_id = d.team_id
WHERE d.annual_salary > 0
GROUP BY t.team_id;

-- phan 6
-- Câu 1
DELIMITER //
CREATE TRIGGER tg_insert_incident_report
AFTER UPDATE ON maintenance_orders
FOR EACH ROW
BEGIN
    IF NEW.order_status = 'Executed' AND OLD.order_status <> 'Executed' THEN
        INSERT INTO incident_reports (log_id, engineer_id, root_cause, reported_time)
        VALUES (NEW.log_id, NEW.engineer_id, 'System check completed', NOW());
    END IF;
END //
DELIMITER ;
-- Câu 2
DELIMITER //
CREATE TRIGGER tg_bonus_safety_rating
AFTER INSERT ON maintenance_orders
FOR EACH ROW
BEGIN
    IF NEW.order_status = 'Executed' THEN
        UPDATE engineers
        SET safety_rating = 
            CASE 
                WHEN safety_rating + 0.1 > 5.0 THEN 5.0
                ELSE safety_rating + 0.1
            END
        WHERE engineer_id = NEW.engineer_id;
    END IF;
END //
DELIMITER ;
-- Phan 7
-- Câu 1
DELIMITER //
CREATE PROCEDURE proc_evaluate_driver(IN p_driver_id INT)
BEGIN
    DECLARE total_driver_points DECIMAL(10,2);

    SELECT SUM(points_earned)
    INTO total_driver_points
    FROM race_results
    WHERE driver_id = p_driver_id;

    IF total_driver_points > 100 THEN
        SELECT 'World Champion Class' AS evaluation;

    ELSEIF total_driver_points BETWEEN 50 AND 100 THEN
        SELECT 'Podium Contender' AS evaluation;

    ELSE
        SELECT 'Midfield Driver' AS evaluation;
    END IF;
END //
DELIMITER ;


-- Câu 2
DELIMITER //
CREATE PROCEDURE proc_transfer_driver(
    IN p_driver_id INT,
    IN p_new_team_id INT
)
BEGIN
    DECLARE v_old_team_id INT;
    DECLARE v_total_salary DECIMAL(15,2);
    DECLARE v_budget_cap DECIMAL(15,2);

    START TRANSACTION;

    SELECT team_id
    INTO v_old_team_id
    FROM drivers
    WHERE driver_id = p_driver_id;

    UPDATE drivers
    SET team_id = p_new_team_id
    WHERE driver_id = p_driver_id;

    CREATE TABLE IF NOT EXISTS driver_transfer_history (
        transfer_id INT AUTO_INCREMENT PRIMARY KEY,
        driver_id INT,
        old_team_id INT,
        new_team_id INT,
        transfer_date DATETIME
    );

    INSERT INTO driver_transfer_history (
        driver_id,
        old_team_id,
        new_team_id,
        transfer_date
    )
    VALUES (
        p_driver_id,
        v_old_team_id,
        p_new_team_id,
        NOW()
    );

    SELECT SUM(annual_salary)
    INTO v_total_salary
    FROM drivers
    WHERE team_id = p_new_team_id;

    SELECT budget_cap
    INTO v_budget_cap
    FROM teams
    WHERE team_id = p_new_team_id;

    IF v_total_salary > v_budget_cap THEN
        ROLLBACK;
    ELSE
        COMMIT;
    END IF;

END 
DELIMITER ;


CALL proc_evaluate_driver(1);

CALL proc_transfer_driver(5, 1);

SELECT * FROM driver_transfer_history;

SELECT * FROM view_team_financials;

