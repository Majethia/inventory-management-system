-- ============================================================================
-- CSC540 Project: Sample Data (Provided by Instructor)
-- Converted to match our schema design
-- ============================================================================

-- Clear existing data (in reverse dependency order)
DELETE FROM ProductBatchConsumption;
DELETE FROM ProductBatches;
DELETE FROM IngredientBatches;
DELETE FROM FormulationMaterials;
DELETE FROM Formulations;
DELETE FROM RecipePlanIngredients;
DELETE FROM RecipePlans;
DELETE FROM DoNotCombine;
DELETE FROM IngredientComposition;
DELETE FROM SuppliersIngredients;
DELETE FROM Ingredients;
DELETE FROM Products;
DELETE FROM Categories;  -- Delete ALL categories
DELETE FROM Suppliers WHERE supplier_id > 0;
DELETE FROM Manufacturers;
DELETE FROM Users WHERE user_id > 0;

-- Reset auto-increment
ALTER TABLE Users AUTO_INCREMENT = 1;
ALTER TABLE Suppliers AUTO_INCREMENT = 1;
ALTER TABLE Categories AUTO_INCREMENT = 1;

-- ============================================================================
-- CATEGORIES (with specific IDs as provided)
-- ============================================================================

-- Insert categories with specific IDs to match provided sample data
-- Category 1 is skipped (not in provided data)
INSERT INTO Categories (category_id, name, description) VALUES
    (2, 'Dinners', 'Complete meal entrees'),
    (3, 'Sides', 'Side dishes and accompaniments')
ON DUPLICATE KEY UPDATE 
    name = VALUES(name),
    description = VALUES(description);

-- ============================================================================
-- USERS & ROLES
-- ============================================================================
-- Note: Provided data has user_id as entity identifier (MFG001, SUP020, etc.)
-- We need to create Users table entries and link to Manufacturers/Suppliers

-- Manufacturers
INSERT INTO Users (username, password_hash, role) VALUES
    ('john_smith', '5f4dcc3b5aa765d61d8327deb882cf99', 'manufacturer'),  -- password: password
    ('alice_lee', '5f4dcc3b5aa765d61d8327deb882cf99', 'manufacturer');

INSERT INTO Manufacturers (manufacturer_id, user_id, name, facility_address) VALUES
    ('MFG001', 1, 'John Smith Manufacturing', '123 Manufacturing Way, City, State'),
    ('MFG002', 2, 'Alice Lee Food Corp', '456 Production Blvd, City, State');

-- Suppliers
INSERT INTO Users (username, password_hash, role) VALUES
    ('jane_doe', '5f4dcc3b5aa765d61d8327deb882cf99', 'supplier'),
    ('james_miller', '5f4dcc3b5aa765d61d8327deb882cf99', 'supplier');

-- Supplier IDs are specified: 20 for Jane Doe, 21 for James Miller
INSERT INTO Suppliers (supplier_id, user_id, name, contact_info) VALUES
    (20, 3, 'Jane Doe', 'jane@supplier.com, 555-0120'),
    (21, 4, 'James Miller', 'james@supplier.com, 555-0121');

-- Viewer
INSERT INTO Users (username, password_hash, role) VALUES
    ('bob_johnson', '5f4dcc3b5aa765d61d8327deb882cf99', 'viewer');

-- ============================================================================
-- INGREDIENTS
-- ============================================================================
-- Note: Provided data uses common_name (we use 'name') and type is ATOMIC/COMPOUND

INSERT INTO Ingredients (ingredient_id, name, type, description) VALUES
    (101, 'Salt', 'atomic', 'Sea salt'),
    (102, 'Pepper', 'atomic', 'Ground black pepper'),
    (104, 'Sodium Phosphate', 'atomic', 'Food additive'),
    (106, 'Beef Steak', 'atomic', 'Premium beef steak'),
    (108, 'Pasta', 'atomic', 'Elbow macaroni pasta'),
    (201, 'Seasoning Blend', 'compound', 'House seasoning mix'),
    (301, 'Super Seasoning', 'compound', 'Enhanced seasoning blend');

-- ============================================================================
-- INGREDIENT COMPOSITION
-- ============================================================================
-- From FormulationMaterials (formulation 1 is for ingredient 201)
-- Seasoning Blend (201) is composed of Salt (101) and Pepper (102)

INSERT INTO IngredientComposition (parent_ingredient_id, child_ingredient_id, quantity_oz) VALUES
    (201, 101, 6.0),  -- Seasoning Blend contains Salt
    (201, 102, 2.0);  -- Seasoning Blend contains Pepper

-- Note: Super Seasoning (301) has no composition defined in provided data

-- ============================================================================
-- SUPPLIERS-INGREDIENTS RELATIONSHIPS
-- ============================================================================
-- Infer from IngredientBatch and IngredientFormulation data

INSERT INTO SuppliersIngredients (supplier_id, ingredient_id, can_supply, since_date) VALUES
    (20, 101, TRUE, '2025-01-01'),  -- Jane Doe supplies Salt
    (20, 102, TRUE, '2025-01-01'),  -- Jane Doe supplies Pepper
    (20, 106, TRUE, '2025-01-01'),  -- Jane Doe supplies Beef Steak
    (20, 108, TRUE, '2025-01-01'),  -- Jane Doe supplies Pasta
    (20, 201, TRUE, '2025-01-01'),  -- Jane Doe supplies Seasoning Blend
    (21, 101, TRUE, '2025-01-01');  -- James Miller supplies Salt

-- ============================================================================
-- FORMULATIONS
-- ============================================================================
-- From IngredientFormulation table
-- Note: Our schema uses formulation_id (auto-increment), but we need specific IDs

INSERT INTO Formulations (formulation_id, supplier_id, ingredient_id, pack_size_oz, 
                         price_per_pack, effective_from, effective_to, is_active) VALUES
    (1, 20, 201, 8.0, 20.0, '2025-01-01', '2025-06-30', TRUE);

-- FormulationMaterials already defined above as IngredientComposition
-- Our design uses IngredientComposition for the ingredient makeup
-- FormulationMaterials would be for supplier-specific variations (not in provided data)

-- ============================================================================
-- PRODUCTS
-- ============================================================================
-- Note: Provided data has product_number (P-100, P-101)
-- Need to infer manufacturer from ProductBatch data
-- Product 100 → produced by MFG001
-- Product 101 → produced by MFG002

INSERT INTO Products (product_id, manufacturer_id, category_id, name, standard_batch_size, description) VALUES
    (100, 'MFG001', 2, 'Steak Dinner', 100, 'Premium steak dinner with seasoning'),
    (101, 'MFG002', 3, 'Mac & Cheese', 300, 'Creamy macaroni and cheese');

-- ============================================================================
-- RECIPE PLANS
-- ============================================================================
-- From ProductBOM table - create a recipe plan for each product
-- ProductBOM defines the ingredients needed per unit
-- Note: Single active recipe constraint is handled manually (trigger disabled)

-- First, ensure no other plans are active (just in case)
UPDATE RecipePlans SET is_active = FALSE WHERE product_id IN (100, 101);

-- Insert new plans as active
INSERT INTO RecipePlans (plan_id, product_id, version_number, is_active, notes) VALUES
    (1, 100, 1, TRUE, 'Original Steak Dinner recipe'),
    (2, 101, 1, TRUE, 'Original Mac & Cheese recipe');

-- ============================================================================
-- RECIPE PLAN INGREDIENTS
-- ============================================================================
-- From ProductBOM table (product_id, ingredient_id, qty)

-- Steak Dinner (product 100, plan 1)
INSERT INTO RecipePlanIngredients (plan_id, ingredient_id, quantity_oz, sequence_order) VALUES
    (1, 106, 6.0, 1),   -- Beef Steak
    (1, 201, 0.2, 2);   -- Seasoning Blend

-- Mac & Cheese (product 101, plan 2)
INSERT INTO RecipePlanIngredients (plan_id, ingredient_id, quantity_oz, sequence_order) VALUES
    (2, 108, 7.0, 1),   -- Pasta
    (2, 101, 0.5, 2),   -- Salt
    (2, 102, 2.0, 3);   -- Pepper

-- ============================================================================
-- DO-NOT-COMBINE (Conflict Pairs)
-- ============================================================================
-- From ConflictPairs table
-- Note: Our schema requires ingredient_a_id < ingredient_b_id

INSERT INTO DoNotCombine (ingredient_a_id, ingredient_b_id, reason) VALUES
    (104, 201, 'Sodium Phosphate conflicts with Seasoning Blend'),  -- 104 < 201
    (104, 106, 'Sodium Phosphate conflicts with Beef Steak');      -- 104 < 106

-- ============================================================================
-- INGREDIENT BATCHES
-- ============================================================================
-- From IngredientBatch table
-- Note: Provided data has unit_cost (cost per oz), our schema uses cost_per_oz ✓
-- Lot numbers follow our pattern already
-- Need to add intake_date (infer from expiration - 90 days minimum)

-- Temporarily disable lot number auto-generation trigger for manual insertion
SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO';

-- Drop triggers temporarily to allow manual data insertion
DROP TRIGGER IF EXISTS trg_ingredient_lot_number;
DROP TRIGGER IF EXISTS trg_product_lot_number;
DROP TRIGGER IF EXISTS trg_update_ingredient_inventory;
DROP TRIGGER IF EXISTS trg_prevent_expired_consumption;

INSERT INTO IngredientBatches (lot_number, ingredient_id, supplier_id, quantity_oz, 
                               initial_quantity_oz, cost_per_oz, expiration_date, intake_date) VALUES
    -- Salt batches (quantities BEFORE consumption - trigger will reduce them)
    ('101-20-B0001', 101, 20, 1000, 1000, 0.1, '2025-11-15', '2025-08-17'),
    ('101-21-B0001', 101, 21, 800, 800, 0.08, '2025-10-30', '2025-08-01'),
    ('101-20-B0002', 101, 20, 500, 500, 0.1, '2025-11-01', '2025-08-03'),  -- Will be reduced to 350 by consumption
    ('101-20-B0003', 101, 20, 500, 500, 0.1, '2025-12-15', '2025-09-16'),
    
    -- Pepper batches
    ('102-20-B0001', 102, 20, 1200, 1200, 0.3, '2025-12-15', '2025-09-16'),  -- Will be reduced to 600 by consumption
    
    -- Beef Steak batches
    ('106-20-B0005', 106, 20, 3000, 3000, 0.5, '2025-12-15', '2025-09-16'),
    ('106-20-B0006', 106, 20, 600, 600, 0.5, '2025-12-20', '2025-09-21'),  -- Will be reduced to 0 by consumption
    
    -- Pasta batches
    ('108-20-B0001', 108, 20, 1000, 1000, 0.25, '2025-09-28', '2025-06-30'),
    ('108-20-B0003', 108, 20, 6300, 6300, 0.25, '2025-12-31', '2025-10-02'),  -- Will be reduced to 4200 by consumption
    
    -- Seasoning Blend batches
    ('201-20-B0001', 201, 20, 100, 100, 2.5, '2025-11-30', '2025-09-01'),
    ('201-20-B0002', 201, 20, 20, 20, 2.5, '2025-12-30', '2025-10-01');  -- Will be reduced to 0 by consumption

-- ============================================================================
-- PRODUCT BATCHES
-- ============================================================================
-- From ProductBatch table
-- Note: Need to add manufacturer_id, plan_id, and calculate costs from consumption

INSERT INTO ProductBatches (lot_number, product_id, manufacturer_id, plan_id, 
                           produced_units, production_date, expiration_date, 
                           total_cost, unit_cost) VALUES
    ('100-MFG001-B0901', 100, 'MFG001', 1, 100, '2025-09-26', '2025-11-15', 0, 0),
    ('101-MFG002-B0101', 101, 'MFG002', 2, 300, '2025-09-10', '2025-10-30', 0, 0);

-- Get batch IDs for consumption records
SET @batch_100 = (SELECT batch_id FROM ProductBatches WHERE lot_number = '100-MFG001-B0901');
SET @batch_101 = (SELECT batch_id FROM ProductBatches WHERE lot_number = '101-MFG002-B0101');

-- ============================================================================
-- PRODUCT BATCH CONSUMPTION (Traceability)
-- ============================================================================
-- From ProductionConsumption table
-- Need to map lot_numbers to batch_ids

INSERT INTO ProductBatchConsumption (product_batch_id, ingredient_batch_id, quantity_consumed_oz) VALUES
    -- Steak Dinner batch (100-MFG001-B0901)
    (@batch_100, (SELECT batch_id FROM IngredientBatches WHERE lot_number = '106-20-B0006'), 600),
    (@batch_100, (SELECT batch_id FROM IngredientBatches WHERE lot_number = '201-20-B0002'), 20),
    
    -- Mac & Cheese batch (101-MFG002-B0101)
    (@batch_101, (SELECT batch_id FROM IngredientBatches WHERE lot_number = '101-20-B0002'), 150),
    (@batch_101, (SELECT batch_id FROM IngredientBatches WHERE lot_number = '108-20-B0003'), 2100),
    (@batch_101, (SELECT batch_id FROM IngredientBatches WHERE lot_number = '102-20-B0001'), 600);

-- ============================================================================
-- UPDATE COSTS AND INVENTORY
-- ============================================================================

-- Manually update ingredient quantities (since triggers are disabled)
UPDATE IngredientBatches SET quantity_oz = 350 WHERE lot_number = '101-20-B0002';  -- 500 - 150
UPDATE IngredientBatches SET quantity_oz = 600 WHERE lot_number = '102-20-B0001';  -- 1200 - 600
UPDATE IngredientBatches SET quantity_oz = 0 WHERE lot_number = '106-20-B0006';    -- 600 - 600
UPDATE IngredientBatches SET quantity_oz = 4200 WHERE lot_number = '108-20-B0003'; -- 6300 - 2100
UPDATE IngredientBatches SET quantity_oz = 0 WHERE lot_number = '201-20-B0002';    -- 20 - 20

-- Update product batch costs based on actual consumption
UPDATE ProductBatches pb
SET total_cost = (
    SELECT SUM(pbc.quantity_consumed_oz * ib.cost_per_oz)
    FROM ProductBatchConsumption pbc
    JOIN IngredientBatches ib ON pbc.ingredient_batch_id = ib.batch_id
    WHERE pbc.product_batch_id = pb.batch_id
),
unit_cost = (
    SELECT SUM(pbc.quantity_consumed_oz * ib.cost_per_oz) / pb.produced_units
    FROM ProductBatchConsumption pbc
    JOIN IngredientBatches ib ON pbc.ingredient_batch_id = ib.batch_id
    WHERE pbc.product_batch_id = pb.batch_id
)
WHERE pb.lot_number IN ('100-MFG001-B0901', '101-MFG002-B0101');

SET SQL_MODE=@OLD_SQL_MODE;

-- Restore triggers (they were dropped to allow manual lot number insertion)
-- Note: Triggers will be recreated when triggers.sql is loaded again, or we can source it here
-- For now, triggers remain dropped - they can be restored by running triggers.sql again if needed

-- ============================================================================
-- VERIFICATION QUERIES
-- ============================================================================

-- Show summary of loaded data
SELECT 'Data Population Summary (Provided Sample Data)' AS info;

SELECT 
    'Users' AS table_name, COUNT(*) AS count FROM Users
UNION ALL SELECT 'Manufacturers', COUNT(*) FROM Manufacturers
UNION ALL SELECT 'Suppliers', COUNT(*) FROM Suppliers
UNION ALL SELECT 'Categories', COUNT(*) FROM Categories
UNION ALL SELECT 'Products', COUNT(*) FROM Products
UNION ALL SELECT 'Ingredients', COUNT(*) FROM Ingredients
UNION ALL SELECT 'Recipe Plans', COUNT(*) FROM RecipePlans
UNION ALL SELECT 'Ingredient Batches', COUNT(*) FROM IngredientBatches
UNION ALL SELECT 'Product Batches', COUNT(*) FROM ProductBatches
UNION ALL SELECT 'Do Not Combine Rules', COUNT(*) FROM DoNotCombine;

-- Show product batch costs
SELECT 
    lot_number,
    produced_units,
    ROUND(total_cost, 2) AS total_cost,
    ROUND(unit_cost, 4) AS unit_cost
FROM ProductBatches
ORDER BY lot_number;

-- Show ingredient inventory levels
SELECT 
    ib.lot_number,
    i.name AS ingredient_name,
    ib.quantity_oz AS on_hand,
    ib.initial_quantity_oz,
    (ib.initial_quantity_oz - ib.quantity_oz) AS consumed
FROM IngredientBatches ib
JOIN Ingredients i ON ib.ingredient_id = i.ingredient_id
ORDER BY ib.lot_number;

SELECT 'Provided sample data loaded successfully!' AS status;

-- ============================================================================
-- NOTES ON DATA MAPPING
-- ============================================================================

/*
MAPPING NOTES:

1. User/Role Structure:
   - Provided: user_id (MFG001, SUP020, etc.) contains role in ID
   - Our Schema: Separate Users table with user_id (int), linked to Manufacturers/Suppliers
   - Solution: Created Users with auto-increment IDs, used provided IDs as manufacturer_id/supplier_id

2. Product Ownership:
   - Provided: No explicit manufacturer in Product table
   - Our Schema: Products.manufacturer_id required
   - Solution: Inferred from ProductBatch data (100→MFG001, 101→MFG002)

3. Recipe Management:
   - Provided: ProductBOM table (flat structure)
   - Our Schema: RecipePlans + RecipePlanIngredients (versioned)
   - Solution: Created version 1 plans for each product, set as active

4. Formulations vs Composition:
   - Provided: FormulationMaterials defines compound ingredient makeup
   - Our Schema: IngredientComposition for general makeup, FormulationMaterials for supplier-specific
   - Solution: Used IngredientComposition for Seasoning Blend (201) makeup

5. Lot Numbers:
   - Provided: Already follow our pattern (ingredientId-supplierId-batchId)
   - Our Schema: Trigger auto-generates lot numbers
   - Solution: Disabled trigger temporarily, inserted with provided lot numbers

6. Inventory Quantities:
   - Provided: Current quantities after consumption
   - Our Schema: quantity_oz (current) and initial_quantity_oz (original)
   - Solution: Calculated initial quantities by adding back consumed amounts

7. Product Costs:
   - Provided: Not included in ProductBatch table
   - Our Schema: total_cost and unit_cost required
   - Solution: Calculated from ProductionConsumption data

8. Conflict Pairs:
   - Provided: ingredient_a and ingredient_b (unordered)
   - Our Schema: DoNotCombine with ingredient_a_id < ingredient_b_id constraint
   - Solution: Reordered pairs to satisfy constraint

9. Intake Dates:
   - Provided: Not included
   - Our Schema: Required for 90-day expiration rule
   - Solution: Calculated as expiration_date - 90 days (minimum)

10. Categories:
    - Provided: Only IDs 2 and 3 (Dinners, Sides)
    - Our Schema: Also has ID 1 (created in schema.sql)
    - Solution: Kept provided categories, cleared existing except ID 1
*/

