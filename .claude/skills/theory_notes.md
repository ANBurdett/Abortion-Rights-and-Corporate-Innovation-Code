# Theory Notes: Mechanisms and Hypotheses

*Abortion Rights & Corporate Innovation — Pyrgiotakis & Burdett*

---

## Research Question

Do abortion rights restrictions causally reduce corporate innovation output and inventor mobility, and through what channels?

---

## Core Argument

Abortion restrictions raise the cost of living and working in affected states for women of reproductive age. This generates:
1. Outmigration of high-skilled women → thinner R&D workforce
2. Recruitment friction → firms pay more to attract female talent or fail to attract it
3. Reduced female entrepreneurship → fewer new innovative firms
4. Ecosystem deterioration → VC and knowledge spillovers follow talent to non-restrictive states
5. Corporate uncertainty → volatile policy environment depresses long-run R&D investment

The causal chain: **policy shock → talent supply shock → innovation output decline**

---

## Hypotheses (in order of prior confidence)

### H1: Female Talent Drain (Primary)
Abortion restrictions → female inventors and STEM workers migrate out of treated states → firms in treated states lose female R&D workforce.

**Test:** State-year female inventor outflow rate; firm-level female inventor share.
**Positive result implies:** Human capital channel confirmed. Strongest evidence.

### H2: Aggregate Innovation Decline
Talent loss → lower patent counts, R&D expenditure, citation-adjusted patent value in firms located in treated states.

**Test:** Firm-level DiD on `ln(xrd+1)`, `ln(patents+1)`, HJT-scaled citations, KPSS value.
**Positive result implies:** Talent channel flows through to measurable innovation output.

### H3: Recruitment/Retention Friction
Even without immediate outmigration, firms face higher costs attracting female STEM talent to treated states.

**Test:** New female inventor entry rates at treated-state firms post-treatment.
**Positive result implies:** Demand-side friction, not just supply-side outmigration.

### H4: Ecosystem Relocation
VC investment and startup formation decline in treated states as the innovation ecosystem follows talent.

**Test:** State-year DiD on VC investment (VentureXpert) and Census BDS new firm formation.
**Positive result implies:** Aggregate ecosystem effect beyond individual firm-level.

### H5: Corporate Uncertainty
Volatile reproductive rights policy → higher policy uncertainty → firms reduce long-run R&D investment even absent immediate talent loss.

**Test:** Heterogeneity by firm exposure to female workforce (female-intensive sectors vs. not). Uncertainty channel predicts broader effects across all sectors.
**Positive result implies:** Demand-side investment depression channel.

---

## Predictions for Empirical Tests

| Hypothesis | Predicted sign | Outcome | Subgroup |
|---|---|---|---|
| H1 | Negative | Female inventor share | Treated states |
| H1 | Positive | Female inventor outflow rate | Treated states |
| H2 | Negative | ln(xrd+1), ln(patents+1), citations | All firms in treated states |
| H3 | Negative | New female inventor entry rate | Treated-state firms |
| H4 | Negative | VC investment, startup formation | State-year panel |
| H5 | Negative | R&D | All sectors (not just female-intensive) |

**Triple-difference prediction (strongest test of H1):**
The effect of treatment on outmigration should be larger for female inventors than male inventors:
`δ (Treat × Post × Female) < 0`

---

## Alternative Mechanisms to Rule Out

1. **Competition channel:** TRAP/DOBBS reduce competition → less innovation pressure. Rule out: HHI interaction insignificant.
2. **Political risk channel:** Conservative states → other anti-business policies → reduced innovation. Rule out: control for governor party, right-to-work laws, tax rates.
3. **Reverse causality:** Innovative states resist restrictions. Ruled out by treatment timing (DOBBS is exogenous; TRAP adoption predates our sample).
4. **General amenity shock:** Ban states are less desirable for all workers, not just women. Rule out: triple-diff showing female-specific effect.

---

## Closest Priors (Must Differentiate)

1. **Nguyen & Qiu (2022) JCF** — RTW laws → patents. Same design, different policy, different mechanism.
2. **Moretti & Wilson (2017) AER** — Tax policy → star scientist location. Same channel, different policy.
3. **Nix et al. (2023) SSRN** — DOBBS → job-seeker clicks. We test actual innovation output, not hiring interest.
4. **Jones & Pineda-Torres (2024) JPE** — TRAP → women's education. We extend to corporate outcomes.
5. **Dench et al. (2025) NBER w33328** — DOBBS → migration. We link migration to innovation.

**Our gap:** No paper has connected abortion restrictions to firm-level patents, citations, R&D, or inventor mobility. No paper has brought this into corporate finance.
