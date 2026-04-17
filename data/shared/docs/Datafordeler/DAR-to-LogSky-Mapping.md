# DAR → LogSky Oracle Mapping

Contract between **Datafordeler Ingestor Service** (producer) and **DAR Address LogSky Processor Service** (consumer).

The `DarAddressDto` JSON document is published to `dar.address.queue` by the ingestor and consumed
by the Oracle processor. The DTO composes one address object from multiple DAR entities while
preserving the stable DAR `id` (Identifikation) on each sub-object for database referencing.

For the full JSON Schema definition and embedded examples see [DarAddressDto.schema.json](DarAddressDto.schema.json).

---

## Event routing fields

| DTO field | DAR source | Notes |
|---|---|---|
| `eventaction` | `DAR_Events.eventaction` | `i` / `u` → UPSERT stored procedure (MERGE INTO); `d` → DELETE stored procedure |
| `entityname` | `DAR_Events.entityname` | `"Husnummer"` or `"Adresse"` — determines which DAR entities are fetched and whether `adresse` section is populated |

---

## Access address — husnummer → LogSky HUSNUMRE

Sourced from `DAR_Husnummer`. All `husnummer.*` fields are always present.

| DTO field | DAR source | LogSky table | LogSky column | Transformation |
|---|---|---|---|---|
| `husnummer.id` | `DAR_Husnummer.id` (Identifikation) | HUSNUMRE | ID *(TBC — see note 1)* | Stable UUID — persists across versions. Use as FK reference. |
| `husnummer.husnummertekst` | `DAR_Husnummer.husnummertekst` | HUSNUMRE | HUS_NR | Direct — LITRA letter is included (e.g. "48A"). Null in rare cases (0..1 in domain model). |
| `husnummer.navngivenVej.id` | `DAR_NavngivenVej.id` (Identifikation) | HUSNUMRE | GADE_ID | FK to GADER — confirm whether GADER.ID stores this UUID *(TBC — see note 4)* |
| `husnummer.vejmidte` | `DAR_Husnummer.vejmidte` | HUSNUMRE | CKVK_ID | "kommunekode-vejkode" → FK to CPR_KOMMUNE_VEJ_KODER |
| `husnummer.adgangspunkt.id` | `DAR_Adressepunkt.id` (Identifikation) | HUSNUMRE | GEOP_ID | FK to GEOPUNKTER |
| `husnummer.supplerendeBynavn` | `DAR_SupplerendeBynavn.navn` (resolved) | HUSNUMRE | STEDBETEGNELSE | UUID ref resolved to text name |
| `husnummer.status` | `DAR_Husnummer.status` | HUSNUMRE | AKTIV | `"gyldig"` → 1, `"nedlagt"` → 0, `"foreløbig"` → 1 |
| `husnummer.forretningshaendelse` | `DAR_Husnummer.forretningshændelse` | HUSNUMRE | AARSAGS_KODE | Direct |
| *(no DAR equivalent)* | — | HUSNUMRE | OPGANG | Leave null for DAR-sourced records — no entrance/stairwell field in DAR |

---

## Geographic point — husnummer.adgangspunkt → LogSky GEOPUNKTER

Sourced from `DAR_Adressepunkt` via `DAR_Husnummer.adgangspunkt` reference.

Coordinates are carried in the DTO as-is from DAR in EPSG:25832 (UTM Zone 32N). The Datafordeler Ingestor Service does **not** transform coordinates — this is the responsibility of each consuming processor. The DAR Address LogSky Processor Service (LogSky) transforms EPSG:25832 → WGS84 before invoking the stored procedure.

| DTO field | DAR source | LogSky table | LogSky column | Transformation |
|---|---|---|---|---|
| `husnummer.adgangspunkt.id` | `DAR_Adressepunkt.id` | GEOPUNKTER | *(identity — TBC — see note 2)* | Stable UUID — used to create/find GEOPUNKTER row |
| `husnummer.adgangspunkt.xKoordinat` | `DAR_Adressepunkt.position` WKT X | GEOPUNKTER | X_KOORDINAT | Parse WKT `POINT(X Y)`, extract X. CRS: EPSG:25832 — carried as-is from DAR |
| `husnummer.adgangspunkt.yKoordinat` | `DAR_Adressepunkt.position` WKT Y | GEOPUNKTER | Y_KOORDINAT | Parse WKT `POINT(X Y)`, extract Y. CRS: EPSG:25832 — carried as-is from DAR |
| *(processor-derived)* | — | GEOPUNKTER | LAENGDEGRAD | Transform EPSG:25832 → WGS84 longitude in DAR Address LogSky Processor Service. Use `proj4j` or equivalent. |
| *(processor-derived)* | — | GEOPUNKTER | BREDDEGRAD | Transform EPSG:25832 → WGS84 latitude in DAR Address LogSky Processor Service. Use `proj4j` or equivalent. |

---

## Road name — husnummer.navngivenVej → LogSky POSTNUMRE_GADER_PERIODER

Sourced from `DAR_NavngivenVej` via secondary fetch using `DAR_Husnummer.navngivenVej` UUID reference.

| DTO field | DAR source | LogSky table | LogSky column | Transformation |
|---|---|---|---|---|
| `husnummer.navngivenVej.vejnavn` | `DAR_NavngivenVej.vejnavn` | POSTNUMRE_GADER_PERIODER | GADENAVN | Secondary fetch required — navngivenVej is a UUID ref, not embedded *(TBC — see note 3)* |
| `husnummer.navngivenVej.vejadresseringsnavn` | `DAR_NavngivenVej.vejadresseringsnavn` | *(alternative)* | — | Max 20 chars — use if vejnavn exceeds target column width |
| `husnummer.postnummer.id` | `DAR_Postnummer.id` | POSTNUMRE_GADER_PERIODER | POST_ID | FK to POSTNUMRE |
| `husnummer.postnummer.postnr` | `DAR_Postnummer.postnr` | *(display)* | — | 4-digit postal code |
| `husnummer.postnummer.navn` | `DAR_Postnummer.navn` | *(display)* | — | Postal district name (postdistrikt) |

---

## Unit address — adresse → future unit address processor (NOT written to LogSky Oracle today)

Sourced from `DAR_Adresse`. The `adresse` section is `null` for `entityname="Husnummer"` events.
The current Oracle/LogSky processor ignores this section.
A future unit address processor will consume it without requiring changes to the ingestor.

**Important:** `adresse.status` is independent of `husnummer.status`. A unit can be `nedlagt`
while the access address remains `gyldig`. Both must be checked before attempting delivery.

| DTO field | DAR source | Future use | Notes |
|---|---|---|---|
| `adresse.id` | `DAR_Adresse.id` (Identifikation) | Unit address identity / FK | Stable UUID — use as reference key |
| `adresse.adressebetegnelse` | `DAR_Adresse.adressebetegnelse` | Formatted display string | Full address incl. floor and door |
| `adresse.etagebetegnelse` | `DAR_Adresse.etagebetegnelse` | Floor column | "st", "kl", "1", "2" — null when not applicable |
| `adresse.doerbetegnelse` | `DAR_Adresse.dørbetegnelse` | Door/apartment column | "th", "tv", "mf", "1", "a109" — null when not applicable |
| `adresse.status` | `DAR_Adresse.status` | Unit address active flag | Independent of husnummer.status — required for delivery planning |
| `adresse.virkningFra` | `DAR_Adresse.virkningFra` | Unit address validity start | Independent of husnummer.virkningFra |
| `adresse.virkningTil` | `DAR_Adresse.virkningTil` | Unit address validity end | Null = currently active |
| `adresse.forretningshaendelse` | `DAR_Adresse.forretningshændelse` | Unit address reason code | Independent of husnummer.forretningshaendelse |

---

## Open items — confirm with Oracle colleague

1. **HUSNUMRE.ID** — Does this column store the stable DAR `id` (Identifikation/id_lokalId) from `DAR_Husnummer`, or is there an internal Oracle sequence with a separate DAR reference column?

2. **GEOPUNKTER management** — Does the UPSERT stored procedure handle GEOPUNKTER rows internally (creates/updates the geo point as part of the same call), or must the geo point row exist before the HUSNUMRE UPSERT is invoked?

3. **POSTNUMRE_GADER_PERIODER.GADENAVN** — Is this the authoritative column for street name, or is there another column in GADER or elsewhere?

4. **GADER.ID** — Does this store the stable DAR `id` from `DAR_NavngivenVej` directly, or is it an internal Oracle sequence with a separate DAR reference column?
