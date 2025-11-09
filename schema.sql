-- ============================================================================
-- CSC540 Project: Inventory Management for Prepared/Frozen Meals Manufacturer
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

