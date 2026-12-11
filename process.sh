#!/bin/bash

set -e

echo "process started"
echo "Start: obask-pipeline-updatetriplestore"
echo "OBASKTIME:"
date

## get remote configs
echo "Sourcing remote config"
source ${CONF_DIR}/config.env

OBASKSETUP=${CONF_DIR}/rdf4j.txt
RDF4J=/opt/eclipse-rdf4j-${RDF4J_VERSION}
RDF4JSERVER=${SERVER}/rdf4j-server
DATA=/data

if [ `ls $DATA/*.ttl.gz | wc -l` -lt 1 ]; then echo "ERROR: No data in data directory! Aborting.. " && exit 1; fi
if [ "$EXPORT_KB_TO_OWL" = true ]; then
  if [ ! -f "$DATA/kb.owl.ttl.gz" ]; then echo "ERROR: KB is not among files to ingest! Aborting.. " && exit 1; fi
fi

echo 'Waiting for RDF4J server..'
echo $RDF4JSERVER
until $(curl --output /dev/null --silent --head --fail ${RDF4JSERVER}); do
    printf '.'
    sleep 5
done

# Build the console script in a temp file so the mounted config is not modified
# (it used to gain an extra "connect" line on every run).
SETUP_SCRIPT=$(mktemp)
echo "connect ${RDF4JSERVER}" > ${SETUP_SCRIPT}
if [ -n "${TS_SYNC_DELAY}" ]; then
  # Override the memory store's sync delay. The answers after "create memory." are:
  # id, title, query iteration cache size, persist, sync delay, evaluation strategy.
  # 0 writes the whole store to disk after every POST; -1 syncs only on shutdown,
  # which is safe when the repository is dropped and rebuilt on every run.
  echo "Setting memory store sync delay to ${TS_SYNC_DELAY}"
  awk -v delay="${TS_SYNC_DELAY}" '
    /^create memory\.?$/ { n = 1; print; next }
    n > 0 { n++; if (n == 6) { n = 0; if ($0 ~ /^-?[0-9]+$/) { print delay; replaced = 1; next } } }
    { print }
    END { if (!replaced) print "WARNING: TS_SYNC_DELAY is set but no sync delay answer was found after create memory." > "/dev/stderr" }
  ' ${OBASKSETUP} >> ${SETUP_SCRIPT}
else
  cat ${OBASKSETUP} >> ${SETUP_SCRIPT}
fi
cat ${SETUP_SCRIPT}
sh ${RDF4J}/bin/console.sh < ${SETUP_SCRIPT}

ls -lh $DATA


echo "OBASKTIME:"
date

cd $DATA

# The following for loop writes the load commands into the RDF4J setup script
for i in *.ttl.gz; do
    [ -f "$i" ] || break
    #arg="load "$DATA/$i" into ns:"$i
    echo $i
    #awk -v line="$arg" '/open vfb/ { print; print line; next }1' $WS/rdf4j.txt > $WS/tmp.txt
    #cp $WS/tmp.txt $WS/rdf4j.txt
    URI="%3Chttp%3A%2F%2Fvirtualflybrain.org%2Fdata%2FVFB%2FOWL%2F${i}%3E"
    echo "curl -v --retry 5 --retry-delay 10 -X POST -H \"Content-type: text/turtle\" --data-binary @$i ${RDF4JSERVER}/repositories/${REPO_NAME}/statements?context=${URI}"
    curl -v --retry 5 --retry-delay 10 -X POST -H "Content-type: text/turtle" --data-binary @$i ${RDF4JSERVER}/repositories/${REPO_NAME}/statements?context=${URI} || exit 1
    echo "OBASKTIME:"
    date
    sleep ${TS_POST_SLEEP:-5}
done


echo "End: obask-pipeline-updatetriplestore"
echo "OBASKTIME:"
date
echo "process complete"
