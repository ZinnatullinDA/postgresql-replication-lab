DELETE FROM employees
WHERE full_name = 'Replication Test Employee'
RETURNING *;
