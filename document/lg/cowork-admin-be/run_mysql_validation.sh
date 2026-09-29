#!/usr/bin/env bash
set -euo pipefail

changed_from="${SCHEMA_CI_CHANGED_FROM:-origin/${CHANGE_TARGET:-develop}}"
release_tag="${SCHEMA_CI_RELEASE_TAG:-}"
baseline_version="${SCHEMA_CI_BASELINE_VERSION:-}"
mysql_host="${MYSQL_HOST:-127.0.0.1}"
mysql_port="${MYSQL_PORT:-3306}"
mysql_user="${MYSQL_USER:-root}"
mysql_password="${MYSQL_PASSWORD:-}"
database_prefix="${SCHEMA_CI_DATABASE_PREFIX:-schema_ci_${BUILD_NUMBER:-local}}"
artifact_dir="${SCHEMA_CI_ARTIFACT_DIR:-build/schema-ci}"
initall_dir="$artifact_dir/initall"
python_cmd="${SCHEMA_CI_PYTHON:-python3}"
schema_family_path="${SCHEMA_FAMILY_PATH:-schema/awx}"
schema_family_path="${schema_family_path%/}"

run_python() {
  $python_cmd "$@"
}

if [[ -z "$mysql_password" ]]; then
  echo "MYSQL_PASSWORD is required for ephemeral schema validation." >&2
  exit 2
fi

case "$database_prefix" in
  schema_ci*) ;;
  *)
    echo "SCHEMA_CI_DATABASE_PREFIX must start with schema_ci to protect non-CI databases." >&2
    exit 2
    ;;
esac

mkdir -p "$artifact_dir" "$initall_dir"
plan_json="$artifact_dir/schema-plan.json"
manifest_json="$artifact_dir/schema-plan-manifest.json"
manifest_tsv="$artifact_dir/schema-plan-manifest.tsv"
summary="$artifact_dir/mysql-apply-summary.md"
initall_summary="$artifact_dir/initall-replay-summary.md"
stg_apply_manifest_json="$artifact_dir/stg-apply-manifest.json"
stg_apply_summary="$artifact_dir/stg-apply-summary.md"

if [[ -n "$release_tag" ]]; then
  release_plan_args=(--release-tag "$release_tag" --schema-root "$schema_family_path")
  if [[ -n "$baseline_version" ]]; then
    release_plan_args+=(--baseline-version "$baseline_version")
  fi
  run_python -m tools.schema_ci.schema_plan "${release_plan_args[@]}" --format json > "$plan_json"
elif [[ -n "${SCHEMA_CI_PATHS:-}" ]]; then
  # shellcheck disable=SC2086
  run_python -m tools.schema_ci.schema_plan --format json $SCHEMA_CI_PATHS > "$plan_json"
else
  run_python -m tools.schema_ci.schema_plan --changed-from "$changed_from" --format json > "$plan_json"
fi

run_python -m tools.schema_ci.initall_artifacts build-stg-apply "$plan_json" "$artifact_dir" > "$stg_apply_manifest_json"
run_python - "$stg_apply_manifest_json" > "$stg_apply_summary" <<'PY'
import json
import sys
from pathlib import Path

plans = json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))
print("### STG apply artifact")
print()
if not plans:
    print("No changed schema SQL files were found, so no STG apply artifact was generated.")
else:
    print("| Plan | Artifact | Included scripts | Excluded scripts |")
    print("|---|---|---:|---:|")
    for plan in plans:
        bundle = plan["bundle"] or "-"
        included = len(plan["scripts"])
        excluded = len(plan["excluded_scripts"])
        print(f"| {plan['plan_name']} | `{bundle}` | {included} | {excluded} |")
    print()
    print("Patch/hotfix scripts are excluded because STG development environments are expected to have already applied them.")
PY
run_python -m tools.schema_ci.initall_artifacts build-bundles "$plan_json" "$artifact_dir" --database-prefix "$database_prefix" > "$manifest_json"
run_python - "$manifest_json" > "$manifest_tsv" <<'PY'
import json
import sys
from pathlib import Path

for plan in json.loads(Path(sys.argv[1]).read_text(encoding="utf-8")):
    print("\t".join([str(plan["index"]), plan["plan_name"], plan["artifact_base"], plan["bundle"]]))
PY

if [[ ! -s "$manifest_tsv" ]]; then
  cat > "$summary" <<'EOF'
### MySQL validation

No changed schema SQL files were found, so no ephemeral DB apply step was needed.
EOF
  cat > "$initall_summary" <<'EOF'
### Generated initall replay

No changed schema SQL files were found, so no generated initall replay was needed.
EOF
  cat "$stg_apply_summary"
  cat "$summary"
  cat "$initall_summary"
  exit 0
fi

mysql_exec_sql() {
  local sql="$1"
  mysql --host="$mysql_host" --port="$mysql_port" --user="$mysql_user" --password="$mysql_password" --protocol=TCP -e "$sql"
}

mysql_exec_file() {
  local script_path="$1"
  mysql --host="$mysql_host" --port="$mysql_port" --user="$mysql_user" --password="$mysql_password" --protocol=TCP < "$script_path"
}

mysql_scalar() {
  local sql="$1"
  mysql --host="$mysql_host" --port="$mysql_port" --user="$mysql_user" --password="$mysql_password" --protocol=TCP --batch --skip-column-names -e "$sql"
}

mysql_list_user_databases() {
  mysql --host="$mysql_host" --port="$mysql_port" --user="$mysql_user" --password="$mysql_password" --protocol=TCP --batch --skip-column-names -e "SHOW DATABASES;" |
    grep -Ev '^(information_schema|mysql|performance_schema|sys|schema_ci_bootstrap)$' |
    sort || true
}

mysql_prepare_ephemeral_server() {
  mysql_exec_sql "SET GLOBAL log_bin_trust_function_creators = 1;"
  if [[ "${SCHEMA_CI_ALLOW_EXISTING_DATABASES:-false}" != "true" ]]; then
    existing_databases="$(mysql_list_user_databases || true)"
    if [[ -n "$existing_databases" ]]; then
      echo "Refusing to run exact initall validation because user databases already exist on ${mysql_host}:${mysql_port}." >&2
      echo "$existing_databases" >&2
      echo "Run this job against a disposable MySQL instance or set SCHEMA_CI_ALLOW_EXISTING_DATABASES=true intentionally." >&2
      exit 2
    fi
  fi
}

mysql_dump_command() {
  if [[ -n "${MYSQL_DUMP:-}" ]]; then
    printf '%s\n' "$MYSQL_DUMP"
    return 0
  fi
  if command -v mysqldump >/dev/null 2>&1; then
    printf '%s\n' mysqldump
    return 0
  fi
  if command -v mariadb-dump >/dev/null 2>&1; then
    printf '%s\n' mariadb-dump
    return 0
  fi
  echo "Neither mysqldump nor mariadb-dump is available in the schema validation image." >&2
  exit 2
}

mysql_dump_schema() {
  local output="$1"
  shift
  local dump_cmd
  dump_cmd="$(mysql_dump_command)"
  "$dump_cmd" \
    --host="$mysql_host" \
    --port="$mysql_port" \
    --user="$mysql_user" \
    --password="$mysql_password" \
    --protocol=TCP \
    --default-character-set=utf8mb4 \
    --single-transaction \
    --routines \
    --triggers \
    --events \
    --no-data \
    --skip-add-drop-table \
    --databases "$@" > "$output"
}

mysql_dump_data() {
  local output="$1"
  shift
  local dump_cmd
  dump_cmd="$(mysql_dump_command)"
  "$dump_cmd" \
    --host="$mysql_host" \
    --port="$mysql_port" \
    --user="$mysql_user" \
    --password="$mysql_password" \
    --protocol=TCP \
    --default-character-set=utf8mb4 \
    --single-transaction \
    --no-create-info \
    --skip-triggers \
    --skip-add-drop-table \
    --skip-extended-insert \
    --order-by-primary \
    --databases "$@" > "$output"
}

mysql_write_audit_column_map() {
  local output="$1"
  shift
  local database
  : > "$output"
  for database in "$@"; do
    validate_identifier "$database"
    mysql --host="$mysql_host" --port="$mysql_port" --user="$mysql_user" --password="$mysql_password" --protocol=TCP --batch --raw --skip-column-names -e \
      "SELECT TABLE_SCHEMA, TABLE_NAME, ORDINAL_POSITION, COLUMN_NAME, DATA_TYPE
       FROM information_schema.columns
       WHERE TABLE_SCHEMA = '$database'
         AND UPPER(REPLACE(COLUMN_NAME, '_', '')) IN ('FIRSTREGTIME', 'LASTUPDTIME')
         AND DATA_TYPE IN ('datetime', 'timestamp')
       ORDER BY TABLE_SCHEMA, TABLE_NAME, ORDINAL_POSITION;" >> "$output"
  done
}

validate_identifier() {
  local value="$1"
  case "$value" in
    ""|*[!A-Za-z0-9_]*)
      echo "Unsafe database or table identifier discovered: $value" >&2
      exit 2
      ;;
  esac
}

quote_identifier() {
  local value="${1//\`/\`\`}"
  printf '`%s`' "$value"
}

drop_databases() {
  local database
  for database in "$@"; do
    validate_identifier "$database"
    mysql_exec_sql "DROP DATABASE IF EXISTS $(quote_identifier "$database");"
  done
}

database_total_rows() {
  local database="$1"
  local table
  local count
  local total=0
  validate_identifier "$database"
  while IFS= read -r table; do
    [[ -n "$table" ]] || continue
    validate_identifier "$table"
    count="$(mysql_scalar "SELECT COUNT(*) FROM $(quote_identifier "$database").$(quote_identifier "$table");")"
    total=$((total + count))
  done < <(mysql_scalar "SELECT TABLE_NAME FROM information_schema.tables WHERE table_schema = '$database' AND table_type = 'BASE TABLE' ORDER BY TABLE_NAME;")
  printf '%s\n' "$total"
}

database_has_rows() {
  local database="$1"
  [[ "$(database_total_rows "$database")" != "0" ]]
}

write_database_stats() {
  local output="$1"
  shift
  local database
  : > "$output"
  for database in "$@"; do
    validate_identifier "$database"
    tables="$(mysql_scalar "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = '$database' AND table_type = 'BASE TABLE';")"
    routines="$(mysql_scalar "SELECT COUNT(*) FROM information_schema.routines WHERE routine_schema = '$database';")"
    rows="$(database_total_rows "$database")"
    printf '%s\t%s\t%s\t%s\n' "$database" "$tables" "$routines" "$rows" >> "$output"
  done
}

{
  echo "### MySQL validation"
  echo
  echo "| Plan | Databases | Bundle | Result |"
  echo "|---|---|---|---|"
} > "$summary"

{
  echo "### Generated initall replay"
  echo
  echo "| Plan | Databases | Generated artifacts | Result |"
  echo "|---|---|---|---|"
} > "$initall_summary"

mysql_prepare_ephemeral_server

while IFS=$'\t' read -r plan_index plan_name artifact_base bundle_path; do
  before_databases="$artifact_dir/databases-before-${plan_index}.txt"
  after_databases="$artifact_dir/databases-after-${plan_index}.txt"
  source_stats="$artifact_dir/source-stats-${plan_index}.tsv"
  replay_stats="$artifact_dir/replay-stats-${plan_index}.tsv"
  raw_ddl="$initall_dir/${artifact_base}_generated_initall.raw.sql"
  raw_data="$initall_dir/${artifact_base}_generated_initall_data.raw.sql"
  ddl_path="$initall_dir/${artifact_base}_generated_initall.sql"
  data_path="$initall_dir/${artifact_base}_generated_initall_data.sql"

  echo "Applying exact schema bundle for $plan_name"
  mysql_list_user_databases > "$before_databases"
  if mysql_exec_file "$bundle_path"; then
    mysql_list_user_databases > "$after_databases"
  else
    echo "| $plan_name | - | \`$bundle_path\` | FAILED |" >> "$summary"
    cat "$summary"
    exit 1
  fi

  mapfile -t created_databases < <(comm -13 "$before_databases" "$after_databases")
  if [[ "${#created_databases[@]}" -eq 0 ]]; then
    echo "| $plan_name | - | \`$bundle_path\` | FAILED (no database was created) |" >> "$summary"
    cat "$summary"
    exit 1
  fi

  mapfile -t ordered_databases < <(run_python -m tools.schema_ci.initall_artifacts order-databases "$bundle_path" "${created_databases[@]}")
  database_list="$(IFS=,; echo "${ordered_databases[*]}")"
  echo "| $plan_name | $database_list | \`$bundle_path\` | OK |" >> "$summary"

  echo "Generating split initall artifacts from $database_list"
  mysql_dump_schema "$raw_ddl" "${ordered_databases[@]}"
  run_python -m tools.schema_ci.initall_artifacts postprocess --kind ddl "$raw_ddl" "$ddl_path"

  data_databases=()
  for database in "${ordered_databases[@]}"; do
    if database_has_rows "$database"; then
      data_databases+=("$database")
    fi
  done
  if [[ "${#data_databases[@]}" -gt 0 ]]; then
    audit_column_map="$artifact_dir/audit-columns-${plan_index}.tsv"
    mysql_write_audit_column_map "$audit_column_map" "${data_databases[@]}"
    mysql_dump_data "$raw_data" "${data_databases[@]}"
    run_python -m tools.schema_ci.initall_artifacts postprocess --kind data --audit-column-map "$audit_column_map" "$raw_data" "$data_path"
  else
    : > "$data_path"
  fi
  rm -f "$raw_ddl" "$raw_data"

  write_database_stats "$source_stats" "${ordered_databases[@]}"
  drop_databases "${ordered_databases[@]}"

  echo "Replaying generated initall artifacts for $database_list"
  if mysql_exec_file "$ddl_path" && { [[ ! -s "$data_path" ]] || mysql_exec_file "$data_path"; }; then
    write_database_stats "$replay_stats" "${ordered_databases[@]}"
    if cmp -s "$source_stats" "$replay_stats"; then
      echo "| $plan_name | $database_list | \`$ddl_path\`, \`$data_path\` | OK |" >> "$initall_summary"
    else
      echo "| $plan_name | $database_list | \`$ddl_path\`, \`$data_path\` | FAILED (source/replay stats differ) |" >> "$initall_summary"
      diff -u "$source_stats" "$replay_stats" || true
      cat "$summary"
      cat "$initall_summary"
      exit 1
    fi
  else
    echo "| $plan_name | $database_list | \`$ddl_path\`, \`$data_path\` | FAILED |" >> "$initall_summary"
    cat "$summary"
    cat "$initall_summary"
    exit 1
  fi

  if [[ "${SCHEMA_CI_KEEP_DATABASES:-false}" != "true" ]]; then
    drop_databases "${ordered_databases[@]}"
  fi
done < "$manifest_tsv"

cat "$stg_apply_summary"
cat "$summary"
cat "$initall_summary"
