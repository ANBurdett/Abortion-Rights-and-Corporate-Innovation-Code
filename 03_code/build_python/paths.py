"""Single source of truth for every path in the abortion/innovation build.

Import this instead of hard-coding absolute paths. The 9 Sep 2026 folder
reorganisation broke three build scripts that carried their own copies of the
old layout; this module exists so that cannot happen twice.

29 Oct 2026: all data now sit in 02_data (01_raw, 02_innovation_toolkit,
03_processed) and all code in 03_code. Run `python3 paths.py` to check that
every path exists.
"""
from pathlib import Path

ROOT     = Path("/Users/epyrgiotakis/Library/CloudStorage/Box-Box/myBox/Abortion")
DATA     = ROOT / "02_data"

RAW      = DATA / "01_raw"
PROC_ROOT = DATA / "03_processed"
TREAT    = PROC_ROOT / "treat"
MYERS    = RAW / "02_abortion_access" / "myers"   # distance to nearest provider
GUTT     = RAW / "02_abortion_access" / "guttmacher"
USPTO    = RAW / "03_patents" / "patentsview"     # the 10 PatentsView zips
KPSS     = RAW / "03_patents" / "kpss" / "KPSS_data_2024.dta"
COMPUSTAT = RAW / "04_firms" / "crsp_compustat"   # compustat_full, compustat_extra, crsp
PLACES   = RAW / "05_places"                      # census centroids, county vote returns
STATECTL = RAW / "06_state_controls"

TOOLKIT  = DATA / "02_innovation_toolkit" / "data"
PROC     = PROC_ROOT
INTERIM  = PROC / "interim"                       # parquet intermediates

MYERS_COUNTY = MYERS / "2025.07.01_abortionaccess_countyxmonth.dta"

FLOWS    = PROC                                   # Bernstein flows and filing dates (23 Nov 2026)

INTERIM.mkdir(parents=True, exist_ok=True)

if __name__ == "__main__":
    for k, v in sorted(globals().items()):
        if isinstance(v, Path):
            print(f"{'OK ' if v.exists() else 'MISSING'}  {k:14s} {v}")
