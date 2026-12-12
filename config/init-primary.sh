
#!/bin/bash

set -e

echo "Creating replication user..."

psql -v ON_ERROR_STOP=1 \
    --username "$POSTGRES_USER" \
    --dbname "$POSTGRES_DB" \
    --set=repl_user="$REPLICATION_USER" \
    --set=repl_password="$REPLICATION_PASSWORD" <<'SQL'

CREATE ROLE :"repl_user"
WITH LOGIN REPLICATION
PASSWORD :'repl_password';

SQL

echo "Configuring replication access..."

printf '\nhost replication %s all scram-sha-256\n' \
    "$REPLICATION_USER" >> "$PGDATA/pg_hba.conf"

echo "Primary initialization completed."
