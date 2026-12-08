#!/bin/sh
set -eu

psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "postgres" \
  -v auth_pass="$AUTH_DB_PASSWORD" \
  -v profile_pass="$PROFILE_DB_PASSWORD" \
  -v resume_pass="$RESUME_DB_PASSWORD" \
  -v job_pass="$JOB_DB_PASSWORD" <<-'EOSQL'
  SELECT format(
    'DO $$ BEGIN IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = ''auth_user'') THEN CREATE ROLE auth_user WITH LOGIN PASSWORD %L; ELSE ALTER ROLE auth_user WITH PASSWORD %L; END IF; END $$;',
    :'auth_pass', :'auth_pass'
  ) \gexec
  SELECT format(
    'DO $$ BEGIN IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = ''profile_user'') THEN CREATE ROLE profile_user WITH LOGIN PASSWORD %L; ELSE ALTER ROLE profile_user WITH PASSWORD %L; END IF; END $$;',
    :'profile_pass', :'profile_pass'
  ) \gexec
  SELECT format(
    'DO $$ BEGIN IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = ''resume_user'') THEN CREATE ROLE resume_user WITH LOGIN PASSWORD %L; ELSE ALTER ROLE resume_user WITH PASSWORD %L; END IF; END $$;',
    :'resume_pass', :'resume_pass'
  ) \gexec
  SELECT format(
    'DO $$ BEGIN IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = ''job_user'') THEN CREATE ROLE job_user WITH LOGIN PASSWORD %L; ELSE ALTER ROLE job_user WITH PASSWORD %L; END IF; END $$;',
    :'job_pass', :'job_pass'
  ) \gexec
EOSQL

for pair in "auth_db:auth_user" "profile_db:profile_user" "resume_db:resume_user" "job_db:job_user"; do
  db="${pair%%:*}"
  owner="${pair##*:}"
  db_exists="$(psql -v ON_ERROR_STOP=1 -tAc "SELECT 1 FROM pg_database WHERE datname='${db}'" --username "$POSTGRES_USER" --dbname "postgres")"
  if [ "$db_exists" != "1" ]; then
    psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "postgres" -c "CREATE DATABASE \"${db}\" OWNER \"${owner}\";"
  fi
  psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "postgres" -c "GRANT ALL PRIVILEGES ON DATABASE \"${db}\" TO \"${owner}\";"
done
