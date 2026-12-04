# CDISC ADaM Pipeline: SDTM → ADaM → TLFs → Report

An end-to-end, reproducible clinical trial analysis pipeline in R. It takes raw **CDISC SDTM** data, derives validated **ADaM** datasets with [`admiral`](https://pharmaverse.github.io/admiral/), produces standard **tables, listings and figures (TLFs)**, and renders a **Quarto** safety report, all orchestrated by [`targets`](https://docs.ropensci.org/targets/) and rebuilt with one command.

Data: the public **CDISC pilot study (CDISCPILOT01)**, a randomized, placebo-controlled trial of xanomeline (low and high dose, transdermal patch) in Alzheimer's disease, from the [`pharmaversesdtm`](https://pharmaverse.github.io/pharmaversesdtm/) package.

---

## What this project demonstrates

- **CDISC standards:** SDTM to ADaM (ADSL, ADAE, ADTTE in the BDS structure)
- **Clinical trial statistics:** treatment-emergent AE analysis, Kaplan–Meier, log-rank, Cox regression, proportional hazards diagnostics
- **Validation:** derivations compared with `pharmaverseadam` reference datasets, plus independent double programming
- **Reproducible automation:** `targets` dependency graph with caching, Quarto reporting, `renv` package locking
- **Quality:** 33 automated `testthat` checks covering derivation rules and reference values

---

## Pipeline

```mermaid
flowchart LR
    subgraph SDTM
      DM & EX & DS & AE
    end
    DM & EX & DS --> ADSL
    AE & ADSL --> ADAE
    ADSL & ADAE --> ADTTE
    ADSL --> T1[Demographics]
    ADSL & ADAE --> T2[TEAE table]
    ADTTE --> F1[KM plot]
    ADTTE --> T3[Median TTE]
    ADTTE --> T4[Cox model + PH test]
    T1 & T2 & F1 & T3 & T4 --> R[Quarto report]
```

| Dataset | Structure | Key derivations |
|---|---|---|
| **ADSL** | One row per subject (306) | Treatment start/end, duration, randomized and safety flags, end-of-study status and reason, age groups |
| **ADAE** | One row per AE (1,191) | Partial-date imputation, study day, duration, **treatment-emergent flag** (first dose to last dose + 30 days), worst-severity flag |
| **ADTTE** | One row per subject per parameter (252) | Time to first dermatologic event: event date, censoring at last dose, `AVAL`, `CNSR` |

---

## Key results

**Safety population, by actual treatment** (Placebo N=86, Low Dose N=96, High Dose N=72)

| | Placebo | Low Dose | High Dose |
|---|---|---|---|
| Any TEAE | 75.6% | 87.5% | 94.4% |
| Application site pruritus | 7.0% | 24.0% | 29.2% |
| First dermatologic event | 34.1% | 66.3% | 83.3% |
| Median time to event (days) | NR | 30 | 30 |
| Hazard ratio vs placebo (95% CI) | n/a | 4.25 (2.72–6.67) | 5.44 (3.44–8.61) |

Dermatologic events show a clear dose-related increase (p < 0.001 for both doses vs placebo). The proportional hazards assumption holds (Schoenfeld global p = 0.5). NR = not reached.

![Kaplan–Meier plot](output/tlf/f_km_ttde.png)

---

## Validation

| Dataset | Method | Result |
|---|---|---|
| ADSL | Compared with `pharmaverseadam::adsl` (SAFFL, TRTDURD, EOSSTT) | 0 differences |
| ADAE | Compared with `pharmaverseadam::adae` (TRTEMFL, ASTDY) | 0 differences |
| ADTTE | Independent double programming in `dplyr` (CNSR, AVAL) | 0 differences |

## Data issues identified and handled

- **52 screen failures** excluded from all analyses through population flags.
- **12 subjects** randomized to High Dose received Low Dose. Safety analyses use actual treatment.
- **2 safety subjects** have no last-dose date. They have no censoring date and are excluded from the time-to-event analysis. This is documented in the report and enforced by a test.
- **1 AE** starts about 37 years before the first dose. It's not treatment-emergent and is flagged as a data query.

---

## Project structure

```
cdisc-adam-pipeline/
├── _targets.R            # pipeline definition
├── R/
│   ├── derive_adsl.R     # ADSL derivation
│   ├── derive_adae.R     # ADAE derivation
│   ├── derive_adtte.R    # ADTTE derivation
│   ├── tlfs.R            # tables and figures
│   └── utils.R           # save helpers
├── reports/
│   └── report.qmd        # Quarto safety report
├── tests/testthat/       # 33 automated checks
├── output/
│   ├── adam/             # derived ADaM datasets
│   └── tlf/              # figures
└── renv.lock             # locked package versions
```

---

## How to run

Requirements: R ≥ 4.1 and Quarto (bundled with recent RStudio).

```r
# 1. Restore the exact package versions
renv::restore()

# 2. Build everything: SDTM -> ADaM -> TLFs -> report
targets::tar_make()

# 3. Run the tests
testthat::test_dir("tests/testthat")

# Optional: view the dependency graph
targets::tar_visnetwork()
```

The report is written to `reports/report.html`. Re-running `tar_make()` skips every step whose code and inputs haven't changed.

---

## Tech stack

`admiral` · `pharmaversesdtm` · `pharmaverseadam` · `dplyr` · `tidyr` · `gtsummary` · `gt` · `survival` · `ggsurvfit` · `targets` · `tarchetypes` · `quarto` · `testthat` · `renv`

## Author

**Barath U**, Data Scientist / Biostatistician
