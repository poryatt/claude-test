-- =====================================================================
-- University database: students, courses, instructors, enrollments
-- Engine: MySQL 8 / MariaDB 10.5+
-- Grading scale: 0-20 (Iranian system), passing grade = 10
-- Run:  mysql -u root -p < university.sql
-- =====================================================================

DROP DATABASE IF EXISTS university;
CREATE DATABASE university CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE university;

-- ---------------------------------------------------------------------
-- 1. Schema
-- ---------------------------------------------------------------------

CREATE TABLE departments (
    department_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    name          VARCHAR(100) NOT NULL UNIQUE
) ENGINE=InnoDB;

CREATE TABLE instructors (
    instructor_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    full_name     VARCHAR(100) NOT NULL,
    email         VARCHAR(150) NOT NULL UNIQUE,
    department_id INT UNSIGNED NOT NULL,
    FOREIGN KEY (department_id) REFERENCES departments(department_id)
) ENGINE=InnoDB;

CREATE TABLE students (
    student_id    INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    full_name     VARCHAR(100) NOT NULL,
    email         VARCHAR(150) NOT NULL UNIQUE,
    department_id INT UNSIGNED NOT NULL,
    entry_year    SMALLINT UNSIGNED NOT NULL,
    FOREIGN KEY (department_id) REFERENCES departments(department_id)
) ENGINE=InnoDB;

CREATE TABLE courses (
    course_id     INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    code          VARCHAR(10)  NOT NULL UNIQUE,
    title         VARCHAR(120) NOT NULL,
    credits       TINYINT UNSIGNED NOT NULL CHECK (credits BETWEEN 1 AND 4),
    department_id INT UNSIGNED NOT NULL,
    instructor_id INT UNSIGNED NOT NULL,
    FOREIGN KEY (department_id) REFERENCES departments(department_id),
    FOREIGN KEY (instructor_id) REFERENCES instructors(instructor_id)
) ENGINE=InnoDB;

-- Junction table: one row per student per course per term.
-- grade stays NULL while the term is still running.
CREATE TABLE enrollments (
    student_id INT UNSIGNED NOT NULL,
    course_id  INT UNSIGNED NOT NULL,
    term       CHAR(5)      NOT NULL,   -- e.g. '1404A' (A = fall, B = spring)
    grade      DECIMAL(4,2) NULL CHECK (grade BETWEEN 0 AND 20),
    PRIMARY KEY (student_id, course_id, term),
    FOREIGN KEY (student_id) REFERENCES students(student_id) ON DELETE CASCADE,
    FOREIGN KEY (course_id)  REFERENCES courses(course_id)
) ENGINE=InnoDB;

-- Speeds up "who is enrolled in course X" lookups
CREATE INDEX idx_enrollments_course ON enrollments(course_id);

-- ---------------------------------------------------------------------
-- 2. Sample data
-- ---------------------------------------------------------------------

INSERT INTO departments (name) VALUES
    ('Computer Engineering'),
    ('Mathematics'),
    ('Electrical Engineering');

INSERT INTO instructors (full_name, email, department_id) VALUES
    ('Dr. Karimi',  'karimi@uni.example',  1),
    ('Dr. Rahimi',  'rahimi@uni.example',  1),
    ('Dr. Hosseini','hosseini@uni.example',2),
    ('Dr. Ahmadi',  'ahmadi@uni.example',  3);

INSERT INTO students (full_name, email, department_id, entry_year) VALUES
    ('Pouria',  'pouria@mail.example',  1, 1403),
    ('Sara',    'sara@mail.example',    1, 1403),
    ('Ali',     'ali@mail.example',     1, 1404),
    ('Mina',    'mina@mail.example',    2, 1403),
    ('Reza',    'reza@mail.example',    3, 1404),
    ('Neda',    'neda@mail.example',    1, 1404);

INSERT INTO courses (code, title, credits, department_id, instructor_id) VALUES
    ('CE101', 'Database Systems',        3, 1, 1),
    ('CE102', 'Algorithm Design',        3, 1, 2),
    ('CE103', 'Computer Architecture',   3, 1, 2),
    ('MA101', 'Discrete Mathematics',    3, 2, 3),
    ('EE101', 'Digital Logic',           3, 3, 4),
    ('CE104', 'Operating Systems',       3, 1, 1);   -- nobody enrolled yet

INSERT INTO enrollments (student_id, course_id, term, grade) VALUES
    -- Pouria
    (1, 1, '1404A', 18.50), (1, 2, '1404A', 17.00), (1, 4, '1404A', 15.25),
    (1, 3, '1404B', NULL),
    -- Sara
    (2, 1, '1404A', 19.75), (2, 2, '1404A', 16.50), (2, 4, '1404A',  9.00),
    (2, 4, '1404B', 12.00),                     -- retook the course she failed
    -- Ali
    (3, 1, '1404A', 13.00), (3, 5, '1404A', 11.50),
    -- Mina
    (4, 4, '1404A', 20.00), (4, 2, '1404A', 14.00),
    -- Reza
    (5, 5, '1404A', 17.25),
    -- Neda
    (6, 1, '1404B', NULL);

-- ---------------------------------------------------------------------
-- 3. Queries
-- ---------------------------------------------------------------------

-- Q1. All students with their department
SELECT s.full_name, d.name AS department, s.entry_year
FROM students s
JOIN departments d ON d.department_id = s.department_id
ORDER BY d.name, s.full_name;

-- Q2. Number of enrolled students per course.
--     LEFT JOIN keeps courses with zero enrollments (e.g. Operating Systems).
SELECT c.code, c.title, COUNT(e.student_id) AS enrolled
FROM courses c
LEFT JOIN enrollments e ON e.course_id = c.course_id
GROUP BY c.course_id, c.code, c.title
ORDER BY enrolled DESC, c.code;

-- Q3. Credit-weighted average (GPA) per student on the 0-20 scale.
--     Only graded rows count, so the running term (NULL grade) is ignored.
SELECT s.full_name,
       ROUND(SUM(e.grade * c.credits) / SUM(c.credits), 2) AS gpa
FROM students s
JOIN enrollments e ON e.student_id = s.student_id
JOIN courses c     ON c.course_id  = e.course_id
WHERE e.grade IS NOT NULL
GROUP BY s.student_id, s.full_name
ORDER BY gpa DESC;

-- Q4. Failed attempts (grade below 10), with the course and term
SELECT s.full_name, c.title, e.term, e.grade
FROM enrollments e
JOIN students s ON s.student_id = e.student_id
JOIN courses c  ON c.course_id  = e.course_id
WHERE e.grade < 10;

-- Q5. Courses nobody has taken
SELECT c.code, c.title
FROM courses c
LEFT JOIN enrollments e ON e.course_id = c.course_id
WHERE e.course_id IS NULL;

-- Q6. Teaching load per instructor: courses taught and total students
SELECT i.full_name,
       COUNT(DISTINCT c.course_id) AS courses_taught,
       COUNT(e.student_id)         AS total_students
FROM instructors i
LEFT JOIN courses c     ON c.instructor_id = i.instructor_id
LEFT JOIN enrollments e ON e.course_id     = c.course_id
GROUP BY i.instructor_id, i.full_name
ORDER BY total_students DESC;
