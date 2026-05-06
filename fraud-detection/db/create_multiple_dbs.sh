#!/bin/bash
# =============================================================
# Create multiple PostgreSQL databases on initialization.
# Reads from POSTGRES_MULTIPLE_DATABASES env var (comma-separated).
#
# This script is mounted to /docker-entrypoint-initdb.d/ and runs
# automatically when the PostgreSQL container starts for the first time.
# =============================================================

set -e
set -u

function create_user_and_database() {
    local database=$1
    echo "  Creating user and database '$database'"
    psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" <<-EOSQL
        CREATE DATABASE $database;
EOSQL

    # Create appuser for the fraud database
    if [ "$database" = "frauddb" ]; then
        psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" <<-EOSQL
            CREATE USER appuser WITH PASSWORD 'apppassword';
            GRANT ALL PRIVILEGES ON DATABASE $database TO appuser;
EOSQL
        psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" -d $database <<-EOSQL
            GRANT ALL ON SCHEMA public TO appuser;
EOSQL
    fi

    # Create airflow user for the airflow metadata database
    if [ "$database" = "airflow" ]; then
        psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" <<-EOSQL
            CREATE USER airflow WITH PASSWORD 'airflow';
            GRANT ALL PRIVILEGES ON DATABASE $database TO airflow;
EOSQL
        psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" -d $database <<-EOSQL
            GRANT ALL ON SCHEMA public TO airflow;
EOSQL
    fi
}

if [ -n "$POSTGRES_MULTIPLE_DATABASES" ]; then
    echo "Multiple database creation requested: $POSTGRES_MULTIPLE_DATABASES"
    for db in $(echo $POSTGRES_MULTIPLE_DATABASES | tr ',' ' '); do
        create_user_and_database $db
    done
    echo "Multiple databases created."
fi
