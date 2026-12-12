
INSERT INTO employees (
    full_name,
    department_id,
    position_id,
    salary
)
VALUES (
    'Replication Test Employee',
    1,
    1,
    95000
)
RETURNING *;
