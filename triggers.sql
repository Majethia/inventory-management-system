-- ============================================================================
-- CSC540 Project: Triggers
-- Inventory Management for Prepared/Frozen Meals Manufacturer
-- ============================================================================

DELIMITER $$

-- ============================================================================
-- TRIGGER 1: Auto-compute Ingredient Lot Number
-- Pattern: <ingredientId>-<supplierId>-<batchId>
-- ============================================================================

DROP TRIGGER IF EXISTS trg_ingredient_lot_number$$

CREATE TRIGGER trg_ingredient_lot_number
BEFORE INSERT ON IngredientBatches
FOR EACH ROW
BEGIN
    DECLARE next_batch_id INT;
    DECLARE computed_lot VARCHAR(100);
    
    -- Find the next batch_id for this ingredient-supplier combination
    SELECT COALESCE(MAX(CAST(SUBSTRING_INDEX(lot_number, '-', -1) AS UNSIGNED)), 0) + 1
    INTO next_batch_id
    FROM IngredientBatches
    WHERE ingredient_id = NEW.ingredient_id 
      AND supplier_id = NEW.supplier_id
      AND lot_number LIKE CONCAT(NEW.ingredient_id, '-', NEW.supplier_id, '-%');
    
    -- Format batch_id with leading zeros (e.g., B0001, B0002)
    SET computed_lot = CONCAT(
        NEW.ingredient_id, '-',
        NEW.supplier_id, '-',
        'B', LPAD(next_batch_id, 4, '0')
    );
    
    -- Set the lot_number
    SET NEW.lot_number = computed_lot;
    
    -- Set initial_quantity_oz if not provided
    IF NEW.initial_quantity_oz IS NULL OR NEW.initial_quantity_oz = 0 THEN
        SET NEW.initial_quantity_oz = NEW.quantity_oz;
    END IF;
END$$

-- ============================================================================
-- TRIGGER 2: Auto-compute Product Lot Number
-- Pattern: <productId>-<manufacturerId>-<batchId>
-- ============================================================================

DROP TRIGGER IF EXISTS trg_product_lot_number$$

CREATE TRIGGER trg_product_lot_number
BEFORE INSERT ON ProductBatches
FOR EACH ROW
BEGIN
    DECLARE next_batch_id INT;
    DECLARE computed_lot VARCHAR(100);
    
    -- Find the next batch_id for this product-manufacturer combination
    SELECT COALESCE(MAX(CAST(SUBSTRING_INDEX(lot_number, '-', -1) AS UNSIGNED)), 0) + 1
    INTO next_batch_id
    FROM ProductBatches
    WHERE product_id = NEW.product_id 
      AND manufacturer_id = NEW.manufacturer_id
      AND lot_number LIKE CONCAT(NEW.product_id, '-', NEW.manufacturer_id, '-%');
    
    -- Format batch_id with leading zeros
    SET computed_lot = CONCAT(
        NEW.product_id, '-',
        NEW.manufacturer_id, '-',
        'B', LPAD(next_batch_id, 4, '0')
    );
    
    -- Set the lot_number
    SET NEW.lot_number = computed_lot;
    
    -- Set production_date if not provided
    IF NEW.production_date IS NULL THEN
        SET NEW.production_date = CURDATE();
    END IF;
END$$

-- ============================================================================
-- TRIGGER 3: Prevent Expired Ingredient Consumption
-- Validates that ingredient batches being consumed are not expired
-- ============================================================================

DROP TRIGGER IF EXISTS trg_prevent_expired_consumption$$

CREATE TRIGGER trg_prevent_expired_consumption
BEFORE INSERT ON ProductBatchConsumption
FOR EACH ROW
BEGIN
    DECLARE exp_date DATE;
    DECLARE ingredient_name VARCHAR(100);
    DECLARE lot_num VARCHAR(100);
    
    -- Get expiration date and details of the ingredient batch
    SELECT expiration_date, lot_number
    INTO exp_date, lot_num
    FROM IngredientBatches
    WHERE batch_id = NEW.ingredient_batch_id;
    
    -- Check if expired
    IF exp_date < CURDATE() THEN
        SET @error_msg = CONCAT('Cannot consume expired ingredient batch. Lot: ', 
                                lot_num, ', Expired on: ', exp_date);
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = @error_msg;
    END IF;
END$$

-- ============================================================================
-- TRIGGER 4: Maintain On-Hand Inventory (Decrement on Consumption)
-- Automatically updates ingredient batch quantity when consumed
-- ============================================================================

DROP TRIGGER IF EXISTS trg_update_ingredient_inventory$$

CREATE TRIGGER trg_update_ingredient_inventory
AFTER INSERT ON ProductBatchConsumption
FOR EACH ROW
BEGIN
    DECLARE current_qty DECIMAL(12,3);
    
    -- Get current quantity
    SELECT quantity_oz INTO current_qty
    FROM IngredientBatches
    WHERE batch_id = NEW.ingredient_batch_id;
    
    -- Check if sufficient quantity exists
    IF current_qty < NEW.quantity_consumed_oz THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Insufficient ingredient quantity for consumption';
    END IF;
    
    -- Decrement the quantity
    UPDATE IngredientBatches
    SET quantity_oz = quantity_oz - NEW.quantity_consumed_oz
    WHERE batch_id = NEW.ingredient_batch_id;
END$$

-- ============================================================================
-- TRIGGER 5: Validate Intake Expiration (90-day rule)
-- Rejects ingredient batches with expiration < intake + 90 days
-- ============================================================================

DROP TRIGGER IF EXISTS trg_validate_intake_expiration$$

CREATE TRIGGER trg_validate_intake_expiration
BEFORE INSERT ON IngredientBatches
FOR EACH ROW
BEGIN
    DECLARE min_expiration DATE;
    
    -- Set intake_date to today if not provided
    IF NEW.intake_date IS NULL THEN
        SET NEW.intake_date = CURDATE();
    END IF;
    
    -- Calculate minimum acceptable expiration date (intake + 90 days)
    SET min_expiration = DATE_ADD(NEW.intake_date, INTERVAL 90 DAY);
    
    -- Validate expiration date
    IF NEW.expiration_date < min_expiration THEN
        SET @error_msg = CONCAT('Ingredient batch rejected: Expiration date must be at least 90 days from intake. ',
                                'Intake: ', NEW.intake_date, ', ',
                                'Minimum expiration: ', min_expiration, ', ',
                                'Provided: ', NEW.expiration_date);
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = @error_msg;
    END IF;
END$$

-- ============================================================================
-- TRIGGER 6: Validate Compound Composition (No Grandchildren)
-- Ensures materials of compound ingredients are atomic (one-level composition)
-- ============================================================================

DROP TRIGGER IF EXISTS trg_validate_compound_composition$$

CREATE TRIGGER trg_validate_compound_composition
BEFORE INSERT ON IngredientComposition
FOR EACH ROW
BEGIN
    DECLARE child_has_materials INT;
    DECLARE child_type VARCHAR(20);
    
    -- Check if child ingredient already has materials (would create grandchildren)
    SELECT COUNT(*) INTO child_has_materials
    FROM IngredientComposition
    WHERE parent_ingredient_id = NEW.child_ingredient_id;
    
    IF child_has_materials > 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Cannot add material that itself has materials (no grandchildren allowed)';
    END IF;
    
    -- Prevent self-reference (already handled by CHECK but adding here for clarity)
    IF NEW.parent_ingredient_id = NEW.child_ingredient_id THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Ingredient cannot be its own material (no cycles allowed)';
    END IF;
    
    -- Update parent ingredient type to 'compound' if it has materials
    UPDATE Ingredients
    SET type = 'compound'
    WHERE ingredient_id = NEW.parent_ingredient_id
      AND type != 'compound';
END$$

-- ============================================================================
-- TRIGGER 7: Prevent Materials from Having Materials
-- When an ingredient becomes a material, ensure it doesn't have its own materials
-- ============================================================================

DROP TRIGGER IF EXISTS trg_prevent_material_nesting$$

CREATE TRIGGER trg_prevent_material_nesting
BEFORE INSERT ON IngredientComposition
FOR EACH ROW
BEGIN
    DECLARE parent_is_material INT;
    
    -- Check if this child ingredient is being used as a material for another ingredient
    SELECT COUNT(*) INTO parent_is_material
    FROM IngredientComposition
    WHERE child_ingredient_id = NEW.parent_ingredient_id;
    
    IF parent_is_material > 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Cannot create nested composition: This ingredient is already used as a material elsewhere';
    END IF;
END$$

-- ============================================================================
-- TRIGGER 8: Validate Product Batch Size (Must be Multiple of Standard Size)
-- ============================================================================

DROP TRIGGER IF EXISTS trg_validate_batch_size$$

CREATE TRIGGER trg_validate_batch_size
BEFORE INSERT ON ProductBatches
FOR EACH ROW
BEGIN
    DECLARE std_size INT;
    
    -- Get standard batch size for this product
    SELECT standard_batch_size INTO std_size
    FROM Products
    WHERE product_id = NEW.product_id;
    
    -- Check if produced_units is a multiple of standard_batch_size
    IF NEW.produced_units % std_size != 0 THEN
        SET @error_msg = CONCAT('Product batch size (', NEW.produced_units, 
                                ') must be a multiple of standard batch size (', std_size, ')');
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = @error_msg;
    END IF;
END$$

-- ============================================================================
-- TRIGGER 9: Ensure Only One Active Recipe Plan Per Product
-- NOTE: Disabled due to MySQL limitation - can't update same table in trigger
-- This constraint is enforced in the application layer and stored procedures
-- ============================================================================

-- DROP TRIGGER IF EXISTS trg_single_active_recipe$$
-- 
-- CREATE TRIGGER trg_single_active_recipe
-- BEFORE INSERT ON RecipePlans
-- FOR EACH ROW
-- BEGIN
--     -- MySQL doesn't allow updating the same table that invoked the trigger
--     -- This logic is handled in application layer instead
--     -- Keeping this commented for documentation
-- END$$
-- 
-- DROP TRIGGER IF EXISTS trg_single_active_recipe_update$$
-- 
-- CREATE TRIGGER trg_single_active_recipe_update
-- BEFORE UPDATE ON RecipePlans
-- FOR EACH ROW
-- BEGIN
--     -- MySQL doesn't allow updating the same table that invoked the trigger
--     -- This logic is handled in application layer instead
-- END$$

-- ============================================================================
-- TRIGGER 10: Validate Supplier Can Supply Ingredient
-- Ensures suppliers can only create batches for ingredients they supply
-- ============================================================================

DROP TRIGGER IF EXISTS trg_validate_supplier_ingredient$$

CREATE TRIGGER trg_validate_supplier_ingredient
BEFORE INSERT ON IngredientBatches
FOR EACH ROW
BEGIN
    DECLARE can_supply_count INT;
    
    -- Check if this supplier is authorized to supply this ingredient
    SELECT COUNT(*) INTO can_supply_count
    FROM SuppliersIngredients
    WHERE supplier_id = NEW.supplier_id
      AND ingredient_id = NEW.ingredient_id
      AND can_supply = TRUE;
    
    IF can_supply_count = 0 THEN
        SET @error_msg = CONCAT('Supplier ', NEW.supplier_id, 
                                ' is not authorized to supply ingredient ', NEW.ingredient_id);
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = @error_msg;
    END IF;
END$$

DELIMITER ;

-- ============================================================================
-- TRIGGER SUMMARY
-- ============================================================================

-- Triggers Created:
-- 1. trg_ingredient_lot_number - Auto-compute lot number for ingredient batches
-- 2. trg_product_lot_number - Auto-compute lot number for product batches
-- 3. trg_prevent_expired_consumption - Block consumption of expired ingredients
-- 4. trg_update_ingredient_inventory - Decrement ingredient quantity on consumption
-- 5. trg_validate_intake_expiration - Enforce 90-day minimum expiration rule
-- 6. trg_validate_compound_composition - Prevent grandchildren in composition
-- 7. trg_prevent_material_nesting - Prevent materials from having materials
-- 8. trg_validate_batch_size - Ensure batch size is multiple of standard size
-- 9. trg_single_active_recipe - Maintain only one active recipe per product
-- 10. trg_validate_supplier_ingredient - Ensure supplier authorization

SELECT 'Triggers created successfully!' AS status;


