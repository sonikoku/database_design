-- PostgreSQL, отдельная учебная БД. Выполнить один раз в чистой базе.
CREATE SCHEMA 03_practice_exam;

SET search_path TO 03_practice_exam, pg_catalog;

CREATE TABLE students (
    student_id integer PRIMARY KEY,
    full_name text NOT NULL,
    email text UNIQUE
);

CREATE TABLE courses (
    course_id integer PRIMARY KEY,
    title text NOT NULL,
    price numeric(10,2) NOT NULL CHECK (price >= 0),
    is_active boolean NOT NULL DEFAULT true
);

CREATE TABLE enrollments (
    enrollment_id integer PRIMARY KEY,
    student_id integer NOT NULL REFERENCES students(student_id),
    course_id integer NOT NULL REFERENCES courses(course_id),
    enrolled_at date NOT NULL,
    status text NOT NULL CHECK (status IN ('active','cancelled','completed')),
    fee numeric(10,2) NOT NULL CHECK (fee >= 0),
    UNIQUE (student_id, course_id)
);

INSERT INTO students VALUES
    (1,'Анна','anna@example.test'), (2,'Борис',NULL),
    (3,'Вера','vera@example.test'), (4,'Глеб',NULL),
    (5,'Дина','dina@example.test');

INSERT INTO courses VALUES
    (10,'SQL',3000,true), (20,'Python',4000,true),
    (30,'Web',2500,true), (40,'Архив',1000,false),
    (50,'Git',2000,true);

INSERT INTO enrollments VALUES
    (101,1,10,'2026-12-01','active',2800),
    (102,1,20,'2026-12-02','active',4000),
    (103,2,10,'2026-12-02','active',3000),
    (104,2,30,'2026-12-03','cancelled',2500),
    (105,3,20,'2026-12-03','active',3800),
    (106,3,30,'2026-12-04','active',2500),
    (107,4,40,'2026-12-04','completed',1000),
    (108,4,10,'2026-12-05','cancelled',2900);

--2

--
CREATE TABLE payments (
    payment_id integer PRIMARY KEY,
    enrollment_id integer NOT NULL REFERENCES enrollments(enrollment_id),
    amount numeric(10,2) NOT NULL CHECK (amount > 0),
    method text NOT NULL DEFAULT 'card' CHECK (method IN ('card', 'cash'))
);

ALTER TABLE courses
ADD COLUMN seats integer NOT NULL DEFAULT 20 CHECK (seats > 0);

SELECT course_id, title, seats FROM courses;

--
-- BEGIN;
-- INSERT INTO payments (payment_id, enrollment_id, amount, method) VALUES (999, 101, -500.00, 'card');
-- ROLLBACK;

--3

--
INSERT INTO payments (payment_id, enrollment_id, amount, method)
VALUES 
    (1001, 101, 1000, 'card'),
    (1002, 105, 2000, 'cash'),
    (1003, 106, 500, 'card')
RETURNING payment_id, amount;

--
SELECT * FROM payments WHERE payment_id = 1001;

UPDATE payments
SET amount = amount + 500
WHERE payment_id = 1001;

--
INSERT INTO payments (payment_id, enrollment_id, amount, method)
VALUES (1002, 105, 2300, 'cash')
ON CONFLICT (payment_id) DO UPDATE
SET amount = EXCLUDED.amount;

--
SELECT * FROM payments WHERE payment_id = 1003;

DELETE FROM payments
WHERE payment_id = 1003;

SELECT * FROM payments ORDER BY payment_id;

--4

--4а
SELECT course_id, title, price,
    CASE WHEN price >= 3000 THEN 'high' ELSE 'standard' END AS price_band
FROM courses
WHERE is_active = true AND price BETWEEN 2000 AND 4000
ORDER BY price DESC, course_id ASC;

--4б
SELECT student_id, full_name, COALESCE(email, 'нет') AS contact
FROM students
WHERE email IS NULL OR full_name LIKE 'В%'
ORDER BY student_id;

--5

SELECT s.student_id, s.full_name, e.enrollment_id, c.title AS course_title, e.status
FROM students s
LEFT JOIN enrollments e ON s.student_id = e.student_id
LEFT JOIN courses c ON e.course_id = c.course_id
ORDER BY s.student_id, e.enrollment_id NULLS LAST;

--6

-- 6а
SELECT c.course_id, c.title,
    COUNT(e.enrollment_id) AS active_count,
    COALESCE(SUM(e.fee), 0) AS active_total
FROM courses c
LEFT JOIN enrollments e ON c.course_id = e.course_id AND e.status = 'active'
GROUP BY c.course_id, c.title
ORDER BY c.course_id;

-- 6б
SELECT c.course_id, c.title, COUNT(e.enrollment_id) AS active_count
FROM courses c
JOIN enrollments e ON c.course_id = e.course_id
WHERE e.status = 'active'
GROUP BY c.course_id, c.title
HAVING COUNT(e.enrollment_id) >= 2
ORDER BY c.course_id;

--8

BEGIN;
SELECT enrollment_id, fee FROM enrollments WHERE enrollment_id = 101;
UPDATE enrollments SET fee = 1.00 WHERE enrollment_id = 101;
SELECT enrollment_id, fee FROM enrollments WHERE enrollment_id = 101;
ROLLBACK;
SELECT enrollment_id, fee FROM enrollments WHERE enrollment_id = 101;

--9

BEGIN;
CREATE ROLE 03_practice_exam_reader NOLOGIN;
GRANT USAGE ON SCHEMA 03_practice_exam TO 03_practice_exam_reader;
GRANT SELECT ON TABLE 03_practice_exam.courses TO 03_practice_exam_reader;

SELECT 
    has_schema_privilege('03_practice_exam_reader', '03_practice_exam', 'USAGE') AS schema_usage,
    has_table_privilege('03_practice_exam_reader', '03_practice_exam.courses', 'SELECT') AS table_select,
    has_table_privilege('03_practice_exam_reader', '03_practice_exam.courses', 'UPDATE') AS table_update;

REVOKE SELECT ON TABLE 03_practice_exam.courses FROM 03_practice_exam_reader;
SELECT has_table_privilege('03_practice_exam_reader', '03_practice_exam.courses', 'SELECT') AS table_select_after_revoke;
ROLLBACK;

--7

-- 7а
CREATE VIEW student_active_totals AS
WITH active_sums AS (
    SELECT student_id, SUM(fee) AS total_fee
    FROM enrollments
    WHERE status = 'active'
    GROUP BY student_id
)
SELECT s.student_id, s.full_name, a.total_fee
FROM students s
INNER JOIN active_sums a ON s.student_id = a.student_id;

SELECT * FROM student_active_totals ORDER BY student_id;

-- 7б
SELECT student_id, full_name, total_fee
FROM student_active_totals
WHERE total_fee > (SELECT AVG(total_fee) FROM student_active_totals)
ORDER BY total_fee DESC, student_id ASC;

