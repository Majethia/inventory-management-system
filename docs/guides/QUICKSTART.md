# Quick Start Guide
## Inventory Management System - MySQL Implementation

---

## Prerequisites

- **MySQL 8.0+** or **MariaDB 10.5+**
- **Python 3.8+**
- **pip** (Python package installer)

---

## Installation Steps

### 1. Install Python Dependencies

```bash
pip install mysql-connector-python
```

### 2. Create Database

```bash
# Connect to MySQL
mysql -u root -p

# In MySQL console:
CREATE DATABASE inventory_mgmt;
EXIT;
```

### 3. Execute SQL Files

**On Windows (PowerShell):**
```powershell
cd "E:\MS Stuff\DBMS\Project"

# Execute schema
Get-Content schema.sql | mysql -u root -p inventory_mgmt

# Execute triggers
Get-Content triggers.sql | mysql -u root -p inventory_mgmt

# Execute procedures
Get-Content procedures.sql | mysql -u root -p inventory_mgmt

# Execute views
Get-Content views.sql | mysql -u root -p inventory_mgmt

# Load sample data
Get-Content sample_data.sql | mysql -u root -p inventory_mgmt
```

**On Linux/Mac:**
```bash
cd /path/to/project

mysql -u root -p inventory_mgmt < schema.sql
mysql -u root -p inventory_mgmt < triggers.sql
mysql -u root -p inventory_mgmt < procedures.sql
mysql -u root -p inventory_mgmt < views.sql
mysql -u root -p inventory_mgmt < sample_data.sql
```

### 4. Configure Database Connection

```bash
# Copy example config
cp db_config.py.example db_config.py

# Edit db_config.py with your credentials
# Update: host, user, password, database
```

Example `db_config.py`:
```python
DB_CONFIG = {
    'host': 'localhost',
    'port': 3306,
    'user': 'root',
    'password': 'your_password',
    'database': 'inventory_mgmt',
    'raise_on_warnings': True,
    'autocommit': False
}
```

### 5. Run the Application

```bash
python app.py
```

---

## Sample Logins

### Manufacturers
- **Username:** `mfg001_user` | **Password:** `password` (after first-time setup)
- **Username:** `mfg002_user` | **Password:** `password`
- **Username:** `mfg003_user` | **Password:** `password`

### Suppliers
- **Username:** `supplier_acme` | **Password:** `password`
- **Username:** `supplier_bestfood` | **Password:** `password`
- **Username:** `james_miller` | **Password:** `password` (Supplier ID: 21)

### Viewer
- **Username:** `viewer_public` | **Password:** `password`

**Note:** Passwords in sample data are hashed with MD5. For demo purposes, the stored hash corresponds to "password".

---

## Testing the System

### Test Scenario 1: View Required Queries

1. Launch application: `python app.py`
2. Select option **[3] View Required Queries**
3. Run each query:
   - Query 1: Last batch ingredients for Steak Dinner (100)
   - Query 2: Supplier spending for MFG002
   - Query 3: Unit cost for lot 100-MFG001-B0901
   - Query 4: Conflicting ingredients
   - Query 5: Manufacturers not supplied by James Miller (21)

### Test Scenario 2: Manufacturer Operations

1. Login as `mfg001_user`
2. View your products
3. View recipe plans
4. Check inventory reports:
   - On-hand inventory
   - Nearly out-of-stock items
   - Almost expired lots
5. Try recall traceability

### Test Scenario 3: Supplier Operations

1. Login as `supplier_acme` (Supplier ID: 1)
2. View ingredients you supply
3. View your ingredient batches
4. Try creating a new ingredient batch
   - Remember: Expiration must be 90+ days from today
   - Lot number will be auto-generated

### Test Scenario 4: Viewer (Public) Access

1. Login as `viewer_public`
2. Browse products by category
3. View ingredient list for a product
4. Compare two products for incompatibilities

---

## Common Issues & Solutions

### Issue: "Cannot connect to MySQL"
**Solution:** Check `db_config.py` credentials and ensure MySQL is running
```bash
# Check MySQL status
sudo systemctl status mysql  # Linux
# or
net start MySQL  # Windows
```

### Issue: "Table doesn't exist"
**Solution:** Re-run SQL files in correct order
```bash
# Verify tables exist
mysql -u root -p -e "USE inventory_mgmt; SHOW TABLES;"
```

### Issue: "sp_register_user doesn't exist"
**Solution:** Ensure `procedures.sql` was executed successfully
```bash
mysql -u root -p -e "USE inventory_mgmt; SHOW PROCEDURE STATUS WHERE Db = 'inventory_mgmt';"
```

### Issue: "Trigger trg_ingredient_lot_number doesn't exist"
**Solution:** Re-execute `triggers.sql`
```bash
mysql -u root -p -e "USE inventory_mgmt; SHOW TRIGGERS;"
```

### Issue: "Login fails with sample credentials"
**Solution:** Sample data may not have been loaded. Check:
```bash
mysql -u root -p -e "USE inventory_mgmt; SELECT COUNT(*) FROM Users;"
# Should show at least 9 users
```

---

## Direct SQL Testing (Alternative)

If you want to test without the application:

```sql
-- Connect to database
mysql -u root -p inventory_mgmt

-- Test Query 1
SELECT i.name, ib.lot_number
FROM ProductBatches pb
JOIN ProductBatchConsumption pbc ON pb.batch_id = pbc.product_batch_id
JOIN IngredientBatches ib ON pbc.ingredient_batch_id = ib.batch_id
JOIN Ingredients i ON ib.ingredient_id = i.ingredient_id
WHERE pb.product_id = 100 AND pb.manufacturer_id = 'MFG001'
ORDER BY pb.production_date DESC LIMIT 1;

-- Test stored procedure
CALL sp_trace_recall(NULL, '100-MFG001-B0901', 20);

-- View on-hand inventory
SELECT * FROM v_inventory_on_hand LIMIT 10;
```

---

## Project Structure

```
Project/
├── schema.sql                      # Database schema
├── triggers.sql                    # All triggers
├── procedures.sql                  # Stored procedures
├── views.sql                       # Database views
├── queries.sql                     # Required queries
├── sample_data.sql                 # Sample data
├── app.py                          # Main application
├── db_connection.py                # Database connection handler
├── db_config.py                    # Database configuration (create this)
├── db_config.py.example            # Configuration template
├── ui/                             # User interface modules
│   ├── __init__.py
│   ├── login_menu.py              # Login/registration
│   ├── manufacturer_menu.py        # Manufacturer functions
│   ├── supplier_menu.py           # Supplier functions
│   ├── viewer_menu.py             # Viewer functions
│   └── query_menu.py              # Required queries
├── README.md                       # Full documentation
├── REPORT.md                       # Project report
├── QUICKSTART.md                   # This file
└── PROJECT_IMPLEMENTATION_PLAN.md  # Implementation plan
```

---

## What to Submit

For final project submission, include:

1. **SQL Files:**
   - `schema.sql` - All table definitions
   - `triggers.sql` - All triggers
   - `procedures.sql` - All stored procedures
   - `views.sql` - All views
   - `sample_data.sql` - Sample data
   - `queries.sql` - Required queries

2. **Python Application:**
   - `app.py` - Main application
   - `db_connection.py` - Database handler
   - `db_config.py.example` - Config template
   - `ui/` folder - All menu modules

3. **Documentation:**
   - `README.md` - Complete documentation
   - `REPORT.md` - Project report with FDs, normalization, constraints
   - ER Diagram (PDF or image)

4. **README.txt:**
   - Team member names
   - Compilation/execution instructions
   - Any special notes

---

## Next Steps

1. ✅ Verify all SQL files execute without errors
2. ✅ Test all 5 required queries
3. ✅ Test application menus for each role
4. ✅ Create ER diagram (use draw.io, Lucidchart, or MySQL Workbench)
5. ✅ Review REPORT.md and add your analysis
6. ✅ Prepare demo scenarios for presentation
7. ✅ Zip all files for submission

---

## Support

For questions:
- Check `README.md` for detailed documentation
- Review `REPORT.md` for design decisions
- Post in project questions forum
- Contact team members

---

**Good luck with your demo!** 🚀



