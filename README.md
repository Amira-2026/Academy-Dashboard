# Chennai Upskilling Academy: Learner Performance Dashboard

A three-page Power BI dashboard on a star-schema model. It replaces five conflicting reports with one trusted view of **course completion**, **assessment scores** and **drop-off** for an online academy in Chennai.

> The data in this project is **synthetic practice data** (about 398,000 rows). It was built to include the problems in the brief, so no real learner information is used.

## Business problem

Managers received five different reports with different numbers. This dashboard gives one source of truth, checked against the source data, with each regional manager seeing only their own region.

## What is in this repository

| File | Purpose |
|---|---|
| `project.pbix` | The Power BI report |
| `data_model.svg` | Data model diagram (star schema) |
| `measure_dictionary.md` | Every measure, with definition and format |
| `insight_note.md` | Short note of findings and recommendations |
| `powerbi/power_query.m` | Power Query cleaning code |
| `powerbi/measures.dax` | DAX measures |
| `powerbi/security_rls.dax` | Row-level security filters |
| `powerbi/theme.json` | Colour theme |
| `data/` | Practice data (CSV) and `control_totals.csv` |
| `screenshots/` | Page images, reconciliation, speed test and security tests |

## Data and cleaning (Power Query)

Source tables: enrolments, attendance, assignments, assessments, courses, locations, learners, targets and security.

| Problem in the data | How it is handled |
|---|---|
| Learners enrolled twice in the same batch | Grouped on learner and batch; the lowest enrolment ID is kept and all activity is re-pointed to it |
| Attendance missing for recorded sessions | Treated as *unknown*, not absent. It is flagged and left out of the attendance rate |
| Scores out of 50 and out of 100 mixed | Converted to one 0 to 100% scale (`ScorePct`) |
| Completion and drop-off in open batches | Counted only for batches that have ended (`ClosedFlag`) |

## Data model

![Data model](data_model.svg)

- **Fact table:** `FactLearning`
- **Grain:** one row per unique enrolment per activity item (the enrolment itself, an attendance session, an assignment or an assessment)
- **Dimensions:** `DimDate`, `DimCourse` (product), `DimLocation`, `DimLearner` (customer)
- **Relationships:** each dimension relates one-to-many to the fact table, with a single filter direction
- **Standalone tables:** `Targets` (KPI targets) and `Security` (manager emails and regions)

## Measures

| KPI | Definition |
|---|---|
| Completion Rate | Completed / closed enrolments |
| Drop-off Rate | Dropped / closed enrolments |
| Avg Assessment Score | Mean assessment score on a 100% scale |

Each KPI also has: latest month, month-on-month change, year-on-year change, rolling 3-month value (pooled, weighted by volume), target and variance against target. The change measures are in percentage points. Full definitions are in `measure_dictionary.md`.

## Dashboard pages

1. **Overview:** KPI cards with target, month-on-month and year-on-year comparisons, trend lines with rolling 3-month and target lines, and slicers for year, region and course.
2. **Drill-down:** a matrix of region, area, course and batch. Drill-through opens a hidden **Record detail** page with individual records.
3. **Diagnostic:** sorted bar charts showing how much each region and course contributed to the change in completion and drop-off, plus a decomposition tree for drop-off.

Also included:

- A **forecast** of drop-off for the next 6 months.
- A **what-if** slider showing the effect of a 10% relative improvement in the weakest KPI.
- A custom **tooltip** page and a **Reset filters** bookmark.

## Why these visuals

| Need | Visual | Reason |
|---|---|---|
| Where are we now? | Cards with colour and comparisons | Shows the value and on-target status at a glance |
| Which direction? | Line charts with target and rolling average | Shows trend; the rolling line smooths monthly noise |
| What is driving change? | Sorted contribution bars | Easy to compare, and the bars add up to the total change |
| Where to look closer? | Matrix with drill-through | Goes from region to individual records |
| Which segment is weakest? | Decomposition tree | Lets managers explore segment by segment |

## Row-level security

The `RegionalManager` role filters `DimLocation`, `DimLearner` and `Security` by the signed-in user's email (`USERPRINCIPALNAME()`), so each regional manager sees only their own region. Tested with the four example users, for example `north.manager@example.com`.

## Validation

- **Totals reconcile:** results match `control_totals.csv`, computed independently, within 0.1%.
- **Security:** the four regional totals add up to the overall total.
- **Performance:** every page loads in under 3 seconds (Performance Analyzer screenshots in `screenshots/`).
- **Usability:** five agreed business questions, each answerable in under a minute.

## How to run it

1. Install [Power BI Desktop](https://www.microsoft.com/power-platform/products/power-bi/desktop) (Windows).
2. Download or clone this repository and extract any zip files.
3. Open `academy.pbix`. If Power BI cannot find the data, go to **Transform data**, open the `pFolder` query, and set it to the full path of your local `data` folder, ending with `\`.
4. Click **Refresh**.

## Key findings

*Replace this section with the numbers from your own dashboard.*

- Where the three KPIs stand against target
- Which region and course are driving the changes
- The effect of a 10% improvement in the weakest KPI

## Tools

Power BI Desktop, Power Query (M), DAX, Python (practice data generator).
