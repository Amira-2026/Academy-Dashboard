// Power BI Desktop > Transform data > New Source > Blank Query > Advanced Editor.
// Make one query per block; name each query exactly as in the "QUERY:" line.
// Turn OFF "Enable load" for: pFolder, pCutoff, Enrol_All, Enrol_Map.

// QUERY: pFolder      (change to your data folder, keep the trailing backslash)
"C:\academy\data\"

// QUERY: pCutoff
#date(2026, 11, 30)

// QUERY: Enrol_All
let
  Src = Csv.Document(File.Contents(pFolder & "enrolments.csv"), [Delimiter=",", Encoding=65001]),
  H = Table.PromoteHeaders(Src),
  T = Table.TransformColumnTypes(H, {{"BatchStart", type date}, {"BatchEnd", type date}}, "en-US")
in T

// QUERY: Enrol_Map    (collapses "enrolled twice in the same batch" to one ID)
let
  G = Table.Group(Enrol_All, {"LearnerID","BatchID"}, {
        {"KeepID", each List.Min([EnrolmentID]), type text},
        {"Rows", each _, type table}}),
  X = Table.ExpandTableColumn(G, "Rows", {"EnrolmentID","CourseID","BatchEnd","Status"})
in Table.Buffer(X)

// QUERY: FactLearning
// Grain: one row per unique enrolment per activity item (the enrolment itself is one item).
let
  Keys = Table.SelectColumns(Enrol_Map, {"EnrolmentID","KeepID","LearnerID","CourseID","BatchID"}),

  Read = (file as text) => Table.PromoteHeaders(
        Csv.Document(File.Contents(pFolder & file), [Delimiter=",", Encoding=65001])),

  Attach = (t as table) as table =>
    let J = Table.NestedJoin(t, {"EnrolmentID"}, Keys, {"EnrolmentID"}, "K", JoinKind.Inner),
        X = Table.ExpandTableColumn(J, "K", {"KeepID","LearnerID","CourseID","BatchID"}),
        R = Table.RemoveColumns(X, {"EnrolmentID"})
    in Table.RenameColumns(R, {{"KeepID","EnrolmentID"}}),

  // Blank attendance status = unknown (not absent): flagged and left out of the rate.
  Att0 = Table.TransformColumnTypes(Read("attendance.csv"), {{"SessionDate", type date},{"SessionNo", Int64.Type}}, "en-US"),
  Att1 = Table.AddColumn(Att0, "AttendedFlag", each if [Status]="Present" then 1 else if [Status]="Absent" then 0 else null, Int64.Type),
  Att2 = Table.AddColumn(Att1, "AttendanceMissing", each if [Status]="" or [Status]=null then 1 else 0, Int64.Type),
  Att3 = Table.AddColumn(Att2, "ActivityType", each "Attendance", type text),
  Att  = Attach(Table.RenameColumns(Table.RemoveColumns(Att3, {"Status"}), {{"SessionDate","Date"},{"SessionNo","ItemNo"}})),

  // Scores out of 50 and out of 100 are put on one 0-1 scale.
  Scored = (file as text, noCol as text, dateCol as text, kind as text) as table =>
    let T = Table.TransformColumnTypes(Read(file), {{noCol, Int64.Type},{dateCol, type date},{"Score", type number},{"MaxScore", type number}}, "en-US"),
        P = Table.AddColumn(T, "ScorePct", each [Score] / [MaxScore], type number),
        A = Table.AddColumn(P, "ActivityType", each kind, type text),
        R = Table.RenameColumns(Table.RemoveColumns(A, {"Score","MaxScore"}), {{noCol,"ItemNo"},{dateCol,"Date"}})
    in Attach(R),

  Asg = Scored("assignments.csv", "AssignmentNo", "SubmitDate", "Assignment"),
  Ass = Scored("assessments.csv", "AssessmentNo", "AssessmentDate", "Assessment"),

  // Completion and drop-off are dated at batch end and counted only for closed batches.
  En0 = Table.SelectRows(Enrol_Map, each [EnrolmentID] = [KeepID]),
  En1 = Table.AddColumn(En0, "ClosedFlag", each if [BatchEnd] <= pCutoff then 1 else 0, Int64.Type),
  En2 = Table.AddColumn(En1, "CompletedFlag", each if [ClosedFlag]=1 and [Status]="Completed" then 1 else 0, Int64.Type),
  En3 = Table.AddColumn(En2, "DroppedFlag", each if [ClosedFlag]=1 and [Status]="Dropped" then 1 else 0, Int64.Type),
  En4 = Table.AddColumn(En3, "ActivityType", each "Enrolment", type text),
  En  = Table.RenameColumns(Table.RemoveColumns(En4, {"KeepID","Status"}), {{"BatchEnd","Date"}}),

  All = Table.Combine({En, Att, Asg, Ass}),
  Loc = Table.SelectColumns(Read("learners.csv"), {"LearnerID","LocationID"}),
  J = Table.NestedJoin(All, {"LearnerID"}, Loc, {"LearnerID"}, "L", JoinKind.LeftOuter),
  X = Table.ExpandTableColumn(J, "L", {"LocationID"}),
  Final = Table.TransformColumnTypes(X, {{"EnrolmentID", type text},{"LearnerID", type text},{"CourseID", type text},
    {"LocationID", type text},{"BatchID", type text},{"Date", type date},{"ActivityType", type text},
    {"ItemNo", Int64.Type},{"AttendedFlag", Int64.Type},{"AttendanceMissing", Int64.Type},{"ScorePct", type number},
    {"ClosedFlag", Int64.Type},{"CompletedFlag", Int64.Type},{"DroppedFlag", Int64.Type}})
in Final

// QUERY: DimCourse
let T = Table.PromoteHeaders(Csv.Document(File.Contents(pFolder & "courses.csv"), [Delimiter=","])) in T

// QUERY: DimLocation
let T = Table.PromoteHeaders(Csv.Document(File.Contents(pFolder & "locations.csv"), [Delimiter=","])) in T

// QUERY: DimLearner   (Region is repeated here so security also hides other regions' names)
let
  L = Table.PromoteHeaders(Csv.Document(File.Contents(pFolder & "learners.csv"), [Delimiter=","])),
  J = Table.NestedJoin(L, {"LocationID"}, DimLocation, {"LocationID"}, "R", JoinKind.LeftOuter),
  X = Table.ExpandTableColumn(J, "R", {"Region"})
in Table.RemoveColumns(X, {"LocationID"})

// QUERY: DimDate
let
  Start = #date(2024,1,1),
  Days = List.Dates(Start, Duration.Days(#date(2027,12,31) - Start) + 1, #duration(1,0,0,0)),
  T = Table.FromList(Days, Splitter.SplitByNothing(), type table [Date = date]),
  A = Table.AddColumn(T, "Year", each Date.Year([Date]), Int64.Type),
  B = Table.AddColumn(A, "MonthStart", each Date.StartOfMonth([Date]), type date),
  C = Table.AddColumn(B, "Month", each Date.ToText([Date], "MMM yyyy", "en-US"), type text),
  D = Table.AddColumn(C, "MonthSort", each Date.Year([Date])*100 + Date.Month([Date]), Int64.Type),
  E = Table.AddColumn(D, "IsPast", each [Date] <= pCutoff, type logical)
in E

// QUERY: Targets
let T = Table.PromoteHeaders(Csv.Document(File.Contents(pFolder & "targets.csv"), [Delimiter=","]))
in Table.TransformColumnTypes(T, {{"Target", type number}}, "en-US")

// QUERY: Security
let T = Table.PromoteHeaders(Csv.Document(File.Contents(pFolder & "security.csv"), [Delimiter=","])) in T
