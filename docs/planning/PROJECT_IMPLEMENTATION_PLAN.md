# Inventory Management System - MySQL Implementation Plan
## Prepared/Frozen Meals Manufacturer

---

## 1. PROJECT OVERVIEW

### Domain
A database application for tracking inventory, production, and traceability for a frozen meals manufacturer. The system manages:
- **Products** (finished goods like Steak Dinner, Mac & Cheese)
- **Ingredients** (atomic and compound with one-level composition)
- **Suppliers** (who provide ingredients with formulations and pricing)
- **Production Batches** (with lot-level traceability)
- **Inventory Management** (with expiration tracking and FEFO)
- **Recall/Traceability** (track which products used which ingredient lots)

### Technology Stack
- **Database**: MySQL/MariaDB
- **Client**: JDBC (Java) or Python
- **Interface**: Menu-driven CLI
- **No ORM allowed**

---

## 2. DATABASE DESIGN

### 2.1 Core Entities

#### **Users & Roles**
- `Users` - user_id, username, password_hash, role (manufacturer/supplier/viewer), created_at
- `Manufacturers` - manufacturer_id, user_id, name, facility_address
- `Suppliers` - supplier_id, user_id, name, contact_info

#### **Products**
- `Categories` - category_id, name (Dinners, Sides, Desserts)
- `Products` - product_id, manufacturer_id, category_id, name, standard_batch_size, created_at
- `RecipePlans` - plan_id, product_id, version_number, created_at, is_active
- `RecipePlanIngredients` - plan_id, ingredient_id, quantity_oz, sequence_order

#### **Ingredients**
- `Ingredients` - ingredient_id, name, type (atomic/compound), description
- `IngredientComposition` - parent_ingredient_id, child_ingredient_id, quantity_oz
- `SuppliersIngredients` - supplier_id, ingredient_id, can_supply (relationship)
- `DoNotCombine` - ingredient_a_id, ingredient_b_id (bidirectional incompatibility)

#### **Formulations** (Supplier-specific ingredient versions)
- `Formulations` - formulation_id, supplier_id, ingredient_id, pack_size_oz, price_per_pack, effective_from, effective_to, is_active
- `FormulationMaterials` - formulation_id, material_ingredient_id, quantity_oz

#### **Inventory - Ingredient Batches**
- `IngredientBatches` - 
  - batch_id (PK, auto-increment)
  - lot_number (unique, computed: ingredientId-supplierId-batchId)
  - ingredient_id
  - supplier_id
  - quantity_oz (current on-hand)
  - initial_quantity_oz
  - cost_per_unit
  - expiration_date
  - intake_date
  - created_at

#### **Inventory - Product Batches**
- `ProductBatches` - 
  - batch_id (PK, auto-increment)
  - lot_number (unique, computed: productId-manufacturerId-batchId)
  - product_id
  - manufacturer_id
  - plan_id (recipe plan used)
  - produced_units
  - total_cost
  - unit_cost
  - expiration_date
  - production_date
  - created_at

#### **Traceability**
- `ProductBatchConsumption` - 
  - consumption_id
  - product_batch_id
  - ingredient_batch_id (lot consumed)
  - quantity_consumed_oz
  - consumed_at

### 2.2 Key Relationships

```
Users 1:1 → Manufacturers (one manufacturer per user)
Users 1:1 → Suppliers (one supplier per user)

Manufacturers 1:N → Products (manufacturer owns products)
Products N:1 → Categories

Products 1:N → RecipePlans (versioned recipes)
RecipePlans 1:N → RecipePlanIngredients (BOM)

Ingredients N:M → Suppliers (via SuppliersIngredients)
Suppliers 1:N → Formulations (supplier's ingredient versions)
Formulations 1:N → FormulationMaterials (if compound)

Ingredients 1:N → IngredientComposition (parent-child materials)
Ingredients N:M → DoNotCombine (self-referencing)

Suppliers 1:N → IngredientBatches (supplier provides batches)
Ingredients 1:N → IngredientBatches

Manufacturers 1:N → ProductBatches
Products 1:N → ProductBatches
RecipePlans 1:N → ProductBatches

ProductBatches 1:N → ProductBatchConsumption
IngredientBatches 1:N → ProductBatchConsumption (many-to-many through)
```

---

## 3. IMPLEMENTATION PHASES

### Phase 1: Database Schema (Week 1)
**Files to create:**
- `schema.sql` - All table definitions with constraints
- `indexes.sql` - Performance indexes

**Tasks:**
1. Create all tables with proper data types
2. Define primary keys and foreign keys
3. Add CHECK constraints:
   - Ingredient type IN ('atomic', 'compound')
   - User role IN ('manufacturer', 'supplier', 'viewer')
   - Quantities > 0
   - Expiration dates > intake/production dates
4. Add UNIQUE constraints:
   - lot_number (both ingredient and product batches)
   - username
   - (product_id, version_number) for recipe plans
5. Add indexes for performance:
   - lot_number (for quick lookup)
   - expiration_date (for expiry reports)
   - manufacturer_id, supplier_id (for filtering)

### Phase 2: Triggers (Week 2)
**Files to create:**
- `triggers.sql`

**Required Triggers:**

1. **`trg_ingredient_lot_number`** - BEFORE INSERT on IngredientBatches
   - Auto-compute lot_number = CONCAT(ingredient_id, '-', supplier_id, '-', batch_id)
   - Enforce uniqueness and pattern

2. **`trg_product_lot_number`** - BEFORE INSERT on ProductBatches
   - Auto-compute lot_number = CONCAT(product_id, '-', manufacturer_id, '-', batch_id)

3. **`trg_prevent_expired_consumption`** - BEFORE INSERT on ProductBatchConsumption
   - Check if ingredient_batch expiration_date < NOW()
   - SIGNAL error if expired

4. **`trg_update_ingredient_inventory`** - AFTER INSERT on ProductBatchConsumption
   - Decrement IngredientBatches.quantity_oz by quantity_consumed_oz

5. **`trg_validate_intake_expiration`** - BEFORE INSERT on IngredientBatches
   - Reject if expiration_date < intake_date + INTERVAL 90 DAY
   - SIGNAL error with message

6. **`trg_validate_compound_composition`** - BEFORE INSERT on IngredientComposition
   - Ensure no grandchildren (materials of materials)
   - Prevent cycles

### Phase 3: Stored Procedures (Week 3)
**Files to create:**
- `procedures.sql`

**Required Procedures:**

1. **`sp_create_product_batch`**
   ```sql
   IN p_product_id, p_manufacturer_id, p_plan_id, 
   IN p_produced_units, 
   IN p_ingredient_lots JSON (array of {ingredient_batch_id, quantity_oz})
   OUT p_product_batch_id, OUT p_total_cost, OUT p_status_message
   ```
   - Validate produced_units is multiple of standard_batch_size
   - Check all ingredient lots have sufficient quantity and not expired
   - Create ProductBatch record
   - Insert ProductBatchConsumption records
   - Calculate total_cost from consumed lots
   - Compute unit_cost = total_cost / produced_units
   - Use transaction with ROLLBACK on error

2. **`sp_create_product_batch_fefo`** (GRAD)
   - Same as above but auto-selects ingredient lots using FEFO
   - For each ingredient in recipe, SELECT lots ORDER BY expiration_date ASC
   - Accumulate quantity until requirement met

3. **`sp_trace_recall`** (GRAD)
   ```sql
   IN p_ingredient_id OR p_lot_number,
   IN p_date_window_days (default 20)
   OUT result_set of affected product_batch_lot_numbers
   ```
   - Find all IngredientBatches matching criteria
   - JOIN ProductBatchConsumption to find product batches
   - Filter by date window
   - Return distinct product lot numbers

4. **`sp_evaluate_health_risk`**
   ```sql
   IN p_ingredient_list (comma-separated ingredient_ids)
   OUT p_has_conflict BOOLEAN, OUT p_conflicts TEXT
   ```
   - Check if any pair in ingredient_list exists in DoNotCombine
   - Return conflict details

5. **`sp_register_user`**
   ```sql
   IN p_username, p_password, p_role, p_name, p_additional_info
   OUT p_user_id, OUT p_entity_id (manufacturer_id or supplier_id)
   ```
   - Insert into Users
   - Insert into Manufacturers or Suppliers based on role
   - Use transaction

### Phase 4: Views (Week 3)
**Files to create:**
- `views.sql`

**Required Views:**

1. **`v_active_formulations`**
   - Join Formulations with Suppliers and Ingredients
   - WHERE is_active = TRUE OR (NOW() BETWEEN effective_from AND effective_to)

2. **`v_flattened_product_bom`**
   - For each product's active recipe plan
   - List all ingredients (expand compound ingredients one level)
   - Show total contribution quantity
   - ORDER BY quantity DESC

3. **`v_health_risk_violations`**
   - ProductBatches created in last 30 days
   - That have do-not-combine ingredient pairs
   - Show product_batch_id, lot_number, conflicting ingredients

4. **`v_inventory_on_hand`**
   - All ingredient batches with current quantity > 0
   - Show ingredient name, supplier name, lot_number, quantity, expiration

5. **`v_nearly_out_of_stock`** (Manufacturer-specific)
   - Ingredients where SUM(quantity_oz) < product's standard_batch_size
   - Join to recipes to find required ingredients

6. **`v_almost_expired_lots`**
   - IngredientBatches where expiration_date <= NOW() + INTERVAL 10 DAY
   - AND quantity_oz > 0

### Phase 5: Required Queries (Week 4)
**Files to create:**
- `queries.sql`

**Implement these 5 queries:**

1. **Query 1**: Ingredients and lot numbers for last batch of Steak Dinner (100) by MFG001
   ```sql
   SELECT i.name, ib.lot_number
   FROM ProductBatches pb
   JOIN ProductBatchConsumption pbc ON pb.batch_id = pbc.product_batch_id
   JOIN IngredientBatches ib ON pbc.ingredient_batch_id = ib.batch_id
   JOIN Ingredients i ON ib.ingredient_id = i.ingredient_id
   WHERE pb.product_id = 100 
     AND pb.manufacturer_id = 'MFG001'
   ORDER BY pb.production_date DESC
   LIMIT 1;
   ```

2. **Query 2**: For MFG002, all suppliers and total spent
   ```sql
   SELECT s.name, SUM(pbc.quantity_consumed_oz * ib.cost_per_unit) as total_spent
   FROM ProductBatches pb
   JOIN ProductBatchConsumption pbc ON pb.batch_id = pbc.product_batch_id
   JOIN IngredientBatches ib ON pbc.ingredient_batch_id = ib.batch_id
   JOIN Suppliers s ON ib.supplier_id = s.supplier_id
   WHERE pb.manufacturer_id = 'MFG002'
   GROUP BY s.supplier_id, s.name;
   ```

3. **Query 3**: Unit cost for lot 100-MFG001-B0901
   ```sql
   SELECT unit_cost
   FROM ProductBatches
   WHERE lot_number = '100-MFG001-B0901';
   ```

4. **Query 4**: Ingredients that conflict with those in lot 100-MFG001-B0901
   ```sql
   WITH ProductIngredients AS (
     SELECT DISTINCT i.ingredient_id
     FROM ProductBatches pb
     JOIN ProductBatchConsumption pbc ON pb.batch_id = pbc.product_batch_id
     JOIN IngredientBatches ib ON pbc.ingredient_batch_id = ib.batch_id
     JOIN Ingredients i ON ib.ingredient_id = i.ingredient_id
     WHERE pb.lot_number = '100-MFG001-B0901'
   )
   SELECT DISTINCT i.name
   FROM DoNotCombine dnc
   JOIN Ingredients i ON (
     (dnc.ingredient_a_id = i.ingredient_id AND dnc.ingredient_b_id IN (SELECT ingredient_id FROM ProductIngredients))
     OR
     (dnc.ingredient_b_id = i.ingredient_id AND dnc.ingredient_a_id IN (SELECT ingredient_id FROM ProductIngredients))
   )
   WHERE i.ingredient_id NOT IN (SELECT ingredient_id FROM ProductIngredients);
   ```

5. **Query 5**: Manufacturers that supplier James Miller (21) has NOT supplied to
   ```sql
   SELECT m.name
   FROM Manufacturers m
   WHERE m.manufacturer_id NOT IN (
     SELECT DISTINCT pb.manufacturer_id
     FROM ProductBatches pb
     JOIN ProductBatchConsumption pbc ON pb.batch_id = pbc.product_batch_id
     JOIN IngredientBatches ib ON pbc.ingredient_batch_id = ib.batch_id
     WHERE ib.supplier_id = 21
   );
   ```

### Phase 6: Application Layer (Week 5-6)
**Files to create:**
- `app.py` (or `App.java`) - Main application
- `db_connection.py` - Database connection handler
- `models/` - Data access layer
  - `user_dao.py`
  - `manufacturer_dao.py`
  - `supplier_dao.py`
  - `product_dao.py`
  - `ingredient_dao.py`
  - `batch_dao.py`
- `ui/` - Menu system
  - `login_menu.py`
  - `manufacturer_menu.py`
  - `supplier_menu.py`
  - `viewer_menu.py`
  - `query_menu.py`
- `utils/` - Helper functions
  - `validation.py`
  - `formatting.py`

**Application Structure:**

```python
# Main flow
1. Login/Register screen
2. Role selection (if new user) or auto-detect role
3. Role-specific menu:

   MANUFACTURER MENU:
   1. Manage Products
      a. Create/Update Product
      b. Set Standard Batch Size
   2. Manage Recipes
      a. Create/Update Recipe Plan
      b. View Recipe Versions
      c. Set Active Recipe
   3. Inventory Management
      a. Record Ingredient Receipt
      b. View On-Hand Inventory
   4. Production
      a. Create Product Batch (manual lot selection)
      b. Create Product Batch (FEFO auto-select) [GRAD]
   5. Reports
      a. On-Hand by Item/Lot
      b. Nearly Out of Stock
      c. Almost Expired Lots
      d. Batch Cost Summary
      e. Recall/Traceability [GRAD]
   6. Logout

   SUPPLIER MENU:
   1. Manage Ingredients Supplied
      a. Add Ingredient to Catalog
      b. Remove Ingredient from Catalog
   2. Manage Formulations
      a. Create/Update Ingredient Definition
      b. Set Pricing
      c. Define Composition (if compound)
   3. Manage Do-Not-Combine List [GRAD]
      a. Add Incompatibility Rule
      b. View Current Rules
   4. Inventory
      a. Create Ingredient Batch (Receive Lot)
      b. View Batches
   5. Logout

   VIEWER MENU:
   1. Browse Products
      a. By Manufacturer
      b. By Category
   2. Product Details
      a. View Ingredient List (flattened, ordered by quantity)
   3. Compare Products for Incompatibilities [GRAD]
   4. Logout

   QUERY MENU (accessible from main screen):
   1. Query 1: Last batch ingredients for Steak Dinner
   2. Query 2: Supplier spending by manufacturer
   3. Query 3: Unit cost for specific lot
   4. Query 4: Conflicting ingredients for lot
   5. Query 5: Manufacturers not supplied by supplier
   6. Back
```

### Phase 7: Sample Data (Week 6)
**Files to create:**
- `sample_data.sql`

**Populate with:**
- 3 Manufacturers (MFG001, MFG002, MFG003)
- 5 Suppliers (SUP001-SUP005, including James Miller #21)
- 3 Categories (Dinners, Sides, Desserts)
- 10 Products (including Steak Dinner #100)
- 20 Atomic Ingredients (salt, pepper, beef, etc.)
- 10 Compound Ingredients (Seasoning Blend, Tomato Sauce, etc.)
- 5-10 Do-Not-Combine pairs
- 30+ Ingredient Batches
- 15+ Product Batches (including 100-MFG001-B0901)
- Ensure traceability data exists for recall testing

### Phase 8: Testing & Validation (Week 7)
**Files to create:**
- `test_cases.sql` - Test scenarios
- `README.md` - Complete documentation

**Test Scenarios:**
1. ✅ User registration and login for all roles
2. ✅ Manufacturer creates product and recipe
3. ✅ Supplier creates ingredient batch (valid and invalid expiration)
4. ✅ Product batch creation with manual lot selection
5. ✅ Product batch creation with FEFO auto-select
6. ✅ Attempt to consume expired lot (should fail)
7. ✅ Nearly out-of-stock report
8. ✅ Almost-expired report
9. ✅ Cost calculation for batch
10. ✅ Recall traceability query
11. ✅ Do-not-combine warning on batch creation
12. ✅ Access control (manufacturer can't access other manufacturer's products)
13. ✅ All 5 required queries return correct results
14. ✅ Ingredient list generation with proper ordering

---

## 4. CONSTRAINTS & NORMALIZATION

### 4.1 Functional Dependencies
Document in final report:
- `user_id → role, username`
- `manufacturer_id → name, facility_address`
- `product_id → manufacturer_id, category_id, name, standard_batch_size`
- `lot_number → batch details` (for both ingredient and product)
- `plan_id, ingredient_id → quantity_oz`
- `formulation_id → supplier_id, ingredient_id, pricing`

### 4.2 Normalization
- All tables should be in **BCNF** or **3NF**
- No transitive dependencies
- Document any denormalization decisions (e.g., storing unit_cost in ProductBatches for performance)

### 4.3 Constraints Implementation

**Database-level constraints:**
- Primary keys, foreign keys
- UNIQUE constraints on lot_numbers, usernames
- CHECK constraints on quantities, dates, enums
- Triggers for lot number generation, expiration validation, inventory updates

**Application-level constraints:**
- Access control (manufacturers can only access their products)
- Integer multiple validation for batch sizes
- FEFO lot selection logic
- Complex do-not-combine checking across nested ingredients

---

## 5. DELIVERABLES CHECKLIST

### Deliverable 1 (Preliminary - Sep 28)
- [ ] ER Diagram (draw.io, Lucidchart, or similar)
- [ ] Preliminary relational schema
- [ ] Initial report (1-2 pages)

### Deliverable 2 (Full Implementation - Nov 2)
- [ ] Updated ER Diagram with improvements documented
- [ ] `schema.sql` - Tables, constraints, procedures, triggers
- [ ] `sample_data.sql` - Sample data population
- [ ] Source code (Java/Python with JDBC/pymysql)
- [ ] Executable with compilation instructions
- [ ] `README.txt` - Team members, setup instructions
- [ ] Final report (max 4 pages + appendices):
  - Functional dependencies
  - Normalization analysis
  - Constraints discussion (DB vs application)
  - Appendices with ER diagram, sample queries

### Deliverable 3 (Demo - TBA)
- [ ] Book demo timeslot
- [ ] Prepare test scenarios
- [ ] Working application for live demo

---

## 6. DEVELOPMENT TIMELINE

| Week | Tasks | Deliverables |
|------|-------|--------------|
| 1 | Database design, ER diagram, preliminary schema | Deliverable 1 |
| 2 | Complete schema.sql, implement triggers | triggers.sql |
| 3 | Implement stored procedures, create views | procedures.sql, views.sql |
| 4 | Implement required queries, start application layer | queries.sql, app skeleton |
| 5 | Complete application UI and menus | Full working UI |
| 6 | Sample data, testing, bug fixes | sample_data.sql |
| 7 | Final testing, documentation, report | Deliverable 2 |
| 8 | Demo preparation and presentation | Deliverable 3 |

---

## 7. NEXT STEPS

1. **Create ER Diagram** using draw.io or similar tool
2. **Write schema.sql** with all table definitions
3. **Set up local MySQL database** for development
4. **Create Git repository** for version control
5. **Start implementing core tables** and test with basic inserts
6. **Iterate on design** based on testing

---

## 8. CRITICAL BUSINESS RULES TO IMPLEMENT

1. ✅ Lot numbers must follow pattern: `<entityId>-<ownerId>-<batchId>`
2. ✅ Ingredient expiration must be ≥ intake_date + 90 days
3. ✅ Product batch units must be integer multiple of standard_batch_size
4. ✅ Cannot consume expired ingredient lots
5. ✅ Compound ingredients have only ONE level of composition (no grandchildren)
6. ✅ FEFO: prefer earliest-expiring lots when auto-selecting
7. ✅ Almost-expired threshold: 10 days
8. ✅ Recall window: 20 days
9. ✅ Nearly-out-of-stock: on_hand < standard_batch_size
10. ✅ Manufacturers can only manage their own products
11. ✅ Suppliers can only create batches for ingredients they supply
12. ✅ Do-not-combine checking on batch creation (warn or block)

---

## 9. TECHNOLOGIES & TOOLS

### Required
- **MySQL 8.0+** or MariaDB 10.5+
- **Python 3.8+** with `mysql-connector-python` or `pymysql`
  - OR **Java 11+** with JDBC MySQL Connector
- **Git** for version control

### Recommended
- **MySQL Workbench** for database design and testing
- **DBeaver** or **DataGrip** as alternative IDE
- **draw.io** for ER diagrams
- **VS Code** or **IntelliJ IDEA** for development

---

## 10. GRADING CRITERIA

| Component | Weight | Focus |
|-----------|--------|-------|
| Original ER Diagram | 10% | Completeness, correct relationships |
| Revised ER Diagram | 15% | Improvements, justification |
| Report & Documentation | 35% | FDs, normalization, constraints discussion |
| Demo & Test Cases | 40% | Functionality, correctness, edge cases |
| Peer Review | Variable | Team contribution assessment |

**Key Assessment Areas:**
- How well constraints are implemented in DBMS vs application code
- Proper use of triggers, procedures, and views
- Normalization and schema quality
- Traceability and recall functionality
- FEFO implementation (grad)
- Do-not-combine checking (grad)

---

## QUESTIONS TO RESOLVE

1. Should `batch_id` in lot numbers be auto-incrementing integers or formatted strings?
2. How to handle timezone for dates (UTC vs local)?
3. Should we soft-delete batches or hard-delete?
4. Allow negative inventory adjustments?
5. Track inventory adjustments separately from consumption?
6. Store passwords as plain text or hashed (recommend bcrypt)?

---

**Next: Start with ER Diagram design and schema.sql creation!**



