# Nashville Housing: Data Cleaning & EDA in MySQL


## Table of Contents

1. [Project Overview](#project-overview)
2. [Data Cleaning](#data-cleaning)
3. [Analysis Scope](#analysis-scope)
4. [Exploratory Data Analysis](#exploratory-data-analysis)
5. [Key Findings](#key-findings)
6. [Recommendations](#recommendations)
7. [Limitations](#limitations)
8. [References](#references)

## Project Overview
This project is aimed at cleaning a messy real-estate sales dataset and exploring price trends over the years using MySQL 9.

**Data:** Nashville Housing Data for Data Cleaning (56,477 rows, 19 columns; Alex the Analyst, GitHub).

**Tools:** 
- MySQL, MySQL Workbench (Data Cleaning and EDA)
- ILovePDF for the xlsx to CSV conversion
  
**Files:** `Nashville_Housing.csv` `Nashville_Housing_Data_Cleaning_Project.sql`, `Nashville_Housing_Data_EDA_Project.sql`

## Data cleaning

| Issue | Before | After |
 |---|---|---|
 | Dates stored as text, with a hidden character breaking conversion | 56,477 text values | `DATE` type, 0 NULLs |
| Missing PropertyAddress (filled from rows with the same ParcelID) | 29 | 0 |
| SoldAsVacant with Y/N mixed with Yes/No | 4 values | 2 values |
| Duplicate sales | 104 | 0 (56,477 → 56,373 rows) |
| Combined address fields | 2 columns | split into street, city, state |
| Numeric columns stored as text, blanks as empty strings | text | INT / DECIMAL, blanks as NULL |

The raw table (`housing_raw`) was never modified.

## Analysis scope

- Price analysis uses residential sales from $10,000 to $2,000,000 (50,637 sales). This excludes nominal-price transfers and 286 sales over $2M, many with no assessed value, which are likely bulk or multi-parcel records (one condo record was $54M).

## Exploratory Data Analysis

### Missing property addresses (29 -> 0)
<img width="1012" height="502" alt="address_before_after" src="https://github.com/user-attachments/assets/95291207-9dcf-471f-b583-8029558be0c5" />
29 sales had no property address. Because a parcel always has the same address, each blank was filled by self-joining the table on `ParcelID` and borrowing the address from another sale of the same parcel.
The screenshot compares the raw table (blank) with the cleaned table (filled).

### Inconsistent labels in `SoldAsVacant`
<img width="1012" height="470" alt="soldasvacant_before_after" src="https://github.com/user-attachments/assets/1938a7d3-c388-4883-9796-72bd60205ff1" />
The column used four labels for two meanings: Yes (4,623), No (51,403), Y (52) and N (399). A `CASE` statement standardised them to Yes/No. The counts after cleaning are slightly lower because 104 duplicate sales were also removed.

### Median sale price by city
<img width="1012" height="550" alt="city_median_prices" src="https://github.com/user-attachments/assets/eaaaf379-9f3e-43b8-8351-927b0d1dc91e" />
Nolensville ($295,000) and Brentwood ($285,000) have the highest median prices, and Madison the lowest ($126,000).
Medians are used because averages are pulled up by expensive sales (Nashville's average is about 26% above its median).
MySQL has no `MEDIAN()` function, so it is calculated with `ROW_NUMBER()` and `COUNT() OVER`. Only cities with at least 50 sales are shown.

### Price and volume trend (January-October each year)
<img width="1012" height="535" alt="yearly_price_trend" src="https://github.com/user-attachments/assets/2b902882-6d82-4305-b5c5-0397ae0d0ac3" />
The dataset ends in October 2016, so every year is compared on January-October only. The average price rose about 23%, from $237,352 (2013) to $291,243 (2016). Sales volume grew every year, but growth slowed to +1.7% in 2016, against +17.6% in 2015. Year-over-year changes are calculated with the `LAG()` window function.

### Repeat sales: how much did prices change when a parcel sold again?
<img width="1012" height="556" alt="repeat_sales_median" src="https://github.com/user-attachments/assets/d87e638d-f6ac-4894-b26c-497bbd18a8c9" />
4,778 repeat sales (a parcel sold at least twice) show a median gain of 30.1%. Resales within a year show the largest median gain. Pairs under 30 days apart or with a first price under $50,000 were excluded, along with 1,193 multi-parcel transactions, which did not change the result (30.0% with them, 30.1% without). The data cannot show whether the gains reflect renovation, new construction or recording differences. The `LAG()` window function with `PARTITION BY ParcelID` finds each parcel's previous sale.

## Key Findings

1. **Price growth:** The average price rose by about 23%, from $237,352 (2013) to $291,243 (2016), on a like-for-like Jan-Oct basis. Growth slowed in 2016 (+1.7% in sales volume against +17.6% in 2015).
2.  **Location:** Nolensville ($295,000) and Brentwood ($285,000) have the highest median prices, Madison the lowest ($126,000). Nashville is 72% of all sales.
3. **Median vs Average:** Nashville's average is 26% above it's median, so medians are used for comparisons.
4. **Home characteristics:** The price rises with bedroom count (3 bedrooms $226,816; 5 bedrooms $660,370). Homes built in the 1980s are cheapest ($176,671), and 2000s homes the most expensive ($458,112). Only about 46% of sales have bedroom data.
5. **Repeat sales:** 4,778 parcels sold more than once showed a median gain of 30.1% (58.7% for resales within a year), well above market growth of 5-11% a year. The data can't show whether this reflects renovation, new construction or recording differences.


## Recommendations
**For buyers, investors and agents**

1. Rather compare areas by their median and not their average. The average price for Nashville is about 26% above its median ($231 000)so the averages would overstate what a typical buyer would pay.
2. Treat Antioch and Madison as the most affordable markets and Nolensville and Brentwood as the premium markets. The median prices range from $126 000(Madison) to $295 000(Nolensville) so the location and budget strategy should be set city by city.
3. It is worth checking whether the gains from Parcels resold come from renovations or new construction before they are treated as market growth.
4. Average prices kept rising through 2016 but the sales volume growth slowed from +17.6% (2015) to 1.7% (2016) which suggests the market activity was cooling despite prices climbing.

  
## Limitations
- Two records dated 2019 look misdated (their legal references say 2014 and 2016) and were excluded from trends.
- About half the records lack property details (bedrooms, year built).
-1,193 transactions cover several parcels (3.1% of sales in the analysis),  excluding them did not change the repeat-sales result.

## References 
1. [Alex The Analyst](https://www.youtube.com/watch?v=cnjhHZNJEDk&t=70320s)
