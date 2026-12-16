# Database Search Strategy

## Search period

The bibliographic searches were conducted between **October and November 2026**. The exact retrieval date for each database was not retained.

## Search concepts

The search strategy combined two concept groups.

**FHIR terms**
- `FHIR`
- `Fast Healthcare Interoperability Resources`
- `HL7 FHIR`

**Artificial intelligence terms**
- `artificial intelligence`
- `machine learning`
- `deep learning`
- `natural language processing`
- `NLP`
- `large language models`
- `LLM`
- `generative AI`

## Scopus

### Query

```text
TITLE-ABS-KEY(
    FHIR OR
    "Fast Healthcare Interoperability Resources" OR
    "HL7 FHIR"
)
AND
TITLE-ABS-KEY(
    "artificial intelligence" OR
    "machine learning" OR
    "deep learning" OR
    "natural language processing" OR
    NLP OR
    "large language models" OR
    LLM OR
    "generative AI"
)
AND PUBYEAR > 2015
AND PUBYEAR < 2025
AND (
    LIMIT-TO(DOCTYPE,"ar") OR
    LIMIT-TO(DOCTYPE,"cp") OR
    LIMIT-TO(DOCTYPE,"ch")
)
```

**Filters:** 2016–2024; English; article, conference paper, and book chapter.

**Initial records retrieved: 171.**

## Web of Science

### Query

```text
TS=(
  FHIR OR
  "Fast Healthcare Interoperability Resources" OR
  "HL7 FHIR"
)
AND
TS=(
  "artificial intelligence" OR
  "machine learning" OR
  "deep learning" OR
  "natural language processing" OR
  NLP OR
  "large language models" OR
  LLM OR
  "generative AI"
)
```

**Filters:** 2015–2024; 2025 and 2026 excluded; English; article and proceedings paper.

**Initial records retrieved: 95.**

## IEEE Xplore

### Query

```text
("All Metadata":"FHIR" OR
 "All Metadata":"Fast Healthcare Interoperability Resources" OR
 "All Metadata":"HL7 FHIR")
AND
("All Metadata":"artificial intelligence" OR
 "All Metadata":"machine learning" OR
 "All Metadata":"deep learning" OR
 "All Metadata":"natural language processing" OR
 "All Metadata":NLP OR
 "All Metadata":"large language models" OR
 "All Metadata":LLM OR
 "All Metadata":"generative AI")
```

**Filters:** 2015–2024; conferences, journals, and books.

**Initial records retrieved: 116.**

## PubMed

### Query

```text
(
  FHIR[Title/Abstract] OR
  "Fast Healthcare Interoperability Resources"[Title/Abstract] OR
  "HL7 FHIR"[Title/Abstract]
)
AND
(
  "artificial intelligence"[Title/Abstract] OR
  "machine learning"[Title/Abstract] OR
  "deep learning"[Title/Abstract] OR
  "natural language processing"[Title/Abstract] OR
  NLP[Title/Abstract] OR
  "large language models"[Title/Abstract] OR
  LLM[Title/Abstract] OR
  "generative AI"[Title/Abstract]
)
AND
("2016/01/01"[Date - Publication] : "2024/12/31"[Date - Publication])
AND
(English[Language])
```

**Filters:** 1 January 2016–31 December 2024; English; title and abstract fields.

**Initial records retrieved: 3.**

## Initial retrieval counts

| Database | Initial records |
|---|---:|
| Scopus | 171 |
| Web of Science | 95 |
| IEEE Xplore | 116 |
| PubMed | 3 |
| **Total** | **385** |

