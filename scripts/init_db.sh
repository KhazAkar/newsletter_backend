#!/usr/bin/env bash
set -exo pipefail

# Check if we have sqlx
if ! [ -x "$(command -v sqlx)" ]; then
    echo >&2 "Error: sqlx is not installed!"
    echo >&2 "Use:"
    echo >&2 "      cargo install sqlx-cli"
    echo >&2 "to install it."
    exit 1
fi

# Default superuser & port settings
ENGINE="${ENGINE:=podman}"
DB_PORT="${DB_PORT:=5432}"
SU="${SU:=postgres}"
SU_PWD="${SU_PWD:=pg_passwd}"

CONTAINER_NAME="postgres"

APP_USER="${APP_USER:=app}"
APP_USER_PWD="${APP_USER_PWD:=secret_pwd}"
APP_DB_NAME="${APP_DB_NAME:=newsletter}"

export DATABASE_URL="postgres://${APP_USER}:${APP_USER_PWD}@localhost:${DB_PORT}/${APP_DB_NAME}"

CREATE_QUERY="CREATE USER ${APP_USER} WITH PASSWORD '${APP_USER_PWD}';"
GRANT_QUERY="ALTER USER ${APP_USER} CREATEDB;"

if [ -z ${SKIP_RUN} ]
then
    $ENGINE run \
        --env POSTGRES_USER=${SU} \
        --env POSTGRES_PASSWORD=${SU_PWD} \
        --health-cmd="pg_isready -U ${SU} || exit 1" \
        --health-interval=1s \
        --health-timeout=10s \
        --health-retries=10 \
        -p "${DB_PORT}":5432 \
        -d \
        --name "${CONTAINER_NAME}" \
        postgres -N 1000

    if [ "${ENGINE}" == "podman" ]; then
        until $ENGINE healthcheck run ${CONTAINER_NAME}
        do
            echo "Postgres is still unavailable - sleeping"
            sleep 1
        done
    else
        until [ "$($ENGINE inspect -f '{{.State.Health.Status}}' ${CONTAINER_NAME})" == "healthy" ]
        do
            echo "Postgres is still unavailable - sleeping"
            sleep 1
        done
    fi

    $ENGINE exec -it "${CONTAINER_NAME}" psql -U "${SU}" -c "${CREATE_QUERY}"
    $ENGINE exec -it "${CONTAINER_NAME}" psql -U "${SU}" -c "${GRANT_QUERY}"
fi

>&2 echo "Postgres is up and running, running migrations!"
sqlx database create
sqlx migrate run
>&2 echo "DB migrated, let's go!"
