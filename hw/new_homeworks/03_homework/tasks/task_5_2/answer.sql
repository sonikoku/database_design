SELECT s.id AS student_id, s.name AS student_name,
       COUNT(e.id)/* подсчёт */ AS active_count
FROM students AS s
LEFT JOIN enrollments AS e ON s.id = e.student_id AND e.status = 'active' /* связь и статус */
GROUP BY s.id, s.name/* поля студента */
ORDER BY s.id;