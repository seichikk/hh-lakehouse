# ДЗ 4. Data Lakehouse на Apache Iceberg и PySpark

Вариант 4: «Программист, разработчик на C# и .NET». Бровкин Аким Алексеевич, группа J3310, ИСУ 465282.

Продолжение [ДЗ 3](https://github.com/seichikk/hh-mapreduce): те же данные hh.ru и тот же сегмент вакансий, только теперь они разложены по слоям bronze, silver и gold в таблицах Apache Iceberg. Каталог таблиц — файл SQLite, таблицы лежат локально, читает и пишет их PyIceberg, считает локальный PySpark. Усложнение: работа с этими же таблицами напрямую из Spark SQL.

Отчёт — в [REPORT.md](REPORT.md).

## Что где лежит

| путь | что внутри |
|---|---|
| [01_lakehouse.ipynb](01_lakehouse.ipynb) | базовая часть: bronze, silver с проверками качества, gold, сверка с ДЗ 3, новое правило медианы и снапшоты |
| [02_spark_sql.ipynb](02_spark_sql.ipynb) | усложнение: те же таблицы из Spark SQL, silver и gold целиком на SQL, сверка с базовым путём |
| [REPORT.md](REPORT.md) | отчёт |
| [warehouse/](warehouse) | хранилище: каталог `catalog.db` и таблицы Iceberg |
| [hw3/](hw3) | результаты ДЗ 3 для сверки (из [hh-mapreduce](https://github.com/seichikk/hh-mapreduce), коммит `6452308`) |
| [lake/config.py](lake/config.py) | пути, каталог PyIceberg и сессия Spark, общие для обоих ноутбуков |
| [scripts/setup.sh](scripts/setup.sh) | установка окружения |
| [scripts/run.sh](scripts/run.sh) | прогон обоих ноутбуков |
| [results/](results) | время шагов в базовом и SQL-пути |

Таблицы в каталоге `lake`:

| таблица | что внутри | строк | партиции |
|---|---|---:|---|
| `bronze.vacancies` | все ИТ-вакансии из CSV, 23 колонки типа `string` | 229 388 | нет |
| `silver.vacancies` | вакансии варианта: типы, навыки списком, зарплата на руки | 4 356 | месяц `published_at` |
| `gold.skill_stacks` | стеки из 1–3 навыков: число вакансий и медианная зарплата; метки `hw3` и `min10` | 132 694 | `stack_size` |
| `silver.vacancies_sql`, `gold.skill_stacks_sql` | те же silver и gold, собранные на Spark SQL | 4 356 и 132 694 | те же |

## Как запустить

1. `bash scripts/setup.sh` ставит всё в папку проекта: JDK 17 (Temurin) и uv в `.tools/`, виртуальное окружение `.venv` на Python 3.12 с пакетами из `requirements.txt`, jar-файлы Iceberg Spark runtime 1.12.0 и sqlite-jdbc 3.55.0.0 из Maven Central с проверкой SHA-1. Системные Java и Python не нужны. Работает на macOS и Linux, arm64 и x86_64, нужен интернет.
2. Положить датасет `it_vacancies_2024.csv` из ДЗ 3 в папку `data/`. Откуда его скачать, написано в README ДЗ 3.
3. `bash scripts/run.sh` сверяет SHA-256 датасета с файлом из ДЗ 3 и выполняет оба ноутбука по очереди. На Apple M4 полный прогон занимает меньше минуты.

Первая ячейка `01_lakehouse.ipynb` удаляет `warehouse/` и собирает хранилище заново, `02_spark_sql.ipynb` работает с ним после первого ноутбука. Открыть и перезапустить ноутбуки вручную можно в любом редакторе с поддержкой Jupyter, например в VS Code, выбрав интерпретатор `.venv/bin/python`.

## Что есть в репозитории, а чего нет

- Датасет (808 МБ) и файлы данных bronze (два Parquet на 193 МБ, один больше лимита GitHub в 100 МБ) в репозиторий не входят. Метаданные bronze в нём есть, поэтому каталог описывает все таблицы, но прочитать bronze из клона нельзя: его пересобирает `run.sh`.
- Silver и gold лежат в репозитории целиком: файлы данных, метаданные, все снапшоты и метки, каталог `catalog.db`.
- Iceberg хранит в каталоге и метаданных абсолютные пути (`file:///Users/sei/lakehouse/warehouse/...`). Через каталог таблицы открываются только по этому пути. В клоне по другому пути хранилище нужно пересобрать через `run.sh`, а файлы Parquet silver и gold можно прочитать напрямую любым читателем Parquet, например `pandas.read_parquet`.

## Стенд

macOS 26.4.1, Apple M4 (10 ядер, 16 ГБ памяти), Python 3.12.16, PySpark 4.1.4 в режиме `local[*]`, Java 17.0.21.1 (Temurin), PyIceberg 0.12.0, PyArrow 26.0.1, Iceberg Spark runtime 1.12.0 для Spark 4.1, sqlite-jdbc 3.55.0.0.
