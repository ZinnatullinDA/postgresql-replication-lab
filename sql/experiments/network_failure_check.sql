
-- Total employees
SELECT COUNT(*) AS total_employees
FROM employees;

-- Employees inserted during network failure
SELECT COUNT(*) AS network_test_employees
FROM employees
WHERE full_name LIKE 'Network Failure Employee %';

-- Verify experimental records
SELECT
    id,
    full_name,
    department_id,
    position_id,
    salary
FROM employees
WHERE full_name LIKE 'Network Failure Employee %'
ORDER BY id
LIMIT 5;
