
#!/bin/bash

set -e

echo "Preparing replica authentication..."

PASSFILE=/var/lib/postgresql/.pgpass

# Escape special characters for the password file
escaped_password="${REPLICATION_PASSWORD//\\/\\\\}"
escaped_password="${escaped_password//:/\\:}"

printf 'primary:5432:replication:%s:%s\n' \
    "$REPLICATION_USER" "$escaped_password" \
    > "$PASSFILE"

chown postgres:postgres "$PASSFILE"
chmod 600 "$PASSFILE"

if [ ! -s "$PGDATA/PG_VERSION" ]; then

    echo "Initializing replica from Primary..."

    mkdir -p "$PGDATA"
    chown postgres:postgres "$PGDATA"
    chmod 700 "$PGDATA"

    gosu postgres pg_basebackup \
        -d "host=primary port=5432 user=$REPLICATION_USER passfile=$PASSFILE application_name=replica" \
        -D "$PGDATA" \
        -Fp -Xs -P -R -w

    echo "Base backup completed."

else

    echo "Existing PostgreSQL data directory found."

fi

exec docker-entrypoint.sh postgres \
    -c hot_standby=on \
    -c wal_level=replica \
    -c max_wal_senders=10 \
    -c wal_keep_size=256MB \
    -c synchronous_commit=local
