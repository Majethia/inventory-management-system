-- ============================================================================
-- CSC540 Project: Stored Procedures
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



