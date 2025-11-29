-- onboarding.sql
-- Employee Onboarding System (MySQL 8+)
-- Run this file in MySQL (Workbench / CLI) to create DB, tables, sample data, views, procedures, triggers.

-- 0. Create DB and use it
CREATE DATABASE IF NOT EXISTS onboarding_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE onboarding_db;

-- 1. Tables
CREATE TABLE IF NOT EXISTS squads (
  id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(100) NOT NULL UNIQUE,
  squad_lead VARCHAR(100),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS chapters (
  id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(100) NOT NULL UNIQUE,
  chapter_lead VARCHAR(100),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS employees (
  id INT AUTO_INCREMENT PRIMARY KEY,
  first_name VARCHAR(80) NOT NULL,
  last_name VARCHAR(80),
  email VARCHAR(150) NOT NULL UNIQUE,
  start_date DATE NOT NULL,
  squad_id INT,
  chapter_id INT,
  job_role VARCHAR(100),
  requirement BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (squad_id) REFERENCES squads(id) ON DELETE SET NULL ON UPDATE CASCADE,
  FOREIGN KEY (chapter_id) REFERENCES chapters(id) ON DELETE SET NULL ON UPDATE CASCADE
);

CREATE TABLE IF NOT EXISTS tasks (
  id INT AUTO_INCREMENT PRIMARY KEY,
  code VARCHAR(40) NOT NULL UNIQUE,
  title VARCHAR(150) NOT NULL,
  description TEXT,
  estimated_days INT DEFAULT 1,
  mandatory BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS employee_tasks (
  id INT AUTO_INCREMENT PRIMARY KEY,
  employee_id INT NOT NULL,
  task_id INT NOT NULL,
  status ENUM('pending','in_progress','completed','blocked') DEFAULT 'pending',
  assigned_on DATE DEFAULT CURRENT_DATE,
  completed_on DATE NULL,
  remarks VARCHAR(400),
  UNIQUE KEY ux_employee_task (employee_id, task_id),
  FOREIGN KEY (employee_id) REFERENCES employees(id) ON DELETE CASCADE,
  FOREIGN KEY (task_id) REFERENCES tasks(id) ON DELETE CASCADE,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 2. Indexes
CREATE INDEX IF NOT EXISTS idx_employees_squad ON employees(squad_id);
CREATE INDEX IF NOT EXISTS idx_employees_chapter ON employees(chapter_id);
CREATE INDEX IF NOT EXISTS idx_employee_tasks_status ON employee_tasks(status);

-- 3. Seed data
INSERT INTO squads (name, squad_lead) VALUES
  ('FAE-Platform','Amit Kumar'),
  ('FAE-Tools','Priya Sharma'),
  ('FAE-Security','Rohit Verma');

INSERT INTO chapters (name, chapter_lead) VALUES
  ('Backend','Sunita Rao'),
  ('Frontend','Karan Mehta'),
  ('QA','Suresh Patil');

INSERT INTO employees (first_name,last_name,email,start_date,squad_id,chapter_id,job_role,requirement) VALUES
  ('Rahul','Sharma','rahul.sharma@example.com','2025-11-01',1,1,'Software Engineer',TRUE),
  ('Ananya','Gupta','ananya.gupta@example.com','2025-11-10',2,2,'Frontend Engineer',FALSE),
  ('Vikram','Iyer','vikram.iyer@example.com','2025-11-15',1,3,'QA Engineer',TRUE);

INSERT INTO tasks (code,title,description,estimated_days,mandatory) VALUES
  ('TASK-001','Complete HR Forms','Fill out HR joining forms and policy acknowledgement',1,TRUE),
  ('TASK-002','Setup Dev Environment','Install IDE, repo access, and dependencies',2,TRUE),
  ('TASK-003','Complete Security Training','Mandatory security awareness training',1,TRUE),
  ('TASK-004','Meet Squad Lead','Intro meeting with squad lead',1,FALSE);

INSERT INTO employee_tasks (employee_id, task_id, status) VALUES
  (1,1,'completed'),
  (1,2,'in_progress'),
  (1,3,'pending'),
  (2,1,'pending'),
  (2,2,'pending'),
  (3,1,'completed'),
  (3,4,'pending');

-- 4. Views
CREATE OR REPLACE VIEW vw_employee_overview AS
SELECT e.id AS employee_id, CONCAT(e.first_name,' ',e.last_name) AS name, e.email, e.start_date,
       s.name AS squad, c.name AS chapter, e.job_role, e.requirement
FROM employees e
LEFT JOIN squads s ON e.squad_id = s.id
LEFT JOIN chapters c ON e.chapter_id = c.id;

CREATE OR REPLACE VIEW vw_task_status_summary AS
SELECT et.employee_id, CONCAT(emp.first_name,' ',emp.last_name) AS employee_name,
       COUNT(*) AS total_tasks,
       SUM(et.status='completed') AS completed_tasks,
       SUM(et.status='pending') AS pending_tasks,
       SUM(et.status='in_progress') AS in_progress_tasks,
       SUM(et.status='blocked') AS blocked_tasks
FROM employee_tasks et
JOIN employees emp ON emp.id = et.employee_id
GROUP BY et.employee_id;

-- 5. Stored procedure
DELIMITER $$
CREATE PROCEDURE sp_add_employee_and_assign_tasks (
  IN p_first_name VARCHAR(80),
  IN p_last_name VARCHAR(80),
  IN p_email VARCHAR(150),
  IN p_start_date DATE,
  IN p_squad_id INT,
  IN p_chapter_id INT,
  IN p_job_role VARCHAR(100),
  IN p_requirement BOOLEAN
)
BEGIN
  DECLARE new_emp_id INT;
  INSERT INTO employees (first_name,last_name,email,start_date,squad_id,chapter_id,job_role,requirement)
  VALUES (p_first_name,p_last_name,p_email,p_start_date,p_squad_id,p_chapter_id,p_job_role,p_requirement);
  SET new_emp_id = LAST_INSERT_ID();

  INSERT INTO employee_tasks (employee_id,task_id,status)
    SELECT new_emp_id, id, 'pending' FROM tasks WHERE mandatory = TRUE;
END$$
DELIMITER ;

-- 6. Trigger: set completed_on when status becomes 'completed'
DELIMITER $$
CREATE TRIGGER trg_employee_task_completed
BEFORE UPDATE ON employee_tasks
FOR EACH ROW
BEGIN
  IF NEW.status = 'completed' AND OLD.status != 'completed' THEN
    SET NEW.completed_on = CURRENT_DATE;
  END IF;
END$$
DELIMITER ;

-- Example queries (uncomment to run)
-- SELECT * FROM vw_employee_overview;
-- SELECT t.code, t.title, et.status, et.assigned_on, et.completed_on
-- FROM employee_tasks et JOIN tasks t ON t.id = et.task_id WHERE et.employee_id = 1;
