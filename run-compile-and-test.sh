#!/bin/env bash

set -euo pipefail

RASCAL_DIR="${1:?Provide the location of Rascal as the first argument}"
GENERATED_DIR="${2:-$(pwd)/compiled/rascal}"

echo "*** Copy project files"
mkdir -p "$GENERATED_DIR"/META-INF
cp compiled-pom.xml "$GENERATED_DIR"/pom.xml
cp compiled-manifest.mf "$GENERATED_DIR"/META-INF/RASCAL.MF

echo "*** Clean generated files"
rm -rf generated/src || true
rm -rf generated/target || true

cd "$RASCAL_DIR"
RASCAL_VERSION=$(mvn help:evaluate -Dexpression=project.version -q -DforceStdout)
echo "*** Rascal version under test: $RASCAL_VERSION"

echo "*** Install Rascal"
mvn install -Drascal.compile.skip -Drascal.tutor.skip -DskipTests -Drascal.package.skip

echo "*** Compile Rascal [generate Java code]"

# In order to be as flexible as possible with the generated folder path, we use the default and move the files afterwards.
# Otherwise, we need to reliably convert a shell path to a Rascal source location.
java -Xmx4G -jar target/rascal-"$RASCAL_VERSION".jar RascalGenerateSources

cp -R generated/* "$GENERATED_DIR"/.

# Continue in dir with generated sources
cd "$GENERATED_DIR"

echo "*** Update Rascal runtime dependency to version under test"
mvn versions:use-dep-version -q -Dincludes=org.rascalmpl:rascal -DdepVersion="$RASCAL_VERSION" -DprocessProperties

echo "*** Compile Rascal [compile generated Java]"
mvn compile

echo "*** Copy test resources"
GENERATED_PARSERS=src/org/rascalmpl/library/lang/rascal/grammar/tests/generated_parsers
mkdir -p "$GENERATED_DIR"/$GENERATED_PARSERS
cp -R "$RASCAL_DIR"/$GENERATED_PARSERS/* "$GENERATED_DIR"/$GENERATED_PARSERS/.

echo "*** Test Rascal [run compiled tests]"
mvn test
