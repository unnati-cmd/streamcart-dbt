
{% docs streamcart_pipeline %}

# StreamCart dbt Pipeline

## Layers: Staging → Intermediate → Marts

## Owner: Data Engineering

### Project Overview

The StreamCart dbt pipeline transforms raw JSON order and product
data into structured analytical models for retail reporting.

### Staging Layer

The staging layer extracts, cleans, standardizes and deduplicates
raw order and product records.

### Intermediate Layer

The intermediate layer enriches order records with product
information and calculates customer-level metrics.

### Marts Layer

The marts layer provides business-ready datasets for order analysis,
customer segmentation, revenue reporting, product performance
and channel performance.

### Data Quality

Data quality is monitored using generic tests, singular tests,
custom generic tests, dbt_expectations and source freshness checks.

### Historical Tracking

Snapshots maintain historical changes in customer tiers and
product pricing using Slowly Changing Dimension Type 2.

### Refresh Frequency

Daily.

### Revenue Interpretation

Revenue amounts retain their original transaction currencies.
Aggregated revenue is not converted into a common currency.

{% enddocs %}
