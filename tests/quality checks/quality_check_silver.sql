/*
===========================================================================
Quality Checks: Silver Layer
===========================================================================
Purpose:
    Checks the silver tables for duplicates, nulls, unwanted spaces,
    invalid dates and inconsistent values.
    Unless a check says otherwise: no results = pass.
===========================================================================
*/

---------------------------------------------------------------------------
-- silver.crm_cust_info
---------------------------------------------------------------------------

-- Duplicate or NULL customer ids
-- Expectation: no results
SELECT cst_id, COUNT(*) AS duplicates
FROM silver.crm_cust_info
GROUP BY cst_id
HAVING COUNT(*) > 1 OR cst_id IS NULL;

-- Unwanted spaces in names and key
-- Expectation: no results
SELECT cst_firstname, cst_lastname, cst_key
FROM silver.crm_cust_info
WHERE cst_firstname != TRIM(cst_firstname)
   OR cst_lastname != TRIM(cst_lastname)
   OR cst_key != TRIM(cst_key);

-- Standardised values
-- Expectation: only Single / Married / n/a and Female / Male / n/a
SELECT DISTINCT cst_marital_status FROM silver.crm_cust_info;
SELECT DISTINCT cst_gndr FROM silver.crm_cust_info;


---------------------------------------------------------------------------
-- silver.crm_prd_info
---------------------------------------------------------------------------

-- Duplicate or NULL product ids
-- Expectation: no results
SELECT prd_id, COUNT(*) AS duplicates
FROM silver.crm_prd_info
GROUP BY prd_id
HAVING COUNT(*) > 1 OR prd_id IS NULL;

-- Unwanted spaces in product name
-- Expectation: no results
SELECT prd_nm
FROM silver.crm_prd_info
WHERE prd_nm != TRIM(prd_nm);

-- NULL or negative cost
-- Expectation: no results
SELECT prd_id, prd_cost
FROM silver.crm_prd_info
WHERE prd_cost < 0 OR prd_cost IS NULL;

-- Standardised product line
-- Expectation: only Mountain / Road / Other Sales / Touring / n/a
SELECT DISTINCT prd_line FROM silver.crm_prd_info;

-- End date earlier than start date
-- Expectation: no results
SELECT prd_id, prd_key, prd_start_dt, prd_end_dt
FROM silver.crm_prd_info
WHERE prd_end_dt < prd_start_dt;


---------------------------------------------------------------------------
-- silver.crm_sales_details
---------------------------------------------------------------------------

-- Order date after ship date or due date
-- Expectation: no results
SELECT sls_ord_num, sls_order_dt, sls_ship_dt, sls_due_dt
FROM silver.crm_sales_details
WHERE sls_order_dt > sls_ship_dt
   OR sls_order_dt > sls_due_dt;

-- Business rule: sales = quantity * price, and none can be NULL, zero or negative
-- Expectation: no results
SELECT DISTINCT sls_sales, sls_quantity, sls_price
FROM silver.crm_sales_details
WHERE sls_sales != sls_quantity * sls_price
   OR sls_sales IS NULL OR sls_quantity IS NULL OR sls_price IS NULL
   OR sls_sales <= 0 OR sls_quantity <= 0 OR sls_price <= 0
ORDER BY sls_sales, sls_quantity, sls_price;

-- Sales rows with no matching product or customer
-- Expectation: no results
SELECT sls_ord_num, sls_prd_key, sls_cust_id
FROM silver.crm_sales_details
WHERE sls_prd_key NOT IN (SELECT prd_key FROM silver.crm_prd_info)
   OR sls_cust_id NOT IN (SELECT cst_id FROM silver.crm_cust_info);


---------------------------------------------------------------------------
-- silver.erp_CUST_AZ12
---------------------------------------------------------------------------

-- Birthdates that are too old or in the future
-- Expectation: no results
SELECT DISTINCT bdate
FROM silver.erp_CUST_AZ12
WHERE bdate < '1924-01-01' OR bdate > GETDATE();

-- Standardised gender
-- Expectation: only Female / Male / n/a
SELECT DISTINCT gen FROM silver.erp_CUST_AZ12;

-- Ids that don't match a customer in crm_cust_info
-- Expectation: no results
SELECT cid
FROM silver.erp_CUST_AZ12
WHERE cid NOT IN (SELECT cst_key FROM silver.crm_cust_info);


---------------------------------------------------------------------------
-- silver.erp_LOC_A101
---------------------------------------------------------------------------

-- Standardised countries (no DE, US, USA, blanks or odd spellings)
-- Expectation: clean list of full country names plus n/a
SELECT DISTINCT cntry FROM silver.erp_LOC_A101 ORDER BY cntry;

-- Hidden carriage return characters left over
-- Expectation: no results
SELECT cid, cntry
FROM silver.erp_LOC_A101
WHERE cntry LIKE '%' + CHAR(13) + '%'
   OR cid LIKE '%' + CHAR(13) + '%';

-- Ids that don't match a customer in crm_cust_info
-- Expectation: no results
SELECT cid
FROM silver.erp_LOC_A101
WHERE cid NOT IN (SELECT cst_key FROM silver.crm_cust_info);


---------------------------------------------------------------------------
-- silver.erp_PX_CAT_G1V2
---------------------------------------------------------------------------

-- Unwanted spaces or hidden characters
-- Expectation: no results
SELECT *
FROM silver.erp_PX_CAT_G1V2
WHERE cat != TRIM(cat)
   OR subcat != TRIM(subcat)
   OR maintenance != TRIM(maintenance)
   OR maintenance LIKE '%' + CHAR(13) + '%';

-- Standardised values
-- Expectation: a clean, consistent list
SELECT DISTINCT cat FROM silver.erp_PX_CAT_G1V2;
SELECT DISTINCT maintenance FROM silver.erp_PX_CAT_G1V2;

-- Product categories that don't match a category id in crm_prd_info
-- Expectation: no results
SELECT cat_id
FROM silver.crm_prd_info
WHERE cat_id NOT IN (SELECT id FROM silver.erp_PX_CAT_G1V2);
