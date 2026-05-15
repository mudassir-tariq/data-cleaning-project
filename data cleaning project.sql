/*
========================================================
            DATA CLEANING PROJECT - MYSQL
                 Layoffs Dataset
========================================================

Objective:
Clean and prepare raw layoffs data for analysis by:
1. Removing duplicates
2. Standardizing inconsistent values
3. Handling null/blank values
4. Formatting columns properly
5. Removing unnecessary columns

========================================================
*/


/* =====================================================
   STEP 1: VIEW ORIGINAL DATA
===================================================== */

SELECT *
FROM layoffs;


/* =====================================================
   STEP 2: CREATE STAGING TABLE
   - Keeping raw data safe
   - Performing cleaning on duplicate table
===================================================== */

CREATE TABLE layoff_staging LIKE layoffs;

SELECT *
FROM layoff_staging;

INSERT INTO layoff_staging
SELECT *
FROM layoffs;


/* =====================================================
   STEP 3: IDENTIFY DUPLICATES
   - Using ROW_NUMBER()
   - Duplicate rows will have row_num > 1
===================================================== */

SELECT *,
       ROW_NUMBER() OVER (
           PARTITION BY company, industry, total_laid_off,
                        percentage_laid_off, `date`
       ) AS row_num
FROM layoff_staging;


/* =====================================================
   STEP 4: CHECK DUPLICATE RECORDS
===================================================== */

WITH duplicate_cte AS
(
    SELECT *,
           ROW_NUMBER() OVER (
               PARTITION BY company, location, industry,
                            total_laid_off, percentage_laid_off,
                            `date`, stage, country,
                            funds_raised_millions
           ) AS row_num
    FROM layoff_staging
)

SELECT *
FROM duplicate_cte
WHERE row_num > 1;


/* =====================================================
   Example: Checking Specific Company Records
===================================================== */

SELECT *
FROM layoff_staging
WHERE company = 'Casper';


/* =====================================================
   STEP 5: CREATE NEW STAGING TABLE
   - Adding row_num column for duplicate removal
===================================================== */

CREATE TABLE layoff_staging2 (
    company TEXT,
    location TEXT,
    industry TEXT,
    total_laid_off INT DEFAULT NULL,
    percentage_laid_off TEXT,
    `date` TEXT,
    stage TEXT,
    country TEXT,
    funds_raised_millions INT DEFAULT NULL,
    row_num INT
);


/* =====================================================
   INSERT DATA + GENERATE ROW NUMBERS
===================================================== */

INSERT INTO layoff_staging2

SELECT *,
       ROW_NUMBER() OVER (
           PARTITION BY company, location, industry,
                        total_laid_off, percentage_laid_off,
                        `date`, stage, country,
                        funds_raised_millions
       ) AS row_num
FROM layoff_staging;


/* =====================================================
   VIEW DUPLICATES
===================================================== */

SELECT *
FROM layoff_staging2
WHERE row_num > 1;


/* =====================================================
   STEP 6: REMOVE DUPLICATES
===================================================== */

DELETE
FROM layoff_staging2
WHERE row_num > 1;


/* =====================================================
   CLEANED DATA PREVIEW
===================================================== */

SELECT *
FROM layoff_staging2;


/* =====================================================
   STEP 7: STANDARDIZE DATA
   Fixing formatting inconsistencies
===================================================== */


/* -----------------------------------------------------
   Remove Extra Spaces from Company Names
----------------------------------------------------- */

SELECT company,
       TRIM(company)
FROM layoff_staging2;

UPDATE layoff_staging2
SET company = TRIM(company);


/* -----------------------------------------------------
   Check Unique Industries
----------------------------------------------------- */

SELECT DISTINCT industry
FROM layoff_staging2
ORDER BY industry;


/* -----------------------------------------------------
   Standardize Crypto Industry Labels
----------------------------------------------------- */

SELECT *
FROM layoff_staging2
WHERE industry LIKE 'Crypto%';

UPDATE layoff_staging2
SET industry = 'Crypto'
WHERE industry LIKE 'Crypto%';


/* -----------------------------------------------------
   Check Country Names
----------------------------------------------------- */

SELECT DISTINCT country
FROM layoff_staging2
ORDER BY country;


/* -----------------------------------------------------
   Remove Trailing Periods from Country Names
----------------------------------------------------- */

SELECT DISTINCT country,
       TRIM(TRAILING '.' FROM country)
FROM layoff_staging2
ORDER BY country;

UPDATE layoff_staging2
SET country = TRIM(TRAILING '.' FROM country)
WHERE country LIKE 'United States%';


/* =====================================================
   STEP 8: FORMAT DATE COLUMN
===================================================== */

SELECT `date`,
       STR_TO_DATE(`date`, '%m/%d/%Y')
FROM layoff_staging2;

UPDATE layoff_staging2
SET `date` = STR_TO_DATE(`date`, '%m/%d/%Y');


/* -----------------------------------------------------
   Change Date Column Data Type
----------------------------------------------------- */

ALTER TABLE layoff_staging2
MODIFY COLUMN `date` DATE;


/* =====================================================
   STEP 9: HANDLE NULL / BLANK VALUES
===================================================== */


/* -----------------------------------------------------
   Convert Blank Industry Values to NULL
----------------------------------------------------- */

UPDATE layoff_staging2
SET industry = NULL
WHERE industry = '';


/* -----------------------------------------------------
   Fill Missing Industries Using Matching Company Names
----------------------------------------------------- */

SELECT t1.company,
       t1.industry,
       t2.industry
FROM layoff_staging2 t1

JOIN layoff_staging2 t2
     ON t1.company = t2.company

WHERE (t1.industry IS NULL OR t1.industry = '')
AND t2.industry IS NOT NULL;


/* -----------------------------------------------------
   Update Missing Industry Values
----------------------------------------------------- */

UPDATE layoff_staging2 t1

JOIN layoff_staging2 t2
     ON t1.company = t2.company

SET t1.industry = t2.industry

WHERE t1.industry IS NULL
AND t2.industry IS NOT NULL;


/* -----------------------------------------------------
   Example Check
----------------------------------------------------- */

SELECT *
FROM layoff_staging2
WHERE company = 'Airbnb';


/* -----------------------------------------------------
   Remaining NULL Industries
----------------------------------------------------- */

SELECT *
FROM layoff_staging2
WHERE industry IS NULL;


/* =====================================================
   STEP 10: REMOVE USELESS ROWS
   - Rows with no layoff information
===================================================== */

DELETE
FROM layoff_staging2
WHERE total_laid_off IS NULL
AND percentage_laid_off IS NULL;


/* =====================================================
   STEP 11: REMOVE HELPER COLUMN
===================================================== */

ALTER TABLE layoff_staging2
DROP COLUMN row_num;


/* =====================================================
   FINAL CLEANED DATA
===================================================== */

SELECT *
FROM layoff_staging2;