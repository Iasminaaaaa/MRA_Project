# MRA PAPER: BIBLIOMETRIC INVESTIGATION
# Period: 2016-2024
# Databases: Scopus, Web of Science, PubMed, IEEE Xplore


packages <- c("bibliometrix","dplyr","tidyr","stringr","readr","readxl","ggplot2","openxlsx","htmlwidgets")

for (p in packages) {
  if (!requireNamespace(p, quietly = TRUE)) {
    install.packages(p)
  }
}

library(bibliometrix)
library(dplyr)
library(tidyr)
library(stringr)
library(readr)
library(ggplot2)
library(openxlsx)

project_dir <- getwd()

input_dir  <- file.path(project_dir, "input")
output_dir <- file.path(project_dir, "output")

dir.create(output_dir, showWarnings = FALSE)
scopus_file <- file.path(input_dir, "scopus.csv")
wos_file    <- file.path(input_dir, "wos.txt")
pubmed_file <- file.path(input_dir, "pubmed.txt")
ieee_file   <- file.path(input_dir, "ieee.csv")

start_year <- 2016
end_year   <- 2024

files <- c(
  scopus_file,
  wos_file,
  pubmed_file,
  ieee_file
)

missing_files <- files[!file.exists(files)]

if (length(missing_files) > 0) {
  stop(
    "The following input files are missing:\n",
    paste(missing_files, collapse = "\n")
  )
}

#IMPORT SCOPUS
M_scopus <- convert2df(
  file = scopus_file,
  dbsource = "scopus",
  format = "csv"
)

#IMPORT WEB OF SCIENCE
M_wos <- convert2df(
  file = wos_file,
  dbsource = "wos",
  format = "plaintext"
)

#IMPORT PUBMED
M_pubmed <- convert2df(
  file = pubmed_file,
  dbsource = "pubmed",
  format = "pubmed"
)

# IMPORT IEEE XPLORE
ieee_raw <- read.csv(
  file.path(input_dir, "ieee.csv"),
  check.names = FALSE,
  stringsAsFactors = FALSE
)

# Helper function to retrieve columns safely
get_column <- function(data, candidates) {
  found <- candidates[candidates %in% names(data)]
  
  if (length(found) == 0) {
    return(rep(NA_character_, nrow(data)))
  }
  
  as.character(data[[found[1]]])
}

# Map IEEE Xplore columns to bibliometrix fields
M_ieee <- data.frame(
  
  AU = get_column(ieee_raw, c("Authors")),
  TI = get_column(ieee_raw, c("Document Title")),
  SO = get_column(ieee_raw, c("Publication Title")),
  PY = get_column(ieee_raw, c("Publication Year")),
  AB = get_column(ieee_raw, c("Abstract")),
  DE = get_column(ieee_raw, c("Author Keywords")),
  ID = get_column(ieee_raw, c("IEEE Terms")),
  C1 = get_column(ieee_raw, c("Author Affiliations")),
  TC = get_column(ieee_raw, c("Article Citation Count")),
  NR = get_column(ieee_raw, c("Reference Count")),
  DI = get_column(ieee_raw, c("DOI")),
  VL = get_column(ieee_raw, c("Volume")),
  IS = get_column(ieee_raw, c("Issue")),
  BP = get_column(ieee_raw, c("Start Page")),
  EP = get_column(ieee_raw, c("End Page")),
  SN = get_column(ieee_raw, c("ISSN")),
  BN = get_column(ieee_raw, c("ISBNs")),
  PU = get_column(ieee_raw, c("Publisher")),
  UR = get_column(ieee_raw, c("PDF Link")),
  
  # IEEE-specific information
  IEEE_Mesh_Terms = get_column(ieee_raw, c("Mesh_Terms")),
  IEEE_Patent_Citation_Count = get_column(
    ieee_raw, c("Patent Citation Count")
  ),
  IEEE_Funding_Information = get_column(
    ieee_raw, c("Funding Information")
  ),
  IEEE_License = get_column(ieee_raw, c("License")),
  IEEE_Date_Added = get_column(
    ieee_raw, c("Date Added To Xplore")
  ),
  IEEE_Online_Date = get_column(ieee_raw, c("Online Date")),
  IEEE_Issue_Date = get_column(ieee_raw, c("Issue Date")),
  IEEE_Meeting_Date = get_column(ieee_raw, c("Meeting Date")),
  IEEE_Document_Identifier = get_column(
    ieee_raw, c("Document Identifier")
  ),
  
  DB = "IEEE",
  
  stringsAsFactors = FALSE
)

# Convert publication year to integer
M_ieee$PY <- suppressWarnings(
  as.integer(substr(trimws(M_ieee$PY), 1, 4))
)

# Convert total citations to numeric
M_ieee$TC <- suppressWarnings(
  as.numeric(M_ieee$TC)
)

# Check required fields, if one column is entirely missing ->stop the script
required_fields <- c("AU", "TI", "PY")

for (field in required_fields) {
  if (all(is.na(M_ieee[[field]]))) {
    stop(paste("Required IEEE field is missing:", field))
  }
}

# Save IEEE import for inspection
write.csv(
  M_ieee,
  file.path(output_dir, "ieee_import_check.csv"),
  row.names = FALSE,
  na = ""
)


M_all <- dplyr::bind_rows(
  M_scopus,
  M_wos,
  M_pubmed,
  M_ieee
)

# copy of the unfiltered merged dataset
saveRDS(
  M_all,
  file.path(output_dir, "merged_original.rds")
)

write.csv(
  M_all,
  file.path(output_dir, "merged_original.csv"),
  row.names = FALSE
)

# REMOVE DUPLICATES
M_unique <- mergeDbSources(
  M_scopus,
  M_wos,
  M_pubmed,
  M_ieee,
  remove.duplicated = TRUE
)

# FILTER PUBLICATION YEARS
M_unique$PY <- suppressWarnings(
  as.integer(as.character(M_unique$PY))
)

M_final <- M_unique %>%
  filter(
    !is.na(PY),
    PY >= start_year,
    PY <= end_year
  )

# REMOVE RECORDS WITHOUT TITLES
M_final <- M_final %>%
  filter(
    !is.na(TI),
    str_trim(as.character(TI)) != ""
  )

if (nrow(M_final) == 0) {
  stop(
    "No records remain after year and title filtering. ",
    "Check the imported publication years, title fields and selected period."
  )
}

saveRDS(
  M_final,
  file.path(output_dir, "final_dataset.rds")
)

write.csv(
  M_final,
  file.path(output_dir, "final_dataset.csv"),
  row.names = FALSE,
  na = ""
)

dataset_summary <- data.frame(
  Metric = c(
    "Records before deduplication",
    "Records after deduplication",
    "Records in final period",
    "First publication year",
    "Last publication year",
    "Records with abstracts",
    "Records with DOI",
    "Records with author keywords",
    "Records with cited references"
  ),
  
  Value = c(
    nrow(M_all),
    nrow(M_unique),
    nrow(M_final),
    min(M_final$PY, na.rm = TRUE),
    max(M_final$PY, na.rm = TRUE),
    sum(!is.na(M_final$AB) & M_final$AB != ""),
    sum(!is.na(M_final$DI) & M_final$DI != ""),
    sum(!is.na(M_final$DE) & M_final$DE != ""),
    sum(
      !is.na(M_final$CR_raw) &
        M_final$CR_raw != "" &
        M_final$CR_raw != "NA"
    )
  )
)

write.csv(
  dataset_summary,
  file.path(output_dir, "dataset_summary.csv"),
  row.names = FALSE
)

print(dataset_summary)

# RECORDS BY DATABASE
database_summary <- M_all %>%
  count(DB, name = "Records") %>%
  arrange(desc(Records))

write.csv(
  database_summary,
  file.path(output_dir, "records_by_database.csv"),
  row.names = FALSE
)

print(database_summary)

# RECORDS BY YEAR
year_summary <- M_final %>%
  count(PY, name = "Publications") %>%
  arrange(PY)

write.csv(
  year_summary,
  file.path(output_dir, "publications_by_year.csv"),
  row.names = FALSE
)

# QUANTITATIVE BIBLIOMETRIC ANALYSIS
# Reproducibility for analyses and plots that use stochastic layouts.
set.seed(123)

# BIBLIOMETRIC ANALYSIS
results <- biblioAnalysis(
  M_final,
  sep = ";"
)

# SUMMARY
summary_results <- summary(
  results,
  k = 20,
  pause = FALSE
)

capture.output(
  summary_results,
  file = file.path(output_dir, "bibliometrix_summary.txt")
)

# STANDARD BIBLIOMETRIC PLOTS
# Calculate citation statistics by publication year
citation_by_year <- M_final %>%
  mutate(
    TC_numeric = suppressWarnings(
      as.numeric(as.character(TC))
    )
  ) %>%
  group_by(PY) %>%
  summarise(
    Total_records = n(),
    Available_citations = sum(!is.na(TC_numeric)),
    Missing_citations = sum(is.na(TC_numeric)),
    
    Mean_citations = if (any(!is.na(TC_numeric))) {
      mean(TC_numeric, na.rm = TRUE)
    } else {
      NA_real_
    },
    
    Median_citations = if (any(!is.na(TC_numeric))) {
      median(TC_numeric, na.rm = TRUE)
    } else {
      NA_real_
    },
    
    .groups = "drop"
  ) %>%
  arrange(PY)

write.csv(
  citation_by_year,
  file.path(output_dir, "citation_statistics_by_year.csv"),
  row.names = FALSE
)

# Plot mean citations using records with available citation data
citation_plot_data <- citation_by_year %>%
  filter(is.finite(Mean_citations))

p_citations <- ggplot(
  citation_plot_data,
  aes(x = PY, y = Mean_citations)
) +
  geom_line(linewidth = 1) +
  geom_point(size = 2) +
  scale_x_continuous(breaks = 2016:2024) +
  labs(
    title = "Mean Citations per Document by Publication Year",
    x = "Publication Year",
    y = "Mean Citations"
  ) +
  theme_minimal()

ggsave(
  file.path(output_dir, "mean_citations_by_year.png"),
  plot = p_citations,
  width = 10,
  height = 6,
  dpi = 300
)
# ANNUAL SCIENTIFIC PRODUCTION
annual_production <- M_final %>%
  count(PY, name = "Publications") %>%
  arrange(PY)

p_annual <- ggplot(
  annual_production,
  aes(x = PY, y = Publications)
) +
  geom_col() +
  geom_text(
    aes(label = Publications),
    vjust = -0.4
  ) +
  labs(
    title = "Annual Scientific Production",
    x = "Publication Year",
    y = "Number of Publications"
  ) +
  theme_minimal()

ggsave(
  file.path(output_dir, "annual_scientific_production.png"),
  p_annual,
  width = 9,
  height = 5,
  dpi = 300
)

# DOCUMENT TYPES
document_types <- M_final %>%
  count(DT, sort = TRUE)

write.csv(
  document_types,
  file.path(output_dir, "document_types.csv"),
  row.names = FALSE
)

# MOST RELEVANT SOURCES
most_relevant_sources <- M_final %>%
  count(SO, sort = TRUE) %>%
  slice_head(n = 20)

write.csv(
  most_relevant_sources,
  file.path(output_dir, "most_relevant_sources.csv"),
  row.names = FALSE
)

# MOST RELEVANT AUTHORS
# This measures author productivity in the current corpus, not cited authors.
most_relevant_authors <- M_final %>%
  mutate(
    doc_id = row_number(),
    author_list = str_split(as.character(AU), ";")
  ) %>%
  filter(!is.na(AU), str_trim(as.character(AU)) != "") %>%
  unnest(author_list) %>%
  mutate(author_list = str_trim(author_list)) %>%
  filter(author_list != "") %>%
  distinct(doc_id, author_list) %>%
  count(author_list, name = "Publications", sort = TRUE) %>%
  slice_head(n = 20)

write.csv(
  most_relevant_authors,
  file.path(output_dir, "most_relevant_authors.csv"),
  row.names = FALSE
)

# CITATION ANALYSIS
# Citation counts from different databases are not directly harmonized.
# Report them by source using the original, non-deduplicated imports.
citation_summary_by_database <- M_all %>%
  mutate(
    PY_numeric = suppressWarnings(as.integer(as.character(PY))),
    TC_numeric = suppressWarnings(as.numeric(as.character(TC)))
  ) %>%
  filter(
    !is.na(PY_numeric),
    PY_numeric >= start_year,
    PY_numeric <= end_year,
    !is.na(TI),
    str_trim(as.character(TI)) != ""
  ) %>%
  group_by(DB) %>%
  summarise(
    Records = n(),
    Documents_with_citation_data = sum(!is.na(TC_numeric)),
    Documents_without_citation_data = sum(is.na(TC_numeric)),
    Total_citations = if (all(is.na(TC_numeric))) NA_real_ else sum(TC_numeric, na.rm = TRUE),
    Mean_citations = if (all(is.na(TC_numeric))) NA_real_ else mean(TC_numeric, na.rm = TRUE),
    Median_citations = if (all(is.na(TC_numeric))) NA_real_ else median(TC_numeric, na.rm = TRUE),
    Documents_with_at_least_10_citations = sum(TC_numeric >= 10, na.rm = TRUE),
    Documents_with_zero_citations = sum(TC_numeric == 0, na.rm = TRUE),
    .groups = "drop"
  ) %>%
  arrange(DB)

write.csv(
  citation_summary_by_database,
  file.path(output_dir, "citation_summary_by_database.csv"),
  row.names = FALSE
)

# The deduplicated collection retains one record per publication. Where the merge finds duplicates, bibliometrix keeps the highest available TC value
if ("TC" %in% names(M_final)) {
  citation_data <- suppressWarnings(
    as.numeric(as.character(M_final$TC))
  )

  if (any(!is.na(citation_data))) {
    most_cited <- M_final %>%
      mutate(
        Citation_Count = citation_data,
        Citation_Source = if ("DB_Original" %in% names(M_final)) {
          as.character(DB_Original)
        } else {
          as.character(DB)
        }
      ) %>%
      arrange(desc(Citation_Count)) %>%
      select(TI, AU, PY, SO, DI, Citation_Source, Citation_Count) %>%
      slice_head(n = 20)

    write.csv(
      most_cited,
      file.path(output_dir, "most_cited_documents.csv"),
      row.names = FALSE,
      na = ""
    )
  }
}

# AUTHOR PRODUCTIVITY AND H-INDEX
# CALCULATE CORPUS-LEVEL AUTHOR METRICS. These are based on citation counts reported by the source records, author-name variants are not resolved
author_data <- M_final %>%
  filter(!is.na(AU), str_trim(as.character(AU)) != "") %>%
  mutate(
    doc_id = row_number(),
    author_list = str_split(as.character(AU), ";")
  ) %>%
  unnest(author_list) %>%
  mutate(
    author_list = str_trim(author_list),
    TC_numeric = suppressWarnings(as.numeric(as.character(TC)))
  ) %>%
  filter(author_list != "") %>%
  distinct(doc_id, author_list, .keep_all = TRUE)

author_metrics <- author_data %>%
  group_by(author_list) %>%
  summarise(
    Publications = n_distinct(doc_id),
    
    Documents_with_citation_data = sum(!is.na(TC_numeric)),
    
    Total_Citations = if (all(is.na(TC_numeric))) {
      NA_real_
    } else {
      sum(TC_numeric, na.rm = TRUE)
    },
    
    Author_H_index = {
      x <- sort(TC_numeric[!is.na(TC_numeric)], decreasing = TRUE)
      
      if (length(x) == 0) {
        NA_integer_
      } else {
        as.integer(max(c(0, which(x >= seq_along(x)))))
      }
    },
    
    I10_index = sum(TC_numeric >= 10, na.rm = TRUE),
    
    .groups = "drop"
  ) %>%
  arrange(desc(Publications))

write.csv(
  author_metrics,
  file.path(output_dir, "author_metrics.csv"),
  row.names = FALSE
)

# AFFILIATIONS AND COUNTRIES
# Results depend on the quality and consistency of C1.
M_geo <- metaTagExtraction(
  M_final,
  Field = "AU_UN",
  sep = ";"
)

M_geo <- metaTagExtraction(
  M_geo,
  Field = "AU_CO",
  sep = ";"
)

write.csv(
  M_geo,
  file.path(output_dir, "dataset_with_extracted_metadata.csv"),
  row.names = FALSE
)

# AFFILIATION FREQUENCIES
# Count each affiliation at most once per publication
if ("AU_UN" %in% names(M_geo)) {
  affiliation_frequency <- M_geo %>%
    mutate(doc_id = row_number()) %>%
    filter(!is.na(AU_UN), str_trim(as.character(AU_UN)) != "") %>%
    separate_rows(AU_UN, sep = ";") %>%
    mutate(AU_UN = str_trim(AU_UN)) %>%
    filter(AU_UN != "") %>%
    distinct(doc_id, AU_UN) %>%
    count(AU_UN, name = "Publications", sort = TRUE)

  write.csv(
    affiliation_frequency,
    file.path(output_dir, "affiliation_frequency.csv"),
    row.names = FALSE
  )
}

# COUNTRY FREQUENCIES
# Count each country at most once per publication, even when several co-authors from the same country contributed to one paper.

if ("AU_CO" %in% names(M_geo)) {
  country_frequency <- M_geo %>%
    mutate(doc_id = row_number()) %>%
    filter(!is.na(AU_CO), str_trim(as.character(AU_CO)) != "") %>%
    separate_rows(AU_CO, sep = ";") %>%
    mutate(AU_CO = str_trim(AU_CO)) %>%
    filter(AU_CO != "") %>%
    distinct(doc_id, AU_CO) %>%
    count(AU_CO, name = "Publications", sort = TRUE)

  write.csv(
    country_frequency,
    file.path(output_dir, "country_frequency.csv"),
    row.names = FALSE
  )
}

# CLEAN AND STANDARDIZE KEYWORDS
# 1. Define synonym dictionary
# The right side is the standardized term.

keyword_synonyms <- c(
    "hl7 fhir" = "fhir",
    "fast healthcare interoperability resources" = "fhir",
    "fast healthcare interoperability resources (fhir)" = "fhir",
    "electronic health record" = "electronic health records",
    "ehr" = "electronic health records",
    "electronic medical record" = "electronic medical records",
    "emr" = "electronic medical records",
    "clinical decision support system" = "clinical decision support systems",
    "internet of things (iot)" = "internet of things",
    "iot" = "internet of things",
    "multi agent systems" = "multi-agent systems",
    "multi-agent system" = "multi-agent systems",
    "mas" = "multi-agent systems",
    "machine-learning" = "machine learning",
    "ml" = "machine learning",
    "ai" = "artificial intelligence",
    "artificial intelligence (ai)" = "artificial intelligence",
    "health level 7" = "hl7",
    "electronic health records (ehr)" = "electronic health records",
    "clinical decision support" = "clinical decision support systems",
    "clinical decision support system" = "clinical decision support systems",
    "decision support system" = "decision support systems"
  )
  


# 2. Create function to standardize keywords

normalize_keywords <- function(x, synonyms) {
  
  x[is.na(x)] <- ""
  
  vapply(
    strsplit(as.character(x), ";", fixed = TRUE),
    
    function(keywords) {
      
      keywords <- tolower(trimws(keywords))
      keywords <- keywords[nzchar(keywords)]
      
      # Replace synonyms with standardized terms
      matched <- keywords %in% names(synonyms)
      
      keywords[matched] <- unname(
        synonyms[keywords[matched]]
      )
      
      # Remove duplicates within each publication
      keywords <- unique(keywords)
      
      paste(keywords, collapse = ";")
    },
    
    character(1)
  )
}

# 3. Apply to Author Keywords
M_final$DE <- normalize_keywords(
  M_final$DE,
  keyword_synonyms
)

# 4. Apply to Keywords Plus
M_final$ID <- normalize_keywords(
  M_final$ID,
  keyword_synonyms
)


# KEYWORD ANALYSIS
# AUTHOR KEYWORDS
keyword_frequency <- M_final %>%
  filter(!is.na(DE), DE != "") %>%
  separate_rows(DE, sep = ";") %>%
  mutate(
    DE = str_to_lower(str_trim(DE))
  ) %>%
  filter(DE != "") %>%
  count(DE, sort = TRUE)

write.csv(
  keyword_frequency,
  file.path(output_dir, "author_keyword_frequency.csv"),
  row.names = FALSE
)

# KEYWORDS PLUS
keywords_plus <- M_final %>%
  filter(!is.na(ID), ID != "") %>%
  separate_rows(ID, sep = ";") %>%
  mutate(
    ID = str_to_lower(str_trim(ID))
  ) %>%
  filter(ID != "") %>%
  count(ID, sort = TRUE)

write.csv(
  keywords_plus,
  file.path(output_dir, "keywords_plus_frequency.csv"),
  row.names = FALSE
)

# KEYWORD FREQUENCY FIGURE
top_keywords <- keyword_frequency %>%
  slice_head(n = 20)

p_keywords <- ggplot(
  top_keywords,
  aes(
    x = reorder(DE, n),
    y = n
  )
) +
  geom_col() +
  coord_flip() +
  labs(
    title = "Most Frequent Author Keywords",
    x = "Keyword",
    y = "Frequency"
  ) +
  theme_minimal() +
  theme(
    plot.title = element_text(size = 16, face = "bold"),
    axis.title = element_text(size = 14),
    axis.text = element_text(size = 12)
  )

ggsave(
  file.path(output_dir, "top_author_keywords.png"),
  p_keywords,
  width = 9,
  height = 7,
  dpi = 300
)

# NETWORK ANALYSIS
# KEYWORD CO-OCCURRENCE NETWORK
keyword_network <- biblioNetwork(
  M_final,
  analysis = "co-occurrences",
  network = "author_keywords",
  sep = ";"
)

png(
  file.path(output_dir, "keyword_cooccurrence_network.png"),
  width = 1800,
  height = 1400,
  res = 180
)

networkPlot(
  keyword_network,
  normalize = "association",
  n = 50,
  Title = "Keyword Co-occurrence Network",
  type = "fruchterman",
  community.repulsion = 0,
  size = TRUE,
  labelsize = 0.7
)

dev.off()

# AUTHOR COLLABORATION NETWORK

png(
  file.path(output_dir, "author_collaboration_network.png"),
  width = 3000,
  height = 2200,
  res = 220
)

author_network <- biblioNetwork(
  M_final,
  analysis = "collaboration",
  network = "authors",
  sep = ";"
)

networkPlot(
  author_network,
  n = 50,
  Title = "Author Collaboration Network",
  type = "fruchterman",
  size = TRUE,
  label = TRUE,
  labelsize = 0.6,
  label.n = 50,
  community.repulsion = 0.9,
  alpha = 0.5
)

dev.off()

# COUNTRY COLLABORATION NETWORK
country_network <- biblioNetwork(
  M_geo,
  analysis = "collaboration",
  network = "countries",
  sep = ";"
)

png(
  file.path(output_dir, "country_collaboration_network.png"),
  width = 1800,
  height = 1400,
  res = 180
)

networkPlot(
  country_network,
  n = 30,
  Title = "Country Collaboration Network",
  type = "circle",
  size = TRUE,
  labelsize = 1.2
)

dev.off()

# CONCEPTUAL STRUCTURE AND SYNTHESIS
# THEMATIC MAP uses author keywords (DE).
thematic_map <- thematicMap(
  M_final,
  field = "DE",
  n = 250,
  minfreq = 2,
  stemming = FALSE,
  size = 0.5,
  n.labels = 1
)

# Increase text size
thematic_map$map <- thematic_map$map +
  theme(
    plot.title = element_text(size = 16, face = "bold"),
    axis.title = element_text(size = 14),
    axis.text = element_text(size = 12)
  )

saveRDS(
  thematic_map,
  file.path(output_dir, "thematic_map_results.rds")
)

ggsave(
  filename = file.path(output_dir, "thematic_map.png"),
  plot = thematic_map$map,
  width = 10,
  height = 8,
  dpi = 300
)

ggsave(
  filename = file.path(output_dir, "thematic_map.pdf"),
  plot = thematic_map$map,
  width = 10,
  height = 8
)

# THEMATIC EVOLUTION
thematic_evolution <- thematicEvolution(
  M_final,
  field = "DE",
  years = c(2019, 2022),
  n = 250,
  minFreq = 2,
  stemming = FALSE
)

saveRDS(
  thematic_evolution,
  file.path(output_dir, "thematic_evolution_results.rds")
)

# THEMATIC EVOLUTION PLOT
p_evolution <- plotThematicEvolution(
  thematic_evolution$Nodes,
  thematic_evolution$Edges
)

htmlwidgets::saveWidget(
  p_evolution,
  file = file.path(output_dir, "thematic_evolution.html"),
  selfcontained = FALSE
)


# CONCEPTUAL STRUCTURE
CS <- conceptualStructure(
  M_final,
  field = "DE",
  method = "MCA",
  minDegree = 2,
  clust = 5,
  stemming = FALSE,
  labelsize = 10,
  documents = 10,
  graph = FALSE
)

# SAVE THE ACTUAL CONCEPTUAL STRUCTURE MAP
png(
  file.path(output_dir, "conceptual_structure.png"),
  width = 1800,
  height = 1400,
  res = 180
)

print(CS$graph_terms)

dev.off()

# Corpus-level citation indicators
# Convert citation counts to numeric
TC_numeric <- suppressWarnings(
  as.numeric(trimws(as.character(M_final$TC)))
)

# Keep only available citation values
citation_values <- TC_numeric[!is.na(TC_numeric)]

sorted_citations <- sort(citation_values, decreasing = TRUE)

corpus_h_index <- max(
  c(0, which(sorted_citations >= seq_along(sorted_citations)))
)

corpus_i10_index <- sum(citation_values >= 10)

citation_results <- data.frame(
  Total_publications = nrow(M_final),
  Publications_with_citation_data = length(citation_values),
  Missing_citation_values = sum(is.na(TC_numeric)),
  Total_citations = sum(citation_values),
  Mean_citations = mean(citation_values),
  Median_citations = median(citation_values),
  Corpus_h_index = corpus_h_index,
  Corpus_i10_index = corpus_i10_index
)

print(citation_results)

write.csv(
  citation_results,
  file.path(output_dir, "corpus_citation_indicators.csv"),
  row.names = FALSE
)

saveRDS(
  citation_results,
  file.path(output_dir, "corpus_citation_indicators.rds")
)

# FINAL TABLES AND DATA
saveRDS(
  M_final,
  file.path(output_dir, "bibliometrix_final.rds")
)

# WORKBOOK WITH IMPORTANT TABLES
wb <- createWorkbook()

addWorksheet(wb, "Dataset Summary")
writeData(wb, "Dataset Summary", dataset_summary)

addWorksheet(wb, "Database Counts")
writeData(wb, "Database Counts", database_summary)

addWorksheet(wb, "Annual Production")
writeData(wb, "Annual Production", annual_production)

addWorksheet(wb, "Document Types")
writeData(wb, "Document Types", document_types)

addWorksheet(wb, "Sources")
writeData(wb, "Sources", most_relevant_sources)

addWorksheet(wb, "Author Metrics")
writeData(wb, "Author Metrics", author_metrics)

addWorksheet(wb, "Citations by Database")
writeData(wb, "Citations by Database", citation_summary_by_database)

addWorksheet(wb, "Author Keywords")
writeData(wb, "Author Keywords", keyword_frequency)

addWorksheet(wb, "Keywords Plus")
writeData(wb, "Keywords Plus", keywords_plus)

saveWorkbook(
  wb,
  file.path(output_dir, "bibliometric_results.xlsx"),
  overwrite = TRUE
)

# Save R and package version information for reproducibility.
writeLines(
  capture.output(sessionInfo()),
  file.path(output_dir, "session_info.txt")
)

write.csv(
  data.frame(
    Exported_at = format(Sys.time(), "%Y-%m-%d %H:%M:%S %Z"),
    Start_year = start_year,
    End_year = end_year,
    R_version = R.version.string,
    Bibliometrix_version = as.character(utils::packageVersion("bibliometrix"))
  ),
  file.path(output_dir, "analysis_metadata.csv"),
  row.names = FALSE
)

cat(
  "\nBIBLIOMETRIC ANALYSIS FINISHED.\n",
  "Final records: ", nrow(M_final), "\n",
  "Results saved in: ", output_dir, "\n"
)