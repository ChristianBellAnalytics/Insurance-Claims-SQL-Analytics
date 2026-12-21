# Insurance Claims & Risk Analytics | PostgreSQL

## Project overview
Independent SQL portfolio project analyzing a fictional insurance company's 2025 claims portfolio. The objective is to build a relational database, validate data integrity, calculate reporting KPIs, and identify areas for further investigation.

## Database design
- **Customers:** 1,000 synthetic customer records
- **Policies:** 1,500 synthetic annual policies
- **Claims:** 500 synthetic claims
- **Relationships:** Customers (1) → Policies (many); Policies (1) → Claims (many)

The database uses primary keys, foreign keys and CHECK constraints. All generated data is synthetic and is not associated with a real insurer.

## Technical skills
PostgreSQL, pgAdmin, relational database design, DDL and DML, joins, CTEs, aggregate functions, CASE expressions, COALESCE, window functions (DENSE_RANK, LAG, SUM OVER), date aggregation, and data quality validation.

## Project findings
The following results are from the original interactive analysis.

| Portfolio KPI | Result |
|---|---:|
| Policies | 1,500 |
| Claims | 500 |
| Annual premium total | $4,956,499.77 |
| Paid claims | $7,783,391.15 |
| Claims per 100 policies | 33.33 |
| Paid claims-to-premium ratio | 157.03% |

### Policy performance
| Policy type | Policies | Claims | Paid claims-to-premium ratio |
|---|---:|---:|---:|
| Home | 449 | 159 | 167.60% |
| Commercial | 523 | 175 | 154.73% |
| Auto | 528 | 166 | 150.32% |

Home had the highest ratio in this simulated run. Separately aggregating claims at policy level before joining prevents double-counting premiums when policies have multiple claims.

### Geography and monthly trends
- Michigan had the most paid claims expenditure ($1.56 million); Florida had the highest average reported claim amount ($28,259.51).
- March had the most claims (57) and the largest month-over-month increase in paid amounts (54.40%).
- September had the largest paid amount ($870,514.69).
- Year-end cumulative paid claims reached $7.78 million.

## Business recommendations
- Investigate the drivers of the elevated home insurance ratio using more detailed exposure and claims information.
- Review months with unusually high claims amounts and consider staffing and reserve-planning needs.
- Monitor frequency, severity, and paid claims-to-premium ratios together rather than assuming high claim expenditure alone indicates high risk.

## Limitations
This is a synthetic exercise, not evidence about real insurers, locations, risk or pricing. The paid claims-to-annual-premium ratio is a simplified KPI, not a full actuarial loss ratio or profitability measure; expenses, reserves, reinsurance and earned premium adjustments are not modeled. Monthly paid amounts are grouped by claim date, since separate payment dates are unavailable. The random generation process does not model realistic relationships among policy type, claim type, risk and premium.

## How to reproduce
Run [insurance_analytics.sql](insurance_analytics.sql) in a fresh PostgreSQL database. It includes the schema, synthetic data generator, analytical queries and quality checks. The seed provides a repeatable example in a consistent execution environment; the original interactive run may differ from a fresh run. The results above are from the original run.
## Project Files

- [Complete SQL Script](insurance_analytics.sql)
- [Original Database Snapshot](insurance_analytics_snapshot.sql)
- [Overall Insurance KPIs](overall_kpis.csv)
- [Policy Performance Analysis](policy_performance.csv)
- [Geographic Claims Rankings](state_rankings.csv)
- [Monthly Claims Trends](monthly_trends.csv)

The database snapshot preserves the original synthetic
records used to produce the exported results.
To reproduce the exact findings, restore the snapshot
into a fresh PostgreSQL database and execute only the
analytical queries from the complete SQL script.

## Author
Christian Bell — M.S. Business Intelligence & Analytics Candidate, Post University.
