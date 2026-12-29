-- P4 checkpoint 2, and V3 topic 4 (parity testing): the same numbers on both engines.
-- One query, written in SQL that DuckDB and Databricks both run. scripts/compare_targets.sh
-- fills in ${MARTS} and ${INTERMEDIATE}, runs it on both and compares the answers line by line.
-- Each line is a check: counts, totals, totals per year, and a few values that catch a wrong
-- load (the accent in Luís) or a wrong dialect translation (weekend days, canonical artists).
SELECT 'fct_invoice rows' AS k, cast(count(*) AS string) AS v FROM ${MARTS}.fct_invoice
UNION ALL SELECT 'revenue usd', cast(sum(revenue_usd) AS string) FROM ${MARTS}.fct_invoice
UNION ALL SELECT 'revenue eur', cast(sum(revenue_eur) AS string) FROM ${MARTS}.fct_invoice
UNION ALL SELECT 'usd ' || cast(year(invoice_date) AS string), cast(sum(revenue_usd) AS string) FROM ${MARTS}.fct_invoice GROUP BY year(invoice_date)
UNION ALL SELECT 'fct_invoice_line rows / usd', cast(count(*) AS string) || ' / ' || cast(sum(line_total_usd) AS string) FROM ${MARTS}.fct_invoice_line
UNION ALL SELECT 'dim_customer versions / current', cast(count(*) AS string) || ' / ' || cast(sum(CASE WHEN is_current THEN 1 ELSE 0 END) AS string) FROM ${MARTS}.dim_customer
UNION ALL SELECT 'customer 1 current city', max(city) FROM ${MARTS}.dim_customer WHERE customer_id = 1 AND is_current
UNION ALL SELECT 'customer 1 first name', max(first_name) FROM ${MARTS}.dim_customer WHERE customer_id = 1
UNION ALL SELECT 'dim_track rows / null composers', cast(count(*) AS string) || ' / ' || cast(sum(CASE WHEN composer IS NULL THEN 1 ELSE 0 END) AS string) FROM ${MARTS}.dim_track
UNION ALL SELECT 'dim_genre rows / level-2 ids', cast(count(*) AS string) || ' / ' || cast(count(DISTINCT level_2_id) AS string) FROM ${MARTS}.dim_genre
UNION ALL SELECT 'dim_date rows / weekend days', cast(count(*) AS string) || ' / ' || cast(sum(CASE WHEN is_weekend THEN 1 ELSE 0 END) AS string) FROM ${MARTS}.dim_date
UNION ALL SELECT 'rpt_genre rows / restated usd', cast(count(*) AS string) || ' / ' || cast(sum(revenue_restated_usd) AS string) FROM ${MARTS}.rpt_genre_revenue_year
UNION ALL SELECT 'features rows / sum 12w usd / sum days', cast(count(*) AS string) || ' / ' || cast(sum(revenue_last_12_weeks_usd) AS string) || ' / ' || cast(sum(days_since_last_invoice) AS string) FROM ${MARTS}.feat_customer_week
UNION ALL SELECT 'canonical artists', cast(count(DISTINCT canonical_artist_id) AS string) FROM ${INTERMEDIATE}.int_artist_clusters
ORDER BY 1;
