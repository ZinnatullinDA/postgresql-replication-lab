
-- Current server role
SELECT
    NOW() AS check_time,
    pg_is_in_recovery() AS is_replica;

-- WAL receiver status
SELECT
    status,
    sender_host,
    sender_port,
    last_msg_send_time,
    last_msg_receipt_time
FROM pg_stat_wal_receiver;

-- WAL receive and replay positions
SELECT
    pg_last_wal_receive_lsn() AS received_lsn,
    pg_last_wal_replay_lsn() AS replayed_lsn,
    pg_wal_lsn_diff(
        pg_last_wal_receive_lsn(),
        pg_last_wal_replay_lsn()
    ) AS unapplied_wal_bytes,
    pg_last_xact_replay_timestamp()
        AS last_replayed_transaction;

-- Read-only mode
SHOW transaction_read_only;
