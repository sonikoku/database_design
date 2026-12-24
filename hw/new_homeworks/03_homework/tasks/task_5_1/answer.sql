SELECT s.id AS student_id, s.name AS student_name, e.course_id
FROM students AS s
LEFT JOIN enrollments AS e ON e.student_id = s.id AND e.status = 'active'
-- WHERE e.status = 'active'
ORDER BY s.id, e.course_id NULLS LAST;