
-- 1. Отделы организации
CREATE TABLE departments (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE,
    location VARCHAR(100) NOT NULL
);

-- 2. Должности сотрудников
CREATE TABLE positions (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE,
    base_salary NUMERIC(10, 2) NOT NULL
        CHECK (base_salary > 0)
);

-- 3. Сотрудники
CREATE TABLE employees (
    id SERIAL PRIMARY KEY,
    full_name VARCHAR(150) NOT NULL,
    department_id INTEGER NOT NULL
        REFERENCES departments(id),
    position_id INTEGER NOT NULL
        REFERENCES positions(id),
    salary NUMERIC(10, 2) NOT NULL
        CHECK (salary > 0),
    created_at TIMESTAMP NOT NULL DEFAULT NOW()
);

-- 4. Проекты организации
CREATE TABLE projects (
    id SERIAL PRIMARY KEY,
    name VARCHAR(150) NOT NULL,
    department_id INTEGER NOT NULL
        REFERENCES departments(id),
    budget NUMERIC(14, 2) NOT NULL
        CHECK (budget > 0)
);

-- 5. Участие сотрудников в проектах
CREATE TABLE employee_projects (
    employee_id INTEGER NOT NULL
        REFERENCES employees(id),
    project_id INTEGER NOT NULL
        REFERENCES projects(id),
    assigned_at TIMESTAMP NOT NULL DEFAULT NOW(),
    hours_worked INTEGER NOT NULL DEFAULT 0
        CHECK (hours_worked >= 0),
    PRIMARY KEY (employee_id, project_id)
);
