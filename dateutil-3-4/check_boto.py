# Runtime check after a boto3 install: versions, then does botocore actually work with this dateutil?
import importlib.metadata as md
for p in ("boto3", "botocore", "python-dateutil", "six"):
    try: print(f"{p}=={md.version(p)}")
    except md.PackageNotFoundError: print(f"{p}: not installed")
import boto3, botocore.utils, dateutil.tz
print("parse_timestamp:", repr(botocore.utils.parse_timestamp("2026-11-30T12:00:00Z")))
print("parse_timestamp epoch:", repr(botocore.utils.parse_timestamp(1764504000)))
c = boto3.client("s3", region_name="us-east-1")
print("client:", type(c).__name__)
print("RESULT: boto3 imports and works")
