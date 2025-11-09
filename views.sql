-- ============================================================================
-- CSC540 Project: Views
-- Inventory Management for Prepared/Frozen Meals Manufacturer
-- ============================================================================

-- ============================================================================
-- VIEW 1: Active Supplier Formulations
-- Shows currently active formulations with pricing information
-- ============================================================================

DROP VIEW IF EXISTS v_active_formulations;

CREATE VIEW v_active_formulations AS
SELECT 
    f.formulation_id,
    s.supplier_id,
    s.name AS supplier_name,
    i.ingredient_id,
    i.name AS ingredient_name,
    i.type AS ingredient_type,
    f.pack_size_oz,
    f.price_per_pack,
    ROUND(f.price_per_pack / f.pack_size_oz, 4) AS price_per_oz,
    f.effective_from,
    f.effective_to,
    f.is_active
FROM Formulations f
JOIN Suppliers s ON f.supplier_id = s.supplier_id
JOIN Ingredients i ON f.ingredient_id = i.ingredient_id
WHERE f.is_active = TRUE
   OR (CURDATE() BETWEEN f.effective_from AND COALESCE(f.effective_to, '9999-12-31'));

-- ============================================================================
-- VIEW 2: Ingredient Inventory On-Hand
-- Shows current inventory status for all ingredient batches
-- ============================================================================

DROP VIEW IF EXISTS v_inventory_on_hand;

CREATE VIEW v_inventory_on_hand AS
SELECT 
    ib.batch_id,
    ib.lot_number,
    i.ingredient_id,
    i.name AS ingredient_name,
    i.type AS ingredient_type,
    s.supplier_id,
    s.name AS supplier_name,
    ib.quantity_oz AS on_hand_oz,
    ib.initial_quantity_oz,
    ROUND((ib.quantity_oz / ib.initial_quantity_oz) * 100, 2) AS remaining_percent,
    ib.cost_per_oz,
    ib.expiration_date,
    ib.intake_date,
    DATEDIFF(ib.expiration_date, CURDATE()) AS days_until_expiration,
    CASE 
        WHEN ib.expiration_date < CURDATE() THEN 'EXPIRED'
        WHEN DATEDIFF(ib.expiration_date, CURDATE()) <= 10 THEN 'CRITICAL'
        WHEN DATEDIFF(ib.expiration_date, CURDATE()) <= 30 THEN 'WARNING'
        ELSE 'GOOD'
    END AS expiration_status
FROM IngredientBatches ib
JOIN Ingredients i ON ib.ingredient_id = i.ingredient_id
JOIN Suppliers s ON ib.supplier_id = s.supplier_id
WHERE ib.quantity_oz > 0
ORDER BY ib.expiration_date ASC, i.name ASC;

-- ============================================================================
-- VIEW 3: Nearly Out of Stock Items
-- Shows ingredients with low inventory relative to recipe requirements
-- ============================================================================

DROP VIEW IF EXISTS v_nearly_out_of_stock;

CREATE VIEW v_nearly_out_of_stock AS
SELECT 
    i.ingredient_id,
    i.name AS ingredient_name,
    i.type AS ingredient_type,
    COALESCE(SUM(ib.quantity_oz), 0) AS total_on_hand_oz,
    MIN(p.standard_batch_size) AS min_standard_batch_size,
    COUNT(DISTINCT ib.batch_id) AS num_batches,
    COUNT(DISTINCT p.product_id) AS num_products_using
FROM Ingredients i
LEFT JOIN IngredientBatches ib ON i.ingredient_id = ib.ingredient_id 
    AND ib.quantity_oz > 0
LEFT JOIN RecipePlanIngredients rpi ON i.ingredient_id = rpi.ingredient_id
LEFT JOIN RecipePlans rp ON rpi.plan_id = rp.plan_id AND rp.is_active = TRUE
LEFT JOIN Products p ON rp.product_id = p.product_id
GROUP BY i.ingredient_id, i.name, i.type
HAVING total_on_hand_oz < COALESCE(MIN(p.standard_batch_size * rpi.quantity_oz), 999999)
    OR total_on_hand_oz = 0
ORDER BY total_on_hand_oz ASC, ingredient_name ASC;

-- ============================================================================
-- VIEW 4: Almost Expired Ingredient Lots
-- Shows ingredient batches expiring within 10 days
-- ============================================================================

DROP VIEW IF EXISTS v_almost_expired_lots;

CREATE VIEW v_almost_expired_lots AS
SELECT 
    ib.batch_id,
    ib.lot_number,
    i.ingredient_id,
    i.name AS ingredient_name,
    s.supplier_id,
    s.name AS supplier_name,
    ib.quantity_oz AS on_hand_oz,
    ib.cost_per_oz,
    ROUND(ib.quantity_oz * ib.cost_per_oz, 2) AS value_at_risk,
    ib.expiration_date,
    DATEDIFF(ib.expiration_date, CURDATE()) AS days_until_expiration
FROM IngredientBatches ib
JOIN Ingredients i ON ib.ingredient_id = i.ingredient_id
JOIN Suppliers s ON ib.supplier_id = s.supplier_id
WHERE ib.expiration_date <= DATE_ADD(CURDATE(), INTERVAL 10 DAY)
  AND ib.expiration_date >= CURDATE()
  AND ib.quantity_oz > 0
ORDER BY ib.expiration_date ASC, ib.quantity_oz DESC;

-- ============================================================================
-- VIEW 5: Product Batch Summary
-- Comprehensive view of all product batches with cost details
-- ============================================================================

DROP VIEW IF EXISTS v_product_batch_summary;

CREATE VIEW v_product_batch_summary AS
SELECT 
    pb.batch_id,
    pb.lot_number,
    pb.production_date,
    p.product_id,
    p.name AS product_name,
    c.name AS category_name,
    m.manufacturer_id,
    m.name AS manufacturer_name,
    pb.produced_units,
    pb.total_cost,
    pb.unit_cost,
    pb.expiration_date,
    DATEDIFF(pb.expiration_date, CURDATE()) AS days_until_expiration,
    rp.version_number AS recipe_version,
    COUNT(DISTINCT pbc.ingredient_batch_id) AS num_ingredient_lots_used,
    SUM(pbc.quantity_consumed_oz) AS total_ingredients_oz
FROM ProductBatches pb
JOIN Products p ON pb.product_id = p.product_id
JOIN Categories c ON p.category_id = c.category_id
JOIN Manufacturers m ON pb.manufacturer_id = m.manufacturer_id
JOIN RecipePlans rp ON pb.plan_id = rp.plan_id
LEFT JOIN ProductBatchConsumption pbc ON pb.batch_id = pbc.product_batch_id
GROUP BY pb.batch_id, pb.lot_number, pb.production_date, p.product_id, p.name, 
         c.name, m.manufacturer_id, m.name, pb.produced_units, pb.total_cost, 
         pb.unit_cost, pb.expiration_date, rp.version_number
ORDER BY pb.production_date DESC;

-- ============================================================================
-- VIEW 6: Health Risk Violations (Last 30 Days)
-- Shows product batches with do-not-combine conflicts
-- ============================================================================

DROP VIEW IF EXISTS v_health_risk_violations;

CREATE VIEW v_health_risk_violations AS
SELECT DISTINCT
    pb.batch_id,
    pb.lot_number AS product_lot_number,
    pb.production_date,
    p.name AS product_name,
    m.name AS manufacturer_name,
    i1.name AS ingredient_1,
    i2.name AS ingredient_2,
    dnc.reason AS conflict_reason
FROM ProductBatches pb
JOIN Products p ON pb.product_id = p.product_id
JOIN Manufacturers m ON pb.manufacturer_id = m.manufacturer_id
JOIN ProductBatchConsumption pbc1 ON pb.batch_id = pbc1.product_batch_id
JOIN ProductBatchConsumption pbc2 ON pb.batch_id = pbc2.product_batch_id
JOIN IngredientBatches ib1 ON pbc1.ingredient_batch_id = ib1.batch_id
JOIN IngredientBatches ib2 ON pbc2.ingredient_batch_id = ib2.batch_id
JOIN Ingredients i1 ON ib1.ingredient_id = i1.ingredient_id
JOIN Ingredients i2 ON ib2.ingredient_id = i2.ingredient_id
JOIN DoNotCombine dnc ON (
    (dnc.ingredient_a_id = i1.ingredient_id AND dnc.ingredient_b_id = i2.ingredient_id)
    OR
    (dnc.ingredient_b_id = i1.ingredient_id AND dnc.ingredient_a_id = i2.ingredient_id)
)
WHERE pb.production_date >= DATE_SUB(CURDATE(), INTERVAL 30 DAY)
  AND i1.ingredient_id < i2.ingredient_id  -- Avoid duplicate pairs
ORDER BY pb.production_date DESC, pb.lot_number;

-- ============================================================================
-- VIEW 7: Flattened Product BOM (for Labeling)
-- Shows all atomic ingredients for each product with total contribution
-- ============================================================================

DROP VIEW IF EXISTS v_flattened_product_bom;

CREATE VIEW v_flattened_product_bom AS
WITH RECURSIVE IngredientExpansion AS (
    -- Base case: Direct ingredients from active recipe plans
    SELECT 
        p.product_id,
        p.name AS product_name,
        i.ingredient_id,
        i.name AS ingredient_name,
        i.type,
        rpi.quantity_oz AS contribution_oz,
        1 AS expansion_level
    FROM Products p
    JOIN RecipePlans rp ON p.product_id = rp.product_id AND rp.is_active = TRUE
    JOIN RecipePlanIngredients rpi ON rp.plan_id = rpi.plan_id
    JOIN Ingredients i ON rpi.ingredient_id = i.ingredient_id
    
    UNION ALL
    
    -- Recursive case: Expand compound ingredients one level
    SELECT 
        ie.product_id,
        ie.product_name,
        child_i.ingredient_id,
        child_i.name AS ingredient_name,
        child_i.type,
        ie.contribution_oz * (ic.quantity_oz / (
            SELECT SUM(quantity_oz) 
            FROM IngredientComposition 
            WHERE parent_ingredient_id = ic.parent_ingredient_id
        )) AS contribution_oz,
        ie.expansion_level + 1
    FROM IngredientExpansion ie
    JOIN IngredientComposition ic ON ie.ingredient_id = ic.parent_ingredient_id
    JOIN Ingredients child_i ON ic.child_ingredient_id = child_i.ingredient_id
    WHERE ie.type = 'compound'
      AND ie.expansion_level < 2  -- Only one level of nesting
)
SELECT 
    product_id,
    product_name,
    ingredient_id,
    ingredient_name,
    SUM(contribution_oz) AS total_contribution_oz
FROM IngredientExpansion
WHERE type = 'atomic'  -- Only show atomic ingredients
GROUP BY product_id, product_name, ingredient_id, ingredient_name
ORDER BY product_id, total_contribution_oz DESC, ingredient_name;

-- ============================================================================
-- VIEW 8: Supplier Performance Summary
-- Shows metrics for each supplier
-- ============================================================================

DROP VIEW IF EXISTS v_supplier_performance;

CREATE VIEW v_supplier_performance AS
SELECT 
    s.supplier_id,
    s.name AS supplier_name,
    COUNT(DISTINCT si.ingredient_id) AS num_ingredients_supplied,
    COUNT(DISTINCT ib.batch_id) AS total_batches_delivered,
    COALESCE(SUM(ib.initial_quantity_oz), 0) AS total_oz_supplied,
    COALESCE(SUM(ib.initial_quantity_oz * ib.cost_per_oz), 0) AS total_value_supplied,
    COUNT(DISTINCT CASE WHEN ib.expiration_date < CURDATE() AND ib.quantity_oz > 0 
                   THEN ib.batch_id END) AS expired_batches_count,
    MIN(ib.intake_date) AS first_delivery_date,
    MAX(ib.intake_date) AS last_delivery_date
FROM Suppliers s
LEFT JOIN SuppliersIngredients si ON s.supplier_id = si.supplier_id
LEFT JOIN IngredientBatches ib ON s.supplier_id = ib.supplier_id
GROUP BY s.supplier_id, s.name
ORDER BY total_value_supplied DESC;

-- ============================================================================
-- VIEW 9: Manufacturer Production Summary
-- Shows production metrics for each manufacturer
-- ============================================================================

DROP VIEW IF EXISTS v_manufacturer_production;

CREATE VIEW v_manufacturer_production AS
SELECT 
    m.manufacturer_id,
    m.name AS manufacturer_name,
    COUNT(DISTINCT p.product_id) AS num_products,
    COUNT(DISTINCT pb.batch_id) AS total_batches_produced,
    COALESCE(SUM(pb.produced_units), 0) AS total_units_produced,
    COALESCE(SUM(pb.total_cost), 0) AS total_production_cost,
    COALESCE(AVG(pb.unit_cost), 0) AS avg_unit_cost,
    MIN(pb.production_date) AS first_production_date,
    MAX(pb.production_date) AS last_production_date
FROM Manufacturers m
LEFT JOIN Products p ON m.manufacturer_id = p.manufacturer_id
LEFT JOIN ProductBatches pb ON p.product_id = pb.product_id
GROUP BY m.manufacturer_id, m.name
ORDER BY total_production_cost DESC;

-- ============================================================================
-- VIEW 10: Recipe Ingredient Requirements
-- Shows what ingredients are needed for each product's active recipe
-- ============================================================================

DROP VIEW IF EXISTS v_recipe_requirements;

CREATE VIEW v_recipe_requirements AS
SELECT 
    p.product_id,
    p.name AS product_name,
    p.standard_batch_size,
    m.manufacturer_id,
    m.name AS manufacturer_name,
    c.name AS category_name,
    rp.plan_id,
    rp.version_number,
    i.ingredient_id,
    i.name AS ingredient_name,
    i.type AS ingredient_type,
    rpi.quantity_oz AS qty_per_unit,
    rpi.quantity_oz * p.standard_batch_size AS qty_per_standard_batch,
    rpi.sequence_order
FROM Products p
JOIN Manufacturers m ON p.manufacturer_id = m.manufacturer_id
JOIN Categories c ON p.category_id = c.category_id
JOIN RecipePlans rp ON p.product_id = rp.product_id AND rp.is_active = TRUE
JOIN RecipePlanIngredients rpi ON rp.plan_id = rpi.plan_id
JOIN Ingredients i ON rpi.ingredient_id = i.ingredient_id
ORDER BY p.product_id, rpi.sequence_order, i.name;

-- ============================================================================
-- VIEW SUMMARY
-- ============================================================================

-- Views Created:
-- 1. v_active_formulations - Active supplier formulations with pricing
-- 2. v_inventory_on_hand - Current ingredient inventory status
-- 3. v_nearly_out_of_stock - Low inventory alerts
-- 4. v_almost_expired_lots - Expiring inventory (within 10 days)
-- 5. v_product_batch_summary - Product batch details with costs
-- 6. v_health_risk_violations - Do-not-combine conflicts in last 30 days
-- 7. v_flattened_product_bom - Ingredient lists for labeling
-- 8. v_supplier_performance - Supplier metrics and statistics
-- 9. v_manufacturer_production - Manufacturer production metrics
-- 10. v_recipe_requirements - Recipe ingredients for active plans

SELECT 'Views created successfully!' AS status;



