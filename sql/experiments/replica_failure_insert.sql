
-- Insert employees while Replica is unavailable
INSERT INTO employees (
    full_name,
    department_id,
    position_id,
    salary
)
SELECT
    'Replica Failure Employee ' || n,
    ((n - 1) % 5) + 1,
    ((n - 1) % 10) + 1,
    70000 + n * 1000
FROM generate_series(1, 50) AS n
WHERE NOT EXISTS (
    SELECT 1
    FROM employees e
    WHERE e.full_name =
        'Replica Failure Employee ' || n
);

-- Check the total number of employees
SELECT COUNT(*) AS total_employees
FROM employees;

-- Check records created during the failure
SELECT COUNT(*) AS failure_test_employees
FROM employees
WHERE full_name LIKE 'Replica Failure Employee %';
