# Salesforce CRM Reporting — SQL Analysis

SQL-based reporting suite for Salesforce CRM data: pipeline analysis, stage conversion rates, sales rep performance, and account health metrics.

---

## Business Questions Answered

This project addresses real reporting questions that business stakeholders and Salesforce admins frequently ask:

1. What does the current sales pipeline look like by stage?
2. Which stage is causing the most drop-off in the funnel?
3. Which sales reps are performing above or below target?
4. Which accounts have gone cold and need follow-up?
5. What is the average deal size and how long does it take to close?
6. Which opportunity types or industries generate the most revenue?

---

## Project Structure

```
salesforce-crm-reporting/
├── README.md                    ← Project overview (this file)
├── sql/
│   └── crm_analysis.sql         ← 6 SQL queries for CRM reporting
└── data/
    └── crm_sample.json          ← Sample Salesforce-style CRM dataset
    ```

    ---

    ## Data Model

    The sample dataset mirrors the core Salesforce standard objects:

    | Object | Description |
    |---|---|
    | `accounts` | Companies/organizations in the CRM |
    | `contacts` | Individual people linked to accounts |
    | `opportunities` | Deals being tracked through the pipeline |
    | `activities` | Calls, emails, and meetings logged against opportunities |

    ---

    ## Queries Included

    | Query | Business Purpose |
    |---|---|
    | Pipeline by Stage | Shows deal count and total value at each pipeline stage |
    | Stage Conversion Rate | Identifies where deals are dropping out of the funnel |
    | Rep Performance vs Target | Compares each rep's closed revenue against their quota |
    | Stale Opportunity Detection | Flags deals with no activity in 30+ days |
    | Avg Deal Size & Sales Cycle | Measures deal economics for Won opportunities |
    | Top Accounts by Revenue | Ranks accounts by total closed-won deal value |

    ---

    ## Tools Used

    - SQL (PostgreSQL / BigQuery compatible syntax)
    - Salesforce standard object data model
    - Data source: Salesforce CRM exports or direct query

    ---

    ## About This Project

    This reporting suite demonstrates how SQL can be applied directly to Salesforce CRM data — without requiring a separate BI tool. These queries can be run on exported Salesforce data in any SQL environment, or adapted for Salesforce SOQL.

    Built by **Mark Jesson Esparagoza** — Data Analyst
    LinkedIn: https://www.linkedin.com/in/esparagoza-mark/
