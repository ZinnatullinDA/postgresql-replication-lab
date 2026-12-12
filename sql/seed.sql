
-- Заполнение отделов
INSERT INTO departments (name, location)
VALUES
    ('IT', 'Office 101'),
    ('Finance', 'Office 102'),
    ('HR', 'Office 201'),
    ('Marketing', 'Office 202'),
    ('Sales', 'Office 301');

-- Заполнение должностей
INSERT INTO positions (name, base_salary)
VALUES
    ('Developer', 90000),
    ('Analyst', 80000),
    ('Tester', 70000),
    ('Manager', 110000),
    ('Accountant', 65000),
    ('Designer', 75000),
    ('Administrator', 85000),
    ('Engineer', 95000),
    ('Specialist', 60000),
    ('Team Lead', 140000);

-- Генерация 200 сотрудников
INSERT INTO employees (
    full_name,
    department_id,
    position_id,
    salary
)
SELECT
    'Employee ' || n,
    ((n - 1) % 5) + 1,
    p.id,
    p.base_salary + (n % 20) * 1000
FROM generate_series(1, 200) AS n
JOIN positions p
    ON p.id = ((n - 1) % 10) + 1;

-- Генерация 25 проектов
INSERT INTO projects (
    name,
    department_id,
    budget
)
SELECT
    'Project ' || n,
    ((n - 1) % 5) + 1,
    500000 + n * 100000
FROM generate_series(1, 25) AS n;

-- Назначение каждому сотруднику двух проектов
INSERT INTO employee_projects (
    employee_id,
    project_id,
    hours_worked
)
SELECT
    e.id,
    ((e.id - 1 + s.n * 5) % 25) + 1,
    10 + ((e.id + s.n) % 150)
FROM employees e
CROSS JOIN generate_series(0, 1) AS s(n);
