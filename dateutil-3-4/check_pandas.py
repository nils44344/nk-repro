# Runtime check: pandas with dateutil timezones (pandas-dev/pandas#71459)
import importlib.metadata as md, traceback, sys
for p in ("pandas", "python-dateutil", "six", "tzdata", "numpy"):
    try: print(f"{p}=={md.version(p)}")
    except md.PackageNotFoundError: print(f"{p}: not installed")
import pandas as pd, dateutil.tz
fails = []
def t(label, fn):
    try:
        print(f"[{label}] OK ->", fn())
    except Exception:
        print(f"[{label}] FAILED:"); traceback.print_exc(file=sys.stdout); fails.append(label)
t("Timestamp.tz_localize('dateutil/US/Pacific')", lambda: pd.Timestamp("2020-01-01").tz_localize("dateutil/US/Pacific"))
t("date_range(tz=dateutil.tz.gettz('Europe/London'))", lambda: list(pd.date_range("2024-03-30", periods=3, tz=dateutil.tz.gettz("Europe/London"))))
t("to_datetime(...).dt.tz_convert('dateutil/Asia/Kolkata')", lambda: pd.to_datetime(pd.Series(["2024-01-01T00:00Z"])).dt.tz_convert("dateutil/Asia/Kolkata").iloc[0])
t("zoneinfo string 'US/Pacific' (no dateutil)", lambda: pd.Timestamp("2020-01-01").tz_localize("US/Pacific"))
print("RESULT:", "FAILED " + ", ".join(fails) if fails else "all OK")
