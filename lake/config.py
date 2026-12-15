import os
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "data" / "it_vacancies_2024.csv"
HW3 = ROOT / "hw3"
WAREHOUSE = ROOT / "warehouse"
CATALOG_DB = WAREHOUSE / "catalog.db"
JARS = ROOT / ".tools" / "jars"
JDK = ROOT / ".tools" / "jdk"
CATALOG = "lake"


def catalog():
    from pyiceberg.catalog.sql import SqlCatalog

    WAREHOUSE.mkdir(parents=True, exist_ok=True)
    return SqlCatalog(CATALOG, uri=f"sqlite:///{CATALOG_DB}", warehouse=WAREHOUSE.as_uri())


def spark(app, iceberg=False, memory="6g"):
    from pyspark.sql import SparkSession

    if (JDK / "bin" / "java").exists():
        os.environ["JAVA_HOME"] = str(JDK)
    os.environ["PYSPARK_PYTHON"] = sys.executable
    os.environ["SPARK_LOCAL_IP"] = "127.0.0.1"
    builder = (
        SparkSession.builder.master("local[*]")
        .appName(app)
        .config("spark.driver.memory", memory)
        .config("spark.driver.extraJavaOptions", f"-Dlog4j2.configurationFile={ROOT / 'lake' / 'log4j2.properties'}")
        .config("spark.driver.host", "127.0.0.1")
        .config("spark.driver.bindAddress", "127.0.0.1")
        .config("spark.sql.session.timeZone", "UTC")
        .config("spark.sql.shuffle.partitions", "16")
        .config("spark.ui.showConsoleProgress", "false")
    )
    if iceberg:
        prefix = f"spark.sql.catalog.{CATALOG}"
        builder = (
            builder.config("spark.jars", ",".join(str(p) for p in sorted(JARS.glob("*.jar"))))
            .config("spark.sql.extensions", "org.apache.iceberg.spark.extensions.IcebergSparkSessionExtensions")
            .config(prefix, "org.apache.iceberg.spark.SparkCatalog")
            .config(f"{prefix}.type", "jdbc")
            .config(f"{prefix}.uri", f"jdbc:sqlite:{CATALOG_DB}")
            .config(f"{prefix}.warehouse", WAREHOUSE.as_uri())
        )
    session = builder.getOrCreate()
    session.sparkContext.setLogLevel("ERROR")
    return session
