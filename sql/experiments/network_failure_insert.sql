
-- Insert employees during network partition
INSERT INTO employees (
    full_name,
    department_id,
    position_id,
    salary
)
SELECT
    'Network Failure Employee ' || n,
    ((n - 1) % 5) + 1,
    ((n - 1) % 10) + 1,
    80000 + n * 1000
FROM generate_series(1, 50) AS n
WHERE NOT EXISTS (
    SELECT 1
    FROM employees e
    WHERE e.full_name =
        'Network Failure Employee ' || n
);

-- Total number of employees
SELECT COUNT(*) AS total_employees
FROM employees;

-- Records inserted during network failure
SELECT COUNT(*) AS network_test_employees
FROM employees
WHERE full_name LIKE 'Network Failure Employee %';
