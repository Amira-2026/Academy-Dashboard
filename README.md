# Chennai Upskilling Academy: Learner Performance Dashboard

A three-page Power BI dashboard on a star-schema model. It replaces five conflicting reports with one trusted view of **course completion**, **assessment scores** and **drop-off** for an online academy in Chennai.

> The data in this project is **synthetic practice data** (about 398,000 rows). It was built to include the problems in the brief, so no real learner information is used.

## Business problem

Managers received five different reports with different numbers. This dashboard gives one source of truth, checked against the source data, with each regional manager seeing only their own region.

## What is in this repository

| File | Purpose |
|---|---|
| `Project.pbix` | The Power BI report |
| `data_model.svg` | Data model diagram (star schema) |
| `academy_dashboard_kit/docs/measure_dictionary.md` | Every measure, with definition and format |
| `academy_dashboard_kit/docs/insight_note.md` | Short note of findings and recommendations |
| `academy_dashboard_kit/powerbi/power_query.m` | Power Query cleaning code |
| `academy_dashboard_kit/powerbi/measures.dax` | DAX measures |
| `academy_dashboard_kit/powerbi/security_rls.dax` | Row-level security filters |
| `academy_dashboard_kit/powerbi/theme.json` | Colour theme |
| `academy_dashboard_kit/data/` | Practice data (CSV) and `control_totals.csv` |
| `Speed test/` | Page images, reconciliation, speed test and security tests |
| `security_tests/` | Row-level security tests: View as each regional manager |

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
3. Open `Project.pbix`. If Power BI cannot find the data, go to **Transform data**, open the `pFolder` query, and set it to the full path of your local `data` folder, ending with `\`.
4. Click **Refresh**.

## Key findings

## Key findings

*Based on all closed batches (2024 to November 2026). Contributions compare the last 12 months with the 12 months before.*

**1. All three KPIs are below target**

| KPI | Actual | Target | Gap |
|---|---|---|---|
| Completion Rate | 72.0% | 75.0% | 3.0 points below |
| Avg Assessment Score | 64.7% | 68.0% | 3.3 points below |
| Drop-off Rate | 16.1% | 12.0% | 4.1 points above (worse) |

Completion has trended down since mid-2025 and drop-off has trended up. Drop-off is the weakest KPI, with the largest gap relative to its target.

**2. What is driving the change**

- **Region:** North is the main driver. It adds about 1.9 points to the rise in drop-off and takes about 2.0 points off completion. Central adds a little (about 0.25 points to drop-off), while South and West partly offset the rise.
- **Course (change):** Data Analytics (about +0.5 points) and UI/UX Design (about +0.4) add the most to the rise in drop-off. Spoken English takes the most off completion (about 1.25 points), followed by Cloud Fundamentals (about 0.65).
- **Course (level):** Cloud Fundamentals has the highest drop-off rate (21.4%) but did not make drop-off worse over the last year, so it is consistently weak rather than newly weak.
**3. Effect of a 10% improvement in the weakest KPI**

A 10% relative cut in drop-off (the weakest KPI) takes it from 16.1% to about 14.5%, which keeps roughly **273 more learners** enrolled. It would still be above the 12% target, so the improvement helps but does not close the gap alone.

**Suggested actions:** review North's recent batches learner by learner, check early-week support for Cloud Fundamentals and Data Analytics, and require attendance to be marked, because about 3% of sessions have no status.

## Tools

Power BI Desktop, Power Query (M), DAX, Python (practice data generator).
