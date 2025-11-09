# Inventory Management System for Prepared/Frozen Meals Manufacturer
## CSC540 Database Application Project

---

## Team Members
- [Add team member names here]

---

## Project Overview

This database application manages the complete inventory and production lifecycle for a frozen meals manufacturer, including:
- **Product Management**: Define products with recipes (Bills of Materials)
- **Ingredient Tracking**: Both atomic and compound ingredients with one-level composition
- **Supplier Management**: Multiple suppliers with formulations and pricing
- **Production Batches**: Track lot-level production with full traceability
- **Inventory Control**: FEFO (First-Expired-First-Out) inventory management
- **Recall Traceability**: Track which products used specific ingredient lots
- **Health Risk Management**: Do-not-combine ingredient incompatibility checking

---

## Technology Stack

- **Database**: MySQL 8.0+ / MariaDB 10.5+
- **Application**: Python 3.8+ with `mysql-connector-python`
- **Interface**: Command-line menu-driven application

---

## Database Setup Instructions

### Prerequisites

1. Install MySQL or MariaDB
2. Install Python 3.8 or higher
3. Install required Python packages:
   ```bash
   pip install mysql-connector-python
   ```

### Database Creation

1. **Create the database:**
   ```sql
   CREATE DATABASE inventory_mgmt;
   USE inventory_mgmt;
   ```

2. **Execute SQL files in order:**
   ```bash
   # On Linux/Mac:
   mysql -u your_username -p inventory_mgmt < schema.sql
   mysql -u your_username -p inventory_mgmt < triggers.sql
   mysql -u your_username -p inventory_mgmt < procedures.sql
   mysql -u your_username -p inventory_mgmt < views.sql
   mysql -u your_username -p inventory_mgmt < sample_data.sql
   
   # On Windows PowerShell:
   Get-Content schema.sql | mysql -u your_username -p inventory_mgmt
   Get-Content triggers.sql | mysql -u your_username -p inventory_mgmt
   Get-Content procedures.sql | mysql -u your_username -p inventory_mgmt
   Get-Content views.sql | mysql -u your_username -p inventory_mgmt
   Get-Content sample_data.sql | mysql -u your_username -p inventory_mgmt
   ```

3. **Verify installation:**
   ```sql
   USE inventory_mgmt;
   SHOW TABLES;
   SELECT * FROM Categories;
   ```

---

## Application Setup

### Configuration

1. **Create database configuration file:**
   Create a file named `db_config.py`:
   ```python
   DB_CONFIG = {
       'host': 'localhost',
       'user': 'your_username',
       'password': 'your_password',
       'database': 'inventory_mgmt',
       'raise_on_warnings': True
   }
   ```

2. **Update connection settings** in `db_connection.py` or set environment variables.

### Running the Application

```bash
python app.py
```

---

## Application Features by Role

### 1. Manufacturer Role

**Login:** `mfg001_user` / `mfg002_user` / `mfg003_user`

**Features:**
- Create and manage product types
- Create and version recipe plans (BOMs)
- Record ingredient receipts (with 90-day expiration validation)
- Create product batches (manual or FEFO auto-selection)
- View inventory reports:
  - On-hand inventory by item/lot
  - Nearly out-of-stock items
  - Almost-expired ingredient lots
  - Batch cost summaries
- Trace recalls by ingredient or lot

### 2. Supplier Role

**Login:** `supplier_acme` / `supplier_bestfood` / `james_miller` / etc.

**Features:**
- Manage ingredients supplied
- Define/update ingredient formulations
- Create ingredient batches (lot intake)
- Maintain do-not-combine incompatibility lists
- Set pricing and pack sizes

### 3. Viewer Role (General Public)

**Login:** `viewer_public`

**Features:**
- Browse product types by manufacturer and category
- Generate ingredient lists for products (flattened, ordered by quantity)
- Compare two products for ingredient incompatibilities

### 4. Query Menu

**Direct access to required project queries:**
1. Last batch ingredients for Steak Dinner (100) by MFG001
2. Supplier spending breakdown for MFG002
3. Unit cost for specific product lot
4. Ingredients that conflict with a product lot
5. Manufacturers not supplied by James Miller (21)

---

## Database Schema Overview

### Core Tables

- **Users, Manufacturers, Suppliers** - User authentication and role management
- **Products, Categories** - Product catalog
- **RecipePlans, RecipePlanIngredients** - Versioned recipes (BOMs)
- **Ingredients** - Atomic and compound ingredients
- **IngredientComposition** - One-level ingredient composition
- **DoNotCombine** - Ingredient incompatibility rules
- **IngredientBatches** - Ingredient inventory with lot tracking
- **ProductBatches** - Finished goods with lot tracking
- **ProductBatchConsumption** - Traceability (which ingredients went into which products)

### Key Business Rules Enforced

✅ **Database-Level Constraints:**
- Lot number auto-generation with pattern `<entityId>-<ownerId>-<batchId>`
- 90-day minimum expiration for ingredient intake
- Product batch size must be multiple of standard batch size
- Prevent consumption of expired ingredient lots
- One-level composition only (no grandchildren)
- Automatic inventory decrement on consumption

✅ **Application-Level Constraints:**
- Role-based access control (manufacturers can only access their products)
- FEFO lot selection logic
- Do-not-combine health risk checking
- Recall traceability computation

---

## Stored Procedures

1. `sp_register_user` - Register user with role-specific entity
2. `sp_create_product_batch` - Create product batch with manual lot selection
3. `sp_create_product_batch_fefo` - Create product batch with FEFO auto-selection (GRAD)
4. `sp_trace_recall` - Find product batches affected by ingredient recall (GRAD)
5. `sp_evaluate_health_risk` - Check for do-not-combine conflicts
6. `sp_get_flattened_ingredients` - Get ingredient list for product
7. `sp_compare_products_incompatibilities` - Compare products for conflicts (GRAD)

---

## Triggers

1. `trg_ingredient_lot_number` - Auto-compute ingredient lot numbers
2. `trg_product_lot_number` - Auto-compute product lot numbers
3. `trg_prevent_expired_consumption` - Block expired ingredient consumption
4. `trg_update_ingredient_inventory` - Maintain on-hand inventory
5. `trg_validate_intake_expiration` - Enforce 90-day expiration rule
6. `trg_validate_compound_composition` - Prevent nested composition
7. `trg_validate_batch_size` - Ensure batch size is multiple of standard
8. `trg_single_active_recipe` - Maintain one active recipe per product
9. `trg_validate_supplier_ingredient` - Ensure supplier authorization

---

## Views

1. `v_active_formulations` - Active supplier formulations with pricing
2. `v_inventory_on_hand` - Current ingredient inventory status
3. `v_nearly_out_of_stock` - Low inventory alerts
4. `v_almost_expired_lots` - Expiring inventory (within 10 days)
5. `v_product_batch_summary` - Product batch details with costs
6. `v_health_risk_violations` - Do-not-combine conflicts (last 30 days)
7. `v_flattened_product_bom` - Ingredient lists for labeling
8. `v_supplier_performance` - Supplier metrics
9. `v_manufacturer_production` - Production metrics
10. `v_recipe_requirements` - Recipe ingredients for active plans

---

## Sample Data

The `sample_data.sql` file populates the database with:
- 3 Manufacturers (MFG001, MFG002, MFG003)
- 5 Suppliers including James Miller (#21)
- 10 Products (including Steak Dinner #100)
- 27 Atomic ingredients + 7 Compound ingredients
- 5 Do-not-combine rules
- 20+ Ingredient batches
- 4 Product batches (including lot 100-MFG001-B0901)

---

## Testing the Application

### Test Scenarios

1. **User Registration & Login**
   - Create new manufacturer/supplier accounts
   - Login with different roles

2. **Product & Recipe Management**
   - Create a new product
   - Define a recipe plan with ingredients
   - Version recipes

3. **Ingredient Intake**
   - Try to receive ingredient with < 90 day expiration (should fail)
   - Receive valid ingredient batch

4. **Production Batch Creation**
   - Manual lot selection
   - FEFO auto-selection
   - Validate batch size requirement
   - Check cost calculations

5. **Inventory Reports**
   - View on-hand inventory
   - Check nearly out-of-stock items
   - View expiring lots

6. **Recall Traceability**
   - Run recall query for an ingredient
   - Verify affected product batches

7. **Health Risk Checking**
   - Create recipe with conflicting ingredients (should warn)
   - Compare products for incompatibilities

8. **Required Queries**
   - Execute all 5 required queries
   - Verify results match expected data

---

## Files Included

### SQL Files
- `schema.sql` - Database schema with all tables
- `triggers.sql` - All database triggers
- `procedures.sql` - All stored procedures
- `views.sql` - All database views
- `queries.sql` - Required project queries
- `sample_data.sql` - Sample data for testing

### Python Application Files
- `app.py` - Main application entry point
- `db_connection.py` - Database connection handler
- `db_config.py` - Database configuration (create this)
- `models/` - Data access layer
  - `user_dao.py` - User operations
  - `manufacturer_dao.py` - Manufacturer operations
  - `supplier_dao.py` - Supplier operations
  - `product_dao.py` - Product operations
  - `batch_dao.py` - Batch operations
- `ui/` - Menu system
  - `login_menu.py` - Login interface
  - `manufacturer_menu.py` - Manufacturer functions
  - `supplier_menu.py` - Supplier functions
  - `viewer_menu.py` - Viewer functions
  - `query_menu.py` - Required queries

### Documentation
- `README.md` - This file
- `PROJECT_IMPLEMENTATION_PLAN.md` - Detailed implementation plan
- `ER_Diagram.pdf` - Entity-Relationship diagram (to be created)
- `REPORT.md` - Final project report (to be created)

---

## Normalization & Functional Dependencies

### Functional Dependencies

Key functional dependencies in the system:
- `user_id → username, role`
- `manufacturer_id → name, facility_address`
- `product_id → manufacturer_id, category_id, name, standard_batch_size`
- `lot_number → batch_id` (for both ingredient and product batches)
- `plan_id, ingredient_id → quantity_oz`
- `ingredient_id, supplier_id → formulation details`

### Normalization Status

All tables are designed to be in **BCNF (Boyce-Codd Normal Form)**:
- No partial dependencies
- No transitive dependencies
- All attributes depend on the key, the whole key, and nothing but the key

**Denormalization decisions:**
- `unit_cost` stored in `ProductBatches` (derived from total_cost / produced_units) for query performance
- This is acceptable as it's recalculated on every batch creation

---

## Known Limitations

1. One-level composition only (no grandchildren in ingredient composition)
2. Cannot split ingredient batches during consumption (all-or-nothing)
3. No support for batch adjustments or corrections after creation
4. Password storage is simplified (hash but no salt in demo)
5. No transaction rollback UI for failed operations

---

## Future Enhancements

- Web-based interface
- Real-time inventory alerts
- Supplier performance dashboards
- Predictive inventory analytics
- Barcode/QR code integration
- Mobile app for warehouse operations

---

## Contact & Support

For questions or issues:
- Post in the project questions forum
- Contact team members (emails above)
- Refer to project requirements document

---

## License

Academic project for CSC540 - Database Management Systems



