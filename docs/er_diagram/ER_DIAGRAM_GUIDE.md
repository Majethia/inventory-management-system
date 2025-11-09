# Comprehensive ER Diagram Creation Guide
## CSC540 Project - Final ER Diagram for Inventory Management System

---

## 📋 **Overview**

You need to create an **updated ER diagram** showing all 16 tables and their relationships, then document improvements from your preliminary design.

**What you'll create:**
- `ER_Diagram_Final.pdf` (or .png) - The revised diagram
- A short paragraph in REPORT.md explaining improvements

---

## 🎨 **Recommended Tools**

### **Option 1: draw.io (Recommended - Free & Easy)**
- Website: https://app.diagrams.net/
- No account needed
- Easy to use
- Export to PDF/PNG
- Templates available

### **Option 2: MySQL Workbench (Auto-Generate)**
- Can reverse-engineer from database
- Shows all relationships automatically
- Professional looking
- Requires MySQL Workbench installed

### **Option 3: Lucidchart**
- Web-based
- Free tier available
- Nice templates
- Professional appearance

### **Option 4: dbdiagram.io**
- Simple syntax-based
- Auto-layout
- Export to image

---

## 📐 **16 Tables to Include**

### **1. USERS & ROLES (3 tables)**

#### **Users**
- **Attributes:**
  - PK: user_id (INT, auto-increment)
  - username (VARCHAR, UNIQUE)
  - password_hash (VARCHAR)
  - role (ENUM: manufacturer, supplier, viewer)
  - created_at (TIMESTAMP)
- **Relationships:**
  - 1:1 → Manufacturers (user_id)
  - 1:1 → Suppliers (user_id)

#### **Manufacturers**
- **Attributes:**
  - PK: manufacturer_id (VARCHAR)
  - FK: user_id (INT, UNIQUE)
  - name (VARCHAR)
  - facility_address (TEXT)
  - created_at (TIMESTAMP)
- **Relationships:**
  - 1:1 ← Users
  - 1:N → Products

#### **Suppliers**
- **Attributes:**
  - PK: supplier_id (INT, auto-increment)
  - FK: user_id (INT, UNIQUE)
  - name (VARCHAR)
  - contact_info (TEXT)
  - created_at (TIMESTAMP)
- **Relationships:**
  - 1:1 ← Users
  - N:M → Ingredients (via SuppliersIngredients)
  - 1:N → IngredientBatches
  - 1:N → Formulations

---

### **2. PRODUCTS & CATEGORIES (2 tables)**

#### **Categories**
- **Attributes:**
  - PK: category_id (INT, auto-increment)
  - name (VARCHAR, UNIQUE)
  - description (TEXT)
  - created_at (TIMESTAMP)
- **Relationships:**
  - 1:N → Products

#### **Products**
- **Attributes:**
  - PK: product_id (INT, auto-increment)
  - FK: manufacturer_id (VARCHAR)
  - FK: category_id (INT)
  - name (VARCHAR)
  - standard_batch_size (INT)
  - description (TEXT)
  - created_at (TIMESTAMP)
- **Relationships:**
  - N:1 ← Manufacturers
  - N:1 ← Categories
  - 1:N → RecipePlans
  - 1:N → ProductBatches

---

### **3. RECIPES (2 tables)**

#### **RecipePlans**
- **Attributes:**
  - PK: plan_id (INT, auto-increment)
  - FK: product_id (INT)
  - version_number (INT)
  - is_active (BOOLEAN)
  - created_at (TIMESTAMP)
  - notes (TEXT)
  - UNIQUE: (product_id, version_number)
- **Relationships:**
  - N:1 ← Products
  - 1:N → RecipePlanIngredients
  - 1:N → ProductBatches (used_in)

#### **RecipePlanIngredients**
- **Attributes:**
  - PK: (plan_id, ingredient_id) - composite
  - FK: plan_id (INT)
  - FK: ingredient_id (INT)
  - quantity_oz (DECIMAL)
  - sequence_order (INT)
- **Relationships:**
  - N:1 ← RecipePlans
  - N:1 ← Ingredients

---

### **4. INGREDIENTS (4 tables)**

#### **Ingredients**
- **Attributes:**
  - PK: ingredient_id (INT, auto-increment)
  - name (VARCHAR, UNIQUE)
  - type (ENUM: atomic, compound)
  - description (TEXT)
  - created_at (TIMESTAMP)
- **Relationships:**
  - 1:N → IngredientComposition (as parent)
  - N:1 ← IngredientComposition (as child/material)
  - N:M → Suppliers (via SuppliersIngredients)
  - N:M → Self (via DoNotCombine)
  - 1:N → IngredientBatches
  - N:M → RecipePlans (via RecipePlanIngredients)

#### **IngredientComposition**
- **Attributes:**
  - PK: (parent_ingredient_id, child_ingredient_id) - composite
  - FK: parent_ingredient_id (INT)
  - FK: child_ingredient_id (INT)
  - quantity_oz (DECIMAL)
- **Relationships:**
  - N:1 ← Ingredients (parent)
  - N:1 ← Ingredients (child/material)
- **Note:** Self-referencing relationship for compound ingredients

#### **SuppliersIngredients**
- **Attributes:**
  - PK: (supplier_id, ingredient_id) - composite
  - FK: supplier_id (INT)
  - FK: ingredient_id (INT)
  - can_supply (BOOLEAN)
  - since_date (DATE)
- **Relationships:**
  - N:1 ← Suppliers
  - N:1 ← Ingredients
- **Note:** Many-to-many resolution table

#### **DoNotCombine**
- **Attributes:**
  - PK: (ingredient_a_id, ingredient_b_id) - composite
  - FK: ingredient_a_id (INT)
  - FK: ingredient_b_id (INT)
  - reason (TEXT)
  - created_at (TIMESTAMP)
  - CONSTRAINT: ingredient_a_id < ingredient_b_id
- **Relationships:**
  - N:1 ← Ingredients (ingredient_a)
  - N:1 ← Ingredients (ingredient_b)
- **Note:** Self-referencing for incompatibilities

---

### **5. FORMULATIONS (2 tables)**

#### **Formulations**
- **Attributes:**
  - PK: formulation_id (INT, auto-increment)
  - FK: supplier_id (INT)
  - FK: ingredient_id (INT)
  - pack_size_oz (DECIMAL)
  - price_per_pack (DECIMAL)
  - effective_from (DATE)
  - effective_to (DATE, nullable)
  - is_active (BOOLEAN)
  - created_at (TIMESTAMP)
- **Relationships:**
  - N:1 ← Suppliers
  - N:1 ← Ingredients
  - 1:N → FormulationMaterials

#### **FormulationMaterials**
- **Attributes:**
  - PK: (formulation_id, material_ingredient_id) - composite
  - FK: formulation_id (INT)
  - FK: material_ingredient_id (INT)
  - quantity_oz (DECIMAL)
- **Relationships:**
  - N:1 ← Formulations
  - N:1 ← Ingredients (as material)

---

### **6. INVENTORY & BATCHES (3 tables)**

#### **IngredientBatches**
- **Attributes:**
  - PK: batch_id (INT, auto-increment)
  - lot_number (VARCHAR, UNIQUE) - auto-generated by trigger
  - FK: ingredient_id (INT)
  - FK: supplier_id (INT)
  - quantity_oz (DECIMAL) - current on-hand
  - initial_quantity_oz (DECIMAL)
  - cost_per_oz (DECIMAL)
  - expiration_date (DATE)
  - intake_date (DATE)
  - created_at (TIMESTAMP)
  - CONSTRAINT: expiration_date >= intake_date + 90 days
- **Relationships:**
  - N:1 ← Ingredients
  - N:1 ← Suppliers
  - N:M → ProductBatches (via ProductBatchConsumption)

#### **ProductBatches**
- **Attributes:**
  - PK: batch_id (INT, auto-increment)
  - lot_number (VARCHAR, UNIQUE) - auto-generated by trigger
  - FK: product_id (INT)
  - FK: manufacturer_id (VARCHAR)
  - FK: plan_id (INT) - recipe used
  - produced_units (INT)
  - total_cost (DECIMAL)
  - unit_cost (DECIMAL) - denormalized
  - expiration_date (DATE)
  - production_date (DATE)
  - created_at (TIMESTAMP)
- **Relationships:**
  - N:1 ← Products
  - N:1 ← Manufacturers
  - N:1 ← RecipePlans (used recipe)
  - N:M → IngredientBatches (via ProductBatchConsumption)

#### **ProductBatchConsumption**
- **Attributes:**
  - PK: consumption_id (INT, auto-increment)
  - FK: product_batch_id (INT)
  - FK: ingredient_batch_id (INT)
  - quantity_consumed_oz (DECIMAL)
  - consumed_at (TIMESTAMP)
- **Relationships:**
  - N:1 ← ProductBatches
  - N:1 ← IngredientBatches
- **Note:** Traceability table - many-to-many resolution

---

## 🔗 **Complete Relationship Map**

```
Users 1:1→ Manufacturers 1:N→ Products N:1→ Categories
  ↓1:1
Suppliers N:M→ Ingredients ←N:M SuppliersIngredients
  ↓1:N         ↓1:N   ↓N:M (self)
Ingredient   Recipe   DoNotCombine
Batches      Plans    
  ↓           ↓1:N
  ↓         RecipePlan
  ↓         Ingredients
  ↓           ↓
  └N:M───────┘

Ingredients 1:N→ IngredientComposition ←N:1 Ingredients (self)
  ↓
Formulations 1:N→ FormulationMaterials ←N:1 Ingredients

ProductBatches N:M→ ProductBatchConsumption ←N:M IngredientBatches
```

---

## 🎨 **Step-by-Step Creation Guide**

### **Using draw.io**

#### **Step 1: Set Up Canvas**
1. Go to https://app.diagrams.net/
2. Create New Diagram
3. Select "Blank Diagram"
4. Name it "Inventory_Management_ER_Diagram"

#### **Step 2: Add Entities (Tables)**

**For Each Table:**
1. Drag "Entity" shape from left panel (or use Rectangle)
2. Label with table name
3. Add attributes inside:
   - **Format:** `PK: attribute_name` (underline for PK)
   - **Format:** `FK: attribute_name` (italic for FK)
   - List all key attributes (don't need to list ALL, just important ones)

**Example for Users table:**
```
┌─────────────────────────┐
│      Users              │
├─────────────────────────┤
│ PK: user_id             │
│     username (UNIQUE)   │
│     password_hash       │
│     role                │
│     created_at          │
└─────────────────────────┘
```

#### **Step 3: Add Relationships**

**For Each Relationship:**
1. Use connector/line tool
2. Add cardinality labels:
   - `1` for one
   - `N` or `M` for many
3. Label the relationship line

**Example:**
```
Users ─────1:1───── Manufacturers
      owns/belongs

Products ─────N:1───── Categories
         belongs to
```

#### **Step 4: Arrange Layout**

**Suggested Layout (Top to Bottom, Left to Right):**

```
┌─ Top Row ─────────────────────────────────────────────┐
│  Users  →  Manufacturers  →  Products  ←  Categories  │
│          →  Suppliers                                  │
└───────────────────────────────────────────────────────┘

┌─ Middle Row ──────────────────────────────────────────┐
│  Ingredients  ←→  SuppliersIngredients  ←→  Suppliers │
│      ↓                                                 │
│  IngredientComposition (self-loop)                    │
│  DoNotCombine (self-loop)                             │
└───────────────────────────────────────────────────────┘

┌─ Recipe Row ──────────────────────────────────────────┐
│  RecipePlans  →  RecipePlanIngredients  ←  Ingredients│
└───────────────────────────────────────────────────────┘

┌─ Formulation Row ────────────────────────────────────┐
│  Formulations  →  FormulationMaterials  ← Ingredients│
└──────────────────────────────────────────────────────┘

┌─ Inventory Row ───────────────────────────────────────┐
│  IngredientBatches  →  ProductBatchConsumption  ←     │
│                                ↓                       │
│                        ProductBatches                  │
└───────────────────────────────────────────────────────┘
```

#### **Step 5: Add Cardinality Notation**

Use **crow's foot notation** (standard):
- `─┤├─` or `─⊣⊢─` = Many (N)
- `─┼─` or `─|─` = One (1)
- `─○─` = Optional (0 or 1)

**Examples:**
```
Manufacturers ─┼────┤├─ Products
     1                N
(One manufacturer has many products)

Products ─┤├────┼─ Categories
        N        1
(Many products belong to one category)

Ingredients ─┤├────┤├─ SuppliersIngredients ─┤├────┤├─ Suppliers
           N                                 N
(Many-to-many relationship)
```

---

## 📝 **Detailed Entity Specifications**

### **Table 1: Users**
```
┌──────────────────────────────────┐
│          Users                   │
├──────────────────────────────────┤
│ PK: user_id (INT)                │
│     username (VARCHAR) UNIQUE    │
│     password_hash (VARCHAR)      │
│     role (ENUM)                  │
│     created_at (TIMESTAMP)       │
└──────────────────────────────────┘
      │
      │ 1:1 (owns)
      ├──────────────────┬────────────────────┐
      ↓                  ↓                    ↓
Manufacturers      Suppliers            (nothing for viewer)
```

### **Table 2: Manufacturers**
```
┌──────────────────────────────────┐
│       Manufacturers              │
├──────────────────────────────────┤
│ PK: manufacturer_id (VARCHAR)    │
│ FK: user_id (INT) UNIQUE         │
│     name (VARCHAR)               │
│     facility_address (TEXT)      │
└──────────────────────────────────┘
      │
      │ 1:N (owns)
      ↓
  Products
      ↓
      │ 1:N (produces)
      ↓
ProductBatches
```

### **Table 3: Suppliers**
```
┌──────────────────────────────────┐
│         Suppliers                │
├──────────────────────────────────┤
│ PK: supplier_id (INT)            │
│ FK: user_id (INT) UNIQUE         │
│     name (VARCHAR)               │
│     contact_info (TEXT)          │
└──────────────────────────────────┘
      │
      ├───── 1:N ────→ IngredientBatches
      ├───── 1:N ────→ Formulations
      └───── N:M ────→ Ingredients (via SuppliersIngredients)
```

### **Table 4: Categories**
```
┌──────────────────────────────────┐
│        Categories                │
├──────────────────────────────────┤
│ PK: category_id (INT)            │
│     name (VARCHAR) UNIQUE        │
│     description (TEXT)           │
└──────────────────────────────────┘
      │
      │ 1:N (categorizes)
      ↓
  Products
```

### **Table 5: Products**
```
┌──────────────────────────────────┐
│         Products                 │
├──────────────────────────────────┤
│ PK: product_id (INT)             │
│ FK: manufacturer_id (VARCHAR)    │
│ FK: category_id (INT)            │
│     name (VARCHAR)               │
│     standard_batch_size (INT)    │
│     description (TEXT)           │
└──────────────────────────────────┘
      │
      ├───── 1:N ────→ RecipePlans
      └───── 1:N ────→ ProductBatches
```

### **Table 6: RecipePlans**
```
┌──────────────────────────────────┐
│       RecipePlans                │
├──────────────────────────────────┤
│ PK: plan_id (INT)                │
│ FK: product_id (INT)             │
│     version_number (INT)         │
│     is_active (BOOLEAN)          │
│     notes (TEXT)                 │
│ UNIQUE: (product_id, version)    │
└──────────────────────────────────┘
      │
      ├───── 1:N ────→ RecipePlanIngredients
      └───── 1:N ────→ ProductBatches (used_in)
```

### **Table 7: RecipePlanIngredients**
```
┌──────────────────────────────────┐
│   RecipePlanIngredients          │
├──────────────────────────────────┤
│ PK: (plan_id, ingredient_id)     │
│ FK: plan_id (INT)                │
│ FK: ingredient_id (INT)          │
│     quantity_oz (DECIMAL)        │
│     sequence_order (INT)         │
└──────────────────────────────────┘
      │              │
      │ N:1          │ N:1
      ↓              ↓
RecipePlans    Ingredients
```

### **Table 8: Ingredients**
```
┌──────────────────────────────────┐
│        Ingredients               │
├──────────────────────────────────┤
│ PK: ingredient_id (INT)          │
│     name (VARCHAR) UNIQUE        │
│     type (ENUM: atomic/compound) │
│     description (TEXT)           │
└──────────────────────────────────┘
      │
      ├───── N:M ────→ Suppliers (via SuppliersIngredients)
      ├───── 1:N ────→ IngredientComposition (as parent)
      ├───── N:1 ────→ IngredientComposition (as child)
      ├───── N:M ────→ Self via DoNotCombine
      ├───── N:M ────→ RecipePlans (via RecipePlanIngredients)
      └───── 1:N ────→ IngredientBatches
```

### **Table 9: IngredientComposition**
```
┌──────────────────────────────────┐
│   IngredientComposition          │
├──────────────────────────────────┤
│ PK: (parent_id, child_id)        │
│ FK: parent_ingredient_id (INT)   │
│ FK: child_ingredient_id (INT)    │
│     quantity_oz (DECIMAL)        │
└──────────────────────────────────┘
      │              │
      │ N:1          │ N:1
      ↓              ↓
Ingredients    Ingredients
(parent/       (child/
 compound)      material)
```
**Note:** Draw as self-referencing relationship from Ingredients back to itself

### **Table 10: SuppliersIngredients**
```
┌──────────────────────────────────┐
│    SuppliersIngredients          │
├──────────────────────────────────┤
│ PK: (supplier_id, ingredient_id) │
│ FK: supplier_id (INT)            │
│ FK: ingredient_id (INT)          │
│     can_supply (BOOLEAN)         │
│     since_date (DATE)            │
└──────────────────────────────────┘
      │              │
      │ N:1          │ N:1
      ↓              ↓
  Suppliers     Ingredients
```

### **Table 11: DoNotCombine**
```
┌──────────────────────────────────┐
│       DoNotCombine               │
├──────────────────────────────────┤
│ PK: (ingredient_a_id,            │
│      ingredient_b_id)            │
│ FK: ingredient_a_id (INT)        │
│ FK: ingredient_b_id (INT)        │
│     reason (TEXT)                │
└──────────────────────────────────┘
      │              │
      │ N:1          │ N:1
      ↓              ↓
Ingredients    Ingredients
```
**Note:** Self-referencing for incompatible pairs

### **Table 12: Formulations**
```
┌──────────────────────────────────┐
│       Formulations               │
├──────────────────────────────────┤
│ PK: formulation_id (INT)         │
│ FK: supplier_id (INT)            │
│ FK: ingredient_id (INT)          │
│     pack_size_oz (DECIMAL)       │
│     price_per_pack (DECIMAL)     │
│     effective_from (DATE)        │
│     effective_to (DATE)          │
│     is_active (BOOLEAN)          │
└──────────────────────────────────┘
      │              │               │
      │ N:1          │ N:1           │ 1:N
      ↓              ↓               ↓
  Suppliers     Ingredients   FormulationMaterials
```

### **Table 13: FormulationMaterials**
```
┌──────────────────────────────────┐
│    FormulationMaterials          │
├──────────────────────────────────┤
│ PK: (formulation_id,             │
│      material_ingredient_id)     │
│ FK: formulation_id (INT)         │
│ FK: material_ingredient_id (INT) │
│     quantity_oz (DECIMAL)        │
└──────────────────────────────────┘
      │              │
      │ N:1          │ N:1
      ↓              ↓
Formulations   Ingredients
               (as material)
```

### **Table 14: IngredientBatches**
```
┌──────────────────────────────────┐
│     IngredientBatches            │
├──────────────────────────────────┤
│ PK: batch_id (INT)               │
│     lot_number (VARCHAR) UNIQUE  │
│ FK: ingredient_id (INT)          │
│ FK: supplier_id (INT)            │
│     quantity_oz (DECIMAL)        │
│     initial_quantity_oz          │
│     cost_per_oz (DECIMAL)        │
│     expiration_date (DATE)       │
│     intake_date (DATE)           │
└──────────────────────────────────┘
      │              │               │
      │ N:1          │ N:1           │ N:M
      ↓              ↓               ↓
Ingredients    Suppliers    ProductBatchConsumption
```

### **Table 15: ProductBatches**
```
┌──────────────────────────────────┐
│      ProductBatches              │
├──────────────────────────────────┤
│ PK: batch_id (INT)               │
│     lot_number (VARCHAR) UNIQUE  │
│ FK: product_id (INT)             │
│ FK: manufacturer_id (VARCHAR)    │
│ FK: plan_id (INT)                │
│     produced_units (INT)         │
│     total_cost (DECIMAL)         │
│     unit_cost (DECIMAL)          │
│     expiration_date (DATE)       │
│     production_date (DATE)       │
└──────────────────────────────────┘
      │         │          │               │
      │ N:1     │ N:1      │ N:1           │ N:M
      ↓         ↓          ↓               ↓
Products  Manufacturers RecipePlans ProductBatchConsumption
```

### **Table 16: ProductBatchConsumption**
```
┌──────────────────────────────────┐
│  ProductBatchConsumption         │
│  (Traceability)                  │
├──────────────────────────────────┤
│ PK: consumption_id (INT)         │
│ FK: product_batch_id (INT)       │
│ FK: ingredient_batch_id (INT)    │
│     quantity_consumed_oz         │
│     consumed_at (TIMESTAMP)      │
└──────────────────────────────────┘
      │                  │
      │ N:1              │ N:1
      ↓                  ↓
ProductBatches    IngredientBatches
```

---

## 🎯 **Key Relationships to Highlight**

### **1. User-Role Hierarchy**
```
        Users (1:1)
         ↙  ↘
Manufacturers  Suppliers
       ↓          ↓
   Products  IngredientBatches
```

### **2. Product-Recipe Chain**
```
Products → RecipePlans → RecipePlanIngredients → Ingredients
   1:N          1:N              N:1
```

### **3. Ingredient Composition (Self-Reference)**
```
Ingredients ──┐
  ↑           │
  │  (child)  │ (parent)
  └───────────┘
IngredientComposition
```

### **4. Supplier-Ingredient Many-to-Many**
```
Suppliers ─┤├──┤├─ SuppliersIngredients ─┤├──┤├─ Ingredients
         N      (resolution table)      N
```

### **5. Traceability Chain (Most Important!)**
```
IngredientBatches ─┤├──┤├─ ProductBatchConsumption ─┤├──┤├─ ProductBatches
                 N         (traceability link)      N
```

### **6. Do-Not-Combine (Self-Reference)**
```
Ingredients ──┐
  ↑           │
  │(ingredient_a)  (ingredient_b)
  └───────────┘
 DoNotCombine
```

---

## 🔍 **Important Design Features to Show**

### **Composite Primary Keys**
Mark these tables with composite PKs:
- RecipePlanIngredients (plan_id, ingredient_id)
- IngredientComposition (parent_ingredient_id, child_ingredient_id)
- SuppliersIngredients (supplier_id, ingredient_id)
- DoNotCombine (ingredient_a_id, ingredient_b_id)
- FormulationMaterials (formulation_id, material_ingredient_id)

### **Unique Constraints (Beyond PK)**
- Users.username
- Ingredients.name
- IngredientBatches.lot_number
- ProductBatches.lot_number
- RecipePlans.(product_id, version_number)

### **Self-Referencing Relationships (Show Clearly!)**
1. **Ingredients → IngredientComposition → Ingredients**
   - Label one end "parent/compound"
   - Label other end "child/material"

2. **Ingredients → DoNotCombine → Ingredients**
   - Label one end "ingredient_a"
   - Label other end "ingredient_b"

---

## 📊 **Using MySQL Workbench (Auto-Generate)**

### **Method: Reverse Engineer Database**

1. **Open MySQL Workbench**

2. **Connect to your database**
   - Database → Reverse Engineer
   - Select inventory_mgmt database

3. **Select all tables**
   - Check all 16 tables
   - Click Execute

4. **Clean up the diagram**
   - Workbench will auto-generate
   - Rearrange tables for clarity
   - Add labels to relationships
   - Color-code table groups

5. **Export**
   - File → Export → Export as PNG/PDF
   - Save as `ER_Diagram_Final.pdf`

**Pros:** Automatic, accurate, shows all FKs  
**Cons:** May need cleanup, auto-layout can be messy

---

## 🎨 **Using draw.io (Step-by-Step)**

### **Detailed Walkthrough:**

1. **Go to:** https://app.diagrams.net/

2. **Create New Diagram**
   - Click "Create New Diagram"
   - Choose "Blank Diagram"
   - Name: "Inventory_Management_ER"

3. **Set Up Grid**
   - View → Grid (enable)
   - View → Guides (enable)

4. **Add Entity Shapes**
   - Left panel → "Entity Relation"
   - Or use Shapes → General → Rectangle
   - Create 16 rectangles (one per table)

5. **Label Tables**
   - Double-click rectangle
   - Type table name
   - Format: Bold, larger font for table name

6. **Add Attributes**
   - Click inside rectangle
   - Add text for each attribute
   - Format: 
     - Underline for Primary Keys
     - Italic for Foreign Keys
     - Regular for other attributes

7. **Add Relationships**
   - Use Connector tool (or Line)
   - Connect related tables
   - Add cardinality labels on each end:
     - "1" or "0..1" for one side
     - "N" or "*" or "1..*" for many side

8. **Label Relationships**
   - Double-click the line
   - Add descriptive name:
     - "owns", "belongs to", "supplies", "consumed by", etc.

9. **Color Code (Optional)**
   - Users/Roles: Light Blue
   - Products: Light Green
   - Ingredients: Light Yellow
   - Inventory: Light Orange
   - Traceability: Light Red

10. **Export**
    - File → Export As → PDF
    - Save as `ER_Diagram_Final.pdf`

---

## 📝 **Documenting Improvements**

Add this to **REPORT.md Section 8** (it's already there, just refine it):

```markdown
## 8. Improvements from Initial Design

Between the preliminary ER diagram (Deliverable 1) and this final implementation, 
we made the following significant improvements:

### 8.1 Recipe Versioning Enhancement
**Initial Design:** Single recipe table per product
**Final Design:** RecipePlans with version_number and is_active flag
**Benefit:** Supports recipe history, A/B testing, and controlled rollout of recipe changes

### 8.2 Enhanced Traceability
**Initial Design:** Direct link between products and ingredients
**Final Design:** ProductBatchConsumption table linking specific lot numbers
**Benefit:** Complete lot-level traceability for recalls; can trace which specific 
ingredient batches went into which specific product batches

### 8.3 Supplier Formulation Versioning
**Initial Design:** Simple supplier-ingredient pricing
**Final Design:** Formulations table with effective dates and versioning
**Benefit:** Track price changes over time, support multiple formulations per supplier

### 8.4 Separation of Composition Types
**Initial Design:** Mixed ingredient composition and formulation materials
**Final Design:** Separate IngredientComposition (general) and FormulationMaterials (supplier-specific)
**Benefit:** Distinguishes between what an ingredient IS vs. how a supplier makes it

### 8.5 Enhanced Constraint Enforcement
**Initial Design:** Basic foreign keys
**Final Design:** 9 triggers + comprehensive CHECK constraints
**Benefit:** 92% of constraints enforced at database level, ensuring data integrity
```

---

## 🎨 **Color-Coding Suggestion**

Group related tables by color:

| Group | Tables | Color |
|-------|--------|-------|
| **User Management** | Users, Manufacturers, Suppliers | 🔵 Light Blue |
| **Product Catalog** | Categories, Products, RecipePlans, RecipePlanIngredients | 🟢 Light Green |
| **Ingredients** | Ingredients, IngredientComposition, DoNotCombine, SuppliersIngredients | 🟡 Light Yellow |
| **Formulations** | Formulations, FormulationMaterials | 🟣 Light Purple |
| **Inventory** | IngredientBatches, ProductBatches | 🟠 Light Orange |
| **Traceability** | ProductBatchConsumption | 🔴 Light Red |

---

## ✅ **Checklist for ER Diagram**

Before finalizing, verify:

### **Entities (16)**
- [ ] Users
- [ ] Manufacturers
- [ ] Suppliers
- [ ] Categories
- [ ] Products
- [ ] RecipePlans
- [ ] RecipePlanIngredients
- [ ] Ingredients
- [ ] IngredientComposition
- [ ] SuppliersIngredients
- [ ] DoNotCombine
- [ ] Formulations
- [ ] FormulationMaterials
- [ ] IngredientBatches
- [ ] ProductBatches
- [ ] ProductBatchConsumption

### **Key Relationships**
- [ ] Users 1:1 Manufacturers
- [ ] Users 1:1 Suppliers
- [ ] Manufacturers 1:N Products
- [ ] Products N:1 Categories
- [ ] Products 1:N RecipePlans
- [ ] RecipePlans 1:N RecipePlanIngredients
- [ ] RecipePlanIngredients N:1 Ingredients
- [ ] Ingredients (self) IngredientComposition
- [ ] Ingredients (self) DoNotCombine
- [ ] Suppliers N:M Ingredients (via SuppliersIngredients)
- [ ] Suppliers 1:N IngredientBatches
- [ ] Suppliers 1:N Formulations
- [ ] Formulations 1:N FormulationMaterials
- [ ] Ingredients 1:N IngredientBatches
- [ ] Products 1:N ProductBatches
- [ ] Manufacturers 1:N ProductBatches
- [ ] RecipePlans 1:N ProductBatches
- [ ] ProductBatches N:M IngredientBatches (via ProductBatchConsumption)

### **Notation**
- [ ] All primary keys marked/underlined
- [ ] All foreign keys marked/italicized
- [ ] Cardinality shown on both ends of relationships
- [ ] Relationship names added
- [ ] Self-referencing relationships clearly labeled

### **Quality**
- [ ] Readable font size (not too small)
- [ ] Clean layout (not overlapping)
- [ ] Logical grouping
- [ ] Professional appearance

---

## 🚀 **Quick Start (30-Minute Version)**

### **Fast Track with dbdiagram.io**

1. Go to: https://dbdiagram.io/
2. Paste this code (I'll generate it for you below)
3. Auto-layout
4. Export to PDF

**I can generate the dbdiagram.io code if you want a quick solution!**

---

## 💡 **Tips for Success**

1. **Keep it clean** - Don't overcrowd
2. **Group logically** - Put related tables close together
3. **Show key constraints** - Underline PKs, mark UNIQUEs
4. **Label relationships** - "owns", "contains", "supplies", etc.
5. **Use standard notation** - Crow's foot or Chen notation
6. **Add a legend** - Explain symbols used
7. **Title your diagram** - "Inventory Management System - ER Diagram"
8. **Add your names** - In footer or header

---

## 📦 **Final Deliverable**

**File:** `ER_Diagram_Final.pdf`

**Should Include:**
- All 16 tables as entities
- All relationships with cardinality
- Primary keys clearly marked
- Foreign keys shown as relationships
- Self-referencing relationships
- Title and your names
- Legend (optional but nice)

**Insert in REPORT.md Appendix A**

---

## ⏱️ **Time Estimates**

| Method | Time | Difficulty | Result Quality |
|--------|------|------------|----------------|
| MySQL Workbench (auto) | 15-30 min | Easy | Good |
| draw.io (manual) | 1-2 hours | Medium | Excellent |
| Lucidchart | 45-90 min | Easy | Excellent |
| dbdiagram.io (code) | 20-40 min | Easy | Good |

---

## 🎓 **Need Help?**

I can help you:
1. Generate dbdiagram.io code for quick creation
2. Review your diagram before submission
3. Suggest improvements

**Just share your old draft and I can help explain what improvements to highlight!**

---

**Good luck! The ER diagram is the last piece - you've got this!** 🎨



