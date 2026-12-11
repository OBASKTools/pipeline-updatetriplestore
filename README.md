# OBASK Triplestore Update Pipeline

Updates the OBASK triplestore with the latest consolidated source ontologies.

WARNING:_OBASK tools originated with work carried out to support the [Virtual Fly Brain](virtualflybrain.org) project, the [Allen Cell-Type Knowledge Explorer](https://knowledge.brain-map.org/celltypes) and the [Cell Annotation Platform](celltype.info). Work to split this out into OBASK tools is currently ongoing and so code on this repo should be considered Alpha and may be subject to breaking changes._

## Optional settings

Set these in the project's `config/updatetriplestore/config.env` (it is sourced by `process.sh`) or as container environment variables. If they are unset, behaviour is unchanged.

| Variable | Default | Effect |
|---|---|---|
| `TS_SYNC_DELAY` | unset (the value in `rdf4j.txt`, usually `0`) | Overrides the memory store's sync delay answer after `create memory.`. `0` writes the whole store to disk after every POST. `-1` syncs only on shutdown. This is safe when `rdf4j.txt` drops and recreates the repository on every run, as the OBASK configs do. VFB saw their triplestore load drop from 2 h 39 min to about 10 min (OBASKTools/neo4j2owl#4, item 6). |
| `TS_POST_SLEEP` | `5` | Seconds to wait after each file is POSTed. |
