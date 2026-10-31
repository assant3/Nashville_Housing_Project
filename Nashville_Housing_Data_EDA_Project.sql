USE nashville;

#Size and date range 
SELECT COUNT(*) AS total_rows,
	MIN(SaleDate) AS first_sale,
    MAX(SaleDate) AS last_sale
FROM housing_clean;

#Distinct values in key categorical columns
SELECT COUNT(DISTINCT ParcelID) AS parcels,
	COUNT(DISTINCT LandUse) AS land_use,
    COUNT(DISTINCT PropertySplitCity) AS cities
FROM housing_clean;

#Breakdown of Land Use
SELECT LandUse, COUNT(*) AS sales
FROM housing_clean
GROUP BY LandUse
ORDER BY sales DESC;

#Number of nulls per column README limits reliable analysis
SELECT SUM(OwnerName IS NULL OR OwnerName = '') AS null_owner,
	SUM(OwnerSplitAddress IS NULL) AS null_owner_address,
    SUM(Acreage IS NULL) AS null_acreage,
    SUM(YearBuilt IS NULL) AS null_year_built,
    SUM(Bedrooms IS NULL) AS null_bedrooms
FROM housing_clean;

#Price summary
SELECT MIN(SalePrice), 
	ROUND(AVG(SalePrice)) AS avg_price,
    MAX(SalePrice)
FROM housing_clean;

#Count of cheapest sales under 1000 and 10000
SELECT COUNT(*) AS under_1000
FROM housing_clean
WHERE SalePrice < 1000; #7

SELECT COUNT(*) AS under_10000
FROM housing_clean
WHERE SalePrice < 10000; #94

#Top 10 cheapest sales
SELECT UniqueID, LandUse, SaleDate, SalePrice, TotalValue
FROM housing_clean
ORDER BY SalePrice ASC
LIMIT 10;

#Top 10 most expensive sales
SELECT UniqueID, LandUse, SaleDate, SalePrice, Acreage, TotalValue, PropertySplitCity
FROM housing_clean
ORDER BY SalePrice DESC
LIMIT 10;

#Checking for other large sales for upper limit
SELECT COUNT(*) AS over_2m
FROM housing_clean
WHERE SalePrice > 2000000; 

SELECT UniqueID, LandUse, SaleDate, SalePrice, TotalValue, PropertySplitAddress
FROM housing_clean
WHERE SalePrice > 2000000
ORDER BY SalePrice DESC;

#creating view
SELECT DISTINCT LandUse FROM housing_clean;
CREATE OR REPLACE VIEW housing_market_sales AS 
	SELECT *
    FROM housing_clean
    WHERE LandUse IN ('SINGLE FAMILY', 'RESIDENTIAL CONDO', 'CONDO', 'DUPLEX', 'TRIPLEX',
    'QUADPLEX', 'ZERO LOT LINE', 'RESIDENTIAL COMBO/MISC', 'MOBILE HOME')
AND SalePrice BETWEEN 10000 AND 5000000;

#Verification query
SELECT LandUse, COUNT(*) AS sales, 
	MIN(SalePrice) AS min_price,
    MAX(SalePrice) AS max_price
FROM housing_market_sales
GROUP BY LandUse
ORDER BY sales DESC;

SELECT COUNT(*) AS view_rows 
FROM housing_market_sales;

#Cap checking
SELECT CASE
         WHEN SalePrice < 100000  THEN '1: under 100k'
         WHEN SalePrice < 250000  THEN '2: 100k-250k'
         WHEN SalePrice < 500000  THEN '3: 250k-500k'
         WHEN SalePrice < 1000000 THEN '4: 500k-1M'
         WHEN SalePrice < 2000000 THEN '5: 1M-2M'
         ELSE '6: over 2M' END AS price_band,
       COUNT(*) AS sales
FROM housing_market_sales
GROUP BY price_band
ORDER BY price_band;

SELECT UniqueID, LandUse, SaleDate, SalePrice, TotalValue,
       ROUND(SalePrice / TotalValue, 1) AS price_to_assessed
FROM housing_market_sales
ORDER BY SalePrice DESC
LIMIT 15;

#Lowering the cap to 2M
CREATE OR REPLACE VIEW housing_market_sales AS
SELECT *
FROM housing_clean
WHERE LandUse IN (
        'SINGLE FAMILY', 'RESIDENTIAL CONDO', 'CONDO', 'DUPLEX', 'TRIPLEX',
        'QUADPLEX', 'ZERO LOT LINE', 'RESIDENTIAL COMBO/MISC', 'MOBILE HOME')
  AND SalePrice BETWEEN 10000 AND 2000000;

SELECT COUNT(*) AS view_rows FROM housing_market_sales; 

 #info for README 
 SELECT COUNT(*) AS sales_over_2m,
       SUM(TotalValue IS NULL) AS no_assessed_value
FROM housing_clean
WHERE SalePrice > 2000000
  AND LandUse IN ('SINGLE FAMILY','RESIDENTIAL CONDO','CONDO','DUPLEX','TRIPLEX',
                  'QUADPLEX','ZERO LOT LINE','RESIDENTIAL COMBO/MISC','MOBILE HOME');
-- Price analysis uses residential sales between $10,000 and $2,000,000. 
-- The lower bound removes nominal-price transfers (94 sales under $10,000). 
-- The upper bound removes 298 sales, many with no assessed value, which are likely bulk or multi-parcel records (one condo record was $54M).  

#Business questions
-- 1. Average price and volume by city
SELECT PropertySplitCity, COUNT(*) AS sales,
	ROUND(AVG(SalePrice)) AS avg_price
FROM housing_market_sales
GROUP BY PropertySplitCity
ORDER BY avg_price DESC;

-- Results: By city 
-- Brentwood has the highest average price (about $319,600), followed by Nashville ($291,900) and Nolensville ($291,000).
-- Madison has the lowest among the larger markets (about $134,900), then Antioch ($178,800).
-- Nashville dominates volume, with 36,701 of 50,637 sales (72%). Antioch (5,173) and Hermitage (2,907) come next.
-- Three places have too few sales to compare: “Unknown” (1), Franklin (1) and Joelton (11). 

-- 2. Sales volume and average price per year
SELECT YEAR(SaleDate) AS yr, COUNT(*) AS sales,
	ROUND(AVG(SalePrice)) AS avg_price
FROM housing_market_sales
GROUP BY yr
ORDER BY yr;

SELECT YEAR(SaleDate) AS yr, COUNT(*) AS sales
FROM housing_clean
GROUP BY yr
ORDER BY yr;

SELECT UniqueID, LandUse, SaleDate, SalePrice, PropertySplitCity
FROM housing_clean
WHERE SaleDate >= '2017-01-01'; #two 2019 sales

SELECT UniqueID, ParcelID, SaleDate, LegalReference, SalePrice
FROM housing_clean
WHERE SaleDate >= '2017-01-01'; #different years therefore data quality finding 


-- Results: By yearREADME
-- Average price rose every year, from about $236,500 in 2013 to $291,200 in 2016, an increase of about 23%.
-- Sales volume peaked in 2015 (14,832) and fell about 13% in 2016. May reflect the dataset being incomplete for 2016 rather than a market slowdown.
-- The two 2019 sales: README
-- Both are single-family homes in Antioch priced at exactly $118,500, with sale dates seven months apart. 
-- Two sales at the same price in the same city and land use suggest a data entry error, most likely a wrongly keyed date. 
-- The legal reference number begins with the recording date, so you can check what it says:


SELECT DATE_FORMAT(SaleDate, '%Y-%m') AS month, COUNT(*) AS sales
FROM housing_market_sales
WHERE YEAR(SaleDate) = 2016
GROUP BY month ORDER BY month; 

-- README
-- The drop in 2016 sales from 2015 (14,832 to 12,874, about -13%) comes from missing months, not from the market. 
-- Your volume finding is:
-- 2016 is a partial year, so don’t compare it with full years.
-- At the same monthly pace, 2016 would have been about 15,400 sales, slightly above 2015.
 
#monthly counts for every year (check which months exist in each year)
SELECT YEAR(SaleDate) AS yr, COUNT(DISTINCT MONTH(SaleDate)) AS months_present,
       MIN(SaleDate) AS first_sale, MAX(SaleDate) AS last_sale
FROM housing_market_sales
WHERE SaleDate < '2017-01-01'
GROUP BY yr 
ORDER BY yr;

#like for like comparison for Jan-Oct only, all years
SELECT YEAR(SaleDate) AS yr, COUNT(*) AS sales, 
ROUND(AVG(SalePrice)) AS avg_price
FROM housing_market_sales
WHERE MONTH(SaleDate) <= 10 
AND SaleDate < '2017-01-01'
GROUP BY yr 
ORDER BY yr;

-- Results
-- On a like-for-like basis, sales volume grew every year, so 2016 drop was caused by the missing months.
-- Growth slowed sharply in 2016 (+1.7%, against +17.6% a year earlier). 
-- The average price rose about 22.7% from 2013 to 2016.
-- The Jan-Oct averages differ slightly from the full-year ones (2014 is $249,375 against $251,659).

#two stray 2019 sales and what legal reference says 
SELECT UniqueID, ParcelID, SaleDate, LegalReference, SalePrice
FROM housing_clean
WHERE SaleDate >= '2017-01-01'; 

-- Results: 
-- Sales data covers January 2013 to October 2016 (plus 2 stray 2019 records), so 2016 is a partial year.
-- Report price growth as $236.5k (2013) to $291.2k (2016), with the 2016 figure covering ten months, until the like-for-like result confirms it.
-- The LegalReference codes start with 20160824 and 20141211, so the recording dates were August 2016 and December 2014, both inside the dataset’s range. 
-- The 2019 SaleDate values look wrong, but the data can’t show which date is correct. 


-- 3. Year-over-year change in average price
WITH yearly AS (
	SELECT YEAR(SaleDate) AS yr, AVG(SalePrice) AS avg_price
FROM housing_market_sales
WHERE SaleDate < '2017-01-01'
GROUP BY yr
)
SELECT yr, ROUND(avg_price) AS avg_price,
	ROUND((avg_price - LAG(avg_price) OVER (ORDER BY yr))
    / LAG(avg_price) OVER (ORDER BY yr) * 100, 1) AS pct_change
FROM yearly;

WITH y AS (
  SELECT YEAR(SaleDate) AS yr, COUNT(*) AS sales, AVG(SalePrice) AS avg_price
  FROM housing_market_sales
  WHERE MONTH(SaleDate) <= 10 AND SaleDate < '2017-01-01'
  GROUP BY yr)
SELECT yr, sales, ROUND(avg_price) AS avg_price,
       ROUND((sales - LAG(sales) OVER (ORDER BY yr)) / LAG(sales) OVER (ORDER BY yr) * 100, 1) AS sales_pct_change,
       ROUND((avg_price - LAG(avg_price) OVER (ORDER BY yr)) / LAG(avg_price) OVER (ORDER BY yr) * 100, 1) AS price_pct_change
FROM y
ORDER BY yr;


-- Year-over-year results
-- +6.4% (2014), +9.9% (2015) and +5.3% (2016). 
-- Average price grew every year, and 2013 shows NULL because there’s no earlier year to compare with.

-- 4. Median of property prices
WITH ranked AS ( 
SELECT PropertySplitCity AS city, SalePrice,
	ROW_NUMBER() OVER (PARTITION BY PropertySplitCity ORDER BY SalePrice) AS rn,
    COUNT(*) OVER (PARTITION BY PropertySplitCity) AS cnt
FROM housing_market_sales)
SELECT city, cnt AS sales, 
	ROUND(AVG(SalePrice)) AS median_price
FROM ranked
WHERE rn IN (FLOOR((cnt + 1) / 2))
GROUP BY city, cnt
HAVING cnt >= 50
ORDER BY median_price DESC;

-- The ranking changes. Brentwood is the most expensive city by average, but Nolensville is by median. 
-- Nashville drops from second to fourth.
-- Nashville’s average ($291,855) is about 26% above its median ($231,000). A group of expensive sales is pulling the average up, which is why the median is the better measure for property prices.
-- Mount Juliet’s median is above its average, which is unusual and may come from its small sample (146 sales).
-- Madison is the lowest on both measures.


-- 5. Home size vs price (only rows with bedroom data)
SELECT Bedrooms, COUNT(*) AS sales, ROUND(AVG(SalePrice)) AS avg_price
FROM housing_market_sales
WHERE Bedrooms BETWEEN 1 AND 6
GROUP BY Bedrooms ORDER BY Bedrooms;

-- Price rises with bedroom count up to 5, and 3-bedroom homes are the most common sales.
-- The 6-bedroom average drops below the 5-bedroom one. With only 215 sales, could be a mix of home types.
-- These rows total 23,371, which is only about 46% of the 50,637 sales in the view. The rest have no bedroom data.

-- 6. Home age vs price, by decade built
SELECT FLOOR(YearBuilt / 10) * 10 AS decade_built, COUNT(*) AS sales,
       ROUND(AVG(SalePrice)) AS avg_price
FROM housing_market_sales
WHERE YearBuilt >= 1900
GROUP BY decade_built ORDER BY decade_built;

-- Results
-- Decade built
-- Homes from the 1900s-1920s average $324k-$374k, then prices fall steadily to a low of $176,671 for 1980s homes, and rebound to $458,112 for 2000s and $436,141 for 2010s homes.


-- 7. Repeat sales: price change when the same parcel sold again
WITH sales_seq AS (
  SELECT ParcelID, SaleDate, SalePrice,
         LAG(SalePrice) OVER (PARTITION BY ParcelID ORDER BY SaleDate) AS prev_price,
         LAG(SaleDate)  OVER (PARTITION BY ParcelID ORDER BY SaleDate) AS prev_date
  FROM housing_market_sales
  WHERE SaleDate < '2017-01-01')
SELECT COUNT(*) AS resales,
       ROUND(AVG((SalePrice - prev_price) / prev_price * 100), 1) AS avg_pct_change,
       ROUND(AVG(DATEDIFF(SaleDate, prev_date)) / 365, 1) AS avg_years_between
FROM sales_seq
WHERE prev_price IS NOT NULL AND prev_price > 0;
.

-- 7.1 Checking views calculations
#creating view
CREATE OR REPLACE VIEW housing_resales AS
SELECT ParcelID, prev_date, SaleDate, prev_price, SalePrice,
       DATEDIFF(SaleDate, prev_date) AS days_between,
       (SalePrice - prev_price) / prev_price * 100 AS pct_change
FROM (
  SELECT ParcelID, SaleDate, SalePrice,
         LAG(SalePrice) OVER (PARTITION BY ParcelID ORDER BY SaleDate, UniqueID) AS prev_price,
         LAG(SaleDate)  OVER (PARTITION BY ParcelID ORDER BY SaleDate, UniqueID) AS prev_date
  FROM housing_market_sales
  WHERE SaleDate < '2017-01-01') t
WHERE prev_price IS NOT NULL;

SELECT COUNT(*) FROM housing_resales; 

#checking how changes are distributed
SELECT CASE WHEN pct_change < 0   THEN '1: price fell'
            WHEN pct_change < 25  THEN '2: 0-25%'
            WHEN pct_change < 50  THEN '3: 25-50%'
            WHEN pct_change < 100 THEN '4: 50-100%'
            WHEN pct_change < 300 THEN '5: 100-300%'
            ELSE '6: over 300%' END AS band,
       COUNT(*) AS resales
FROM housing_resales
GROUP BY band ORDER BY band; 

#checking change in median percentage
WITH r AS (
  SELECT pct_change, ROW_NUMBER() OVER (ORDER BY pct_change) AS rn, COUNT(*) OVER () AS cnt
  FROM housing_resales)
SELECT ROUND(AVG(pct_change), 1) AS median_pct_change
FROM r WHERE rn IN (FLOOR((cnt + 1) / 2), CEIL((cnt + 1) / 2)); 

#checking for suspicious pairs
SELECT SUM(days_between < 30) AS under_30_days,
       SUM(prev_price < 50000) AS low_first_price
FROM housing_resales; 

#different version of original report 
SELECT COUNT(*) AS resales, ROUND(AVG(pct_change), 1) AS avg_pct_change,
       ROUND(AVG(days_between) / 365, 1) AS avg_years_between
FROM housing_resales
WHERE prev_price >= 50000 AND days_between >= 30; 

-- results:
-- A median gain of 30.9% in about 1.3 years is well above your year-over-year market growth of 5-10%. 
-- Possible explanations are renovated or flipped homes, new construction or a mix of record types. 

#final repeat_sales queries median % change by holding period (filtered set)
WITH f AS (
  SELECT *,
         CASE WHEN days_between < 365 THEN '1: under 1 year'
              WHEN days_between < 730 THEN '2: 1-2 years'
              ELSE '3: over 2 years' END AS hold
  FROM housing_resales
  WHERE prev_price >= 50000 AND days_between >= 30),
r AS (
  SELECT hold, pct_change,
         ROW_NUMBER() OVER (PARTITION BY hold ORDER BY pct_change) AS rn,
         COUNT(*) OVER (PARTITION BY hold) AS cnt
  FROM f)
SELECT hold, cnt AS resales, ROUND(AVG(pct_change), 1) AS median_pct_change
FROM r
WHERE rn IN (FLOOR((cnt + 1) / 2), CEIL((cnt + 1) / 2))
GROUP BY hold, cnt
ORDER BY hold;

#overall median on same filtered set( figure for README)
WITH r AS (
  SELECT pct_change,
         ROW_NUMBER() OVER (ORDER BY pct_change) AS rn,
         COUNT(*) OVER () AS cnt
  FROM housing_resales
  WHERE prev_price >= 50000 AND days_between >= 30)
SELECT cnt AS resales, ROUND(AVG(pct_change), 1) AS median_pct_change
FROM r
WHERE rn IN (FLOOR((cnt + 1) / 2), CEIL((cnt + 1) / 2))
GROUP BY cnt;

#most extreme gains 
SELECT ParcelID, prev_date, SaleDate, prev_price, SalePrice, ROUND(pct_change) AS pct_change
FROM housing_resales
WHERE pct_change > 300 AND prev_price >= 50000 AND days_between >= 30
ORDER BY pct_change DESC
LIMIT 10;


-- repeat sales results 
-- Repeat sales (4,891 parcels sold twice, after excluding pairs under 30 days apart or with a first price under $50,000) show a median gain over about 1.3 years 
-- The average (70%) is skewed by a minority of very large gains, so the median is reported. 
-- The data does not show whether this reflects renovation, new construction or recording differences.

#checking how common bundled transaction is counted twice
SELECT COUNT(*) AS shared_references
FROM (
  SELECT LegalReference
  FROM housing_clean
  GROUP BY LegalReference
  HAVING COUNT(DISTINCT ParcelID) > 1) t;

SELECT LegalReference, COUNT(DISTINCT ParcelID) AS parcels, MIN(SalePrice) AS price
FROM housing_clean
GROUP BY LegalReference
HAVING parcels > 1
ORDER BY parcels DESC
LIMIT 10; 

#checking how many resales are affected:
#adding legalreference to resales view
CREATE OR REPLACE VIEW housing_resales AS
SELECT ParcelID, LegalReference, prev_date, SaleDate, prev_price, SalePrice,
       DATEDIFF(SaleDate, prev_date) AS days_between,
       (SalePrice - prev_price) / prev_price * 100 AS pct_change
FROM (
  SELECT ParcelID, LegalReference, SaleDate, SalePrice,
         LAG(SalePrice) OVER (PARTITION BY ParcelID ORDER BY SaleDate, UniqueID) AS prev_price,
         LAG(SaleDate)  OVER (PARTITION BY ParcelID ORDER BY SaleDate, UniqueID) AS prev_date
  FROM housing_market_sales
  WHERE SaleDate < '2017-01-01') t
WHERE prev_price IS NOT NULL;

SELECT COUNT(*) FROM housing_resales; 

#how many sales are affected
WITH shared AS (
  SELECT LegalReference
  FROM housing_clean
  GROUP BY LegalReference
  HAVING COUNT(DISTINCT ParcelID) > 1)
SELECT COUNT(*) AS sales_in_view,
       SUM(s.LegalReference IS NOT NULL) AS in_shared_transactions,
       ROUND(SUM(s.LegalReference IS NOT NULL) / COUNT(*) * 100, 1) AS pct_affected
FROM housing_market_sales m
LEFT JOIN shared s ON m.LegalReference = s.LegalReference;

#redoing the repeat-sales median without them
WITH shared AS (
  SELECT LegalReference
  FROM housing_clean
  GROUP BY LegalReference
  HAVING COUNT(DISTINCT ParcelID) > 1),
r AS (
  SELECT pct_change,
         ROW_NUMBER() OVER (ORDER BY pct_change) AS rn,
         COUNT(*) OVER () AS cnt
  FROM housing_resales AS h
  WHERE prev_price >= 50000
    AND days_between >= 30
    AND NOT EXISTS (SELECT 1 FROM shared s WHERE s.LegalReference = h.LegalReference))
SELECT cnt AS resales, ROUND(AVG(pct_change), 1) AS median_pct_change
FROM r
WHERE rn IN (FLOOR((cnt + 1) / 2), CEIL((cnt + 1) / 2))
GROUP BY cnt;

WITH shared AS (
  SELECT LegalReference
  FROM housing_clean
  GROUP BY LegalReference
  HAVING COUNT(DISTINCT ParcelID) > 1),
f AS (
  SELECT h.*,
         CASE WHEN days_between < 365 THEN '1: under 1 year'
              WHEN days_between < 730 THEN '2: 1-2 years'
              ELSE '3: over 2 years' END AS hold
  FROM housing_resales h
  WHERE prev_price >= 50000 AND days_between >= 30
    AND NOT EXISTS (SELECT 1 FROM shared s WHERE s.LegalReference = h.LegalReference)),
r AS (
  SELECT hold, pct_change,
         ROW_NUMBER() OVER (PARTITION BY hold ORDER BY pct_change) AS rn,
         COUNT(*) OVER (PARTITION BY hold) AS cnt
  FROM f)
SELECT hold, cnt AS resales, ROUND(AVG(pct_change), 1) AS median_pct_change
FROM r
WHERE rn IN (FLOOR((cnt + 1) / 2), CEIL((cnt + 1) / 2))
GROUP BY hold, cnt
ORDER BY hold;





