
# StreamCart – dbt Core Data Engineering Project

## Project Overview

StreamCart is an end-to-end retail data transformation project
implemented using dbt Core and Snowflake. The project processes
raw JSON order and product records and transforms them into
structured analytical datasets for business reporting.

The pipeline includes data cleaning, deduplication, reusable
macros, incremental processing, historical tracking, data quality
testing, audit logging and documentation.

## Technology Stack

- dbt Core 1.12.3
- dbt Snowflake Adapter 1.12.4
- Snowflake
- Python
- SQL
- Jinja
- YAML
- Git and GitHub

## Warehouse Requirements

- Database: STREAMCART_DB
- Warehouse: STREAMCART_WH
- Raw Schema: RAW_STREAMCART
- Analytics Schema: ANALYTICS_STREAMCART
- Snapshot Schema: SNAPSHOTS
- Execution Role: STREAMCART_ROLE
- Reporting Role: REPORTING_ROLE
- Production Reader Role: PROD_READER

The execution role requires appropriate database, schema,
warehouse, object creation and grant permissions.

## Project Architecture

Raw JSON Sources
    |
    v
Staging Models
    |
    v
Intermediate Models
    |
    v
Core and Reporting Marts

Additional components include seeds, snapshots, reusable macros,
data quality tests and audit logging hooks.

## Project Structure

    streamcart_dbt/
    |-- analyses/
    |-- macros/
    |-- models/
    |   |-- docs/
    |   |-- staging/
    |   |-- intermediate/
    |   |-- marts/
    |       |-- core/
    |       |-- reporting/
    |-- scripts/
    |-- seeds/
    |-- snapshots/
    |-- tests/
    |-- dbt_project.yml
    |-- packages.yml
    |-- package-lock.yml
    |-- .gitignore
    |-- README.md

## Installation and Configuration

### 1. Create a Python virtual environment

    python -m venv .venv

Activate the environment on Windows:

    .\.venv\Scripts\Activate.ps1

Install the required dependencies:

    pip install dbt-core==1.12.3
    pip install dbt-snowflake==1.12.4

### 2. Configure Snowflake credentials

Create profiles.yml locally in the following directory:

    ~/.dbt/profiles.yml

Use the following configuration:

    streamcart_dbt:
      target: dev
      outputs:
        dev:
          type: snowflake
          account: "{{ env_var('SNOWFLAKE_ACCOUNT') }}"
          user: "{{ env_var('SNOWFLAKE_USER') }}"
          password: "{{ env_var('SNOWFLAKE_PASSWORD') }}"
          authenticator: username_password_mfa
          role: STREAMCART_ROLE
          database: STREAMCART_DB
          warehouse: STREAMCART_WH
          schema: ANALYTICS_STREAMCART
          threads: 4

Set the required environment variables locally before execution.

The profiles.yml file and credentials must never be committed
to the GitHub repository.

### 3. Install dbt packages

    dbt deps

Packages used:

- dbt_utils 1.1.1
- dbt_expectations 0.10.0
- codegen 0.11.0

### 4. Verify the connection

    dbt debug

## Assignment Implementation

### Task 1 – Project Setup and Sources

Configured the dbt project, model directories, materializations,
source definitions, package dependencies and source freshness.

Raw tables:

- raw_orders
- raw_products

Synthetic raw data was generated using Python scripts.

For a fresh warehouse, execute:

    python scripts/generate_raw_data.py
    python scripts/introduce_data_issues.py
    python scripts/load_raw_data.py

Before loading, create the required Snowflake database, schemas,
warehouse, roles and raw tables.

The loading script requires the following environment variables:

- SNOWFLAKE_ACCOUNT
- SNOWFLAKE_USER
- SNOWFLAKE_PASSWORD
- SNOWFLAKE_WAREHOUSE
- SNOWFLAKE_DATABASE
- SNOWFLAKE_SCHEMA
- SNOWFLAKE_ROLE

Generated raw data is excluded from version control and can
be recreated using the provided scripts.

### Task 2 – Staging Models

Implemented JSON extraction, data cleaning, deduplication,
type conversion, standardization and order item flattening.

Models:

- stg_orders
- stg_products

Execution:

    dbt run --select stg_orders stg_products

### Task 3 – Jinja and Macros

Implemented reusable macros for amount cleaning, boolean
standardization, date parsing, surrogate key generation
and net amount calculation.

Implemented environment-based customer information masking
and configurable model logic.

Execution:

    dbt compile
    dbt run --select category_revenue_pivot

### Task 4 – dbt Packages

Integrated dbt_utils, dbt_expectations and codegen for reusable
SQL generation, data validation and development support.

Execution:

    dbt deps
    dbt run --select stg_orders_clean

### Task 5 – KPI Marts

Implemented intermediate models and business-ready analytical
marts for customer, order, revenue, product and channel analysis.

Intermediate models:

- int_orders_enriched
- int_customer_summary

Execution:

    dbt seed
    dbt run --select marts

### Task 6 – Incremental Models

Implemented incremental materialization using the merge
strategy and configured clustering for fct_orders.

Full-refresh execution:

    dbt run --select stg_orders fct_orders --full-refresh

Incremental execution:

    dbt run --select stg_orders fct_orders

Observed model execution times:

| Model | Full Refresh | Incremental |
|-------|-------------:|------------:|
| stg_orders | 6.59 s | 8.66 s |
| fct_orders | 6.77 s | 9.67 s |

Incremental execution was slower for the observed small dataset.
Execution overhead can outweigh incremental processing benefits
at this scale.

### Task 7 – Seeds

Implemented reference datasets for sales channels and
country configuration.

Seed files:

- channel_mapping.csv
- country_config.csv

Execution:

    dbt seed

### Task 8 – Snapshots

Implemented Slowly Changing Dimension Type 2 historical
tracking using timestamp and check strategies.

Snapshots:

- customer_tier_snapshot
- product_price_snapshot

Execution:

    dbt snapshot

Historical records can be queried using dbt_valid_from
and dbt_valid_to.

### Task 9 – Testing and Data Quality

Implemented:

- Generic data tests
- Singular data tests
- Custom generic tests
- dbt_expectations tests
- Source freshness checks

Execution:

    dbt test
    dbt source freshness

The recorded staging-selected test execution produced:

- Total tests: 20
- Passed: 16
- Failed: 4

The observed failures relate to repeated event identifiers
after order item flattening, unexpected currency codes and
email validation against development-masked email values.

Source freshness validation completed successfully.

### Task 10 – Hooks and Documentation

Implemented on-run-start hooks for audit table creation
and insertion of execution details.

Implemented an on-run-end hook for reporting permissions.

Configured model-level post hooks for Snowflake clustering
diagnostics and conditional production permissions.

Execution:

    dbt --debug run --select fct_orders

Audit records are stored in:

    ANALYTICS_STREAMCART.DBT_RUN_LOG

Documentation generation:

    dbt docs generate
    dbt docs serve

Documentation includes model descriptions, column descriptions,
metadata and pipeline lineage.

## Mart Models

| Model | Grain | Purpose |
|-------|-------|---------|
| fct_orders | Order line | Detailed order, payment, customer and product information |
| dim_customers | Customer | Customer attributes, segmentation and purchase metrics |
| monthly_revenue_summary | Year and month | Monthly revenue, discounts and leading categories and channels |
| product_performance | Product | Product sales, margins, inventory and revenue rankings |
| channel_performance_summary | Date and channel | Channel revenue, order counts and payment success rates |
| category_revenue_pivot | Customer | Category-wise net order amounts |

## Complete Pipeline Execution

After configuring the warehouse, loading the raw data
and installing dependencies, execute:

    dbt seed
    dbt run
    dbt snapshot
    dbt test
    dbt source freshness
    dbt docs generate
    dbt docs serve

Review any data quality failures before using the analytical
outputs for downstream reporting.

## Data Security

- Snowflake credentials are retrieved from environment variables.
- Local profiles and environment files are excluded from Git.
- Customer names and email addresses are masked in non-production
  environments.
- Reporting access is managed using Snowflake roles.
- Generated artifacts and raw data are excluded from version control.

## Known Limitations

- Order item flattening produces multiple rows for a single
  event identifier. Event-level uniqueness does not represent
  the final order-line grain.
- The generated dataset contains currency codes outside the
  configured accepted values.
- Development email masking conflicts with the email format test.
- Revenue amounts are not converted into a common currency.
- Some product attributes are unavailable in the generated raw
  data and remain null.
- Some generated product categories differ from the prescribed
  category list.
- Failed payments are used as a proxy for cancelled orders.
- Incremental date and timestamp filters may not capture all
  late-arriving or same-date updates.
- Snowflake manages table statistics automatically. The
  clustering information post hook is a diagnostic operation,
  not an equivalent implementation of ANALYZE or OPTIMIZE.
- Production-only permission grants have not been tested
  against a production target.

## Documentation and Ownership

Owner: Data Engineering

Contact: data-eng@streamcart.com

Configured refresh frequency: Daily

The project was developed as a practical implementation of
dbt Core concepts for retail data engineering and analytics.
