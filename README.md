# Inventory Management System
## Database Application for Prepared/Frozen Meals Manufacturer

---

## 📋 **Project Overview**

A comprehensive database application for managing inventory, production, and traceability in a frozen meals manufacturing facility. Features include:

- ✅ Multi-role access control (Manufacturer, Supplier, Viewer)
- ✅ Lot-level traceability for complete supply chain visibility
- ✅ FEFO (First-Expired-First-Out) inventory management
- ✅ Recall traceability with date windowing
- ✅ Do-not-combine ingredient incompatibility checking
- ✅ Automated lot number generation
- ✅ 90-day minimum expiration enforcement

---

## 🚀 **How to Run**

### **Quick Setup**

**Windows users:** Run `.\RUN_ME.ps1` for automated setup.

**All platforms (Manual Setup):**

#### **1. Install Dependencies**
```bash
pip install -r requirements.txt
```

#### **2. Configure Database**
```bash
cp example.env .env     # Windows: copy example.env .env
nano .env               # Windows: notepad .env
```

Set your MySQL password in `.env`:
```
DB_PASSWORD=your_actual_password
```

#### **3. Create Database**
```bash
mysql -u root -p -e "CREATE DATABASE inventory_mgmt;"
```

#### **4. Load Database Schema**
```bash
mysql -u root -p inventory_mgmt < database_schema.sql
```

Creates 16 tables, 9 triggers, 7 procedures, 10 views.

#### **5. Load Sample Data**
```bash
mysql -u root -p inventory_mgmt < sample_data_provided.sql
```

Loads 5 users, 2 products, 11 ingredient batches, 2 product batches.

#### **6. Run Application**
```bash
python inventory_app.py
```

---

## 🔑 **Sample Login Credentials**

### **Manufacturers:**
- Username: `john_smith` | Password: `password`
- Username: `alice_lee` | Password: `password`

### **Suppliers:**
- Username: `jane_doe` | Password: `password`
- Username: `james_miller` | Password: `password`

### **Viewer:**
- Username: `bob_johnson` | Password: `password`

---

## 📖 **Application Features**

### **Main Menu (Before Login):**
- [1] Login
- [2] View Required Queries (Public - no login needed)
- [3] Exit

### **Manufacturer Menu:**
- View products owned
- View inventory reports
- View recipe plans
- Access to production and cost reports

### **Supplier Menu:**
- View ingredients supplied
- View ingredient batches created
- Manage supplier catalog

### **Viewer Menu (Public):**
- Browse all products
- View product ingredient lists

### **Required Queries (Public Access):**
1. Last batch ingredients for Steak Dinner (100) by MFG001
2. Supplier spending for MFG002
3. Unit cost for product lot 100-MFG001-B0901
4. Conflicting ingredients for specific lot
5. Manufacturers NOT supplied by James Miller (21)

---

## 💻 **System Requirements**

- **Python:** 3.8 or higher
- **MySQL:** 8.0+ or MariaDB 10.5+
- **OS:** Windows, Linux, or macOS
- **Dependencies:** Listed in `requirements.txt`

---

## 🧪 **Testing**

After setup, verify everything works:

### **Test Database:**
```powershell
mysql -u root -p inventory_mgmt -e "SHOW TABLES;"
# Should show 16 tables
```

### **Test Data:**
```powershell
mysql -u root -p inventory_mgmt -e "SELECT COUNT(*) FROM Users;"
# Should show 5 users
```

### **Test Application:**
```powershell
python inventory_app.py
# Should show main menu
```

---

## 🏗️ **Database Architecture**

### **16 Tables (All BCNF Normalized):**
- Users, Manufacturers, Suppliers
- Categories, Products
- RecipePlans, RecipePlanIngredients
- Ingredients, IngredientComposition
- SuppliersIngredients, DoNotCombine
- Formulations, FormulationMaterials
- IngredientBatches, ProductBatches
- ProductBatchConsumption (traceability)

### **9 Triggers:**
- Auto-generate lot numbers (ingredient & product)
- Prevent expired consumption
- Maintain inventory on-hand
- Validate 90-day expiration
- Validate compound composition
- Validate batch sizes
- Validate supplier authorization

### **7 Stored Procedures:**
- Register user
- Create product batch (manual)
- Create product batch (FEFO auto-select)
- Trace recall (find affected batches)
- Evaluate health risk (do-not-combine)
- Get flattened ingredients
- Compare products for incompatibilities

### **10 Views:**
- Active formulations, Inventory on-hand
- Nearly out-of-stock, Almost expired lots
- Product batch summary, Health risk violations
- Flattened product BOM, Supplier performance
- Manufacturer production, Recipe requirements

---

## 📊 **Design Highlights**

- **Normalization:** All tables in BCNF
- **Constraints:** 92% enforced in database, 8% in application
- **Traceability:** Complete lot-level tracking
- **Security:** Environment variables, no hardcoded passwords
- **Graduate Features:** FEFO, Recall, Do-Not-Combine all implemented

---

## 🆘 **Troubleshooting**

### **Error: "DB_PASSWORD not set"**
- Edit `.env` file and set your MySQL password

### **Error: "Cannot connect to MySQL"**
- Ensure MySQL is running
- Verify password in `.env` is correct

### **Error: "Database already exists"**
- Run: `mysql -u root -p -e "DROP DATABASE inventory_mgmt;"`
- Then retry setup

---

## 📚 **Documentation**

- **README.txt** - Simple setup guide
- **REPORT.md** - Complete design analysis with functional dependencies, normalization, and constraints
- **Updated ERD.pdf** - Visual database schema

---

## 👥 **Team Members**

[Add your team member names here]

---

## 📄 **License**

Academic project for Database Management Systems course.


