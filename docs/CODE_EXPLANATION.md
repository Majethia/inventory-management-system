# Code Explanation - Step by Step
## Complete Walkthrough of the Inventory Management System

---

## 📚 **Table of Contents**

1. [Database Layer (SQL)](#1-database-layer-sql)
2. [Configuration Layer (Environment)](#2-configuration-layer)
3. [Database Connection Layer](#3-database-connection-layer)
4. [Application Layer (Python)](#4-application-layer)
5. [User Interface Layer (Menus)](#5-user-interface-layer)
6. [Data Flow Examples](#6-data-flow-examples)

---

## 1. DATABASE LAYER (SQL)

### **1.1 Schema (schema.sql) - The Foundation**

#### **Purpose:** Define all 16 tables with relationships and constraints

**Table Creation Order (Important!):**
```sql
-- Step 1: Independent tables (no foreign keys)
Users → Manufacturers, Suppliers → Categories

-- Step 2: Tables with one foreign key
Products (needs Manufacturers, Categories)
Ingredients

-- Step 3: Tables with multiple foreign keys  
RecipePlans (needs Products)
IngredientComposition (needs Ingredients)
SuppliersIngredients (needs Suppliers, Ingredients)

-- Step 4: Complex relationships
RecipePlanIngredients (needs RecipePlans, Ingredients)
IngredientBatches (needs Ingredients, Suppliers)
ProductBatches (needs Products, Manufacturers, RecipePlans)

-- Step 5: Traceability
ProductBatchConsumption (needs ProductBatches, IngredientBatches)
```

**Example - Users Table:**
```sql
CREATE TABLE Users (
    user_id INT AUTO_INCREMENT PRIMARY KEY,    -- Auto-incrementing ID
    username VARCHAR(50) UNIQUE NOT NULL,      -- Login name (unique)
    password_hash VARCHAR(255) NOT NULL,       -- Hashed password
    role ENUM('manufacturer', 'supplier', 'viewer'),  -- User role
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,   -- Audit trail
    INDEX idx_username (username),             -- Fast login lookups
    INDEX idx_role (role)                      -- Filter by role
) ENGINE=InnoDB;  -- Use InnoDB for foreign key support
```

**Key Constraints:**
- `PRIMARY KEY` - Unique identifier
- `UNIQUE` - Prevent duplicate usernames
- `NOT NULL` - Required fields
- `ENUM` - Restrict to specific values
- `FOREIGN KEY` - Enforce relationships
- `CHECK` - Validate data (e.g., quantities > 0)
- `INDEX` - Speed up queries

---

### **1.2 Triggers (triggers.sql) - Business Rules**

#### **Purpose:** Automatically enforce business rules when data changes

**Trigger 1: Auto-Generate Lot Numbers**
```sql
CREATE TRIGGER trg_ingredient_lot_number
BEFORE INSERT ON IngredientBatches
FOR EACH ROW
BEGIN
    -- Pattern: ingredientId-supplierId-batchId
    -- Example: 101-20-B0001
    
    DECLARE next_batch_id INT;
    
    -- Find next batch number for this ingredient-supplier combo
    SELECT COALESCE(MAX(...), 0) + 1 INTO next_batch_id
    FROM IngredientBatches
    WHERE ingredient_id = NEW.ingredient_id 
      AND supplier_id = NEW.supplier_id;
    
    -- Format: 101-20-B0001, 101-20-B0002, etc.
    SET NEW.lot_number = CONCAT(
        NEW.ingredient_id, '-',
        NEW.supplier_id, '-',
        'B', LPAD(next_batch_id, 4, '0')
    );
END
```

**Why this matters:** Ensures consistent lot number format for traceability!

**Trigger 2: Prevent Expired Consumption**
```sql
CREATE TRIGGER trg_prevent_expired_consumption
BEFORE INSERT ON ProductBatchConsumption
FOR EACH ROW
BEGIN
    DECLARE exp_date DATE;
    
    -- Get expiration date of ingredient being consumed
    SELECT expiration_date INTO exp_date
    FROM IngredientBatches
    WHERE batch_id = NEW.ingredient_batch_id;
    
    -- Reject if expired
    IF exp_date < CURDATE() THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Cannot consume expired ingredient';
    END IF;
END
```

**Why this matters:** Food safety! Can't use expired ingredients.

**Trigger 3: Maintain Inventory**
```sql
CREATE TRIGGER trg_update_ingredient_inventory
AFTER INSERT ON ProductBatchConsumption
FOR EACH ROW
BEGIN
    -- Automatically reduce inventory when ingredients are consumed
    UPDATE IngredientBatches
    SET quantity_oz = quantity_oz - NEW.quantity_consumed_oz
    WHERE batch_id = NEW.ingredient_batch_id;
END
```

**Why this matters:** Keeps inventory counts accurate in real-time!

---

### **1.3 Stored Procedures (procedures.sql) - Complex Operations**

#### **Purpose:** Encapsulate complex multi-step operations

**Procedure 1: Create Product Batch (Manual Selection)**
```sql
CREATE PROCEDURE sp_create_product_batch(
    IN p_product_id INT,
    IN p_manufacturer_id VARCHAR(20),
    IN p_plan_id INT,
    IN p_produced_units INT,
    IN p_ingredient_consumptions JSON,  -- Which lots to use
    OUT p_product_batch_id INT,
    OUT p_lot_number VARCHAR(100),
    OUT p_total_cost DECIMAL(12,2),
    OUT p_status VARCHAR(500)
)
BEGIN
    START TRANSACTION;  -- All-or-nothing operation
    
    -- 1. Validate ownership
    -- 2. Check batch size is multiple of standard
    -- 3. Create ProductBatch record
    -- 4. For each ingredient consumption:
    --    - Verify sufficient quantity
    --    - Record consumption (trigger updates inventory)
    --    - Accumulate cost
    -- 5. Calculate total and unit cost
    -- 6. Update ProductBatch with costs
    
    COMMIT;  -- Save all changes
END
```

**Why this matters:** Production is complex - many validations, cost calculations, inventory updates must happen atomically!

**Procedure 2: FEFO Auto-Selection (Graduate Feature)**
```sql
CREATE PROCEDURE sp_create_product_batch_fefo(...)
BEGIN
    -- For each ingredient in recipe:
    --   1. Find all available batches
    --   2. ORDER BY expiration_date ASC  ← Earliest first!
    --   3. Consume from earliest until requirement met
    --   4. Track minimum expiration (for product expiration)
    
    -- Benefits: Automatic, reduces waste, ensures freshness
END
```

**Why this matters:** FEFO = First-Expired-First-Out. Reduces waste!

**Procedure 3: Trace Recall (Graduate Feature)**
```sql
CREATE PROCEDURE sp_trace_recall(
    IN p_ingredient_id INT,
    IN p_lot_number VARCHAR(100),
    IN p_date_window_days INT
)
BEGIN
    -- Find all product batches that used this ingredient
    -- within the date window (e.g., last 20 days)
    
    SELECT DISTINCT pb.lot_number, pb.production_date, ...
    FROM ProductBatches pb
    JOIN ProductBatchConsumption pbc ON pb.batch_id = pbc.product_batch_id
    JOIN IngredientBatches ib ON pbc.ingredient_batch_id = ib.batch_id
    WHERE ib.ingredient_id = p_ingredient_id
      AND pb.production_date >= DATE_SUB(CURDATE(), INTERVAL p_date_window_days DAY);
END
```

**Why this matters:** Critical for food safety recalls! Must know which products are affected.

---

### **1.4 Views (views.sql) - Pre-Computed Reports**

#### **Purpose:** Simplify complex queries, improve performance

**View 1: Inventory On-Hand**
```sql
CREATE VIEW v_inventory_on_hand AS
SELECT 
    ib.lot_number,
    i.name AS ingredient_name,
    ib.quantity_oz AS on_hand_oz,
    ib.expiration_date,
    DATEDIFF(ib.expiration_date, CURDATE()) AS days_until_expiration,
    CASE 
        WHEN ib.expiration_date < CURDATE() THEN 'EXPIRED'
        WHEN DATEDIFF(ib.expiration_date, CURDATE()) <= 10 THEN 'CRITICAL'
        ELSE 'GOOD'
    END AS expiration_status
FROM IngredientBatches ib
JOIN Ingredients i ON ib.ingredient_id = i.ingredient_id
WHERE ib.quantity_oz > 0;
```

**Why this matters:** Dashboard queries run fast - no complex joins needed at query time!

---

## 2. CONFIGURATION LAYER

### **2.1 Environment Variables (.env)**

#### **Purpose:** Store credentials securely outside source code

**`.env` file:**
```
DB_HOST=localhost
DB_PORT=3306
DB_USER=root
DB_PASSWORD=H@rdik12345    ← Your actual password
DB_NAME=inventory_mgmt
```

**Why separate file?**
- ✅ Security - not in source code
- ✅ Flexibility - easy to change environments
- ✅ Git-safe - can be ignored
- ✅ Team-friendly - each member has own

**`env.example` (safe to share):**
```
DB_PASSWORD=your_mysql_password_here  ← Placeholder
```

---

### **2.2 Dependencies (requirements.txt)**

```
mysql-connector-python>=8.0.0   # MySQL driver for Python
python-dotenv>=0.19.0           # Load environment variables
```

**Installation:**
```bash
pip install -r requirements.txt
```

---

## 3. DATABASE CONNECTION LAYER

### **3.1 db_connection.py - The Bridge**

#### **Purpose:** Manage database connections, provide helper methods

**Key Components:**

**A. Load Configuration:**
```python
from dotenv import load_dotenv
load_dotenv()  # Read .env file

DB_CONFIG = {
    'host': os.getenv('DB_HOST', 'localhost'),
    'password': os.getenv('DB_PASSWORD'),  # From .env
    'database': os.getenv('DB_NAME', 'inventory_mgmt'),
    'auth_plugin': 'mysql_native_password'
}
```

**B. DatabaseConnection Class:**
```python
class DatabaseConnection:
    def __init__(self):
        self.connection = None  # MySQL connection object
        self.cursor = None      # Cursor for executing queries
    
    def connect(self):
        """Establish connection"""
        self.connection = mysql.connector.connect(**DB_CONFIG)
        self.cursor = self.connection.cursor(dictionary=True)
        # dictionary=True → results as {column: value} dicts
    
    def execute_query(self, query, params=None):
        """Run SELECT query, return results"""
        self.cursor.execute(query, params or ())
        return self.cursor.fetchall()  # List of dicts
    
    def execute_update(self, query, params=None):
        """Run INSERT/UPDATE/DELETE"""
        self.cursor.execute(query, params or ())
        self.connection.commit()
        return self.cursor.rowcount  # Number affected
    
    def call_procedure(self, proc_name, args=()):
        """Call stored procedure"""
        self.cursor.callproc(proc_name, args)
        self.connection.commit()
```

**Why this matters:** Centralized database access, prevents SQL injection with parameterized queries!

---

## 4. APPLICATION LAYER

### **4.1 app.py - Main Application**

#### **Purpose:** Control application flow, handle menu navigation

**A. Application Initialization:**
```python
class InventoryApp:
    def __init__(self):
        self.db = DatabaseConnection()     # DB handler
        self.current_user = None           # Logged-in user
        self.current_role = None           # manufacturer/supplier/viewer
        self.entity_id = None              # manufacturer_id or supplier_id
        self.running = True                # App state
```

**B. Main Application Loop:**
```python
def start(self):
    # 1. Connect to database
    if not self.db.connect():
        print("Failed to connect!")
        return
    
    # 2. Main loop
    while self.running:
        self.show_main_menu()  # Display menu
        # User makes choice
        # Route to appropriate handler
```

**C. Menu Flow:**
```
Main Menu
  ├─ [1] Login → authenticate → route to role menu
  ├─ [2] Register → create account → auto-login
  ├─ [3] View Queries → public access
  └─ [4] Exit → disconnect and quit
```

**D. Role-Based Routing:**
```python
def access_role_menu(self):
    if self.current_role == 'manufacturer':
        menu = ManufacturerMenu(self.db, self.entity_id, self.current_user)
        menu.show()
    elif self.current_role == 'supplier':
        menu = SupplierMenu(self.db, self.entity_id, self.current_user)
        menu.show()
    elif self.current_role == 'viewer':
        menu = ViewerMenu(self.db)
        menu.show()
```

**Why this matters:** Access control - each role sees only their functions!

---

## 5. USER INTERFACE LAYER

### **5.1 login_menu.py - Authentication**

#### **Purpose:** Handle login and registration

**A. Login Flow:**
```python
def login(self):
    username = input("Username: ")
    password = input("Password: ")
    
    # Hash password (MD5 for demo - use bcrypt in production)
    password_hash = hashlib.md5(password.encode()).hexdigest()
    
    # Query database
    query = """
        SELECT user_id, username, role
        FROM Users
        WHERE username = %s AND password_hash = %s
    """
    result = self.db.execute_query(query, (username, password_hash))
    
    if result:
        return result[0]  # User found!
    else:
        return None       # Invalid credentials
```

**Why parameterized queries?** Prevents SQL injection attacks!

**B. Registration Flow:**
```python
def register(self):
    username = input("Username: ")
    password = input("Password: ")
    role = select_role()  # manufacturer, supplier, or viewer
    
    # For manufacturers/suppliers, call stored procedure
    query = "CALL sp_register_user(%s, %s, %s, %s, %s, %s, @user_id, @status)"
    self.db.cursor.execute(query, (username, password_hash, role, ...))
    
    # Get output parameters
    self.db.cursor.execute("SELECT @user_id, @status")
    result = self.db.cursor.fetchone()
    
    # Creates:
    # 1. User record in Users table
    # 2. Entity record in Manufacturers or Suppliers table
    # 3. Links them with foreign key
```

---

### **5.2 manufacturer_menu.py - Manufacturer Functions**

#### **Purpose:** Product management, production, reports

**Key Functions:**

**A. Create Product:**
```python
def create_product(self):
    name = input("Product Name: ")
    category_id = input("Category ID: ")
    standard_batch_size = int(input("Standard Batch Size: "))
    
    query = """
        INSERT INTO Products (manufacturer_id, category_id, name, standard_batch_size)
        VALUES (%s, %s, %s, %s)
    """
    # Uses self.manufacturer_id from login
    result = self.db.execute_update(query, 
        (self.manufacturer_id, category_id, name, standard_batch_size))
    
    if result:
        product_id = self.db.get_last_insert_id()  # Get new product ID
        print(f"Product created! ID: {product_id}")
```

**Access Control:**
```python
# Every query filters by manufacturer_id
WHERE manufacturer_id = %s  # Can only see YOUR products
```

**B. Create Recipe Plan:**
```python
def create_recipe(self):
    product_id = input("Product ID: ")
    
    # Verify ownership
    query = """
        SELECT name FROM Products 
        WHERE product_id = %s AND manufacturer_id = %s
    """
    if not self.db.execute_query(query, (product_id, self.manufacturer_id)):
        print("Access denied!")  # Not your product!
        return
    
    # Create recipe plan
    query = """
        INSERT INTO RecipePlans (product_id, version_number, is_active)
        VALUES (%s, 
                (SELECT COALESCE(MAX(version_number), 0) + 1 
                 FROM RecipePlans WHERE product_id = %s),
                FALSE)
    """
    # Auto-increments version number per product
    
    # Then add ingredients...
```

**C. Reports:**
```python
def report_on_hand(self):
    # Use pre-built view for performance
    query = "SELECT * FROM v_inventory_on_hand ORDER BY expiration_date"
    results = self.db.execute_query(query)
    
    # Display formatted table
    for row in results:
        print(f"{row['lot_number']} {row['ingredient_name']} ...")
```

---

### **5.3 supplier_menu.py - Supplier Functions**

#### **Purpose:** Manage ingredients, batches, formulations

**A. Create Ingredient Batch:**
```python
def create_ingredient_batch(self):
    ingredient_id = input("Ingredient ID: ")
    
    # Verify this supplier can supply this ingredient
    query = """
        SELECT 1 FROM SuppliersIngredients
        WHERE supplier_id = %s AND ingredient_id = %s AND can_supply = TRUE
    """
    if not self.db.execute_query(query, (self.supplier_id, ingredient_id)):
        print("You can't supply this ingredient!")
        return
    
    quantity_oz = float(input("Quantity (oz): "))
    cost_per_oz = float(input("Cost per oz: "))
    expiration_date = input("Expiration (YYYY-MM-DD): ")
    
    # Insert - trigger will generate lot_number and validate 90-day rule
    query = """
        INSERT INTO IngredientBatches 
        (ingredient_id, supplier_id, quantity_oz, initial_quantity_oz, 
         cost_per_oz, expiration_date, intake_date)
        VALUES (%s, %s, %s, %s, %s, %s, CURDATE())
    """
    
    try:
        self.db.execute_update(query, 
            (ingredient_id, self.supplier_id, quantity_oz, 
             quantity_oz, cost_per_oz, expiration_date))
        
        # Get generated lot number
        batch_id = self.db.get_last_insert_id()
        query = "SELECT lot_number FROM IngredientBatches WHERE batch_id = %s"
        result = self.db.execute_query(query, (batch_id,))
        
        print(f"Batch created! Lot: {result[0]['lot_number']}")
        
    except Error as e:
        print(f"Failed: {e}")
        # Might fail if expiration < intake + 90 days (trigger)
```

---

### **5.4 viewer_menu.py - Public Functions**

#### **Purpose:** Browse products, view ingredient lists

**A. View Flattened Ingredient List:**
```python
def view_ingredient_list(self):
    product_id = input("Product ID: ")
    
    # Call stored procedure that expands compound ingredients
    self.db.cursor.callproc('sp_get_flattened_ingredients', (product_id,))
    
    # Get results
    for result in self.db.cursor.stored_results():
        ingredients = result.fetchall()
    
    # Display ordered by contribution (largest first)
    for ing in ingredients:
        print(f"{ing['ingredient_name']}: {ing['total_contribution_oz']} oz")
```

**What the procedure does:**
- Takes product's recipe
- Expands compound ingredients ONE level
- Aggregates atomic ingredients
- Sorts by quantity (largest contributors first)

**Example:**
```
Steak Dinner (100) ingredients:
  Beef Steak: 6.0 oz       ← Direct ingredient
  Salt: 1.2 oz             ← From Seasoning Blend (expanded)
  Pepper: 0.4 oz           ← From Seasoning Blend (expanded)
```

---

### **5.5 query_menu.py - Required Queries**

#### **Purpose:** Display the 5 required project queries

**Example: Query 1 - Last Batch Ingredients**
```python
def query_1(self):
    query = """
        SELECT i.name, ib.lot_number, pbc.quantity_consumed_oz
        FROM ProductBatches pb
        JOIN ProductBatchConsumption pbc ON pb.batch_id = pbc.product_batch_id
        JOIN IngredientBatches ib ON pbc.ingredient_batch_id = ib.batch_id
        JOIN Ingredients i ON ib.ingredient_id = i.ingredient_id
        WHERE pb.product_id = 100 
          AND pb.manufacturer_id = 'MFG001'
        ORDER BY pb.production_date DESC
        LIMIT 10  -- Last batch first
    """
    results = self.db.execute_query(query)
    
    # Display results
    for row in results:
        print(f"{row['name']}: {row['lot_number']} ({row['quantity_consumed_oz']} oz)")
```

**Traceability in action!** Shows exactly which ingredient lots went into the product.

---

## 6. DATA FLOW EXAMPLES

### **6.1 Complete Flow: Creating a Product Batch**

**Step 1: User Action**
```
Manufacturer logs in → Selects "Create Product Batch"
```

**Step 2: Application Layer (manufacturer_menu.py)**
```python
def create_product_batch(self):
    product_id = input("Product ID: ")
    produced_units = int(input("Units to produce: "))
    
    # Get recipe ingredients
    query = """
        SELECT ingredient_id, quantity_oz * %s AS total_needed
        FROM RecipePlanIngredients
        WHERE plan_id = (SELECT plan_id FROM RecipePlans 
                        WHERE product_id = %s AND is_active = TRUE)
    """
    ingredients_needed = self.db.execute_query(query, (produced_units, product_id))
    
    # User selects which lots to use
    consumptions = []
    for ing in ingredients_needed:
        lot_number = input(f"Lot for {ing['ingredient_id']}: ")
        consumptions.append({
            'ingredient_batch_id': get_batch_id(lot_number),
            'quantity_oz': ing['total_needed']
        })
    
    # Call stored procedure
    consumptions_json = json.dumps(consumptions)
    self.db.call_procedure('sp_create_product_batch', 
        (product_id, self.manufacturer_id, plan_id, 
         produced_units, consumptions_json))
```

**Step 3: Stored Procedure (procedures.sql)**
```sql
BEGIN
    START TRANSACTION;
    
    -- Validate batch size is multiple of standard
    -- Create ProductBatch record → Trigger generates lot number
    -- For each ingredient:
    --   Insert ProductBatchConsumption → Trigger updates inventory
    --   Accumulate cost
    -- Update ProductBatch with total/unit cost
    
    COMMIT;
END
```

**Step 4: Triggers Fire**
```sql
-- On INSERT ProductBatch:
trg_product_lot_number: Generates "100-MFG001-B0001"

-- On INSERT ProductBatchConsumption:
trg_prevent_expired_consumption: Checks expiration dates
trg_update_ingredient_inventory: Reduces ingredient quantities
```

**Step 5: Result**
```
✅ ProductBatch created with lot number
✅ Ingredient inventory reduced
✅ Costs calculated
✅ Full traceability recorded
```

---

### **6.2 Complete Flow: Recall Traceability**

**Scenario:** Ingredient 106 (Beef Steak) recalled!

**Step 1: User Action**
```
Manufacturer → Recall Traceability → Enter ingredient 106
```

**Step 2: Application Calls Procedure**
```python
def recall_traceability(self):
    ingredient_id = input("Ingredient ID: ")
    window_days = 20  # Last 20 days
    
    self.db.cursor.callproc('sp_trace_recall', 
        (ingredient_id, None, window_days))
    
    for result in self.db.cursor.stored_results():
        affected_batches = result.fetchall()
    
    # Display affected products
    for batch in affected_batches:
        print(f"RECALL: {batch['product_lot_number']} - {batch['product_name']}")
```

**Step 3: Procedure Queries**
```sql
-- Find all product batches that used this ingredient
SELECT DISTINCT pb.lot_number, p.name, ...
FROM ProductBatches pb
JOIN ProductBatchConsumption pbc ON pb.batch_id = pbc.product_batch_id
JOIN IngredientBatches ib ON pbc.ingredient_batch_id = ib.batch_id
WHERE ib.ingredient_id = 106  -- Beef Steak
  AND pb.production_date >= DATE_SUB(CURDATE(), INTERVAL 20 DAY)
```

**Step 4: Result**
```
Affected Products:
  - 100-MFG001-B0901 (Steak Dinner) - Used lot 106-20-B0006
  
Action: Recall these product batches!
```

**Why this matters:** Critical for food safety - know exactly what to recall!

---

### **6.3 Complete Flow: Do-Not-Combine Checking**

**Scenario:** Creating recipe with Beef (106) and Sodium Phosphate (104)

**Step 1: Create Recipe**
```python
# Manufacturer adds ingredients to recipe
ingredients = [106, 104, 201]  # Beef, Sodium Phosphate, Seasoning
```

**Step 2: Check for Conflicts**
```python
# Call health risk procedure
self.db.cursor.callproc('sp_evaluate_health_risk', (plan_id,))

# Returns: conflict found!
# Beef (106) + Sodium Phosphate (104) = CONFLICT
```

**Step 3: Warn User**
```
⚠ WARNING: Ingredient conflict detected!
  Beef Steak conflicts with Sodium Phosphate
  Reason: [health risk reason]
  
Continue anyway? (y/n)
```

**Why this matters:** Graduate feature - health & safety management!

---

## 7. KEY CONCEPTS

### **7.1 Lot-Level Traceability**

**Every batch has unique lot number:**
```
Ingredient Batches:  101-20-B0001 (Salt from Jane Doe, batch 1)
Product Batches:     100-MFG001-B0901 (Steak Dinner, batch 901)
```

**ProductBatchConsumption links them:**
```
Product Batch         | Ingredient Batch    | Quantity
100-MFG001-B0901     | 106-20-B0006       | 600 oz
100-MFG001-B0901     | 201-20-B0002       | 20 oz
```

**Benefit:** Know exactly which ingredient lots went into which products!

---

### **7.2 FEFO (First-Expired-First-Out)**

**Without FEFO:**
```
User manually picks lots:
  "Use lot 101-20-B0003" (expires 12/15)
  "Use lot 101-20-B0001" (expires 11/15) ← Should use this first!
  
Result: Waste! 11/15 lot expires while 12/15 is used
```

**With FEFO (Graduate Feature):**
```sql
-- Automatically select lots ordered by expiration
SELECT batch_id, quantity_oz, expiration_date
FROM IngredientBatches
WHERE ingredient_id = 101 AND quantity_oz > 0
ORDER BY expiration_date ASC  ← Earliest first!

-- Consume from earliest until requirement met
```

**Result:** Minimizes waste, ensures freshness!

---

### **7.3 One-Level Composition**

**Business Rule:** Ingredients can have materials, but materials can't have materials

**Example:**
```
✅ Valid:
Seasoning Blend (compound)
  ├─ Salt (atomic)
  ├─ Pepper (atomic)
  └─ Garlic (atomic)

❌ Invalid:
Super Seasoning (compound)
  ├─ Seasoning Blend (compound)  ← NO! Can't have compound as material
  │   ├─ Salt
  │   └─ Pepper
  └─ Paprika
```

**Enforced by trigger:**
```sql
CREATE TRIGGER trg_validate_compound_composition
BEFORE INSERT ON IngredientComposition
BEGIN
    -- Check if child already has materials
    IF (SELECT COUNT(*) FROM IngredientComposition 
        WHERE parent_ingredient_id = NEW.child_ingredient_id) > 0 
    THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'No grandchildren allowed!';
    END IF;
END
```

---

## 8. SECURITY & BEST PRACTICES

### **8.1 SQL Injection Prevention**

**Bad (vulnerable):**
```python
# DON'T DO THIS!
query = f"SELECT * FROM Users WHERE username = '{username}'"
# Attacker could enter: admin' OR '1'='1
```

**Good (secure):**
```python
# DO THIS! Use parameterized queries
query = "SELECT * FROM Users WHERE username = %s"
self.db.execute_query(query, (username,))
# MySQL escapes special characters automatically
```

**All our queries use parameters:** ✅

---

### **8.2 Transaction Management**

**Purpose:** Ensure data consistency

**Example: Production Batch**
```sql
START TRANSACTION;  -- Begin atomic operation

  -- Create product batch
  INSERT INTO ProductBatches ...
  
  -- Record consumptions (may fail if insufficient qty)
  INSERT INTO ProductBatchConsumption ...
  INSERT INTO ProductBatchConsumption ...
  
  -- Update costs
  UPDATE ProductBatches SET total_cost = ...

COMMIT;  -- Save all changes
-- If any step fails → ROLLBACK (undo everything)
```

**Why this matters:** Either ALL steps succeed or NONE do - no partial data!

---

### **8.3 Access Control**

**Database Level:**
```sql
-- Manufacturers table has user_id (1:1 with Users)
-- Every product linked to manufacturer
```

**Application Level:**
```python
# Every manufacturer query filters by their ID
query = """
    SELECT * FROM Products 
    WHERE manufacturer_id = %s  ← Only THEIR products
"""
self.db.execute_query(query, (self.manufacturer_id,))
```

**Why both layers?**
- Database: Ensures data integrity
- Application: User experience (only show relevant data)

---

## 9. CODE ORGANIZATION

### **Layered Architecture:**

```
┌─────────────────────────────────────┐
│  User Interface Layer (ui/)         │  Menu-driven CLI
│  - login_menu.py                    │  User interaction
│  - manufacturer_menu.py              │
│  - supplier_menu.py                 │
│  - viewer_menu.py                   │
│  - query_menu.py                    │
└─────────────────────────────────────┘
            ↓ calls
┌─────────────────────────────────────┐
│  Application Layer                  │  Business logic
│  - app.py                           │  Menu routing
│  - Role-based access                │  Validation
└─────────────────────────────────────┘
            ↓ uses
┌─────────────────────────────────────┐
│  Data Access Layer                  │  Database operations
│  - db_connection.py                 │  Query execution
│  - DatabaseConnection class         │  Connection pooling
└─────────────────────────────────────┘
            ↓ connects to
┌─────────────────────────────────────┐
│  Database Layer (MySQL)             │  Data storage
│  - Tables (16)                      │  Business rules
│  - Triggers (9)                     │  Complex operations
│  - Procedures (7)                   │  Reporting
│  - Views (10)                       │
└─────────────────────────────────────┘
```

---

## 10. EXECUTION FLOW SUMMARY

### **Application Startup:**
```
1. app.py loads
2. Imports DatabaseConnection from db_connection.py
3. db_connection.py loads .env variables
4. Creates DB_CONFIG dictionary
5. InventoryApp.__init__() creates DatabaseConnection instance
6. app.start() connects to MySQL
7. Main menu loop begins
```

### **User Login:**
```
1. User enters username/password
2. login_menu.py hashes password
3. Queries Users table
4. If match: retrieve user_id, role
5. app.py gets entity_id (manufacturer_id or supplier_id)
6. Routes to role-specific menu
```

### **Database Query:**
```
1. Menu calls db.execute_query(sql, params)
2. DatabaseConnection.execute_query():
   - Executes parameterized query
   - Fetches results as dictionaries
   - Returns to caller
3. Menu formats and displays results
```

### **Complex Operation (Production):**
```
1. Menu gathers user input
2. Calls stored procedure with parameters
3. Procedure:
   - Starts transaction
   - Validates all requirements
   - Creates records
   - Triggers fire automatically
   - Commits or rolls back
4. Returns success/error status
5. Menu displays result to user
```

---

## ✨ **Summary**

**The system has 5 layers:**
1. **Database** - Tables, triggers, procedures (SQL)
2. **Configuration** - Environment variables (.env)
3. **Data Access** - DatabaseConnection class
4. **Application** - Main app, routing, business logic
5. **User Interface** - Role-specific menus

**Key Principles:**
- ✅ Separation of concerns
- ✅ Parameterized queries (security)
- ✅ Transaction management (consistency)
- ✅ Access control (security)
- ✅ Trigger automation (data integrity)
- ✅ Stored procedures (complex operations)

**Your project demonstrates professional database application development!** 🎯


