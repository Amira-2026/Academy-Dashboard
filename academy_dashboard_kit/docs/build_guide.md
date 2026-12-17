# Build guide (Power BI Desktop)

## 1. Load and model
1. Unzip to C:\academy. Turn off File > Options > Data Load > Auto date/time.
2. Create the queries in powerbi/power_query.m, then Close & Apply.
3. Create single-direction, one-to-many relationships:
   - DimDate[Date] > FactLearning[Date]
   - DimCourse[CourseID] > FactLearning[CourseID]
   - DimLocation[LocationID] > FactLearning[LocationID]
   - DimLearner[LearnerID] > FactLearning[LearnerID]
4. Targets and Security stay unrelated. Hide Security and the fact key columns.
5. Mark DimDate as a date table. Sort Month by MonthSort.
6. Add the measures, RLS role and theme (View > Themes > Browse).

## 2. Pages (16:9, 1280 x 720, at most about 7 visuals each)
**Executive overview.** Three KPI cards (value, vs target, MoM, YoY; colour from the Colour measures). Three monthly line charts, each with R3M and target, on DimDate[MonthStart], filtered IsPast = True. Slicers: Year, Region, Course (sync across pages).

**Drill-down.** Matrix: Region > Area, then Course > BatchID, with all three KPIs. Set up a page named Record detail: drag CourseID, LocationID and BatchID into its Drill through well; add a table with EnrolmentID, LearnerName, ActivityType, ItemNo, Date, AttendedFlag, ScorePct, CompletedFlag, DroppedFlag. Hide that page.

**Diagnostic.** Bar charts of Completion and Drop-off YoY Contribution by Region and by CourseName, sorted. A decomposition tree of Drop-off Rate (Region, Course, Segment, Area).

**Stretch (on the diagnostic page or its own).** Line chart of Drop-off Rate by MonthStart, IsPast = True, then Analytics pane > Forecast, 6 months, 95% interval. Add the Improvement slicer and cards for Weakest KPI, Actual, Scenario and Extra Learners Retained.

**Tooltip.** A hidden tooltip-size page with Closed Enrolments, Attendance Rate, Attendance Missing %.

**Bookmarks.** "Reset filters", and "Chart view / Table view" on the drill-down (use the Selection pane).

## 3. Why these visuals
| KPI | Visual | Reason |
|---|---|---|
| Completion rate | Card + line with target | Card answers "where are we"; line shows direction |
| Assessment score | Card + line with target | Same reading pattern, so managers learn it once |
| Drop-off rate | Card + line, sorted bars for drivers | Bars rank segments accurately; forecast needs a line |
| Change drivers | Sorted contribution bars | Positive and negative parts are easy to compare and add to the total |
No pies or gauges: they make small differences hard to judge and use more space.

## 4. Five business questions (agree these with your mentor or managers)
1. Are we on target on the three KPIs? Overview cards.
2. Which region got worse in the last year? Diagnostic, region bars.
3. Which course has the lowest completion? Drill-down matrix, sort by Completion Rate.
4. Who dropped out of a given batch? Drill through to Record detail, filter DroppedFlag = 1.
5. What does a 10% improvement in the weakest KPI give us? Stretch visuals.

Time a person who did not build it: each must take under 60 seconds.

## 5. Acceptance checks
- With no filters, compare Recon Fact Rows, Closed Enrolments, Completed, Dropped and the three KPIs with data/control_totals.csv. Difference must be at most 0.1%.
- View > Performance analyzer > refresh visuals on every page; keep each page under 3 seconds.
- Test View as for all four managers.
- Save screenshots of all three checks as evidence.
