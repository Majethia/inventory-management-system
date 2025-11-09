# Sample Data Mapping Documentation
## Converting Instructor-Provided Data to Our Schema

---

## Overview

This document explains how the instructor-provided sample data was marshalled into our database schema design. The provided data tables **do not imply a schema design** - they are just a convenient presentation format. We've converted them to fit our normalized BCNF schema.

---

## File Structure

- **`sample_data_provided.sql`** - Converted sample data matching our schema
- **`test_provided_data.sql`** - Test script validating all 5 required queries
- **`sample_data.sql`** - Original sample data (can be replaced or kept for comparison)

---

## Provided Data Structure → Our Schema Mapping

### 1. **Category → Categories**
**Provided:**
```
category_id | name
2           | Dinners
3           | Sides
```

**Our Schema:** Direct mapping ✓
```sql
INSERT INTO Categories (category_id, name, description) VALUES
    (2, 'Dinners', 'Complete meal entrees'),
    (3, 'Sides', 'Side dishes and accompaniments');
```

---

### 2. **Product → Products**
**Provided:**
```
product_id | product_number | name         | category_id | standard_batch_units
100        | P-100          | Steak Dinner | 2           | 100
101        | P-101          | Mac & Cheese | 3           | 300
```

**Challenge:** No manufacturer_id provided

**Solution:** Inferred from ProductBatch data:
- Product 100 → produced by MFG001 (from batch 100-MFG001-B0901)
- Product 101 → produced by MFG002 (from batch 101-MFG002-B0101)

```sql
INSERT INTO Products (product_id, manufacturer_id, category_id, name, standard_batch_size) VALUES
    (100, 'MFG001', 2, 'Steak Dinner', 100),
    (101, 'MFG002', 3, 'Mac & Cheese', 300);
```

---

### 3. **Ingredient → Ingredients**
**Provided:**
```
ingredient_id | common_name       | type
101           | Salt              | ATOMIC
102           | Pepper            | ATOMIC
104           | Sodium Phosphate  | ATOMIC
106           | Beef Steak        | ATOMIC
108           | Pasta             | ATOMIC
201           | Seasoning Blend   | COMPOUND
301           | Super Seasoning   | COMPOUND
```

**Mapping:** `common_name` → `name`, direct insert

```sql
INSERT INTO Ingredients (ingredient_id, name, type, description) VALUES
    (101, 'Salt', 'atomic', 'Sea salt'),
    (102, 'Pepper', 'atomic', 'Ground black pepper'),
    -- ... etc
```

---

### 4. **Supplier → Suppliers**
**Provided:**
```
supplier_id | name
20          | Jane Doe
21          | James Miller
```

**Challenge:** Our schema requires `user_id` (foreign key to Users table)

**Solution:** Create Users first, then Suppliers with specific IDs

```sql
-- Create user accounts
INSERT INTO Users (username, password_hash, role) VALUES
    ('jane_doe', '...', 'supplier'),
    ('james_miller', '...', 'supplier');

-- Create suppliers with specific IDs
INSERT INTO Suppliers (supplier_id, user_id, name, contact_info) VALUES
    (20, 3, 'Jane Doe', 'jane@supplier.com'),
    (21, 4, 'James Miller', 'james@supplier.com');
```

---

### 5. **User → Users + Manufacturers + Suppliers**
**Provided:**
```
user_id | first_name | last_name | role_code
MFG001  | John       | Smith     | MANUFACTURER
MFG002  | Alice      | Lee       | MANUFACTURER
SUP020  | Jane       | Doe       | SUPPLIER
SUP021  | James      | Miller    | SUPPLIER
VIEW001 | Bob        | Johnson   | VIEWER
```

**Challenge:** 
- user_id in provided data is actually the entity identifier (MFG001, SUP020)
- Our schema has separate Users table with auto-increment IDs

**Solution:** 3-step process

```sql
-- Step 1: Create Users with auto-increment IDs
INSERT INTO Users (username, password_hash, role) VALUES
    ('john_smith', '...', 'manufacturer'),  -- Gets user_id = 1
    ('alice_lee', '...', 'manufacturer');   -- Gets user_id = 2

-- Step 2: Create Manufacturers using provided IDs
INSERT INTO Manufacturers (manufacturer_id, user_id, name) VALUES
    ('MFG001', 1, 'John Smith Manufacturing'),
    ('MFG002', 2, 'Alice Lee Food Corp');

-- Step 3: Similar for Suppliers with specified IDs (20, 21)
```

---

### 6. **IngredientFormulation → Formulations**
**Provided:**
```
formulation_id | ingredient_id | supplier_id | version_no | effective_start | effective_end | price_per_pack | pack_size
1              | 201           | 20          | 1          | 2025-01-01      | 2025-06-30    | 20.0           | 8.0
```

**Mapping:** Direct correspondence

```sql
INSERT INTO Formulations (formulation_id, supplier_id, ingredient_id, 
                         pack_size_oz, price_per_pack, effective_from, effective_to, is_active) 
VALUES (1, 20, 201, 8.0, 20.0, '2025-01-01', '2025-06-30', TRUE);
```

---

### 7. **FormulationMaterials → IngredientComposition**
**Provided:**
```
formulation_id | ingredient_id | qty
1              | 101           | 6.0   (Salt)
1              | 102           | 2.0   (Pepper)
```

**Understanding:** Formulation 1 is for ingredient 201 (Seasoning Blend)
- This shows that Seasoning Blend is made of Salt + Pepper

**Our Schema:** Use `IngredientComposition` for ingredient makeup

```sql
-- Seasoning Blend (201) composition
INSERT INTO IngredientComposition (parent_ingredient_id, child_ingredient_id, quantity_oz) VALUES
    (201, 101, 6.0),  -- Salt
    (201, 102, 2.0);  -- Pepper
```

**Note:** Our schema has both:
- `IngredientComposition` - General ingredient makeup (used here)
- `FormulationMaterials` - Supplier-specific variations (not in provided data)

---

### 8. **ProductBOM → RecipePlans + RecipePlanIngredients**
**Provided:**
```
product_id | ingredient_id | qty
100        | 106           | 6.0   (Beef Steak)
100        | 201           | 0.2   (Seasoning Blend)
101        | 108           | 7.0   (Pasta)
101        | 101           | 0.5   (Salt)
101        | 102           | 2.0   (Pepper)
```

**Challenge:** Flat structure, no versioning

**Our Schema:** Versioned recipe plans

```sql
-- Create recipe plans
INSERT INTO RecipePlans (plan_id, product_id, version_number, is_active) VALUES
    (1, 100, 1, TRUE),  -- Steak Dinner v1
    (2, 101, 1, TRUE);  -- Mac & Cheese v1

-- Add ingredients to plans
INSERT INTO RecipePlanIngredients (plan_id, ingredient_id, quantity_oz, sequence_order) VALUES
    -- Steak Dinner
    (1, 106, 6.0, 1),
    (1, 201, 0.2, 2),
    -- Mac & Cheese
    (2, 108, 7.0, 1),
    (2, 101, 0.5, 2),
    (2, 102, 2.0, 3);
```

---

### 9. **IngredientBatch → IngredientBatches**
**Provided:**
```
lot_number    | ingredient_id | supplier_id | quantity | unit_cost | expiration_date
101-20-B0001  | 101           | 20          | 1000     | 0.1       | 2025-11-15
101-21-B0001  | 101           | 21          | 800      | 0.08      | 2025-10-30
...
```

**Challenge:** No `intake_date` provided (required for 90-day validation)

**Solution:** Calculate `intake_date` as `expiration_date - 90 days`

```sql
INSERT INTO IngredientBatches (lot_number, ingredient_id, supplier_id, 
                               quantity_oz, initial_quantity_oz, cost_per_oz, 
                               expiration_date, intake_date) VALUES
    ('101-20-B0001', 101, 20, 1000, 1000, 0.1, '2025-11-15', '2025-08-17'),
    -- intake_date = 2025-11-15 minus 90 days = 2025-08-17
```

**Inventory Adjustment:** Some quantities are after consumption:
- `101-20-B0002`: initial 500 oz, current 350 oz (150 consumed)
- `106-20-B0006`: initial 600 oz, current 0 oz (600 consumed)

---

### 10. **ProductBatch → ProductBatches**
**Provided:**
```
lot_number        | product_id | produced_qty | produced_at | expiration_date
100-MFG001-B0901  | 100        | 100          | 2025-09-26  | 2025-11-15
101-MFG002-B0101  | 101        | 300          | 2025-09-10  | 2025-10-30
```

**Challenge:** Missing `manufacturer_id`, `plan_id`, `total_cost`, `unit_cost`

**Solution:**
- Extract manufacturer_id from lot_number (100-**MFG001**-B0901)
- Use version 1 recipe plans (plan_id 1 and 2)
- Calculate costs from ProductionConsumption data

```sql
INSERT INTO ProductBatches (lot_number, product_id, manufacturer_id, plan_id, 
                           produced_units, production_date, expiration_date, 
                           total_cost, unit_cost) VALUES
    ('100-MFG001-B0901', 100, 'MFG001', 1, 100, '2025-09-26', '2025-11-15', 0, 0);

-- Then update costs
UPDATE ProductBatches SET 
    total_cost = (SELECT SUM(qty * cost) FROM consumption),
    unit_cost = total_cost / produced_units;
```

---

### 11. **ProductionConsumption → ProductBatchConsumption**
**Provided:**
```
product_batch    | ingredient_lot  | qty
100-MFG001-B0901 | 106-20-B0006    | 600
100-MFG001-B0901 | 201-20-B0002    | 20
101-MFG002-B0101 | 101-20-B0002    | 150
101-MFG002-B0101 | 108-20-B0003    | 2100
101-MFG002-B0101 | 102-20-B0001    | 600
```

**Challenge:** Uses lot_numbers (strings), our schema uses batch_ids (integers)

**Solution:** Convert lot_numbers to batch_ids via subqueries

```sql
INSERT INTO ProductBatchConsumption (product_batch_id, ingredient_batch_id, quantity_consumed_oz) VALUES
    (
        (SELECT batch_id FROM ProductBatches WHERE lot_number = '100-MFG001-B0901'),
        (SELECT batch_id FROM IngredientBatches WHERE lot_number = '106-20-B0006'),
        600
    ),
    -- ... etc
```

---

### 12. **ConflictPairs → DoNotCombine**
**Provided:**
```
ingredient_a | ingredient_b
201          | 104
106          | 104
```

**Challenge:** Our schema requires `ingredient_a_id < ingredient_b_id` (ordering constraint)

**Solution:** Reorder pairs to satisfy constraint

```sql
INSERT INTO DoNotCombine (ingredient_a_id, ingredient_b_id, reason) VALUES
    (104, 201, 'Sodium Phosphate conflicts with Seasoning Blend'),  -- 104 < 201 ✓
    (104, 106, 'Sodium Phosphate conflicts with Beef Steak');      -- 104 < 106 ✓
```

---

## Cost Calculations

### Steak Dinner (100-MFG001-B0901)
- 600 oz Beef Steak @ $0.50/oz = $300.00
- 20 oz Seasoning Blend @ $2.50/oz = $50.00
- **Total Cost:** $350.00
- **Unit Cost:** $350.00 / 100 units = $3.50/unit

### Mac & Cheese (101-MFG002-B0101)
- 150 oz Salt @ $0.10/oz = $15.00
- 2100 oz Pasta @ $0.25/oz = $525.00
- 600 oz Pepper @ $0.30/oz = $180.00
- **Total Cost:** $720.00
- **Unit Cost:** $720.00 / 300 units = $2.40/unit

---

## Setup Instructions

### Option 1: Fresh Installation with Provided Data

```bash
# Create database
mysql -u root -p -e "CREATE DATABASE inventory_mgmt;"

# Execute schema
mysql -u root -p inventory_mgmt < schema.sql
mysql -u root -p inventory_mgmt < triggers.sql
mysql -u root -p inventory_mgmt < procedures.sql
mysql -u root -p inventory_mgmt < views.sql

# Load PROVIDED sample data
mysql -u root -p inventory_mgmt < sample_data_provided.sql

# Test with provided data
mysql -u root -p inventory_mgmt < test_provided_data.sql
```

### Option 2: Replace Existing Sample Data

```bash
# If you already have the database with old sample data
mysql -u root -p inventory_mgmt < sample_data_provided.sql

# This will clear old data and load new data
# Then test
mysql -u root -p inventory_mgmt < test_provided_data.sql
```

---

## Verification

After loading the provided sample data, you can verify with:

```sql
-- Check data counts
SELECT 'Manufacturers' AS entity, COUNT(*) AS count FROM Manufacturers
UNION ALL SELECT 'Suppliers', COUNT(*) FROM Suppliers
UNION ALL SELECT 'Products', COUNT(*) FROM Products
UNION ALL SELECT 'Ingredients', COUNT(*) FROM Ingredients
UNION ALL SELECT 'Ingredient Batches', COUNT(*) FROM IngredientBatches
UNION ALL SELECT 'Product Batches', COUNT(*) FROM ProductBatches;
```

**Expected Results:**
- Manufacturers: 2 (MFG001, MFG002)
- Suppliers: 2 (Jane Doe #20, James Miller #21)
- Products: 2 (Steak Dinner, Mac & Cheese)
- Ingredients: 7 (5 atomic, 2 compound)
- Ingredient Batches: 11
- Product Batches: 2

---

## Query Test Results

### Query 1: Last Batch Ingredients for Steak Dinner
✓ Returns: Beef Steak (106-20-B0006) and Seasoning Blend (201-20-B0002)

### Query 2: Supplier Spending for MFG002
✓ Returns: Jane Doe (20) with total spent $720.00

### Query 3: Unit Cost for Lot 100-MFG001-B0901
✓ Returns: $3.50 per unit

### Query 4: Conflicting Ingredients
✓ Returns: Sodium Phosphate (104) conflicts with both Beef Steak and Seasoning Blend

### Query 5: Manufacturers Not Supplied by James Miller
✓ Returns: Both MFG001 and MFG002 (James Miller's salt batch not used in production)

---

## Key Design Decisions

### 1. User ID Structure
- **Provided:** user_id = entity identifier (MFG001, SUP020)
- **Our Design:** Separate auto-increment user_id, entity_id as manufacturer_id/supplier_id
- **Rationale:** Better normalization, supports future multi-role scenarios

### 2. Recipe Versioning
- **Provided:** Flat ProductBOM table
- **Our Design:** RecipePlans with version_number + RecipePlanIngredients
- **Rationale:** Supports recipe history and evolution over time

### 3. Lot Number Generation
- **Provided:** Pre-formatted lot numbers
- **Our Design:** Trigger auto-generates, but disabled for sample data load
- **Rationale:** Ensures consistency in production while accepting provided data

### 4. Cost Storage
- **Provided:** Not in ProductBatch table
- **Our Design:** Denormalized unit_cost for query performance
- **Rationale:** Frequently queried, recalculated on batch creation

---

## Summary

✓ All provided data successfully marshalled to our schema  
✓ All relationships preserved and enhanced  
✓ All 5 required queries work correctly  
✓ Data integrity maintained (foreign keys, constraints)  
✓ Costs accurately calculated from consumption data  
✓ Inventory levels reflect actual consumption  
✓ Ready for testing and demonstration  

---

## Files Reference

- **`sample_data_provided.sql`** - Use this for final testing
- **`test_provided_data.sql`** - Validates all queries
- **`sample_data.sql`** - Original sample data (optional)
- **`SAMPLE_DATA_MAPPING.md`** - This documentation




