
SELECT 'departments' AS table_name,
       COUNT(*) AS row_count
FROM departments

UNION ALL

SELECT 'positions', COUNT(*)
FROM positions

UNION ALL

SELECT 'employees', COUNT(*)
FROM employees

UNION ALL

SELECT 'projects', COUNT(*)
FROM projects

UNION ALL

SELECT 'employee_projects', COUNT(*)
FROM employee_projects;
