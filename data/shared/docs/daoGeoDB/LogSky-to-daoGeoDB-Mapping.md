# LogSky Oracle → dao Address DTO Mapping

Contract produced by **LogSky Oracle stored procedures** (UPSERT and DELETE) and consumed by downstream dao services.

The `DaoAddressDto` JSON document is published directly to `logsky.address.queue` by the LogSky Oracle stored procedures after each successful address write — no separate polling service is involved. The DTO is composed from the LogSky address record at the time of the write.

For the full JSON Schema definition and embedded examples see [DaoAddressDto.schema.json](DaoAddressDto.schema.json).

---

## Event type determination

The event type is derived by the polling service from HUSNUMRE metadata — it is not stored as a column in LogSky.

| Event type | Condition | AMQP routing key |
|---|---|---|
| Created | `OPRETTET_DATO > lastPoll` AND `RETTET_DATO = OPRETTET_DATO` | `dao.address.created` |
| Updated | `RETTET_DATO > lastPoll` AND `AKTIV = 1` | `dao.address.updated` |
| Deleted | `RETTET_DATO > lastPoll` AND `AKTIV = 0` | `dao.address.deleted` |

---

## Access address — HUSNUMRE → top-level DTO fields

The primary table. One row per access address (adgangsadresse / husnummer).

| DTO field | LogSky table | LogSky column | Notes |
|---|---|---|---|
| `id` | HUSNUMRE | ID | Stable DAR Husnummer UUID (Identifikation). Use as FK reference in downstream databases. *(TBC — see note 1)* |
| `husnummertekst` | HUSNUMRE | HUS_NR | House number incl. LITRA letter suffix (e.g. '48A'). Null in rare cases. |
| `aarsagsKode` | HUSNUMRE | AARSAGS_KODE | Business event / reason code. Corresponds to DAR_Husnummer.forretningshændelse. |
| `stedbetegnelse` | HUSNUMRE | STEDBETEGNELSE | Supplementary town name. Null when none applies. |
| `opgang` | HUSNUMRE | OPGANG | Entrance/stairwell designation. Null for DAR-sourced records. |
| `oprettetDato` | HUSNUMRE | OPRETTET_DATO | Record creation timestamp — used for event type determination. |
| `rettetDato` | HUSNUMRE | RETTET_DATO | Last changed timestamp — polling query selects on this column. |
| *(derived)* | HUSNUMRE | AKTIV | Not included in DTO — used only for event type determination (1 = active, 0 = deleted). |

---

## Geographic point — GEOPUNKTER → adgangspunkt

Joined via `HUSNUMRE.GEOP_ID → GEOPUNKTER.ID`.

Both coordinate systems are stored in LogSky: UTM32 (EPSG:25832) as ingested from DAR, and WGS84 as transformed by the DAR Address LogSky Processor Service on ingest.

| DTO field | LogSky table | LogSky column | Notes |
|---|---|---|---|
| `adgangspunkt.xKoordinat` | GEOPUNKTER | X_KOORDINAT | Easting in EPSG:25832 (UTM Zone 32N). As ingested from DAR. |
| `adgangspunkt.yKoordinat` | GEOPUNKTER | Y_KOORDINAT | Northing in EPSG:25832 (UTM Zone 32N). As ingested from DAR. |
| `adgangspunkt.laengdegrad` | GEOPUNKTER | LAENGDEGRAD | Longitude in WGS84 (decimal degrees). Transformed from UTM32 by DAR Address LogSky Processor Service. |
| `adgangspunkt.breddegrad` | GEOPUNKTER | BREDDEGRAD | Latitude in WGS84 (decimal degrees). Transformed from UTM32 by DAR Address LogSky Processor Service. |

---

## Road and municipality — GADER + CPR_KOMMUNE_VEJ_KODER → vej

Road name joined via `HUSNUMRE.GADE_ID → GADER.ID`.
Municipality and CPR road code joined via `HUSNUMRE.CKVK_ID → CPR_KOMMUNE_VEJ_KODER`.

| DTO field | LogSky table | LogSky column | Notes |
|---|---|---|---|
| `vej.gadenavn` | GADER | GADENAVN | Full street name. Corresponds to DAR_NavngivenVej.vejnavn. *(TBC — see note 2)* |
| `vej.kommunekode` | CPR_KOMMUNE_VEJ_KODER | KOMMUNEKODE | 4-digit municipality code. *(TBC — see note 3)* |
| `vej.ckvkId` | HUSNUMRE | CKVK_ID | CPR road reference as 'kommunekode-vejkode'. FK to CPR_KOMMUNE_VEJ_KODER. |

---

## Unit address — enhedsadresse (future)

Not stored in LogSky today. The `enhedsadresse` section of the DTO is `null` until the LogSky unit address project makes floor and door fields available.

| DTO field | Future LogSky source | Notes |
|---|---|---|
| `enhedsadresse.etagebetegnelse` | *(TBC — unit address project)* | Floor designation. 'st', 'kl', '1', '2', etc. |
| `enhedsadresse.doerbetegnelse` | *(TBC — unit address project)* | Door/apartment designation. 'th', 'tv', 'mf', '1', etc. |

---

## Open items — confirm with Oracle colleague

1. **HUSNUMRE.ID** — Does this column store the stable DAR `id` (Identifikation / id_lokalId) from `DAR_Husnummer`, or is there an internal Oracle sequence with a separate DAR reference column?

2. **GADER.GADENAVN** — Is this the authoritative column for street name as stored by the UPSERT procedure? Confirm the exact column name and table structure.

3. **CPR_KOMMUNE_VEJ_KODER.KOMMUNEKODE** — Confirm the exact column name for municipality code in this table, and whether it is returned by the GET procedure join.
