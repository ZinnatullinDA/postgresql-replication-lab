
-- Current server role and WAL position
SELECT
    NOW() AS check_time,
    pg_is_in_recovery() AS is_replica,
    pg_current_wal_lsn() AS current_wal_lsn;

-- Connected replicas
SELECT
    application_name,
    client_addr,
    state,
    sync_state
FROM pg_stat_replication;

-- WAL transmission and replay positions
SELECT
    application_name,
    sent_lsn,
    write_lsn,
    flush_lsn,
    replay_lsn
FROM pg_stat_replication;

-- Replication lag in bytes
SELECT
    application_name,
    pg_wal_lsn_diff(
        pg_current_wal_lsn(), sent_lsn
    ) AS send_lag_bytes,
    pg_wal_lsn_diff(
        sent_lsn, write_lsn
    ) AS write_lag_bytes,
    pg_wal_lsn_diff(
        write_lsn, flush_lsn
    ) AS flush_lag_bytes,
    pg_wal_lsn_diff(
        flush_lsn, replay_lsn
    ) AS replay_lag_bytes,
    pg_wal_lsn_diff(
        pg_current_wal_lsn(), replay_lsn
    ) AS total_lag_bytes
FROM pg_stat_replication;
