
SELECT
    e.id,
    e.full_name,
    d.name AS department,
    p.name AS position,
    pr.name AS project,
    e.salary,
    ep.hours_worked
FROM employees e
JOIN departments d
    ON e.department_id = d.id
JOIN positions p
    ON e.position_id = p.id
JOIN employee_projects ep
    ON e.id = ep.employee_id
JOIN projects pr
    ON ep.project_id = pr.id
ORDER BY e.id, pr.id
LIMIT 10;
