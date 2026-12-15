#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TOOLS="$ROOT/.tools"
JDK_MAJOR=17
PYTHON_VERSION=3.12
ICEBERG_VERSION=1.12.0
SPARK_LINE=4.1
SQLITE_JDBC_VERSION=3.55.0.0
MAVEN=https://repo1.maven.org/maven2

mkdir -p "$TOOLS/bin" "$TOOLS/jars"

case "$(uname -s)" in
  Darwin) jdk_os=mac; uv_os=apple-darwin ;;
  Linux) jdk_os=linux; uv_os=unknown-linux-gnu ;;
  *) echo "система $(uname -s) не поддерживается"; exit 1 ;;
esac
case "$(uname -m)" in
  arm64|aarch64) jdk_arch=aarch64; uv_arch=aarch64 ;;
  x86_64) jdk_arch=x64; uv_arch=x86_64 ;;
  *) echo "архитектура $(uname -m) не поддерживается"; exit 1 ;;
esac

if [ ! -x "$TOOLS/jdk/bin/java" ]; then
  echo "качаю temurin jdk $JDK_MAJOR ($jdk_os/$jdk_arch)"
  rm -rf "$TOOLS/jdk-dist" "$TOOLS/jdk"
  mkdir -p "$TOOLS/jdk-dist"
  curl -fsSL "https://api.adoptium.net/v3/binary/latest/$JDK_MAJOR/ga/$jdk_os/$jdk_arch/jdk/hotspot/normal/eclipse" \
    | tar -xz -C "$TOOLS/jdk-dist"
  java_bin=$(find "$TOOLS/jdk-dist" -type f -path "*/bin/java" | head -n 1)
  ln -s "$(dirname "$(dirname "$java_bin")")" "$TOOLS/jdk"
fi
"$TOOLS/jdk/bin/java" -version 2>&1 | head -n 1

UV=$(command -v uv || true)
if [ -z "$UV" ]; then
  UV="$TOOLS/bin/uv"
  if [ ! -x "$UV" ]; then
    echo "качаю uv"
    curl -fsSL "https://github.com/astral-sh/uv/releases/latest/download/uv-$uv_arch-$uv_os.tar.gz" \
      | tar -xz -C "$TOOLS/bin" --strip-components 1
  fi
fi
"$UV" --version

if [ ! -x "$ROOT/.venv/bin/python" ]; then
  "$UV" venv --python "$PYTHON_VERSION" "$ROOT/.venv"
fi
"$UV" pip install --python "$ROOT/.venv/bin/python" -r "$ROOT/requirements.txt"

fetch_jar() {
  local path="$1" name expected actual
  name=$(basename "$path")
  if [ -f "$TOOLS/jars/$name" ]; then
    echo "$name уже скачан"
    return
  fi
  echo "качаю $name"
  curl -fsSL "$MAVEN/$path" -o "$TOOLS/jars/$name.part"
  expected=$(curl -fsSL "$MAVEN/$path.sha1" | cut -c1-40)
  actual=$(shasum -a 1 "$TOOLS/jars/$name.part" | cut -d' ' -f1)
  if [ "$expected" != "$actual" ]; then
    echo "sha1 $name не совпал: $actual вместо $expected"
    rm -f "$TOOLS/jars/$name.part"
    exit 1
  fi
  mv "$TOOLS/jars/$name.part" "$TOOLS/jars/$name"
  echo "$name: sha1 совпал с maven central"
}

fetch_jar "org/apache/iceberg/iceberg-spark-runtime-${SPARK_LINE}_2.13/$ICEBERG_VERSION/iceberg-spark-runtime-${SPARK_LINE}_2.13-$ICEBERG_VERSION.jar"
fetch_jar "org/xerial/sqlite-jdbc/$SQLITE_JDBC_VERSION/sqlite-jdbc-$SQLITE_JDBC_VERSION.jar"

"$ROOT/.venv/bin/python" -c "import pyspark, pyiceberg, pyarrow, pandas, sys; print('python', sys.version.split()[0], '| pyspark', pyspark.__version__, '| pyiceberg', pyiceberg.__version__, '| pyarrow', pyarrow.__version__, '| pandas', pandas.__version__)"
