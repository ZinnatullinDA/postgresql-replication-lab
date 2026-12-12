
-- Total employees
SELECT COUNT(*) AS total_employees
FROM employees;

-- Employees inserted during Replica failure
SELECT COUNT(*) AS failure_test_employees
FROM employees
WHERE full_name LIKE 'Replica Failure Employee %';

-- Verify experimental records
SELECT
    id,
    full_name,
    department_id,
    position_id,
    salary
FROM employees
WHERE full_name LIKE 'Replica Failure Employee %'
ORDER BY id
LIMIT 5;
