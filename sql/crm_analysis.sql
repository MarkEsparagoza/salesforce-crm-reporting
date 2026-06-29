-- ============================================================
-- Salesforce CRM Reporting - SQL Analysis Queries
-- Author: Mark Jesson Esparagoza | Data Analyst
-- Description: 6 SQL queries for Salesforce CRM reporting
  -- Compatible: PostgreSQL / BigQuery
  -- ============================================================


  -- ============================================================
  -- QUERY 1: Sales Pipeline by Stage
  -- Business Question: What does the current pipeline look like?
  -- Shows the number of deals and total value at each stage.
  -- ============================================================

  SELECT
      o.stage,
  COUNT(o.opportunity_id)                          AS deal_count,
  SUM(o.amount)                                    AS total_pipeline_value,
  ROUND(AVG(o.amount), 2)                          AS avg_deal_size,
  MIN(o.close_date)                                AS earliest_close_date,
  MAX(o.close_date)                                AS latest_close_date
  FROM opportunities o
  WHERE o.is_deleted = FALSE
  AND o.stage NOT IN ('Closed Won', 'Closed Lost')
    GROUP BY o.stage
    ORDER BY total_pipeline_value DESC;


    -- ============================================================
    -- QUERY 2: Stage Conversion Rate (Funnel Drop-off Analysis)
    -- Business Question: Where are deals falling out of the funnel?
    -- Compares deal count entering each stage vs. advancing.
    -- ============================================================

    WITH stage_counts AS (
          SELECT
              stage,
      COUNT(opportunity_id) AS deals_in_stage
          FROM opportunities
          WHERE is_deleted = FALSE
          GROUP BY stage
    ),
    stage_ordered AS (
          SELECT
              stage,
              deals_in_stage,
      ROW_NUMBER() OVER (ORDER BY
                    CASE stage
                        WHEN 'Prospecting'        THEN 1
                        WHEN 'Qualification'      THEN 2
                        WHEN 'Needs Analysis'     THEN 3
                        WHEN 'Value Proposition'  THEN 4
                        WHEN 'Decision Makers'    THEN 5
                        WHEN 'Proposal Sent'      THEN 6
                        WHEN 'Negotiation'        THEN 7
                        WHEN 'Closed Won'         THEN 8
                        WHEN 'Closed Lost'        THEN 9
                        ELSE 10
                    END
      ) AS stage_order
          FROM stage_counts
    )
    SELECT
        stage,
        deals_in_stage,
    LAG(deals_in_stage) OVER (ORDER BY stage_order) AS prev_stage_count,
        ROUND(
      deals_in_stage::DECIMAL / NULLIF(LAG(deals_in_stage) OVER (ORDER BY stage_order), 0) * 100,
              1
    ) AS conversion_rate_pct
    FROM stage_ordered
    ORDER BY stage_order;


    -- ============================================================
    -- QUERY 3: Sales Rep Performance vs. Quota
    -- Business Question: Which reps are hitting or missing target?
    -- ============================================================

    SELECT
        o.owner_name                                         AS sales_rep,
    COUNT(CASE WHEN o.stage = 'Closed Won' THEN 1 END)  AS deals_closed,
    SUM(CASE WHEN o.stage = 'Closed Won' THEN o.amount ELSE 0 END) AS closed_revenue,
    MAX(o.quota)                                         AS quota_target,
        ROUND(
      SUM(CASE WHEN o.stage = 'Closed Won' THEN o.amount ELSE 0 END)
      / NULLIF(MAX(o.quota), 0) * 100,
              1
    )                                                    AS quota_attainment_pct,
        CASE
    WHEN SUM(CASE WHEN o.stage = 'Closed Won' THEN o.amount ELSE 0 END) >= MAX(o.quota)
            THEN 'On Target'
            ELSE 'Below Target'
        END                                                  AS performance_status
    FROM opportunities o
    WHERE o.is_deleted = FALSE
    AND EXTRACT(YEAR FROM o.close_date) = EXTRACT(YEAR FROM CURRENT_DATE)
    GROUP BY o.owner_name
    ORDER BY quota_attainment_pct DESC;


    -- ============================================================
    -- QUERY 4: Stale Opportunity Detection (No Activity in 30+ Days)
    -- Business Question: Which deals have gone cold and need follow-up?
    -- ============================================================

    WITH last_activity AS (
          SELECT
              opportunity_id,
      MAX(activity_date) AS last_activity_date
          FROM activities
          GROUP BY opportunity_id
    )
    SELECT
        o.opportunity_id,
        o.opportunity_name,
        o.owner_name                                     AS sales_rep,
        o.account_name,
        o.stage,
        o.amount,
        o.close_date,
        la.last_activity_date,
        CURRENT_DATE - la.last_activity_date             AS days_since_last_activity
    FROM opportunities o
    LEFT JOIN last_activity la ON o.opportunity_id = la.opportunity_id
    WHERE o.is_deleted = FALSE
    AND o.stage NOT IN ('Closed Won', 'Closed Lost')
        AND (
                la.last_activity_date IS NULL
                OR CURRENT_DATE - la.last_activity_date > 30
      )
      ORDER BY days_since_last_activity DESC NULLS FIRST;


      -- ============================================================
      -- QUERY 5: Average Deal Size and Sales Cycle Length
      -- Business Question: How big are our deals and how fast do they close?
        -- Only includes Closed Won deals.
        -- ============================================================

        SELECT
            o.owner_name                                     AS sales_rep,
        COUNT(o.opportunity_id)                          AS closed_won_count,
        ROUND(AVG(o.amount), 2)                          AS avg_deal_size,
        ROUND(AVG(o.close_date - o.created_date), 0)     AS avg_sales_cycle_days,
        MIN(o.amount)                                    AS smallest_deal,
        MAX(o.amount)                                    AS largest_deal
        FROM opportunities o
        WHERE o.stage = 'Closed Won'
          AND o.is_deleted = FALSE
        GROUP BY o.owner_name
        ORDER BY avg_deal_size DESC;


        -- ============================================================
        -- QUERY 6: Top Accounts by Closed Revenue
        -- Business Question: Which accounts are generating the most value?
        -- Useful for identifying key customers to protect and grow.
          -- ============================================================

          SELECT
              a.account_id,
              a.account_name,
              a.industry,
              a.account_owner,
          COUNT(o.opportunity_id)                          AS closed_won_deals,
          SUM(o.amount)                                    AS total_closed_revenue,
          ROUND(AVG(o.amount), 2)                          AS avg_deal_value,
          MAX(o.close_date)                                AS most_recent_close
          FROM accounts a
          JOIN opportunities o
              ON a.account_id = o.account_id
             AND o.stage = 'Closed Won'
             AND o.is_deleted = FALSE
          GROUP BY
              a.account_id,
              a.account_name,
              a.industry,
              a.account_owner
          ORDER BY total_closed_revenue DESC
          LIMIT 20;
