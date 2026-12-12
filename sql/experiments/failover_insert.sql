
-- Verify write availability after failover
INSERT INTO employees (
    full_name,
    department_id,
    position_id,
    salary
)
VALUES (
    'Failover Test Employee',
    1,
    1,
    150000
)
RETURNING *;

-- Verify the inserted record
SELECT *
FROM employees
WHERE full_name = 'Failover Test Employee';

-- Total number of employees
SELECT COUNT(*) AS total_employees
FROM employees;
