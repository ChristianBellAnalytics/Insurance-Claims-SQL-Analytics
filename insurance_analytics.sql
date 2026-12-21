-- Insurance Claims & Risk Analytics | Christian Bell
-- PostgreSQL. Synthetic demonstration data, not actual insurer records.
-- Execute in a fresh database. pgAdmin: execute each statement or run the full script.
-- Random values are seeded for a reproducible example; a different run can produce
-- different results. The README records the results from the original interactive run.

CREATE TABLE customers (
    customer_id INT PRIMARY KEY,
    state VARCHAR(30) NOT NULL,
    customer_since DATE NOT NULL
);

CREATE TABLE policies (
    policy_id INT PRIMARY KEY,
    customer_id INT NOT NULL REFERENCES customers(customer_id),
    policy_type VARCHAR(30) NOT NULL,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    annual_premium NUMERIC(10,2) CHECK (annual_premium > 0),
    CHECK (end_date > start_date)
);

CREATE TABLE claims (
    claim_id INT PRIMARY KEY,
    policy_id INT NOT NULL REFERENCES policies(policy_id),
    claim_date DATE NOT NULL,
    claim_type VARCHAR(30) NOT NULL,
    claim_amount NUMERIC(12,2) CHECK (claim_amount > 0),
    paid_amount NUMERIC(12,2) CHECK (paid_amount >= 0),
    claim_status VARCHAR(20) CHECK (claim_status IN ('Open', 'Settled', 'Denied')),
    CHECK (paid_amount <= claim_amount)
);

-- Synthetic dataset generation
SELECT setseed(0.42);

INSERT INTO customers
SELECT i, (ARRAY['PA','MI','FL','NJ','OH','TX'])[1 + FLOOR(RANDOM() * 6)::INT],
       DATE '2020-01-01' + FLOOR(RANDOM() * 1800)::INT
FROM generate_series(1,1000) AS i;

INSERT INTO policies
SELECT i, 1 + FLOOR(RANDOM() * 1000)::INT,
       (ARRAY['Auto','Home','Commercial'])[1 + FLOOR(RANDOM() * 3)::INT],
       DATE '2025-01-01', DATE '2025-12-31',
       ROUND((600 + RANDOM() * 5400)::NUMERIC,2)
FROM generate_series(1,1500) AS i;

WITH generated_claims AS (
    SELECT i AS claim_id, 1 + FLOOR(RANDOM() * 1500)::INT AS policy_id,
           DATE '2025-01-01' + FLOOR(RANDOM() * 365)::INT AS claim_date,
           (ARRAY['Accident','Property Damage','Theft'])[1 + FLOOR(RANDOM() * 3)::INT] AS claim_type,
           ROUND((500 + RANDOM() * 49500)::NUMERIC,2) AS claim_amount,
           RANDOM() AS status_value
    FROM generate_series(1,500) AS i
)
INSERT INTO claims
SELECT claim_id, policy_id, claim_date, claim_type, claim_amount,
       CASE WHEN status_value < 0.75 THEN ROUND(claim_amount * 0.85,2) ELSE 0 END,
       CASE WHEN status_value < 0.75 THEN 'Settled'
            WHEN status_value < 0.90 THEN 'Open' ELSE 'Denied' END
FROM generated_claims;

-- 1. Row count checks
SELECT 'Customers' AS table_name, COUNT(*) AS total_records FROM customers
UNION ALL SELECT 'Policies', COUNT(*) FROM policies
UNION ALL SELECT 'Claims', COUNT(*) FROM claims;

-- 2. Overall portfolio KPIs; aggregate separately to avoid duplicate premiums
WITH policy_summary AS (
    SELECT COUNT(*) AS total_policies, SUM(annual_premium) AS total_premiums FROM policies
),
claim_summary AS (
    SELECT COUNT(*) AS total_claims, SUM(paid_amount) AS total_claims_paid FROM claims
)
SELECT total_policies, total_claims, total_premiums, total_claims_paid,
       ROUND(total_claims * 100.0 / total_policies,2) AS claims_per_100_policies,
       ROUND(total_claims_paid * 100.0 / total_premiums,2) AS paid_claims_to_premium_pct
FROM policy_summary CROSS JOIN claim_summary;

-- 3. Policy type performance; aggregate claims to policy grain before joining
WITH policy_claims AS (
    SELECT policy_id, COUNT(*) AS claim_count, SUM(paid_amount) AS total_paid
    FROM claims GROUP BY policy_id
)
SELECT p.policy_type, COUNT(*) AS total_policies,
       SUM(p.annual_premium) AS total_premiums,
       SUM(COALESCE(c.claim_count,0)) AS total_claims,
       SUM(COALESCE(c.total_paid,0)) AS total_claims_paid,
       ROUND(SUM(COALESCE(c.total_paid,0))*100.0/SUM(p.annual_premium),2)
           AS paid_claims_to_premium_pct
FROM policies p LEFT JOIN policy_claims c ON p.policy_id=c.policy_id
GROUP BY p.policy_type ORDER BY paid_claims_to_premium_pct DESC;

-- 4. Geographic claims ranking (absolute expenditure, not exposure-adjusted risk)
WITH state_summary AS (
    SELECT c.state, COUNT(cl.claim_id) AS total_claims,
           SUM(cl.paid_amount) AS total_paid,
           ROUND(AVG(cl.claim_amount),2) AS avg_claim_amount
    FROM customers c JOIN policies p ON c.customer_id=p.customer_id
    JOIN claims cl ON p.policy_id=cl.policy_id GROUP BY c.state
)
SELECT state, total_claims, total_paid, avg_claim_amount,
       DENSE_RANK() OVER (ORDER BY total_paid DESC) AS state_rank
FROM state_summary ORDER BY state_rank;

-- 5. Monthly claims trends (by claim date, not payment transaction date)
WITH monthly_claims AS (
    SELECT DATE_TRUNC('month',claim_date)::DATE AS month,
           COUNT(*) AS total_claims, SUM(paid_amount) AS total_paid
    FROM claims GROUP BY 1
)
SELECT month, total_claims, total_paid,
       SUM(total_paid) OVER (ORDER BY month) AS cumulative_paid,
       ROUND(100.0*(total_paid-LAG(total_paid) OVER (ORDER BY month))/
             NULLIF(LAG(total_paid) OVER (ORDER BY month),0),2) AS month_over_month_pct
FROM monthly_claims ORDER BY month;

-- 6. Data quality checks; zero is expected for each
SELECT COUNT(*) FILTER (WHERE c.claim_date NOT BETWEEN p.start_date AND p.end_date)
           AS claims_outside_coverage,
       COUNT(*) FILTER (WHERE c.paid_amount > c.claim_amount OR c.paid_amount < 0)
           AS invalid_payments,
       COUNT(*) FILTER (WHERE c.claim_status IN ('Open','Denied') AND c.paid_amount > 0)
           AS invalid_status_payments,
       COUNT(*) FILTER (WHERE c.claim_amount IS NULL OR c.paid_amount IS NULL OR c.claim_status IS NULL)
           AS missing_claim_values
FROM claims c JOIN policies p ON c.policy_id=p.policy_id;
