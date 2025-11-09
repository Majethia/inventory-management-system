-- ============================================================================
-- CSC540 Project: Required Queries
-- Inventory Management for Prepared/Frozen Meals Manufacturer
-- ============================================================================

-- ============================================================================
-- QUERY 1: List the ingredients and the lot number of the last batch of 
--          product type Steak Dinner (100) made by manufacturer MFG001
-- ============================================================================

-- Purpose: Show traceability - what ingredients went into the most recent batch
-- Expected output: ingredient names and their lot numbers

SELECT 
    i.name AS ingredient_name,
    ib.lot_number AS ingredient_lot_number,
    pbc.quantity_consumed_oz,
    ib.supplier_id,
    s.name AS supplier_name,
    pb.production_date
FROM ProductBatches pb
JOIN ProductBatchConsumption pbc ON pb.batch_id = pbc.product_batch_id
JOIN IngredientBatches ib ON pbc.ingredient_batch_id = ib.batch_id
JOIN Ingredients i ON ib.ingredient_id = i.ingredient_id
JOIN Suppliers s ON ib.supplier_id = s.supplier_id
WHERE pb.product_id = 100 
  AND pb.manufacturer_id = 'MFG001'
  AND pb.production_date = (
      SELECT MAX(production_date)
      FROM ProductBatches
      WHERE product_id = 100 AND manufacturer_id = 'MFG001'
  )
ORDER BY i.name;

-- Alternative version if there are multiple batches on the same date
-- (selects the batch with highest batch_id)

SELECT 
    i.name AS ingredient_name,
    ib.lot_number AS ingredient_lot_number,
    pbc.quantity_consumed_oz,
    pb.lot_number AS product_lot_number,
    pb.production_date
FROM ProductBatches pb
JOIN ProductBatchConsumption pbc ON pb.batch_id = pbc.product_batch_id
JOIN IngredientBatches ib ON pbc.ingredient_batch_id = ib.batch_id
JOIN Ingredients i ON ib.ingredient_id = i.ingredient_id
WHERE pb.product_id = 100 
  AND pb.manufacturer_id = 'MFG001'
  AND pb.batch_id = (
      SELECT batch_id
      FROM ProductBatches
      WHERE product_id = 100 AND manufacturer_id = 'MFG001'
      ORDER BY production_date DESC, batch_id DESC
      LIMIT 1
  )
ORDER BY i.name;

-- ============================================================================
-- QUERY 2: For manufacturer MFG002, list all the suppliers that they have 
--          purchased from and the total amount of money they have spent 
--          with that supplier
-- ============================================================================

-- Purpose: Financial analysis - supplier spending breakdown
-- Expected output: supplier name, total amount spent

SELECT 
    s.supplier_id,
    s.name AS supplier_name,
    COUNT(DISTINCT ib.batch_id) AS num_batches_purchased,
    SUM(pbc.quantity_consumed_oz) AS total_oz_consumed,
    SUM(pbc.quantity_consumed_oz * ib.cost_per_oz) AS total_amount_spent,
    COUNT(DISTINCT pb.batch_id) AS num_product_batches,
    MIN(pb.production_date) AS first_purchase_date,
    MAX(pb.production_date) AS last_purchase_date
FROM ProductBatches pb
JOIN ProductBatchConsumption pbc ON pb.batch_id = pbc.product_batch_id
JOIN IngredientBatches ib ON pbc.ingredient_batch_id = ib.batch_id
JOIN Suppliers s ON ib.supplier_id = s.supplier_id
WHERE pb.manufacturer_id = 'MFG002'
GROUP BY s.supplier_id, s.name
ORDER BY total_amount_spent DESC;

-- Simplified version (just supplier and total spent)

SELECT 
    s.name AS supplier_name,
    ROUND(SUM(pbc.quantity_consumed_oz * ib.cost_per_oz), 2) AS total_spent
FROM ProductBatches pb
JOIN ProductBatchConsumption pbc ON pb.batch_id = pbc.product_batch_id
JOIN IngredientBatches ib ON pbc.ingredient_batch_id = ib.batch_id
JOIN Suppliers s ON ib.supplier_id = s.supplier_id
WHERE pb.manufacturer_id = 'MFG002'
GROUP BY s.supplier_id, s.name
ORDER BY total_spent DESC;

-- ============================================================================
-- QUERY 3: For product with lot number 100-MFG001-B0901, find the unit cost 
--          for that product
-- ============================================================================

-- Purpose: Cost lookup for a specific batch
-- Expected output: unit cost

-- Simple version
SELECT 
    lot_number,
    unit_cost,
    total_cost,
    produced_units,
    production_date
FROM ProductBatches
WHERE lot_number = '100-MFG001-B0901';

-- Detailed version with breakdown
SELECT 
    pb.lot_number AS product_lot_number,
    pb.unit_cost,
    pb.total_cost,
    pb.produced_units,
    pb.production_date,
    p.name AS product_name,
    m.name AS manufacturer_name,
    COUNT(DISTINCT pbc.ingredient_batch_id) AS num_ingredients_used,
    SUM(pbc.quantity_consumed_oz) AS total_ingredient_oz
FROM ProductBatches pb
JOIN Products p ON pb.product_id = p.product_id
JOIN Manufacturers m ON pb.manufacturer_id = m.manufacturer_id
LEFT JOIN ProductBatchConsumption pbc ON pb.batch_id = pbc.product_batch_id
WHERE pb.lot_number = '100-MFG001-B0901'
GROUP BY pb.batch_id, pb.lot_number, pb.unit_cost, pb.total_cost, 
         pb.produced_units, pb.production_date, p.name, m.name;

-- ============================================================================
-- QUERY 4: Based on the ingredients currently in product lot number 
--          100-MFG001-B0901, what are all ingredients that cannot be 
--          included (i.e. that are in conflict with the current ingredient list)
-- ============================================================================

-- Purpose: Health risk - find incompatible ingredients
-- Expected output: list of conflicting ingredient names

WITH ProductIngredients AS (
    -- Get all ingredients used in this product batch
    SELECT DISTINCT ib.ingredient_id, i.name AS ingredient_name
    FROM ProductBatches pb
    JOIN ProductBatchConsumption pbc ON pb.batch_id = pbc.product_batch_id
    JOIN IngredientBatches ib ON pbc.ingredient_batch_id = ib.batch_id
    JOIN Ingredients i ON ib.ingredient_id = i.ingredient_id
    WHERE pb.lot_number = '100-MFG001-B0901'
)
SELECT DISTINCT
    i.ingredient_id,
    i.name AS conflicting_ingredient_name,
    pi.ingredient_name AS conflicts_with,
    dnc.reason
FROM ProductIngredients pi
JOIN DoNotCombine dnc ON (
    dnc.ingredient_a_id = pi.ingredient_id 
    OR dnc.ingredient_b_id = pi.ingredient_id
)
JOIN Ingredients i ON (
    CASE 
        WHEN dnc.ingredient_a_id = pi.ingredient_id THEN dnc.ingredient_b_id
        ELSE dnc.ingredient_a_id
    END = i.ingredient_id
)
WHERE i.ingredient_id NOT IN (SELECT ingredient_id FROM ProductIngredients)
ORDER BY i.name, pi.ingredient_name;

-- Simplified version (just ingredient names that conflict)
WITH ProductIngredients AS (
    SELECT DISTINCT ib.ingredient_id
    FROM ProductBatches pb
    JOIN ProductBatchConsumption pbc ON pb.batch_id = pbc.product_batch_id
    JOIN IngredientBatches ib ON pbc.ingredient_batch_id = ib.batch_id
    WHERE pb.lot_number = '100-MFG001-B0901'
)
SELECT DISTINCT i.name AS ingredient_cannot_be_included
FROM DoNotCombine dnc
JOIN Ingredients i ON (
    (dnc.ingredient_a_id = i.ingredient_id AND dnc.ingredient_b_id IN (SELECT ingredient_id FROM ProductIngredients))
    OR
    (dnc.ingredient_b_id = i.ingredient_id AND dnc.ingredient_a_id IN (SELECT ingredient_id FROM ProductIngredients))
)
WHERE i.ingredient_id NOT IN (SELECT ingredient_id FROM ProductIngredients)
ORDER BY i.name;

-- ============================================================================
-- QUERY 5: Which manufacturers have supplier James Miller (21) NOT supplied to?
-- ============================================================================

-- Purpose: Identify business opportunities - manufacturers not yet served
-- Expected output: list of manufacturer names

-- Version 1: Using NOT IN
SELECT 
    m.manufacturer_id,
    m.name AS manufacturer_name,
    m.facility_address
FROM Manufacturers m
WHERE m.manufacturer_id NOT IN (
    SELECT DISTINCT pb.manufacturer_id
    FROM ProductBatches pb
    JOIN ProductBatchConsumption pbc ON pb.batch_id = pbc.product_batch_id
    JOIN IngredientBatches ib ON pbc.ingredient_batch_id = ib.batch_id
    WHERE ib.supplier_id = 21
)
ORDER BY m.name;

-- Version 2: Using LEFT JOIN with NULL check
SELECT 
    m.manufacturer_id,
    m.name AS manufacturer_name
FROM Manufacturers m
LEFT JOIN ProductBatches pb ON m.manufacturer_id = pb.manufacturer_id
LEFT JOIN ProductBatchConsumption pbc ON pb.batch_id = pbc.product_batch_id
LEFT JOIN IngredientBatches ib ON pbc.ingredient_batch_id = ib.batch_id AND ib.supplier_id = 21
WHERE ib.batch_id IS NULL
GROUP BY m.manufacturer_id, m.name
ORDER BY m.name;

-- Version 3: Using NOT EXISTS (most efficient)
SELECT 
    m.manufacturer_id,
    m.name AS manufacturer_name,
    COUNT(DISTINCT p.product_id) AS num_products
FROM Manufacturers m
LEFT JOIN Products p ON m.manufacturer_id = p.manufacturer_id
WHERE NOT EXISTS (
    SELECT 1
    FROM ProductBatches pb
    JOIN ProductBatchConsumption pbc ON pb.batch_id = pbc.product_batch_id
    JOIN IngredientBatches ib ON pbc.ingredient_batch_id = ib.batch_id
    WHERE pb.manufacturer_id = m.manufacturer_id
      AND ib.supplier_id = 21
)
GROUP BY m.manufacturer_id, m.name
ORDER BY m.name;

-- ============================================================================
-- BONUS QUERIES (Useful for Testing and Demonstration)
-- ============================================================================

-- BONUS 1: Show full traceability for a product batch
-- Shows complete chain from suppliers -> ingredients -> product

SELECT 
    pb.lot_number AS product_lot,
    p.name AS product_name,
    pb.production_date,
    i.name AS ingredient_name,
    ib.lot_number AS ingredient_lot,
    s.name AS supplier_name,
    pbc.quantity_consumed_oz,
    ib.cost_per_oz,
    ROUND(pbc.quantity_consumed_oz * ib.cost_per_oz, 2) AS ingredient_cost,
    ib.expiration_date
FROM ProductBatches pb
JOIN Products p ON pb.product_id = p.product_id
JOIN ProductBatchConsumption pbc ON pb.batch_id = pbc.product_batch_id
JOIN IngredientBatches ib ON pbc.ingredient_batch_id = ib.batch_id
JOIN Ingredients i ON ib.ingredient_id = i.ingredient_id
JOIN Suppliers s ON ib.supplier_id = s.supplier_id
WHERE pb.lot_number = '100-MFG001-B0901'
ORDER BY ingredient_cost DESC;

-- BONUS 2: Find all products that could use a specific ingredient

SELECT DISTINCT
    p.product_id,
    p.name AS product_name,
    m.name AS manufacturer_name,
    c.name AS category_name,
    rpi.quantity_oz AS qty_per_unit
FROM Products p
JOIN Manufacturers m ON p.manufacturer_id = m.manufacturer_id
JOIN Categories c ON p.category_id = c.category_id
JOIN RecipePlans rp ON p.product_id = rp.product_id AND rp.is_active = TRUE
JOIN RecipePlanIngredients rpi ON rp.plan_id = rpi.plan_id
WHERE rpi.ingredient_id = (SELECT ingredient_id FROM Ingredients WHERE name = 'Beef Steak' LIMIT 1)
ORDER BY p.name;

-- BONUS 3: Cost analysis - most expensive batches

SELECT 
    pb.lot_number,
    p.name AS product_name,
    m.name AS manufacturer_name,
    pb.produced_units,
    pb.total_cost,
    pb.unit_cost,
    pb.production_date
FROM ProductBatches pb
JOIN Products p ON pb.product_id = p.product_id
JOIN Manufacturers m ON pb.manufacturer_id = m.manufacturer_id
ORDER BY pb.total_cost DESC
LIMIT 10;

-- BONUS 4: Supplier comparison for an ingredient

SELECT 
    i.name AS ingredient_name,
    s.name AS supplier_name,
    COUNT(ib.batch_id) AS batches_supplied,
    AVG(ib.cost_per_oz) AS avg_cost_per_oz,
    MIN(ib.cost_per_oz) AS min_cost_per_oz,
    MAX(ib.cost_per_oz) AS max_cost_per_oz,
    SUM(ib.initial_quantity_oz) AS total_oz_supplied
FROM Ingredients i
JOIN IngredientBatches ib ON i.ingredient_id = ib.ingredient_id
JOIN Suppliers s ON ib.supplier_id = s.supplier_id
WHERE i.name = 'Seasoning Blend'
GROUP BY i.ingredient_id, i.name, s.supplier_id, s.name
ORDER BY avg_cost_per_oz;

-- ============================================================================
-- QUERY SUMMARY
-- ============================================================================

-- Required Queries:
-- 1. Ingredients in last batch of Steak Dinner (100) by MFG001
-- 2. Suppliers and spending for MFG002
-- 3. Unit cost for product lot 100-MFG001-B0901
-- 4. Ingredients that conflict with those in lot 100-MFG001-B0901
-- 5. Manufacturers NOT supplied by James Miller (21)

-- Bonus Queries:
-- - Full traceability for a product batch
-- - Products using a specific ingredient
-- - Most expensive batches
-- - Supplier comparison for ingredients

SELECT 'Queries ready for execution!' AS status;



