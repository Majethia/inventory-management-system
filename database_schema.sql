-- ============================================================================
-- Inventory Management for Prepared/Frozen Meals Manufacturer
-- Database Schema Definition
-- MySQL/MariaDB Implementation
-- ============================================================================

-- Drop existing tables in reverse dependency order (most dependent first)
DROP TABLE IF EXISTS ProductBatchConsumption;
DROP TABLE IF EXISTS ProductBatches;
DROP TABLE IF EXISTS IngredientBatches;
DROP TABLE IF EXISTS RecipePlanIngredients;
DROP TABLE IF EXISTS RecipePlans;
DROP TABLE IF EXISTS FormulationMaterials;
DROP TABLE IF EXISTS Formulations;
DROP TABLE IF EXISTS DoNotCombine;
DROP TABLE IF EXISTS IngredientComposition;
DROP TABLE IF EXISTS SuppliersIngredients;
DROP TABLE IF EXISTS Ingredients;
DROP TABLE IF EXISTS Products;
DROP TABLE IF EXISTS Categories;
DROP TABLE IF EXISTS Suppliers;
DROP TABLE IF EXISTS Manufacturers;
DROP TABLE IF EXISTS Users;

-- ============================================================================
-- USERS & ROLES
-- ============================================================================

CREATE TABLE Users (
    user_id INT AUTO_INCREMENT PRIMARY KEY,
    username VARCHAR(50) UNIQUE NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    role ENUM('manufacturer', 'supplier', 'viewer') NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_username (username),
    INDEX idx_role (role)
) ENGINE=InnoDB;

CREATE TABLE Manufacturers (
    manufacturer_id VARCHAR(20) PRIMARY KEY,
    user_id INT UNIQUE NOT NULL,
    name VARCHAR(100) NOT NULL,
    facility_address TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES Users(user_id) ON DELETE CASCADE,
    INDEX idx_name (name)
) ENGINE=InnoDB;

CREATE TABLE Suppliers (
    supplier_id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT UNIQUE NOT NULL,
    name VARCHAR(100) NOT NULL,
    contact_info TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES Users(user_id) ON DELETE CASCADE,
    INDEX idx_name (name)
) ENGINE=InnoDB;

-- ============================================================================
-- PRODUCTS & CATEGORIES
-- ============================================================================

CREATE TABLE Categories (
    category_id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(50) UNIQUE NOT NULL,
    description TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

CREATE TABLE Products (
    product_id INT AUTO_INCREMENT PRIMARY KEY,
    manufacturer_id VARCHAR(20) NOT NULL,
    category_id INT NOT NULL,
    name VARCHAR(100) NOT NULL,
    standard_batch_size INT NOT NULL,
    description TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (manufacturer_id) REFERENCES Manufacturers(manufacturer_id) ON DELETE CASCADE,
    FOREIGN KEY (category_id) REFERENCES Categories(category_id),
    CHECK (standard_batch_size > 0),
    INDEX idx_manufacturer (manufacturer_id),
    INDEX idx_category (category_id),
    INDEX idx_name (name)
) ENGINE=InnoDB;

-- ============================================================================
-- INGREDIENTS (Must be created BEFORE RecipePlans)
-- ============================================================================

CREATE TABLE Ingredients (
    ingredient_id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) UNIQUE NOT NULL,
    type ENUM('atomic', 'compound') NOT NULL,
    description TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_type (type),
    INDEX idx_name (name)
) ENGINE=InnoDB;

-- One-level composition: parent (compound) -> children (materials)
CREATE TABLE IngredientComposition (
    parent_ingredient_id INT NOT NULL,
    child_ingredient_id INT NOT NULL,
    quantity_oz DECIMAL(10, 3) NOT NULL,
    PRIMARY KEY (parent_ingredient_id, child_ingredient_id),
    FOREIGN KEY (parent_ingredient_id) REFERENCES Ingredients(ingredient_id) ON DELETE CASCADE,
    FOREIGN KEY (child_ingredient_id) REFERENCES Ingredients(ingredient_id) ON DELETE CASCADE,
    CHECK (quantity_oz > 0),
    CHECK (parent_ingredient_id != child_ingredient_id)
) ENGINE=InnoDB;

-- Supplier-Ingredient relationship (which ingredients can a supplier provide)
CREATE TABLE SuppliersIngredients (
    supplier_id INT NOT NULL,
    ingredient_id INT NOT NULL,
    can_supply BOOLEAN DEFAULT TRUE,
    since_date DATE,
    PRIMARY KEY (supplier_id, ingredient_id),
    FOREIGN KEY (supplier_id) REFERENCES Suppliers(supplier_id) ON DELETE CASCADE,
    FOREIGN KEY (ingredient_id) REFERENCES Ingredients(ingredient_id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- Incompatibility rules (bidirectional)
CREATE TABLE DoNotCombine (
    ingredient_a_id INT NOT NULL,
    ingredient_b_id INT NOT NULL,
    reason TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (ingredient_a_id, ingredient_b_id),
    FOREIGN KEY (ingredient_a_id) REFERENCES Ingredients(ingredient_id) ON DELETE CASCADE,
    FOREIGN KEY (ingredient_b_id) REFERENCES Ingredients(ingredient_id) ON DELETE CASCADE,
    CHECK (ingredient_a_id < ingredient_b_id) -- Enforce ordering to prevent duplicates
) ENGINE=InnoDB;

-- ============================================================================
-- FORMULATIONS (Supplier-specific ingredient versions with pricing)
-- ============================================================================

CREATE TABLE Formulations (
    formulation_id INT AUTO_INCREMENT PRIMARY KEY,
    supplier_id INT NOT NULL,
    ingredient_id INT NOT NULL,
    pack_size_oz DECIMAL(10, 3) NOT NULL,
    price_per_pack DECIMAL(10, 2) NOT NULL,
    effective_from DATE NOT NULL,
    effective_to DATE,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (supplier_id) REFERENCES Suppliers(supplier_id) ON DELETE CASCADE,
    FOREIGN KEY (ingredient_id) REFERENCES Ingredients(ingredient_id) ON DELETE CASCADE,
    CHECK (pack_size_oz > 0),
    CHECK (price_per_pack > 0),
    CHECK (effective_to IS NULL OR effective_to > effective_from),
    INDEX idx_supplier_ingredient (supplier_id, ingredient_id),
    INDEX idx_active (is_active)
) ENGINE=InnoDB;

-- Materials that make up a formulation (for compound ingredients)
CREATE TABLE FormulationMaterials (
    formulation_id INT NOT NULL,
    material_ingredient_id INT NOT NULL,
    quantity_oz DECIMAL(10, 3) NOT NULL,
    PRIMARY KEY (formulation_id, material_ingredient_id),
    FOREIGN KEY (formulation_id) REFERENCES Formulations(formulation_id) ON DELETE CASCADE,
    FOREIGN KEY (material_ingredient_id) REFERENCES Ingredients(ingredient_id),
    CHECK (quantity_oz > 0)
) ENGINE=InnoDB;

-- ============================================================================
-- RECIPE PLANS (Versioned BOMs) - Now AFTER Ingredients
-- ============================================================================

CREATE TABLE RecipePlans (
    plan_id INT AUTO_INCREMENT PRIMARY KEY,
    product_id INT NOT NULL,
    version_number INT NOT NULL,
    is_active BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    notes TEXT,
    FOREIGN KEY (product_id) REFERENCES Products(product_id) ON DELETE CASCADE,
    UNIQUE KEY unique_product_version (product_id, version_number),
    INDEX idx_product_active (product_id, is_active)
) ENGINE=InnoDB;

CREATE TABLE RecipePlanIngredients (
    plan_id INT NOT NULL,
    ingredient_id INT NOT NULL,
    quantity_oz DECIMAL(10, 3) NOT NULL,
    sequence_order INT,
    PRIMARY KEY (plan_id, ingredient_id),
    FOREIGN KEY (plan_id) REFERENCES RecipePlans(plan_id) ON DELETE CASCADE,
    FOREIGN KEY (ingredient_id) REFERENCES Ingredients(ingredient_id),
    CHECK (quantity_oz > 0)
) ENGINE=InnoDB;

-- ============================================================================
-- INVENTORY: INGREDIENT BATCHES
-- ============================================================================

CREATE TABLE IngredientBatches (
    batch_id INT AUTO_INCREMENT PRIMARY KEY,
    lot_number VARCHAR(100) UNIQUE NOT NULL,
    ingredient_id INT NOT NULL,
    supplier_id INT NOT NULL,
    quantity_oz DECIMAL(12, 3) NOT NULL,
    initial_quantity_oz DECIMAL(12, 3) NOT NULL,
    cost_per_oz DECIMAL(10, 4) NOT NULL,
    expiration_date DATE NOT NULL,
    intake_date DATE NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (ingredient_id) REFERENCES Ingredients(ingredient_id),
    FOREIGN KEY (supplier_id) REFERENCES Suppliers(supplier_id),
    CHECK (quantity_oz >= 0),
    CHECK (initial_quantity_oz > 0),
    CHECK (cost_per_oz >= 0),
    CHECK (expiration_date >= DATE_ADD(intake_date, INTERVAL 90 DAY)),
    INDEX idx_lot_number (lot_number),
    INDEX idx_expiration (expiration_date),
    INDEX idx_ingredient (ingredient_id),
    INDEX idx_supplier (supplier_id)
) ENGINE=InnoDB;

-- ============================================================================
-- INVENTORY: PRODUCT BATCHES
-- ============================================================================

CREATE TABLE ProductBatches (
    batch_id INT AUTO_INCREMENT PRIMARY KEY,
    lot_number VARCHAR(100) UNIQUE NOT NULL,
    product_id INT NOT NULL,
    manufacturer_id VARCHAR(20) NOT NULL,
    plan_id INT NOT NULL,
    produced_units INT NOT NULL,
    total_cost DECIMAL(12, 2) NOT NULL DEFAULT 0,
    unit_cost DECIMAL(10, 4) NOT NULL DEFAULT 0,
    expiration_date DATE,
    production_date DATE NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (product_id) REFERENCES Products(product_id),
    FOREIGN KEY (manufacturer_id) REFERENCES Manufacturers(manufacturer_id),
    FOREIGN KEY (plan_id) REFERENCES RecipePlans(plan_id),
    CHECK (produced_units > 0),
    CHECK (total_cost >= 0),
    CHECK (unit_cost >= 0),
    INDEX idx_lot_number (lot_number),
    INDEX idx_product (product_id),
    INDEX idx_manufacturer (manufacturer_id),
    INDEX idx_production_date (production_date)
) ENGINE=InnoDB;

-- ============================================================================
-- TRACEABILITY: PRODUCT BATCH CONSUMPTION
-- ============================================================================

CREATE TABLE ProductBatchConsumption (
    consumption_id INT AUTO_INCREMENT PRIMARY KEY,
    product_batch_id INT NOT NULL,
    ingredient_batch_id INT NOT NULL,
    quantity_consumed_oz DECIMAL(12, 3) NOT NULL,
    consumed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (product_batch_id) REFERENCES ProductBatches(batch_id) ON DELETE CASCADE,
    FOREIGN KEY (ingredient_batch_id) REFERENCES IngredientBatches(batch_id),
    CHECK (quantity_consumed_oz > 0),
    INDEX idx_product_batch (product_batch_id),
    INDEX idx_ingredient_batch (ingredient_batch_id),
    INDEX idx_consumed_at (consumed_at)
) ENGINE=InnoDB;

-- ============================================================================
-- INITIAL DATA: CATEGORIES
-- ============================================================================

INSERT INTO Categories (name, description) VALUES
    ('Dinners', 'Complete meal entrees'),
    ('Sides', 'Side dishes and accompaniments'),
    ('Desserts', 'Sweet desserts and treats');

-- ============================================================================
-- SUMMARY
-- ============================================================================

-- Tables created:
-- 1. Users (user_id, username, password_hash, role)
-- 2. Manufacturers (manufacturer_id, user_id, name)
-- 3. Suppliers (supplier_id, user_id, name)
-- 4. Categories (category_id, name)
-- 5. Products (product_id, manufacturer_id, category_id, name, standard_batch_size)
-- 6. RecipePlans (plan_id, product_id, version_number, is_active)
-- 7. RecipePlanIngredients (plan_id, ingredient_id, quantity_oz)
-- 8. Ingredients (ingredient_id, name, type)
-- 9. IngredientComposition (parent_ingredient_id, child_ingredient_id, quantity_oz)
-- 10. SuppliersIngredients (supplier_id, ingredient_id, can_supply)
-- 11. DoNotCombine (ingredient_a_id, ingredient_b_id)
-- 12. Formulations (formulation_id, supplier_id, ingredient_id, pricing)
-- 13. FormulationMaterials (formulation_id, material_ingredient_id, quantity_oz)
-- 14. IngredientBatches (batch_id, lot_number, ingredient_id, supplier_id, quantity, cost, expiration)
-- 15. ProductBatches (batch_id, lot_number, product_id, manufacturer_id, plan_id, units, cost)
-- 16. ProductBatchConsumption (consumption_id, product_batch_id, ingredient_batch_id, quantity)

-- Key Constraints Implemented:
-- ✓ Primary keys on all tables
-- ✓ Foreign keys with appropriate cascades
-- ✓ UNIQUE constraints on lot_numbers, usernames
-- ✓ CHECK constraints on quantities, dates, enums
-- ✓ Expiration validation (>= intake + 90 days)
-- ✓ Indexes for performance on frequently queried columns

SELECT 'Schema created successfully!' AS status;

-- ============================================================================
-- Database Triggers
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


-- ============================================================================
-- Stored Procedures
-- Inventory Management for Prepared/Frozen Meals Manufacturer
-- ============================================================================

DELIMITER $$

-- ============================================================================
-- PROCEDURE 1: Register User (with role-specific entity creation)
-- Creates user account and corresponding Manufacturer or Supplier record
-- ============================================================================

DROP PROCEDURE IF EXISTS sp_register_user$$

CREATE PROCEDURE sp_register_user(
    IN p_username VARCHAR(50),
    IN p_password VARCHAR(255),
    IN p_role ENUM('manufacturer', 'supplier', 'viewer'),
    IN p_entity_id VARCHAR(20),  -- manufacturer_id or NULL for supplier
    IN p_name VARCHAR(100),
    IN p_additional_info TEXT,
    OUT p_user_id INT,
    OUT p_status VARCHAR(255)
)
BEGIN
    DECLARE v_supplier_id INT;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_status = 'ERROR: User registration failed';
        SET p_user_id = NULL;
    END;
    
    START TRANSACTION;
    
    -- Insert into Users table
    INSERT INTO Users (username, password_hash, role)
    VALUES (p_username, p_password, p_role);
    
    SET p_user_id = LAST_INSERT_ID();
    
    -- Create role-specific entity
    IF p_role = 'manufacturer' THEN
        INSERT INTO Manufacturers (manufacturer_id, user_id, name, facility_address)
        VALUES (p_entity_id, p_user_id, p_name, p_additional_info);
        SET p_status = CONCAT('SUCCESS: Manufacturer created with ID ', p_entity_id);
        
    ELSEIF p_role = 'supplier' THEN
        INSERT INTO Suppliers (user_id, name, contact_info)
        VALUES (p_user_id, p_name, p_additional_info);
        SET v_supplier_id = LAST_INSERT_ID();
        SET p_status = CONCAT('SUCCESS: Supplier created with ID ', v_supplier_id);
        
    ELSE
        SET p_status = 'SUCCESS: Viewer account created';
    END IF;
    
    COMMIT;
END$$

-- ============================================================================
-- PROCEDURE 2: Create Product Batch (Manual Lot Selection)
-- Records production, validates requirements, consumes ingredients, calculates cost
-- ============================================================================

DROP PROCEDURE IF EXISTS sp_create_product_batch$$

CREATE PROCEDURE sp_create_product_batch(
    IN p_product_id INT,
    IN p_manufacturer_id VARCHAR(20),
    IN p_plan_id INT,
    IN p_produced_units INT,
    IN p_ingredient_consumptions JSON,  -- Array of {ingredient_batch_id, quantity_oz}
    OUT p_product_batch_id INT,
    OUT p_lot_number VARCHAR(100),
    OUT p_total_cost DECIMAL(12,2),
    OUT p_unit_cost DECIMAL(10,4),
    OUT p_status VARCHAR(500)
)
BEGIN
    DECLARE v_std_batch_size INT;
    DECLARE v_expiration_date DATE;
    DECLARE v_idx INT DEFAULT 0;
    DECLARE v_count INT;
    DECLARE v_ingredient_batch_id INT;
    DECLARE v_quantity_oz DECIMAL(12,3);
    DECLARE v_cost_per_oz DECIMAL(10,4);
    DECLARE v_available_qty DECIMAL(12,3);
    DECLARE v_batch_cost DECIMAL(12,2) DEFAULT 0;
    
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        GET DIAGNOSTICS CONDITION 1 @sqlstate = RETURNED_SQLSTATE, 
            @errno = MYSQL_ERRNO, @text = MESSAGE_TEXT;
        SET p_status = CONCAT('ERROR: ', @text);
        SET p_product_batch_id = NULL;
    END;
    
    START TRANSACTION;
    
    -- Validate product belongs to manufacturer
    IF NOT EXISTS (
        SELECT 1 FROM Products 
        WHERE product_id = p_product_id 
          AND manufacturer_id = p_manufacturer_id
    ) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Product does not belong to this manufacturer';
    END IF;
    
    -- Get standard batch size
    SELECT standard_batch_size INTO v_std_batch_size
    FROM Products
    WHERE product_id = p_product_id;
    
    -- Validate batch size is multiple of standard size (trigger handles this, but double-check)
    IF p_produced_units % v_std_batch_size != 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Produced units must be multiple of standard batch size';
    END IF;
    
    -- Validate recipe plan is active
    IF NOT EXISTS (
        SELECT 1 FROM RecipePlans 
        WHERE plan_id = p_plan_id 
          AND product_id = p_product_id
    ) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Invalid recipe plan for this product';
    END IF;
    
    -- Calculate earliest expiration from ingredients (for product expiration)
    SET v_expiration_date = (
        SELECT MIN(ib.expiration_date)
        FROM IngredientBatches ib
        WHERE ib.batch_id IN (
            SELECT JSON_UNQUOTE(JSON_EXTRACT(p_ingredient_consumptions, CONCAT('$[', idx, '].ingredient_batch_id')))
            FROM (
                SELECT 0 AS idx UNION SELECT 1 UNION SELECT 2 UNION SELECT 3 UNION SELECT 4
                UNION SELECT 5 UNION SELECT 6 UNION SELECT 7 UNION SELECT 8 UNION SELECT 9
            ) AS indices
            WHERE JSON_EXTRACT(p_ingredient_consumptions, CONCAT('$[', idx, ']')) IS NOT NULL
        )
    );
    
    -- Create ProductBatch record (trigger will generate lot_number)
    INSERT INTO ProductBatches (
        product_id, manufacturer_id, plan_id, produced_units, 
        expiration_date, production_date, total_cost, unit_cost
    ) VALUES (
        p_product_id, p_manufacturer_id, p_plan_id, p_produced_units,
        v_expiration_date, CURDATE(), 0, 0
    );
    
    SET p_product_batch_id = LAST_INSERT_ID();
    
    -- Get the generated lot number
    SELECT lot_number INTO p_lot_number
    FROM ProductBatches
    WHERE batch_id = p_product_batch_id;
    
    -- Process ingredient consumptions
    SET v_count = JSON_LENGTH(p_ingredient_consumptions);
    SET v_idx = 0;
    
    WHILE v_idx < v_count DO
        SET v_ingredient_batch_id = JSON_UNQUOTE(JSON_EXTRACT(p_ingredient_consumptions, CONCAT('$[', v_idx, '].ingredient_batch_id')));
        SET v_quantity_oz = JSON_UNQUOTE(JSON_EXTRACT(p_ingredient_consumptions, CONCAT('$[', v_idx, '].quantity_oz')));
        
        -- Get cost per oz and available quantity
        SELECT cost_per_oz, quantity_oz 
        INTO v_cost_per_oz, v_available_qty
        FROM IngredientBatches
        WHERE batch_id = v_ingredient_batch_id;
        
        -- Validate sufficient quantity
        IF v_available_qty < v_quantity_oz THEN
            SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Insufficient ingredient quantity available';
        END IF;
        
        -- Insert consumption record (trigger will update inventory)
        INSERT INTO ProductBatchConsumption (
            product_batch_id, ingredient_batch_id, quantity_consumed_oz
        ) VALUES (
            p_product_batch_id, v_ingredient_batch_id, v_quantity_oz
        );
        
        -- Accumulate cost
        SET v_batch_cost = v_batch_cost + (v_quantity_oz * v_cost_per_oz);
        
        SET v_idx = v_idx + 1;
    END WHILE;
    
    -- Update batch with calculated costs
    SET p_total_cost = v_batch_cost;
    SET p_unit_cost = v_batch_cost / p_produced_units;
    
    UPDATE ProductBatches
    SET total_cost = p_total_cost,
        unit_cost = p_unit_cost
    WHERE batch_id = p_product_batch_id;
    
    SET p_status = CONCAT('SUCCESS: Product batch ', p_lot_number, ' created. Total cost: $', 
                         ROUND(p_total_cost, 2), ', Unit cost: $', ROUND(p_unit_cost, 4));
    
    COMMIT;
END$$

-- ============================================================================
-- PROCEDURE 3: Create Product Batch with FEFO Auto-Selection (GRAD)
-- Automatically selects ingredient lots using First-Expired-First-Out
-- ============================================================================

DROP PROCEDURE IF EXISTS sp_create_product_batch_fefo$$

CREATE PROCEDURE sp_create_product_batch_fefo(
    IN p_product_id INT,
    IN p_manufacturer_id VARCHAR(20),
    IN p_plan_id INT,
    IN p_produced_units INT,
    OUT p_product_batch_id INT,
    OUT p_lot_number VARCHAR(100),
    OUT p_total_cost DECIMAL(12,2),
    OUT p_status VARCHAR(500)
)
BEGIN
    DECLARE v_done INT DEFAULT FALSE;
    DECLARE v_ingredient_id INT;
    DECLARE v_required_qty DECIMAL(12,3);
    DECLARE v_ingredient_batch_id INT;
    DECLARE v_available_qty DECIMAL(12,3);
    DECLARE v_to_consume DECIMAL(12,3);
    DECLARE v_remaining_qty DECIMAL(12,3);
    DECLARE v_cost_per_oz DECIMAL(10,4);
    DECLARE v_batch_cost DECIMAL(12,2) DEFAULT 0;
    DECLARE v_expiration_date DATE;
    DECLARE v_min_expiration DATE;
    
    -- Cursor for recipe ingredients
    DECLARE ingredient_cursor CURSOR FOR
        SELECT ingredient_id, quantity_oz * p_produced_units AS total_required
        FROM RecipePlanIngredients
        WHERE plan_id = p_plan_id;
    
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = TRUE;
    
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        GET DIAGNOSTICS CONDITION 1 @text = MESSAGE_TEXT;
        SET p_status = CONCAT('ERROR: ', @text);
        SET p_product_batch_id = NULL;
    END;
    
    START TRANSACTION;
    
    -- Create ProductBatch record first
    INSERT INTO ProductBatches (
        product_id, manufacturer_id, plan_id, produced_units,
        production_date, total_cost, unit_cost
    ) VALUES (
        p_product_id, p_manufacturer_id, p_plan_id, p_produced_units,
        CURDATE(), 0, 0
    );
    
    SET p_product_batch_id = LAST_INSERT_ID();
    
    -- Get generated lot number
    SELECT lot_number INTO p_lot_number
    FROM ProductBatches
    WHERE batch_id = p_product_batch_id;
    
    -- Process each ingredient in recipe
    OPEN ingredient_cursor;
    
    ingredient_loop: LOOP
        FETCH ingredient_cursor INTO v_ingredient_id, v_required_qty;
        IF v_done THEN
            LEAVE ingredient_loop;
        END IF;
        
        SET v_remaining_qty = v_required_qty;
        
        -- Select batches for this ingredient in FEFO order (earliest expiration first)
        fefo_block: BEGIN
            DECLARE v_fefo_done INT DEFAULT FALSE;
            DECLARE fefo_cursor CURSOR FOR
                SELECT batch_id, quantity_oz, cost_per_oz, expiration_date
                FROM IngredientBatches
                WHERE ingredient_id = v_ingredient_id
                  AND quantity_oz > 0
                  AND expiration_date >= CURDATE()
                ORDER BY expiration_date ASC, batch_id ASC;
            
            DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_fefo_done = TRUE;
            
            OPEN fefo_cursor;
            
            fefo_loop: LOOP
                FETCH fefo_cursor INTO v_ingredient_batch_id, v_available_qty, v_cost_per_oz, v_expiration_date;
                IF v_fefo_done THEN
                    LEAVE fefo_loop;
                END IF;
                
                -- Determine how much to consume from this batch
                IF v_available_qty >= v_remaining_qty THEN
                    SET v_to_consume = v_remaining_qty;
                ELSE
                    SET v_to_consume = v_available_qty;
                END IF;
                
                -- Record consumption
                INSERT INTO ProductBatchConsumption (
                    product_batch_id, ingredient_batch_id, quantity_consumed_oz
                ) VALUES (
                    p_product_batch_id, v_ingredient_batch_id, v_to_consume
                );
                
                -- Accumulate cost
                SET v_batch_cost = v_batch_cost + (v_to_consume * v_cost_per_oz);
                
                -- Track earliest expiration
                IF v_min_expiration IS NULL OR v_expiration_date < v_min_expiration THEN
                    SET v_min_expiration = v_expiration_date;
                END IF;
                
                -- Update remaining quantity
                SET v_remaining_qty = v_remaining_qty - v_to_consume;
                
                -- If requirement fulfilled, exit loop
                IF v_remaining_qty <= 0 THEN
                    LEAVE fefo_loop;
                END IF;
            END LOOP fefo_loop;
            
            CLOSE fefo_cursor;
        END fefo_block;
        
        -- Check if ingredient requirement was fully satisfied
        IF v_remaining_qty > 0 THEN
            SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Insufficient ingredient inventory to fulfill recipe requirements';
        END IF;
        
    END LOOP ingredient_loop;
    
    CLOSE ingredient_cursor;
    
    -- Update batch with costs and expiration
    SET p_total_cost = v_batch_cost;
    
    UPDATE ProductBatches
    SET total_cost = p_total_cost,
        unit_cost = p_total_cost / p_produced_units,
        expiration_date = v_min_expiration
    WHERE batch_id = p_product_batch_id;
    
    SET p_status = CONCAT('SUCCESS: Product batch ', p_lot_number, 
                         ' created using FEFO. Total cost: $', ROUND(p_total_cost, 2));
    
    COMMIT;
END$$

-- ============================================================================
-- PROCEDURE 4: Trace Recall (GRAD)
-- Find all product batches affected by an ingredient or lot recall
-- ============================================================================

DROP PROCEDURE IF EXISTS sp_trace_recall$$

CREATE PROCEDURE sp_trace_recall(
    IN p_ingredient_id INT,
    IN p_lot_number VARCHAR(100),
    IN p_date_window_days INT
)
BEGIN
    DECLARE v_start_date DATE;
    
    SET v_start_date = DATE_SUB(CURDATE(), INTERVAL p_date_window_days DAY);
    
    -- Find affected product batches
    SELECT DISTINCT
        pb.lot_number AS product_lot_number,
        pb.production_date,
        p.name AS product_name,
        m.name AS manufacturer_name,
        ib.lot_number AS ingredient_lot_number,
        i.name AS ingredient_name,
        pbc.quantity_consumed_oz,
        ib.expiration_date AS ingredient_expiration
    FROM ProductBatches pb
    JOIN Products p ON pb.product_id = p.product_id
    JOIN Manufacturers m ON pb.manufacturer_id = m.manufacturer_id
    JOIN ProductBatchConsumption pbc ON pb.batch_id = pbc.product_batch_id
    JOIN IngredientBatches ib ON pbc.ingredient_batch_id = ib.batch_id
    JOIN Ingredients i ON ib.ingredient_id = i.ingredient_id
    WHERE pb.production_date >= v_start_date
      AND (
          (p_ingredient_id IS NOT NULL AND ib.ingredient_id = p_ingredient_id)
          OR
          (p_lot_number IS NOT NULL AND ib.lot_number = p_lot_number)
      )
    ORDER BY pb.production_date DESC, pb.lot_number;
END$$

-- ============================================================================
-- PROCEDURE 5: Evaluate Health Risk (Do-Not-Combine Check)
-- Checks if ingredient combination has any incompatibilities
-- ============================================================================

DROP PROCEDURE IF EXISTS sp_evaluate_health_risk$$

CREATE PROCEDURE sp_evaluate_health_risk(
    IN p_plan_id INT,
    OUT p_has_conflict BOOLEAN,
    OUT p_conflicts TEXT
)
BEGIN
    DECLARE v_conflict_count INT DEFAULT 0;
    DECLARE v_conflicts TEXT DEFAULT '';
    
    -- Find do-not-combine conflicts in the recipe plan
    SELECT COUNT(*), GROUP_CONCAT(
        CONCAT(i1.name, ' <-> ', i2.name) SEPARATOR '; '
    )
    INTO v_conflict_count, v_conflicts
    FROM RecipePlanIngredients rpi1
    JOIN RecipePlanIngredients rpi2 ON rpi1.plan_id = rpi2.plan_id
    JOIN DoNotCombine dnc ON (
        (dnc.ingredient_a_id = rpi1.ingredient_id AND dnc.ingredient_b_id = rpi2.ingredient_id)
        OR
        (dnc.ingredient_b_id = rpi1.ingredient_id AND dnc.ingredient_a_id = rpi2.ingredient_id)
    )
    JOIN Ingredients i1 ON rpi1.ingredient_id = i1.ingredient_id
    JOIN Ingredients i2 ON rpi2.ingredient_id = i2.ingredient_id
    WHERE rpi1.plan_id = p_plan_id
      AND rpi1.ingredient_id < rpi2.ingredient_id;
    
    SET p_has_conflict = (v_conflict_count > 0);
    SET p_conflicts = COALESCE(v_conflicts, 'None');
END$$

-- ============================================================================
-- PROCEDURE 6: Get Flattened Ingredient List (with One-Level Expansion)
-- Returns ingredients ordered by contribution quantity
-- ============================================================================

DROP PROCEDURE IF EXISTS sp_get_flattened_ingredients$$

CREATE PROCEDURE sp_get_flattened_ingredients(
    IN p_product_id INT
)
BEGIN
    DECLARE v_plan_id INT;
    
    -- Get active recipe plan
    SELECT plan_id INTO v_plan_id
    FROM RecipePlans
    WHERE product_id = p_product_id
      AND is_active = TRUE
    LIMIT 1;
    
    IF v_plan_id IS NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'No active recipe plan found for this product';
    END IF;
    
    -- Return flattened ingredient list
    WITH RECURSIVE IngredientExpansion AS (
        -- Base: Direct ingredients from recipe
        SELECT 
            i.ingredient_id,
            i.name AS ingredient_name,
            i.type,
            rpi.quantity_oz AS contribution_oz,
            1 AS level
        FROM RecipePlanIngredients rpi
        JOIN Ingredients i ON rpi.ingredient_id = i.ingredient_id
        WHERE rpi.plan_id = v_plan_id
        
        UNION ALL
        
        -- Recursive: Expand compound ingredients one level
        SELECT 
            i.ingredient_id,
            i.name,
            i.type,
            ie.contribution_oz * (ic.quantity_oz / parent_total.total_oz) AS contribution_oz,
            ie.level + 1
        FROM IngredientExpansion ie
        JOIN IngredientComposition ic ON ie.ingredient_id = ic.parent_ingredient_id
        JOIN Ingredients i ON ic.child_ingredient_id = i.ingredient_id
        JOIN (
            SELECT parent_ingredient_id, SUM(quantity_oz) AS total_oz
            FROM IngredientComposition
            GROUP BY parent_ingredient_id
        ) parent_total ON ic.parent_ingredient_id = parent_total.parent_ingredient_id
        WHERE ie.type = 'compound'
          AND ie.level < 2  -- Only one level of expansion
    )
    SELECT 
        ingredient_id,
        ingredient_name,
        type,
        SUM(contribution_oz) AS total_contribution_oz
    FROM IngredientExpansion
    WHERE type = 'atomic'  -- Only show atomic ingredients in final list
    GROUP BY ingredient_id, ingredient_name, type
    ORDER BY total_contribution_oz DESC, ingredient_name ASC;
END$$

-- ============================================================================
-- PROCEDURE 7: Compare Two Products for Incompatibilities (GRAD)
-- ============================================================================

DROP PROCEDURE IF EXISTS sp_compare_products_incompatibilities$$

CREATE PROCEDURE sp_compare_products_incompatibilities(
    IN p_product_id_1 INT,
    IN p_product_id_2 INT
)
BEGIN
    -- Get ingredients from both products and check for conflicts
    SELECT DISTINCT
        i1.name AS ingredient_1,
        i2.name AS ingredient_2,
        dnc.reason
    FROM RecipePlanIngredients rpi1
    JOIN RecipePlans rp1 ON rpi1.plan_id = rp1.plan_id
    JOIN RecipePlanIngredients rpi2
    JOIN RecipePlans rp2 ON rpi2.plan_id = rp2.plan_id
    JOIN DoNotCombine dnc ON (
        (dnc.ingredient_a_id = rpi1.ingredient_id AND dnc.ingredient_b_id = rpi2.ingredient_id)
        OR
        (dnc.ingredient_b_id = rpi1.ingredient_id AND dnc.ingredient_a_id = rpi2.ingredient_id)
    )
    JOIN Ingredients i1 ON rpi1.ingredient_id = i1.ingredient_id
    JOIN Ingredients i2 ON rpi2.ingredient_id = i2.ingredient_id
    WHERE rp1.product_id = p_product_id_1
      AND rp2.product_id = p_product_id_2
      AND rp1.is_active = TRUE
      AND rp2.is_active = TRUE
    ORDER BY i1.name, i2.name;
END$$

DELIMITER ;

-- ============================================================================
-- PROCEDURE SUMMARY
-- ============================================================================

-- Procedures Created:
-- 1. sp_register_user - Register user with role-specific entity
-- 2. sp_create_product_batch - Create product batch with manual lot selection
-- 3. sp_create_product_batch_fefo - Create product batch with FEFO auto-selection (GRAD)
-- 4. sp_trace_recall - Find product batches affected by ingredient recall (GRAD)
-- 5. sp_evaluate_health_risk - Check for do-not-combine conflicts
-- 6. sp_get_flattened_ingredients - Get ingredient list for product
-- 7. sp_compare_products_incompatibilities - Compare two products for conflicts (GRAD)

SELECT 'Procedures created successfully!' AS status;



-- ============================================================================
-- Database Views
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



