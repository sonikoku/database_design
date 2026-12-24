SELECT s.name AS student_name, g.title AS group_name
FROM students AS s
JOIN study_groups AS g ON s.group_id = g.id/* условие связи */
ORDER BY s.id;