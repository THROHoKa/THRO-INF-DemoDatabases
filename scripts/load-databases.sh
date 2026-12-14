#!/usr/bin/env bash
set -euo pipefail

data_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
sqlcmd=/opt/mssql-tools18/bin/sqlcmd
state_db=DemoDatabaseImports
declare -a databases=() setups=()
shopt -s nullglob
for setup in "$data_root"/*/*.sql; do
    folder=$(basename -- "$(dirname -- "$setup")")
    database=$(basename -- "$setup" .sql)
    [[ ${folder,,} == ${database,,} ]] || continue
    if [[ ! $database =~ ^[a-zA-Z][a-zA-Z0-9_]{0,62}$ || ${database,,} == demodatabaseimports ]]; then
        printf 'Invalid or reserved demo database name: %s\n' "$database" >&2
        exit 1
    fi
    for existing in "${databases[@]}"; do
        if [[ ${existing,,} == ${database,,} ]]; then
            printf 'Duplicate setup file for %s.\n' "$database" >&2
            exit 1
        fi
    done
    databases+=("$database")
    setups+=("$setup")
done

if (( ${#databases[@]} == 0 )); then
    echo 'No setup files found. Expected a DatabaseName/DatabaseName.sql file.' >&2
    exit 1
fi

if [[ ${1:-} == --list ]]; then
    printf '%s\n' "${databases[@]}"
    exit 0
fi
if [[ ! -x $sqlcmd || -z ${SQLCMDPASSWORD:-} ]]; then
    echo 'Run the dataset loader through Docker Compose.' >&2
    exit 1
fi

query() {
    "$sqlcmd" -S mssql,1433 -U sa -C -b -l 5 -f 65001 "$@"
}
value() {
    query -h -1 -W "$@" | tr -d '[:space:]'
}
verify_tables() {
    local count
    count=$(value -d "$1" -Q 'SET NOCOUNT ON; SELECT COUNT(*) FROM sys.tables;')
    [[ $count =~ ^[1-9][0-9]*$ ]] || {
        printf 'Database %s has no tables.\n' "$1" >&2
        return 1
    }
}
query -d master -Q "IF DB_ID(N'$state_db') IS NULL EXEC (N'CREATE DATABASE [$state_db]');"
query -d "$state_db" -Q \
    "IF OBJECT_ID(N'dbo.ImportStatus', N'U') IS NULL
        CREATE TABLE dbo.ImportStatus (
            DatabaseName sysname NOT NULL PRIMARY KEY,
            Imported bit NOT NULL DEFAULT (0)
        );"

for i in "${!databases[@]}"; do
    database=${databases[i]}
    setup=${setups[i]}
    import_status=$(value -d "$state_db" -Q "SET NOCOUNT ON;
        SELECT COALESCE(CAST((SELECT Imported FROM dbo.ImportStatus WHERE DatabaseName = N'$database') AS varchar(1)), 'new');")
    case "$import_status" in
        1)
            verify_tables "$database"
            printf 'Already loaded: %s\n' "$database"
            continue
            ;;
        new)
            exists=$(value -d master -Q "SET NOCOUNT ON; SELECT CASE WHEN DB_ID(N'$database') IS NULL THEN 0 ELSE 1 END;")
            if [[ $exists != 0 ]]; then
                printf 'Database %s already exists outside the installer. Its contents were preserved.\n' "$database" >&2
                exit 1
            fi
            query -d "$state_db" -Q "INSERT dbo.ImportStatus (DatabaseName) VALUES (N'$database');"
            ;;
        0) printf 'Resuming setup of %s.\n' "$database" ;;
        *) printf 'Unexpected import status for %s: %s\n' "$database" "$import_status" >&2; exit 1 ;;
    esac
    query -d master -Q "IF DB_ID(N'$database') IS NULL EXEC (N'CREATE DATABASE [$database]');"
    printf 'Loading %s from %s.\n' "$database" "$setup"
    if ! query -d "$database" -i "$setup"; then
        printf 'Import failed for %s. Correct the error and rerun the installer.\n' "$database" >&2
        exit 1
    fi
    verify_tables "$database"
    query -d "$state_db" -Q "UPDATE dbo.ImportStatus SET Imported = 1 WHERE DatabaseName = N'$database';"
    printf 'Loaded and verified: %s\n' "$database"
done

# Install the BikeStore ABC, model-age, and trigger demos on every load.
# Suppress the teaching result sets while keeping SQL errors on stderr.
query -d BikeStore -r1 -i "$data_root/Bikestore/ABC Analysis.sql" >/dev/null

# The quizzes use a separate login with read access to the quiz databases.
if [[ ! ${QUIZ_DB_PASSWORD:-} =~ ^Quiz7_[a-f0-9]{48}$ ]]; then
    echo 'The local quiz password is missing or invalid. Run the build script.' >&2
    exit 1
fi
query -d master -Q "IF SUSER_ID(N'demo_quiz') IS NULL
    CREATE LOGIN [demo_quiz] WITH PASSWORD = N'$QUIZ_DB_PASSWORD', CHECK_POLICY = OFF;"
for database in Students BikeStore Zoo Addresses Animals Flights Movies; do
    query -d "$database" -Q "IF USER_ID(N'demo_quiz') IS NULL
        CREATE USER [demo_quiz] FOR LOGIN [demo_quiz];
        IF IS_ROLEMEMBER(N'db_datareader', N'demo_quiz') <> 1
            ALTER ROLE [db_datareader] ADD MEMBER [demo_quiz];"
done

# A distinct login for the slide editor. Derive its credential inside the containers.
slide_password="Slide7_$(printf 'demo-slide-sql:%s' "$QUIZ_DB_PASSWORD" | sha256sum | cut -d ' ' -f 1)"
query -d master -Q "IF SUSER_ID(N'demo_slide_zoo') IS NULL
    CREATE LOGIN [demo_slide_zoo] WITH PASSWORD = N'$slide_password', DEFAULT_DATABASE = [Zoo], CHECK_POLICY = OFF;
ELSE
    ALTER LOGIN [demo_slide_zoo] WITH PASSWORD = N'$slide_password';"
unset slide_password
query -d Zoo -Q "IF USER_ID(N'demo_slide_zoo') IS NULL
    CREATE USER [demo_slide_zoo] FOR LOGIN [demo_slide_zoo] WITH DEFAULT_SCHEMA = [dbo];
GRANT SELECT ON OBJECT::dbo.Animal TO [demo_slide_zoo];
GRANT SELECT ON OBJECT::dbo.Relishes TO [demo_slide_zoo];"

# Give each BikeStore slide demo its own narrowly scoped login.
for purpose in advanced trigger abc; do
    login="demo_slide_$purpose"
    password="Slide7_$(printf 'demo-slide-sql:%s:%s' "$purpose" "$QUIZ_DB_PASSWORD" | sha256sum | cut -d ' ' -f 1)"
    query -d master -Q "IF SUSER_ID(N'$login') IS NULL
        CREATE LOGIN [$login] WITH PASSWORD = N'$password', DEFAULT_DATABASE = [BikeStore], CHECK_POLICY = OFF;
    ELSE
        ALTER LOGIN [$login] WITH PASSWORD = N'$password', DEFAULT_DATABASE = [BikeStore];"
    query -d BikeStore -Q "IF USER_ID(N'$login') IS NULL
        CREATE USER [$login] FOR LOGIN [$login] WITH DEFAULT_SCHEMA = [dbo];"
done
unset password login
query -d BikeStore -Q "
GRANT SELECT ON OBJECT::dbo.products TO [demo_slide_advanced];
GRANT EXECUTE ON OBJECT::dbo.getAge TO [demo_slide_advanced];
GRANT EXECUTE ON OBJECT::dbo.runTriggerDemo TO [demo_slide_trigger];

GRANT SELECT ON OBJECT::dbo.customers TO [demo_slide_abc];
GRANT SELECT ON OBJECT::dbo.orders TO [demo_slide_abc];
GRANT SELECT ON OBJECT::dbo.order_items TO [demo_slide_abc];
GRANT EXECUTE ON OBJECT::dbo.getCustomerSales TO [demo_slide_abc];
GRANT EXECUTE ON OBJECT::dbo.getABCLevel TO [demo_slide_abc];
GRANT EXECUTE ON OBJECT::dbo.getCumulativeSales TO [demo_slide_abc];
GRANT EXECUTE ON OBJECT::dbo.getCustomerClassification TO [demo_slide_abc];"
