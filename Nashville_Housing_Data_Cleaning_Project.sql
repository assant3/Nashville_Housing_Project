/*
Project: Nashville Housing Data Cleaning (MySQL)
Source: Nashville Housing Data for Data Cleaning (Alex The Analyst, Github)
Rows : 56 477 (raw); 56 373 (clean). 104 duplicates removed
*/

SELECT COUNT(*)
FROM housing_raw;

#creating working copy
USE nashville;
CREATE TABLE housing_clean LIKE housing_raw;
INSERT INTO housing_clean 
SELECT * FROM housing_raw;

SELECT COUNT(*) FROM housing_clean;

SET SQL_SAFE_UPDATES = 0;

SELECT * FROM housing_clean;

#previewing conversion without changing anything
SELECT SaleDate, STR_TO_DATE(SaleDate, '%M, %e, %Y') AS converted
FROM housing_clean
LIMIT 10;

SELECT COUNT(*) FROM housing_clean
WHERE STR_TO_DATE(SaleDate, '%M, %e, %Y') IS NULL;

#checking which format is correct add to README
SELECT
  SaleDate,
  LENGTH(SaleDate) AS len,
  HEX(SaleDate) AS hx,
  STR_TO_DATE(TRIM(REPLACE(SaleDate, '\r', '')), '%M %e, %Y') AS try_text_month,
  STR_TO_DATE(TRIM(REPLACE(SaleDate, '\r', '')), '%Y-%m-%d')  AS try_iso,
  STR_TO_DATE(TRIM(REPLACE(SaleDate, '\r', '')), '%m/%d/%Y')  AS try_slash
FROM housing_clean
LIMIT 5;

#previewing without hidden character
SELECT COUNT(*) 
FROM housing_clean
WHERE STR_TO_DATE(TRIM(REPLACE(SaleDate, '\r', '')), '%M %e, %Y') IS NULL;

UPDATE housing_clean 
SET SaleDate = STR_TO_DATE(TRIM(REPLACE(SaleDate, '\r', '')), '%M %e, %Y');

ALTER TABLE housing_clean 
MODIFY COLUMN SaleDate DATE;

#verifying change
SELECT SaleDate 
FROM housing_clean 
LIMIT 5;

SELECT COUNT(*)
FROM housing_clean
WHERE SaleDate IS NULL;

DESCRIBE housing_clean; 

#checking HalfBath column for error
SELECT COUNT(*) 
FROM housing_clean
WHERE HalfBath LIKE '%\r%';

#checking and changing type of SalePrice
SELECT COUNT(*)
FROM housing_clean
WHERE SalePrice NOT REGEXP '^[0-9]+$';

ALTER TABLE housing_clean
MODIFY COLUMN SalePrice INT;

DESCRIBE housing_clean;

SELECT MIN(SalePrice), MAX(SalePrice), AVG(SalePrice)
FROM housing_clean;

#Filling in missing Property Address
UPDATE housing_clean 
SET PropertyAddress = NULL 
WHERE PropertyAddress = '';

SELECT COUNT(*)
FROM housing_clean 
WHERE PropertyAddress IS NULL; #count was 29 before README

#preview what to fill before changing anything
SELECT * FROM housing_clean;
SELECT a.UniqueID, a.ParcelID, a.PropertyAddress, b.PropertyAddress AS fill_with
FROM housing_clean a 
JOIN housing_clean b
	ON a.ParcelID = b.ParcelID AND a.UniqueID <> b.UniqueID
WHERE a.PropertyAddress IS NULL AND b.PropertyAddress IS NOT NULL;

UPDATE housing_clean a
JOIN housing_clean b
	ON a.ParcelID = b.ParcelID AND a.UniqueID <> b.UniqueID
SET a.PropertyAddress = b.PropertyAddress
WHERE a.PropertyAddress IS NULL AND b.PropertyAddress IS NOT NULL;

SELECT COUNT(*)
FROM housing_clean 
WHERE PropertyAddress IS NULL; #count after is 0 README

#splitting the addresses into separate columns
SELECT * FROM housing_clean;
SELECT PropertyAddress,
	TRIM(SUBSTRING_INDEX(PropertyAddress, ',', 1)) AS street,
    TRIM(SUBSTRING_INDEX(PropertyAddress, ',', -1)) AS city
FROM housing_clean
LIMIT 5;

ALTER TABLE housing_clean
	ADD COLUMN PropertySplitAddress VARCHAR(255),
    ADD COLUMN PropertySplitCity VARCHAR(100),
    ADD COLUMN OwnerSplitAddress VARCHAR(255),
    ADD COLUMN OwnerSplitCity VARCHAR(100),
    ADD COLUMN OwnerSplitState VARCHAR(255);
    
UPDATE housing_clean 
SET PropertySplitAddress = REGEXP_REPLACE(TRIM(SUBSTRING_INDEX(PropertyAddress, ',', 1)), ' +', ' '),
	PropertySplitCity = TRIM(SUBSTRING_INDEX(PropertyAddress, ',', -1));
    
UPDATE housing_clean
SET OwnerAddress = NULL 
WHERE OwnerAddress = '';

UPDATE housing_clean
SET OwnerSplitAddress = REGEXP_REPLACE(TRIM(SUBSTRING_INDEX(OwnerAddress, ',', 1)), ' +', ' '),
	OwnerSplitCity = TRIM(SUBSTRING_INDEX(SUBSTRING_INDEX(OwnerAddress, ',', 2), ',', -1)),
    OwnerSplitState = TRIM(SUBSTRING_INDEX(OwnerAddress, ',', -1))
WHERE OwnerAddress IS NOT NULL;

SELECT PropertySplitAddress, PropertySplitCity, OwnerSplitAddress, OwnerSplitCity, OwnerSplitState
FROM housing_clean
LIMIT 10;

SELECT OwnerSplitState, COUNT(*)
FROM housing_clean
GROUP BY OwnerSplitState;

#Standardising the SoldAsVacant column
SELECT SoldAsVacant, COUNT(*)
FROM housing_clean
GROUP BY SoldAsVacant;

#converting y/n values
UPDATE housing_clean
SET SoldAsVacant = 
CASE
	WHEN SoldAsVacant = 'Y' THEN 'Yes'
    WHEN SoldAsVacant = 'N' THEN 'No'
    ELSE SoldAsVacant
END;

SELECT SoldAsVacant, COUNT(*)
FROM housing_clean
GROUP BY SoldAsVacant;

#removing duplicates/ count duplicates first then write number for README
SELECT COUNT(*)
FROM(
	SELECT ROW_NUMBER() OVER(PARTITION BY ParcelID, PropertyAddress, SalePrice, SaleDate, LegalReference
    ORDER BY UniqueID) AS rn
FROM housing_clean) t
WHERE rn > 1;

#confirming duplicates
SELECT * FROM (
  SELECT *, ROW_NUMBER() OVER (
    PARTITION BY ParcelID, PropertyAddress, SalePrice, SaleDate, LegalReference
    ORDER BY UniqueID) AS rn
  FROM housing_clean) t
WHERE rn > 1
LIMIT 10;

#deleting duplicates
DELETE FROM housing_clean
WHERE UniqueID IN(
	SELECT UniqueID FROM (
		SELECT UniqueID, ROW_NUMBER() OVER(PARTITION BY ParcelID, PropertyAddress, SalePrice, SaleDate, LegalReference
        ORDER BY UniqueID) AS rn
        FROM housing_clean) t
	WHERE rn > 1);
    
SELECT COUNT(*)
FROM housing_clean; # 104 duplicates removed README

#dropping unused columns 
ALTER TABLE housing_clean
	DROP COLUMN PropertyAddress,
    DROP COLUMN OwnerAddress,
    DROP COLUMN TaxDistrict;
    
#fixing other data types for EDA
UPDATE housing_clean 
SET 
	Acreage = NULLIF(TRIM(REPLACE(Acreage, '\r', '')), ''),
    LandValue = NULLIF(TRIM(REPLACE(LandValue, '\r', '')), ''),
    BuildingValue = NULLIF(TRIM(REPLACE(BuildingValue, '\r', '')), ''),
    TotalValue = NULLIF(TRIM(REPLACE(TotalValue, '\r', '')), ''),
    YearBuilt = NULLIF(TRIM(REPLACE(YearBuilt, '\r', '')), ''),
    Bedrooms = NULLIF(TRIM(REPLACE(Bedrooms, '\r', '')), ''),
    FullBath = NULLIF(TRIM(REPLACE(FullBath, '\r', '')), ''),
    HalfBath = NULLIF(TRIM(REPLACE(HalfBath, '\r', '')), '');
    
#checking for non-numeric leftovers 
SELECT COUNT(*) 
FROM housing_clean
WHERE (Acreage IS NOT NULL AND Acreage NOT REGEXP '^[0-9]+(\\.[0-9]+)?$') 
	OR (LandValue IS NOT NULL AND LandValue NOT REGEXP '^[0-9]+$')
    OR (BuildingValue IS NOT NULL AND BuildingValue NOT REGEXP '^[0-9]+$')
    OR (TotalValue IS NOT NULL AND TotalValue NOT REGEXP '^[0-9]+$')
    OR (YearBuilt IS NOT NULL AND YearBuilt NOT REGEXP '^[0-9]+$')
    OR (Bedrooms IS NOT NULL AND Bedrooms NOT REGEXP '^[0-9]+$')
    OR (FullBath IS NOT NULL AND FullBath NOT REGEXP '^[0-9]+$')
    OR (HalfBath IS NOT NULL AND HalfBath NOT REGEXP '^[0-9]+$'); #0 returned
    
#converting the datatypes
ALTER TABLE housing_clean
	MODIFY COLUMN Acreage DECIMAL(10, 3),
    MODIFY COLUMN LandValue INT,
    MODIFY COLUMN BuildingValue INT,
    MODIFY COLUMN TotalValue INT,
    MODIFY COLUMN YearBuilt INT,
    MODIFY COLUMN Bedrooms INT,
    MODIFY COLUMN FullBath INT,
    MODIFY COLUMN HalfBath INT;
    
#validating the data
SELECT COUNT(*) AS raw_rows
FROM housing_raw;

SELECT COUNT(*) AS clean_rows
FROM housing_clean;

SELECT MIN(SaleDate), MAX(SaleDate), MIN(SalePrice), MAX(SalePrice) 
FROM housing_clean;

SELECT MIN(YearBuilt), MAX(YearBuilt)
FROM housing_clean;

#data quality findings README
SELECT COUNT(SalePrice)
FROM housing_clean
WHERE SalePrice = 0;

SELECT COUNT(YearBuilt)
FROM housing_clean
WHERE YearBuilt = 0;

DESCRIBE housing_clean;

#new version of cleaning missing addresses for README 
SELECT r.UniqueID, r.ParcelID,
       IF(r.PropertyAddress IS NULL OR r.PropertyAddress = '', '(blank)', r.PropertyAddress) AS address_before,
       CONCAT(c.PropertySplitAddress, ', ', c.PropertySplitCity) AS address_after
FROM housing_raw r
JOIN housing_clean c ON r.UniqueID = c.UniqueID
WHERE r.PropertyAddress IS NULL OR r.PropertyAddress = ''
LIMIT 10;

#new version of SoldAsVacant for README
SELECT 'before (raw)' AS stage, SoldAsVacant, COUNT(*) AS sales
FROM housing_raw
GROUP BY SoldAsVacant
UNION ALL
SELECT 'after (clean)', SoldAsVacant, COUNT(*)
FROM housing_clean
GROUP BY SoldAsVacant;
    
    
	
    













