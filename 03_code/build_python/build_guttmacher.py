"""
Guttmacher abortion-supply and abortion-rate panel, state x year.
Project: Abortion Rights & Corporate Innovation (Pyrgiotakis & Burdett)

Input :  02_data/01_raw/02_abortion_access/guttmacher/*.pdf  (Abortion Provider Census reports)
         02_data/01_raw/02_abortion_access/guttmacher/aisa2020.xml  (2020 wave, Europe PMC PMC10099841)
         02_data/01_raw/02_abortion_access/guttmacher/gutt_appendix.xlsx  (Pregnancies/Births/Abortions 1973-2020)
Output:  02_data/03_processed/guttmacher_state_year.dta  (+ .csv)

The Guttmacher Data Center (data.guttmacher.org) was retired in 2025, so the
Abortion Provider Census counts are recovered from the published AISA report
tables.  Each report gives two or three census years, and consecutive reports
overlap, which lets every number be cross-validated against a second vintage.

Requires: pdftotext (poppler).
"""
import re, subprocess, sys
from pathlib import Path
from xml.etree import ElementTree as ET
import pandas as pd

# Source files in 02_data/01_raw/02_abortion_access/guttmacher (paths.py, 29 Oct 2026).
import sys
sys.path.insert(0, str(Path(__file__).resolve().parent))
from paths import GUTT as RAW, PROC as OUT

STATES = {"Alabama":"AL","Alaska":"AK","Arizona":"AZ","Arkansas":"AR","California":"CA","Colorado":"CO",
"Connecticut":"CT","Delaware":"DE","District of Columbia":"DC","DC":"DC","Florida":"FL","Georgia":"GA",
"Hawaii":"HI","Idaho":"ID","Illinois":"IL","Indiana":"IN","Iowa":"IA","Kansas":"KS","Kentucky":"KY",
"Louisiana":"LA","Maine":"ME","Maryland":"MD","Massachusetts":"MA","Michigan":"MI","Minnesota":"MN",
"Mississippi":"MS","Missouri":"MO","Montana":"MT","Nebraska":"NE","Nevada":"NV","New Hampshire":"NH",
"New Jersey":"NJ","New Mexico":"NM","New York":"NY","North Carolina":"NC","North Dakota":"ND","Ohio":"OH",
"Oklahoma":"OK","Oregon":"OR","Pennsylvania":"PA","Rhode Island":"RI","South Carolina":"SC",
"South Dakota":"SD","Tennessee":"TN","Texas":"TX","Utah":"UT","Vermont":"VT","Virginia":"VA",
"Washington":"WA","West Virginia":"WV","Wisconsin":"WI","Wyoming":"WY"}
ORDER = sorted(STATES, key=len, reverse=True)
# a table cell: state name at line start or after 2+ spaces, optional footnote mark, then 2+ spaces.
# The AISA PDFs are two-column, so prose wraps into the same text line as the table row;
# this pattern is what keeps a state mentioned in the prose from being read as a data row.
PAT = {n: re.compile(r'(?:^|\s{2,})' + re.escape(n) + r'[*†‡]?\s{2,}') for n in STATES}
NUM = re.compile(r'(?<![\w.])[–−-]?\d[\d,]*(?![\w%])')

# pdf, first line, last line, n numeric cols, col names, citation
SPECS = [
 ('aisa1996.pdf', 364, 454, 7,
  ['cnty_n','cnty_wo_n','cnty_wo_pct','pct_women','fac1982','fac1992','fac1996'],
  'Henshaw 1998 FPP 30(6) Table 5'),
 ('aisa2000.pdf', 295, 451, 7,
  ['fac1992','fac1996','fac2000','chg','cnty_n','cnty_wo_pct','pct_women'],
  'Finer & Henshaw 2003 PSRH 35(1) Table 3'),
 ('aisa2008_tables.pdf', 160, 285, 7,
  ['fac2000','fac2005','fac2008','chg','cnty_n','cnty_wo_pct','pct_women'],
  'Jones & Kooistra 2011 PSRH 43(1) Table 3'),
 ('aisa2011_full.pdf', 413, 499, 9,
  ['fac2008','fac2011','chg_f','clin2008','clin2011','chg_c','cnty_n','cnty_wo_pct','pct_women'],
  'Jones & Jerman 2014 PSRH 46(1) Table 4'),
 ('aisa2014_tables.pdf', 242, 323, 9,
  ['fac2011','fac2014','chg_f','clin2011','clin2014','chg_c','cnty_n','cnty_wo_pct','pct_women'],
  'Jones & Jerman 2017 PSRH 49(1) Table 4'),
 ('aisa2017_tables.pdf', 174, 271, 5,
  ['clin2014','clin2017','chg_c','cnty_wo_pct','pct_women'],
  'Jones et al. 2019 AISA 2017 Table 4'),
 ('aisa2017_appendix.pdf', 1, 200, 3,
  ['fac2014','fac2017','chg_f'],
  'Jones et al. 2019 AISA 2017 Appendix Table 1'),
]

def pdf_lines(path):
    r = subprocess.run(['pdftotext','-layout',str(path),'-'], capture_output=True, text=True)
    if r.returncode != 0:
        sys.exit(f"pdftotext failed on {path}")
    return r.stdout.split('\n')

def parse(pdf, start, end, ncols, names, cite):
    lines = pdf_lines(RAW / pdf)[start-1:end]
    out = {}
    for ln in lines:
        for full in ORDER:
            m = PAT[full].search(ln)
            if not m:
                continue
            nums = [n.replace(',','').replace('–','-').replace('−','-')
                    for n in NUM.findall(ln[m.end():])]
            if len(nums) < ncols or STATES[full] in out:
                continue
            out[STATES[full]] = [int(x) for x in nums[:ncols]]
            break
    df = pd.DataFrame.from_dict(out, orient='index', columns=names)
    assert len(df) == 51, f"{cite}: parsed {len(df)} states, expected 51"
    df.index.name = 'state'
    return df.reset_index(), cite

XML2020 = 'aisa2020.xml'          # Europe PMC PMC10099841, open access
CITE2020 = 'Jones, Kirstein & Philbin 2022 PSRH 54(4) Tables 4 and A1'

def parse_2020():
    """The 2020 report is a journal article, not a Guttmacher report PDF.
    Europe PMC serves it as structured XML, so the tables are read as tables."""
    root = ET.parse(RAW / XML2020).getroot()
    txt = lambda e: ''.join(e.itertext()).strip()
    want = {'clinics providing abortion care': ('clinics', 2),
            'providing facilities': ('facilities', 2)}
    out = []
    for tw in root.iter('table-wrap'):
        cap = txt(tw.find('caption')) if tw.find('caption') is not None else ''
        hit = next((v for k, v in want.items() if k in cap), None)
        if not hit:
            continue
        kind, ncol = hit
        seen = set()
        for tr in tw.iter('tr'):
            cells = [txt(c) for c in tr]
            # row labels carry footnote letters on a second line, e.g. 'Utah\nb'
            label = cells[0].split('\n')[0].strip() if cells else ''
            if label not in STATES:
                continue
            st = STATES[label]
            if st in seen:
                continue
            seen.add(st)
            nums = [c.replace(',', '').replace('\u2212', '-').replace('–', '-')
                    for c in cells[1:1+ncol]]
            for yr, v in zip((2017, 2020), nums):
                out.append(dict(state=st, year=yr, measure=kind,
                                value=int(v), source=CITE2020))
        assert len(seen) == 51, f"2020 {kind}: {len(seen)} states, expected 51"
    return out

def main():
    long = []
    for pdf, s, e, n, cols, cite in SPECS:
        df, cite = parse(pdf, s, e, n, cols, cite)
        for c in cols:
            m = re.match(r'(fac|clin)(\d{4})$', c)
            if not m:
                continue
            kind = 'facilities' if m.group(1) == 'fac' else 'clinics'
            for st, v in zip(df.state, df[c]):
                long.append(dict(state=st, year=int(m.group(2)), measure=kind,
                                 value=int(v), source=cite))
        print(f"  parsed {cite}")
    long += parse_2020()
    print(f"  parsed {CITE2020}")
    L = pd.DataFrame(long)

    # --- validation: overlapping vintages must agree ---
    w = L.pivot_table(index=['measure','year','state'], columns='source', values='value')
    disagree = []
    for (meas, yr), g in w.groupby(level=[0,1]):
        cols = [c for c in g.columns if g[c].notna().any()]
        if len(cols) < 2:
            continue
        d = g[cols].dropna()
        bad = d[d[cols[0]] != d[cols[1]]]
        for i, r in bad.iterrows():
            disagree.append((meas, yr, i[2], int(r[cols[0]]), int(r[cols[1]])))
    print("\n  cross-vintage disagreements:", len(disagree))
    for d in disagree:
        print("   ", d, "<- keeping the later vintage")

    # keep the most recent vintage where two reports cover the same cell
    ORDER_SRC = [c[-1] for c in SPECS] + [CITE2020]
    L['rank'] = L.source.map({s: i for i, s in enumerate(ORDER_SRC)})
    L = L.sort_values('rank').drop_duplicates(['state','year','measure'], keep='last')

    supply = L.pivot_table(index=['state','year'], columns='measure', values='value').reset_index()
    src = (L.sort_values('rank').groupby(['state','year']).source.last().rename('supply_source'))
    supply = supply.merge(src, on=['state','year'], how='left')

    # --- abortion rates, 1988-2020 (annual from 2006) ---
    xl = pd.ExcelFile(RAW / 'gutt_appendix.xlsx')
    def rates(sheet, name):
        d = xl.parse(sheet, header=None)
        yrs = d.iloc[3, 1:].tolist()
        body = d.iloc[4:, :].dropna(subset=[0])
        body = body[body[0].astype(str).str.len() == 2]
        r = []
        for _, row in body.iterrows():
            for j, y in enumerate(yrs, start=1):
                if pd.isna(y) or pd.isna(row[j]):
                    continue
                # cells carry footnote marks, e.g. '35.9*'
                v = re.sub(r'[^0-9.]', '', str(row[j]))
                if v in ('', '.'):
                    continue
                r.append(dict(state=row[0], year=int(y), **{name: float(v)}))
        return pd.DataFrame(r)
    r1544 = rates('Table 39', 'abrate_1544')
    r1519 = rates('Table 21', 'abrate_1519')
    print(f"\n  abortion rates: {len(r1544)} state-years (15-44), {len(r1519)} (15-19)")

    panel = (supply.merge(r1544, on=['state','year'], how='outer')
                   .merge(r1519, on=['state','year'], how='outer')
                   .sort_values(['state','year']))

    # 2020 is pre-Dobbs (June 2022) but it is the COVID census wave: the 2020 APC
    # documents pandemic service disruption and the shift to telehealth medication
    # abortion, so the 2017->2020 change mixes policy with the pandemic.
    # Flag it rather than drop it, and exclude it in a robustness column.
    panel['covid_year'] = (panel.year == 2020).astype(int)
    for c in ['facilities','clinics']:
        panel[c] = panel[c].astype('Int64')

    OUT.mkdir(parents=True, exist_ok=True)
    panel.to_csv(OUT / 'guttmacher_state_year.csv', index=False)
    d = panel.copy()
    for c in ['facilities','clinics']:
        d[c] = d[c].astype('float')   # Stata has no nullable integer type
    d.to_stata(OUT / 'guttmacher_state_year.dta', write_index=False, version=117,
               variable_labels={
                 'facilities':'Abortion-providing facilities (Guttmacher APC)',
                 'clinics':'Abortion clinics (Guttmacher APC)',
                 'abrate_1544':'Abortions per 1,000 women 15-44',
                 'abrate_1519':'Abortions per 1,000 women 15-19',
                 'covid_year':'1 = 2020 COVID census wave; exclude in robustness',
                 'supply_source':'AISA report the facility/clinic counts come from'})
    print(f"\n  wrote {OUT/'guttmacher_state_year.dta'}  ({len(panel)} state-years)")
    print(panel[panel.state=='TX'].to_string(index=False))

if __name__ == '__main__':
    main()
