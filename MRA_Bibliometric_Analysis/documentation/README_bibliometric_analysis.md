# Reproducibility Guide: Bibliometric Investigation

## 1. Purpose and scope

This document explains the R script used to import, combine, clean,
describe, and analyse bibliographic records for the MRA paper.

The script processes records exported from four bibliographic databases:

-   Scopus (`scopus.csv`)
-   Web of Science (`wos.txt`)
-   PubMed (`pubmed.txt`)
-   IEEE Xplore (`ieee.csv`)

The analysis period is **2016--2024**, inclusive. The script uses the
`bibliometrix` package together with packages for data manipulation,
plotting, and exporting results.

**Important scope note:** the script starts from database-export files
that have already been obtained. It does not execute the searches in
Scopus, Web of Science, PubMed, or IEEE Xplore, and it does not document
screening decisions. To reproduce the complete study, retain the search
strategies, search dates, export settings, and screening records
separately.

## 2. Folder structure and input files

The script uses the current R working directory as the project directory
(`project_dir <- getwd()`). It expects the following structure:

``` text
project-folder/
├── analysis.R
├── input/
│   ├── scopus.csv
│   ├── wos.txt
│   ├── pubmed.txt
│   └── ieee.csv
└── output/
```

Create the `input` folder and place the four exported files there. The
script creates the `output` folder if it does not already exist.

The input filenames are specified directly in the script. If your files
have different names or extensions, update those paths before running
it. The exports should contain bibliographic metadata; the IEEE export
must use the column headings expected by the mapping section (for
example, `Authors`, `Document Title`, `Publication Year`, and `DOI`).

## 3. Step-by-step description

### Step 1 --- Install and load the required R packages

The script defines a vector of packages and checks whether each package
is installed. A package is installed from CRAN if it is missing. It then
loads the packages used in the analysis:

-   `bibliometrix`: bibliographic data conversion and bibliometric
    analyses;
-   `dplyr` and `tidyr`: data manipulation and reshaping;
-   `stringr`: text cleaning and string operations;
-   `readr` and `readxl`: data import support;
-   `ggplot2`: figures;
-   `openxlsx`: Excel workbook creation;
-   `htmlwidgets`: export of the interactive thematic-evolution plot.

Package installation requires an internet connection the first time it
is run. For a more strictly controlled reproduction, record the R and
package versions used (the script saves `sessionInfo()` at the end; a
separately maintained lockfile would provide stronger version pinning).

### Step 2 --- Define project paths and the analysis period

The working directory is treated as the project root. The script defines
the `input` and `output` directories and the paths to the four database
exports.

The publication-year limits are set to 2016 and 2024. Both endpoints are
included in the later filtering step.

### Step 3 --- Check that all input files are present

Before importing data, the script checks whether each of the four
expected files exists. If one or more files are missing, execution stops
and the missing paths are printed.

This prevents the analysis from continuing with an incomplete set of
database exports without making the omission visible.

### Step 4 --- Import records from Scopus, Web of Science, and PubMed

The `bibliometrix::convert2df()` function converts the three database
exports into bibliometrix-compatible data frames:

-   Scopus is imported from CSV using `dbsource = "scopus"` and
    `format = "csv"`.
-   Web of Science is imported as plaintext using `dbsource = "wos"` and
    `format = "plaintext"`.
-   PubMed is imported using `dbsource = "pubmed"` and
    `format = "pubmed"`.

The resulting objects are named `M_scopus`, `M_wos`, and `M_pubmed`. The
conversion step maps database-specific export fields to the bibliometrix
field conventions used in the subsequent analysis.

### Step 5 --- Import and map IEEE Xplore records

IEEE Xplore is imported separately with `read.csv()`. The options
`check.names = FALSE` and `stringsAsFactors = FALSE` preserve the
original column headings and avoid converting text columns to factors.

The helper function `get_column()` looks for a requested column name
among a list of candidate names. If a column is found, its values are
returned as character strings. If it is not found, the function returns
an `NA` character vector of the appropriate length. This allows the
mapping code to run even when an optional IEEE field is absent.

The script then creates `M_ieee`, mapping IEEE export columns to
bibliometrix-style fields. Examples include:

  IEEE Xplore export column   Mapped field
  --------------------------- --------------
  Authors                     `AU`
  Document Title              `TI`
  Publication Title           `SO`
  Publication Year            `PY`
  Abstract                    `AB`
  Author Keywords             `DE`
  IEEE Terms                  `ID`
  Author Affiliations         `C1`
  Article Citation Count      `TC`
  Reference Count             `NR`
  DOI                         `DI`
  Volume / Issue              `VL` / `IS`
  Start Page / End Page       `BP` / `EP`
  ISSN / ISBNs                `SN` / `BN`
  Publisher                   `PU`
  PDF Link                    `UR`

Additional IEEE-specific fields are retained, including MeSH terms,
patent citation count, funding information, licence, dates, and the
document identifier. The `DB` field is set to `IEEE`.

The publication year is converted to an integer using the first four
characters of the source value. The citation count is converted to
numeric. Conversion warnings are suppressed; values that cannot be
converted become missing values (`NA`).

The script checks that the mapped IEEE data contains at least one
non-missing value in each of the required fields `AU`, `TI`, and `PY`.
If an entire required field is missing, execution stops. It then exports
`ieee_import_check.csv` so that the mapped IEEE records can be inspected
independently.

### Step 6 --- Combine the four imports and preserve the pre-deduplication data

The four imported data frames are combined row-wise with
`dplyr::bind_rows()` into `M_all`. Columns that are not present in every
source are retained, with missing values where a source did not provide
a field.

The combined data is saved before duplicate removal in two formats:

-   `merged_original.rds`: an R data file that preserves the data frame
    structure;
-   `merged_original.csv`: a tabular export that can be inspected
    outside R.

This preserves the original combined collection for comparison with the
deduplicated dataset.

### Step 7 --- Remove duplicate records

The script calls `bibliometrix::mergeDbSources()` with the four
database-specific data frames and `remove.duplicated = TRUE`. The
result, `M_unique`, is the deduplicated collection.

Deduplication is performed by bibliometrix's database-merging procedure.
It is not a manual title-by-title screening step. The exact matching and
merging behaviour therefore depends on the bibliometrix version and the
metadata available in the exports.

### Step 8 --- Restrict the dataset to the publication period and records with titles

The publication-year field (`PY`) is converted to integer. The script
then retains records that satisfy all of the following conditions:

1.  The publication year is available.
2.  The publication year is between 2016 and 2024, inclusive.
3.  The title field (`TI`) is not missing.
4.  The title is not an empty or whitespace-only string.

The resulting data frame is named `M_final`. If no records remain, the
script stops and displays an error message asking the user to check the
imported year and title fields and the selected period.

The final filtered dataset is saved as:

-   `final_dataset.rds`
-   `final_dataset.csv`

These files represent the dataset used by most of the subsequent
analyses.

### Step 9 --- Generate dataset and database summaries

The script creates `dataset_summary.csv`, which reports:

-   the number of records before deduplication (`M_all`);
-   the number of records after deduplication (`M_unique`);
-   the number of records in the final period-filtered dataset
    (`M_final`);
-   the first and last publication years in the final dataset;
-   the number of records with abstracts;
-   the number of records with DOIs;
-   the number of records with author keywords;
-   the number of records with cited references.

The summary is also printed in the R console.

A second table, `records_by_database.csv`, counts the records in the
original combined data (`M_all`) by the `DB` database-source field. It
is also printed in the console. Because this count is based on `M_all`,
it describes the imported records before deduplication and final
filtering.

### Step 10 --- Count publications by year

The script counts the records in `M_final` for each publication year
(`PY`), orders the results chronologically, and saves the table as
`publications_by_year.csv`.

This table is used to describe the annual distribution of publications
in the final dataset.

### Step 11 --- Run the general bibliometric analysis and save its summary

The script sets the random seed to `123` before the bibliometric
analyses and plots. This supports repeatability for procedures that use
random initialisation, although exact plot layouts can still depend on
package versions and the software environment.

`bibliometrix::biblioAnalysis()` is applied to `M_final`, with
semicolons used as the separator for multi-value fields. The resulting
analysis object is summarised with `summary()`, requesting the top 20
items for applicable summary lists and disabling interactive pauses.

The printed summary is saved to `bibliometrix_summary.txt`.

### Step 12 --- Calculate citation statistics by publication year

The citation-count field (`TC`) is converted to numeric in a temporary
variable. Records are grouped by publication year, and the script
calculates:

-   total records for the year;
-   records with an available citation count;
-   records with a missing or non-numeric citation count;
-   mean citation count among records with available values;
-   median citation count among records with available values.

The results are saved as `citation_statistics_by_year.csv`.

A line plot of mean citations by publication year is then created, using
only years for which a mean is available. The figure is saved as
`mean_citations_by_year.png` at 300 dpi.

Citation counts can differ between bibliographic databases and may
reflect different update dates or coverage. The year-level calculation
uses the citation value retained in `M_final`; it should not be
interpreted as a harmonised, common citation index across all providers.

### Step 13 --- Describe annual production, document types, sources, and authors

**Annual scientific production.** The script counts records per year in
`M_final` and creates a column chart with the publication count
displayed above each bar. The figure is saved as
`annual_scientific_production.png`.

**Document types.** Records are counted by the document-type field
(`DT`) and ordered by frequency. The table is saved as
`document_types.csv`.

**Most relevant sources.** Records are counted by source title (`SO`).
The 20 most frequent sources are saved as `most_relevant_sources.csv`.

**Most relevant authors.** The author field (`AU`) is split on
semicolons so that each author can be counted separately. Empty author
entries are removed, and duplicate author--document pairs are excluded
before counting. The 20 authors with the highest number of publications
in the dataset are saved as `most_relevant_authors.csv`.

This last table measures author productivity in the current corpus. It
is not a ranking of the most frequently cited authors.

### Step 14 --- Compare citation indicators by database

The citation comparison uses `M_all`, the combined records before
deduplication, rather than `M_final`. It first converts publication
years and citation counts to numeric values, then retains records with a
valid title and a publication year between 2016 and 2024.

For each database (`DB`), it calculates:

-   number of records;
-   number of documents with and without citation data;
-   total citations;
-   mean and median citations;
-   number of documents with at least 10 citations;
-   number of documents with zero citations.

The result is saved as `citation_summary_by_database.csv`.

This is a source-specific descriptive comparison. Citation counts from
different databases are not necessarily directly comparable because
coverage, citation collection, and update schedules may differ.

### Step 15 --- Identify the most cited documents in the final merged dataset

If `M_final` contains a `TC` field and at least one usable citation
value, the script converts citation counts to numeric and selects the 20
records with the highest values.

The output includes title, authors, year, source, DOI, citation source,
and citation count. The citation source is taken from `DB_Original` when
that field is available; otherwise, the script uses `DB`.

The table is saved as `most_cited_documents.csv`. The citation value in
the deduplicated record should be interpreted in light of the merging
behaviour and the original source metadata.

### Step 16 --- Calculate author-level productivity and citation indicators

The author field (`AU`) is split into individual author names. Each
author--document pair is retained once, and the citation count is
converted to numeric.

For each author name, the script calculates:

-   `Publications`: number of distinct documents in which the author
    appears;
-   `Documents_with_citation_data`: number of those documents with an
    available citation count;
-   `Total_Citations`: sum of available citation counts;
-   `Author_H_index`: h-index calculated from the available citation
    counts of documents attributed to that author;
-   `I10_index`: number of attributed documents with at least 10
    citations.

The results are saved as `author_metrics.csv`.

These are corpus-level author indicators, not complete career-level
metrics. They are restricted to the publications in `M_final`. The
script does not resolve author-name variants or distinguish different
researchers who share the same name. The citation counts are those
present in the merged records.

### Step 17 --- Extract affiliations and countries

The script uses `bibliometrix::metaTagExtraction()` to extract
institutional-university information (`AU_UN`) and country information
(`AU_CO`) from the affiliation field (`C1`).

The enriched data frame is named `M_geo` and is saved as
`dataset_with_extracted_metadata.csv`.

The quality of these results depends on the completeness and consistency
of the affiliation metadata supplied by the databases and on
bibliometrix's extraction procedure.

### Step 18 --- Calculate affiliation and country frequencies

For affiliations, the script separates multiple `AU_UN` values into
individual rows, removes blank values, and counts each affiliation no
more than once per publication. The resulting table is saved as
`affiliation_frequency.csv`.

For countries, it applies the same procedure to `AU_CO`. Each country is
counted at most once per publication, even if several co-authors from
that country are listed on the same paper. The result is saved as
`country_frequency.csv`.

These tables describe the affiliations and countries represented in the
final corpus. They depend on the extracted affiliation metadata and
should be interpreted with that limitation in mind.

### Step 19 --- Standardise author keywords and Keywords Plus

The script defines a `keyword_synonyms` dictionary. The left-hand side
contains variants to be replaced, and the right-hand side gives the
preferred standardised term. Examples include:

-   `AI` → `artificial intelligence`;
-   `ML` and `machine-learning` → `machine learning`;
-   `IoT` → `internet of things`;
-   `MAS` and `multi agent systems` → `multi-agent systems`;
-   `EHR` → `electronic health records`;
-   `EMR` → `electronic medical records`;
-   `HL7 FHIR` and the full FHIR expression → `fhir`.

The `normalize_keywords()` helper function performs the following
operations for each record:

1.  Replaces missing keyword values with an empty string.
2.  Splits the keyword string at semicolons.
3.  Converts each keyword to lowercase and trims leading and trailing
    spaces.
4.  Removes empty entries.
5.  Replaces terms found in the synonym dictionary with their
    standardised forms.
6.  Removes duplicate terms within the same publication.
7.  Joins the remaining terms back into a semicolon-separated string.

The function is applied to `DE` (author keywords) and `ID` (Keywords
Plus). These fields in `M_final` are therefore standardised before the
keyword-frequency and network analyses.

The dictionary is an explicit analytical decision: changing it can
change keyword counts, co-occurrence relationships, and thematic
results. Any changes to the dictionary should be documented and the
analysis rerun.

### Step 20 --- Calculate author-keyword and Keywords Plus frequencies

**Author keywords.** The standardised `DE` field is split into
individual keywords. Blank values are removed, and the frequency of each
keyword across the dataset is calculated. The table is saved as
`author_keyword_frequency.csv`.

**Keywords Plus.** The same procedure is applied to the standardised
`ID` field. The resulting table is saved as
`keywords_plus_frequency.csv`.

The 20 most frequent author keywords are selected for a horizontal bar
chart, saved as `top_author_keywords.png` at 300 dpi.

### Step 21 --- Construct the keyword co-occurrence network

`bibliometrix::biblioNetwork()` creates a co-occurrence matrix from the
author-keyword field (`DE`) in `M_final`. Semicolons separate multiple
keywords in a record.

The network is plotted with `networkPlot()`. The plot uses
association-strength normalisation, displays up to 50 terms, and uses
the Fruchterman layout. The figure is written to
`keyword_cooccurrence_network.png`.

In this network, links represent author keywords that occur together in
records. The visual grouping and layout are descriptive; they should not
be interpreted as proof of causal or semantic relationships.

### Step 22 --- Plot the author collaboration network

The script attempts to plot an author collaboration network with up to
50 authors, using a Fruchterman layout and labels. The intended output
is `author_collaboration_network.png`.

### Step 23 --- Construct the country collaboration network

A country collaboration matrix is generated from `M_geo` using
`biblioNetwork()` with `analysis = "collaboration"` and
`network = "countries"`.

The network is plotted with a circular layout, displaying up to 30
countries. The figure is saved as `country_collaboration_network.png`.

The network represents co-authorship links between countries as
identified from the affiliation metadata. Its coverage and accuracy
depend on the quality of `C1` and the country extraction performed in
Step 17.

### Step 24 --- Create the thematic map

`thematicMap()` analyses the standardised author keywords (`DE`) to
identify themes and position them according to their centrality and
density.

The script sets the maximum number of terms to 250, the minimum keyword
frequency to 2, disables stemming, and sets the label count parameter
to 1. It then adjusts the map's text formatting.

The thematic-map object is saved as `thematic_map_results.rds`. The
figure is exported in two formats:

-   `thematic_map.png`
-   `thematic_map.pdf`

The map is based on author keywords, not on the Keywords Plus field.

### Step 25 --- Analyse thematic evolution

`thematicEvolution()` analyses changes in author-keyword themes across
the periods defined by `years = c(2019, 2022)`. It uses the standardised
`DE` field, a maximum of 250 terms, a minimum frequency of 2, and no
stemming.

The resulting object is saved as `thematic_evolution_results.rds`.

`plotThematicEvolution()` then creates the visualisation from the
object's `Nodes` and `Edges`. The plot is exported as
`thematic_evolution.html` using `htmlwidgets::saveWidget()` with
`selfcontained = FALSE`.

Because the HTML is not self-contained, keep any supporting files or
folder created alongside it when sharing or moving the output. Open the
HTML file in a web browser to inspect the interactive visualisation.

### Step 26 --- Analyse conceptual structure and create keyword maps

`conceptualStructure()` performs Multiple Correspondence Analysis (MCA)
on the standardised author keywords (`DE`). The script specifies a
minimum degree of 2, five clusters, no stemming, a label size of 10, and
10 documents; graph creation within the function is disabled.

The resulting object is stored in `CS`. The script then exports
`CS$graph_terms` to `conceptual_structure.png`.

The following section also exports `CS$graph_terms` to
`factorial_map_keywords.png`. **In the supplied script, both files are
generated from the same object component (`CS$graph_terms`) with the
same plotting command.** Consequently, these two image files are
duplicates in content, despite their different filenames. If a distinct
factorial map is intended, the plotting code needs to be revised to use
the appropriate component or plotting result; the current script does
not create a separate one.

### Step 27 --- Calculate corpus-level citation indicators

The citation-count field (`TC`) is converted to numeric. Missing or
non-numeric values are excluded from the vector used for the citation
indicators.

The script calculates:

-   total publications in `M_final`;
-   publications with available citation data;
-   number of missing citation values;
-   total citations among records with available values;
-   mean and median citations among records with available values;
-   corpus h-index;
-   corpus i10-index.

The h-index is calculated by sorting the available citation counts in
descending order and finding the largest rank for which the citation
count is at least that rank. The i10-index counts records with at least
10 citations.

The results are printed and saved as `corpus_citation_indicators.csv`
and `corpus_citation_indicators.rds`.

These indicators describe the records in this particular corpus and the
citation data available in the exports. They are not
database-independent measures.

### Step 28 --- Save the final dataset and compile the Excel workbook

The final bibliometrix data frame is saved as `bibliometrix_final.rds`.

The script creates `bibliometric_results.xlsx` and adds worksheets
containing the principal tables:

-   Dataset Summary
-   Database Counts
-   Annual Production
-   Document Types
-   Sources
-   Author Metrics
-   Citations by Database
-   Author Keywords
-   Keywords Plus

The workbook is intended as a convenient consolidated view of selected
results. It does not replace the individual CSV files or the saved R
objects.

### Step 29 --- Save software and analysis metadata

For reproducibility, the script saves the output of `sessionInfo()` to
`session_info.txt`. This records the R version, platform, and attached
package information for the R session.

It also creates `analysis_metadata.csv`, recording:

-   export/run date and time;
-   start and end years;
-   R version;
-   installed `bibliometrix` version.

The timestamp records when the script was run; it is not a substitute
for recording when each database was searched or exported.

### Step 30 --- Display completion information

If execution reaches the end, the script prints a completion message,
the number of records in `M_final`, and the output directory path.

## 4. Main output files

The following table summarises the files generated by the script. All
are written to the `output` directory.

  ---------------------------------------------------------------------------
  Output file                             Contents
  --------------------------------------- -----------------------------------
  `ieee_import_check.csv`                 IEEE records after mapping to
                                          bibliometrix fields

  `merged_original.rds` /                 Four database imports combined
  `merged_original.csv`                   before deduplication

  `final_dataset.rds` /                   Deduplicated dataset filtered to
  `final_dataset.csv`                     2016--2024 and records with titles

  `dataset_summary.csv`                   Dataset-level counts and metadata
                                          availability

  `records_by_database.csv`               Imported record counts by database

  `publications_by_year.csv`              Publication counts by year

  `bibliometrix_summary.txt`              General bibliometrix summary

  `citation_statistics_by_year.csv`       Mean, median, and availability of
                                          citation counts by year

  `mean_citations_by_year.png`            Mean citations by publication year

  `annual_scientific_production.png`      Annual publication counts

  `document_types.csv`                    Document-type frequencies

  `most_relevant_sources.csv`             20 most frequent publication
                                          sources

  `most_relevant_authors.csv`             20 most productive authors in the
                                          corpus

  `citation_summary_by_database.csv`      Citation indicators grouped by
                                          source database

  `most_cited_documents.csv`              Up to 20 most cited documents, if
                                          citation data are available

  `author_metrics.csv`                    Corpus-level author productivity
                                          and citation indicators

  `dataset_with_extracted_metadata.csv`   Final dataset with extracted
                                          affiliation and country metadata

  `affiliation_frequency.csv`             Publication frequency by
                                          affiliation

  `country_frequency.csv`                 Publication frequency by country

  `author_keyword_frequency.csv`          Frequencies of standardised author
                                          keywords

  `keywords_plus_frequency.csv`           Frequencies of standardised
                                          Keywords Plus terms

  `top_author_keywords.png`               Plot of the 20 most frequent author
                                          keywords

  `keyword_cooccurrence_network.png`      Author-keyword co-occurrence
                                          network

  `author_collaboration_network.png`      Intended author collaboration
                                          network; see Step 22 correction

  `country_collaboration_network.png`     Country collaboration network

  `thematic_map_results.rds`              Saved thematic-map object

  `thematic_map.png` / `thematic_map.pdf` Thematic map

  `thematic_evolution_results.rds`        Saved thematic-evolution object

  `thematic_evolution.html`               Interactive thematic-evolution
                                          visualisation

  `conceptual_structure.png`              Conceptual-structure terms graph

  `factorial_map_keywords.png`            Currently exported from the same
                                          graph as `conceptual_structure.png`

  `corpus_citation_indicators.csv` /      Corpus-level citation indicators
  `.rds`                                  

  `bibliometrix_final.rds`                Final bibliometrix dataset

  `bibliometric_results.xlsx`             Workbook of selected result tables

  `session_info.txt`                      R and attached package session
                                          information

  `analysis_metadata.csv`                 Run date, period, R version, and
                                          bibliometrix version
  ---------------------------------------------------------------------------

Some outputs are conditional. For example, `most_cited_documents.csv` is
written only if usable citation data are available. Affiliation and
country frequency files are written only if the corresponding extracted
fields exist.

## 5. Re-running the analysis

1.  Install the R version and packages specified by the project's
    environment documentation.
2.  Place the four database exports in the `input` folder, using the
    expected filenames.
3.  Set the R working directory to the project root (the folder
    containing `input` and the script).
4.  Apply the `author_network` correction described in Step 22 before
    running the complete script.
5.  Run the script from top to bottom in a fresh R session.
6.  Check the console for errors and warnings.
7.  Inspect `dataset_summary.csv`, `records_by_database.csv`, and the
    saved intermediate datasets to verify that import, merging,
    deduplication, and filtering behaved as expected.
8.  Inspect the figures and tables, and retain the generated
    `session_info.txt` and `analysis_metadata.csv` with the results.

For a reproducible submission, distribute the script, this guide, the
environment/version information, the database export files where
licensing permits, and the output files needed to audit the reported
results. Database export terms may restrict redistribution; check the
relevant provider conditions before sharing raw exports.

## 6. Reproducibility and interpretation limitations to report

The following points are important when interpreting or reproducing the
outputs:

-   **Deduplication:** duplicate removal is performed by
    `mergeDbSources()`. Results may depend on metadata quality and the
    bibliometrix version.
-   **Citation comparability:** citation counts are provider-specific
    and may not be harmonised. The script therefore also reports
    citation summaries by database.
-   **Author disambiguation:** author names are split on semicolons, but
    spelling variants and homonyms are not resolved.
-   **Affiliation extraction:** institutional and country analyses
    depend on the content and consistency of the affiliation field.

