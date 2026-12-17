"""Creates SYNTHETIC practice data for the academy dashboard, plus control totals."""
import numpy as np, pandas as pd, os

rng = np.random.default_rng(42)
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "data")
os.makedirs(OUT, exist_ok=True)
CUTOFF = pd.Timestamp("2026-11-30")

courses = pd.DataFrame([
    ("C01", "Data Analytics", "Data"), ("C02", "Python Programming", "Tech"),
    ("C03", "Digital Marketing", "Business"), ("C04", "Cloud Fundamentals", "Tech"),
    ("C05", "UI/UX Design", "Design"), ("C06", "Spoken English", "Communication")],
    columns=["CourseID", "CourseName", "Category"])
areas = {"North": ["Perambur", "Tondiarpet", "Madhavaram"], "South": ["Adyar", "Velachery", "Tambaram"],
         "Central": ["T Nagar", "Nungambakkam", "Egmore"], "West": ["Anna Nagar", "Porur", "Ambattur"]}
locations = pd.DataFrame([(f"L{i+1:02d}", a, r) for i, (r, a) in
                          enumerate((r, a) for r, v in areas.items() for a in v)],
                         columns=["LocationID", "Area", "Region"])
n_learners = 13000
learners = pd.DataFrame({"LearnerID": [f"S{i:05d}" for i in range(1, n_learners + 1)]})
learners["LearnerName"] = "Learner " + learners.LearnerID
learners["LocationID"] = rng.choice(locations.LocationID, n_learners)
learners["Segment"] = rng.choice(["Student", "Working professional", "Career restart"], n_learners, p=[.5, .35, .15])
region_of = learners.merge(locations, on="LocationID").set_index("LearnerID").Region.to_dict()

starts = pd.date_range("2024-01-01", "2026-11-01", freq="MS")
ENROL = 18000
enr, att, asg, ass = [], [], [], []
eid = 0
seen = set()
while len(seen) < ENROL:
    lid = learners.LearnerID.iat[rng.integers(n_learners)]
    start = starts[rng.integers(len(starts))]
    cid = courses.CourseID.iat[rng.integers(len(courses))]
    batch = f"{cid}-{start:%Y%m}"
    if (lid, batch) in seen:
        continue
    seen.add((lid, batch))
    end = start + pd.offsets.MonthEnd(3)
    p_drop = 0.14 + (0.08 if cid == "C04" else 0) + (0.09 if region_of[lid] == "North" and start.year == 2026 else 0)
    dropped = rng.random() < p_drop
    stop = rng.uniform(.15, .7) if dropped else 1.0
    closed = end <= CUTOFF
    completed = closed and not dropped and rng.random() < (0.80 if cid == "C04" else 0.87)
    status = ("Dropped" if dropped and start + (end - start) * stop <= CUTOFF else
              "Completed" if completed else "Not Completed" if closed else "Active")
    eid += 1
    e1 = f"E{eid:06d}"
    ids = [e1]
    enr.append((e1, lid, cid, batch, start.date(), end.date(), status))
    if rng.random() < 0.025:                      # enrolled twice in the same batch
        eid += 1
        e2 = f"E{eid:06d}"
        ids.append(e2)
        enr.append((e2, lid, cid, batch, start.date(), end.date(), status))
    span = (end - start).days
    ability = rng.normal(66 - (7 if cid == "C04" else 0), 11)

    def events(n):
        for k in range(1, n + 1):
            frac = k / (n + 1)
            d = start + pd.Timedelta(days=int(span * frac))
            if frac <= stop and d <= CUTOFF:
                yield k, d.date(), ids[rng.integers(len(ids))]

    for k, d, i in events(16):
        st = "" if rng.random() < .03 else ("Present" if rng.random() < (.62 if dropped else .84) else "Absent")
        att.append((i, k, d, st))
    for k, d, i in events(5):
        mx = int(rng.choice([50, 100]))
        asg.append((i, k, d, round(float(np.clip(rng.normal(ability + 4, 10), 0, 100)) * mx / 100, 1), mx))
    for k, d, i in events(3):
        mx = int(rng.choice([50, 100]))
        ass.append((i, k, d, round(float(np.clip(rng.normal(ability, 10), 0, 100)) * mx / 100, 1), mx))

E = pd.DataFrame(enr, columns=["EnrolmentID", "LearnerID", "CourseID", "BatchID", "BatchStart", "BatchEnd", "Status"])
AT = pd.DataFrame(att, columns=["EnrolmentID", "SessionNo", "SessionDate", "Status"])
AG = pd.DataFrame(asg, columns=["EnrolmentID", "AssignmentNo", "SubmitDate", "Score", "MaxScore"])
AS = pd.DataFrame(ass, columns=["EnrolmentID", "AssessmentNo", "AssessmentDate", "Score", "MaxScore"])
targets = pd.DataFrame([("Completion Rate", .75), ("Avg Assessment Score", .68), ("Drop-off Rate", .12)],
                       columns=["KPI", "Target"])
security = pd.DataFrame([(f"{r.lower()}.manager@example.com", r) for r in areas], columns=["Email", "Region"])

for name, df in dict(enrolments=E, attendance=AT, assignments=AG, assessments=AS, courses=courses,
                     locations=locations, learners=learners, targets=targets, security=security).items():
    df.to_csv(os.path.join(OUT, name + ".csv"), index=False)

# ---- control totals: computed here, independently of Power Query and DAX ----
uniq = E.drop_duplicates(["LearnerID", "BatchID"])
closed = uniq[pd.to_datetime(uniq.BatchEnd) <= CUTOFF]
pct = AS.Score / AS.MaxScore
ctl = [("Raw enrolment rows", len(E)), ("Duplicate enrolments", len(E) - len(uniq)),
       ("Unique enrolments", len(uniq)), ("Closed enrolments", len(closed)),
       ("Completed", (closed.Status == "Completed").sum()), ("Dropped (closed)", (closed.Status == "Dropped").sum()),
       ("Attendance rows", len(AT)), ("Attendance missing", (AT.Status == "").sum()),
       ("Assignment rows", len(AG)), ("Assessment rows", len(AS)),
       ("Fact rows expected", len(uniq) + len(AT) + len(AG) + len(AS)),
       ("Completion Rate", round((closed.Status == "Completed").mean(), 6)),
       ("Drop-off Rate", round((closed.Status == "Dropped").mean(), 6)),
       ("Avg Assessment Score", round(pct.mean(), 6))]
pd.DataFrame(ctl, columns=["Check", "Value"]).to_csv(os.path.join(OUT, "control_totals.csv"), index=False)

# ---- facts for the insight note ----
x = closed.merge(learners, on="LearnerID").merge(locations, on="LocationID")
x["Year"] = pd.to_datetime(x.BatchEnd).dt.year
x["Done"] = x.Status == "Completed"
x["Drop"] = x.Status == "Dropped"
for col in ["Year", ["Region", "Year"], ["CourseID", "Year"]]:
    print(x.groupby(col)[["Done", "Drop"]].mean().round(3))
print(pd.DataFrame(ctl))
