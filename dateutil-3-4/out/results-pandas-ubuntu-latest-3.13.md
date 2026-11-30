| case | command | install exit | runtime check |
|---|---|---|---|
| p1-pandas310-dateutil300 | `pip install "pandas==3.1.0" "python-dateutil==3.0.0"` | 0 | RESULT: FAILED Timestamp.tz_localize('dateutil/US/Pacific'), date_range(tz=dateutil.tz.gettz('Europe/London')), to_datetime(...).dt.tz_convert('dateutil/Asia/Kolkata') |
| p2-pandas310-dateutil400 | `pip install "pandas==3.1.0" "python-dateutil==4.0.0"` | 0 | RESULT: FAILED Timestamp.tz_localize('dateutil/US/Pacific'), date_range(tz=dateutil.tz.gettz('Europe/London')), to_datetime(...).dt.tz_convert('dateutil/Asia/Kolkata') |
| p3-req-pandas310-only | `pip install -r dateutil-3-4/req-pandas-310.txt` | 0 | RESULT: FAILED Timestamp.tz_localize('dateutil/US/Pacific'), date_range(tz=dateutil.tz.gettz('Europe/London')), to_datetime(...).dt.tz_convert('dateutil/Asia/Kolkata') |
| p4-pandas306-unpinned | `pip install "pandas==3.0.6"` | 0 | RESULT: FAILED Timestamp.tz_localize('dateutil/US/Pacific'), date_range(tz=dateutil.tz.gettz('Europe/London')), to_datetime(...).dt.tz_convert('dateutil/Asia/Kolkata') |
| p5-pandas233-unpinned | `pip install "pandas==2.3.3"` | 0 | RESULT: FAILED Timestamp.tz_localize('dateutil/US/Pacific'), date_range(tz=dateutil.tz.gettz('Europe/London')) |
| p6-uv-pandas310 | `uv pip install "pandas==3.1.0"` | 0 | RESULT: FAILED Timestamp.tz_localize('dateutil/US/Pacific'), date_range(tz=dateutil.tz.gettz('Europe/London')), to_datetime(...).dt.tz_convert('dateutil/Asia/Kolkata') |
| f1-pandas311-latest | `pip install "pandas==3.1.1"` | 0 | RESULT: all OK |
| f2-pandas311-dateutil300 | `pip install "pandas==3.1.1" "python-dateutil==3.0.0"` | 0 | RESULT: all OK |
| f3-pandas310-dateutil-lt3 | `pip install "pandas==3.1.0" "python-dateutil<3"` | 0 | RESULT: FAILED zoneinfo string 'US/Pacific' (no dateutil) |
| f4-pandas233-dateutil-lt3 | `pip install "pandas==2.3.3" "python-dateutil<3"` | 0 | RESULT: all OK |
| f5-pandas310-constraints-lt3 | `pip install -r dateutil-3-4/req-pandas-310.txt -c dateutil-3-4/constraints-lt3.txt` | 0 | RESULT: FAILED zoneinfo string 'US/Pacific' (no dateutil) |
