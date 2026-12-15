#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DATA="$ROOT/data/it_vacancies_2024.csv"
EXPECTED_SHA=303db922b541e4440906f5a7e8be32fb55e8808f950ffddb8c272f1548212a65
cd "$ROOT"

if [ ! -f "$DATA" ]; then
  echo "нет $DATA: положи туда датасет it_vacancies_2024.csv из ДЗ 3"
  exit 1
fi
if [ ! -x .venv/bin/jupyter ] || [ -z "$(ls .tools/jars/*.jar 2>/dev/null)" ]; then
  echo "окружение не готово, сначала запусти bash scripts/setup.sh"
  exit 1
fi

sha=$(shasum -a 256 "$DATA" | cut -d' ' -f1)
if [ "$sha" = "$EXPECTED_SHA" ]; then
  echo "датасет тот же, что в ДЗ 3 (sha256 $sha)"
else
  echo "внимание: sha256 датасета $sha не совпал с файлом из ДЗ 3"
fi

for nb in 01_lakehouse.ipynb 02_spark_sql.ipynb; do
  echo "выполняю $nb"
  .venv/bin/jupyter nbconvert --to notebook --execute --inplace \
    --ExecutePreprocessor.timeout=1800 --ExecutePreprocessor.kernel_name=python3 "$nb"
done
