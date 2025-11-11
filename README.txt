================================================================================
DATABASE APPLICATION PROJECT
Inventory Management for Prepared/Frozen Meals Manufacturer
================================================================================

TEAM MEMBERS:
  - [Student 1 Name] (Unity ID: xxx)
  - [Student 2 Name] (Unity ID: xxx)
  - [Student 3 Name] (Unity ID: xxx)
  - [Student 4 Name] (Unity ID: xxx)

================================================================================
FILES INCLUDED
================================================================================

SQL Files (Database):
  1. database_schema.sql    - ALL database objects (schema, triggers, procedures, 
                              views, constraints) - File 1 as per requirements
  2. sample_data_provided.sql - Sample data for testing - File 2 as per requirements
  
  Note: Individual files also included for reference:
        - schema.sql, triggers.sql, procedures.sql, views.sql, queries.sql

Python Application:
  1. app.py                 - Main application
  2. db_connection.py       - Database connection handler
  3. db_config.py.example   - Configuration template
  4. ui/ folder             - User interface modules (6 files)
     - login_menu.py
     - manufacturer_menu.py
     - supplier_menu.py
     - viewer_menu.py
     - query_menu.py
     - __init__.py

Setup & Testing:
  1. setup_simple.py        - Automated database setup
  2. test_queries.py        - Test all 5 required queries
  3. verify_setup.py        - Verify database contents

Documentation:
  1. README.md              - Complete project documentation
  2. REPORT.md              - FDs, normalization, constraints analysis
  3. ER_Diagram.pdf         - Entity-Relationship diagram

================================================================================
SETUP INSTRUCTIONS
================================================================================

PREREQUISITES:
  - Python 3.8 or higher
  - MySQL 8.0 or MariaDB 10.5+
  - pip (Python package manager)

STEP 1: Install Python dependencies
  
  pip install mysql-connector-python

STEP 2: Configure database credentials
  
  - Copy env.example to .env:
    copy env.example .env
  
  - Edit .env file and set your MySQL password:
    notepad .env
  
  - Change this line:
    DB_PASSWORD=your_mysql_password_here
  
  - Save and close

STEP 3: Setup database
  
  Option A - Automated (Recommended):
    python setup_simple.py
    
    This automatically loads both SQL files and verifies installation.
    Expected output: "SUCCESS! Database setup complete"
  
  Option B - Manual:
    mysql -u root -p inventory_mgmt < database_schema.sql
    mysql -u root -p inventory_mgmt < sample_data_provided.sql
  
  Note: database_schema.sql contains ALL database objects:
        - 16 tables with constraints
        - 9 triggers
        - 7 stored procedures
        - 10 views

STEP 4: Run application
  
  python app.py
  
  You will see a menu-driven interface with login options.

================================================================================
SAMPLE LOGIN CREDENTIALS
================================================================================

Manufacturer Users:
  Username: john_smith    Password: password
  Username: alice_lee     Password: password

Supplier Users:
  Username: jane_doe      Password: password
  Username: james_miller  Password: password

Viewer User:
  Username: bob_johnson   Password: password

================================================================================
TESTING THE APPLICATION
================================================================================

Option 1: Test Required Queries (no login needed)
  
  python test_queries.py
  
  This runs all 5 required project queries and displays results.

Option 2: Verify Database Setup
  
  python verify_setup.py
  
  This shows what data is in the database.

Option 3: Use Application Interface
  
  python app.py
  
  Then select:
  - [3] View Required Queries (Public) - to see all 5 queries
  - [1] Login - to access role-specific menus

================================================================================
APPLICATION FEATURES
================================================================================

MANUFACTURER MENU:
  - Manage Products (create, update, view)
  - Manage Recipe Plans (create, version, activate)
  - Record Ingredient Receipt (with 90-day validation)
  - Create Product Batch (manual or FEFO auto-select)
  - Reports (on-hand, out-of-stock, expiring, batch costs)
  - Recall Traceability (GRAD feature)

SUPPLIER MENU:
  - Manage Ingredients Supplied
  - Manage Formulations (pricing, composition)
  - Create Ingredient Batch (lot intake)
  - Manage Do-Not-Combine List (GRAD feature)

VIEWER MENU:
  - Browse Products (by manufacturer, category)
  - View Product Ingredient Lists
  - Compare Products for Incompatibilities (GRAD feature)

QUERY MENU (Accessible to all):
  - Query 1: Last batch ingredients for Steak Dinner (100)
  - Query 2: Supplier spending for MFG002
  - Query 3: Unit cost for lot 100-MFG001-B0901
  - Query 4: Conflicting ingredients for lot
  - Query 5: Manufacturers not supplied by James Miller (21)

================================================================================
SYSTEM REQUIREMENTS
================================================================================

Operating Systems:
  - Windows 10/11
  - Linux (Ubuntu 20.04+)
  - macOS 10.15+

Python Version:
  - Python 3.8 or higher
  - Tested on Python 3.13

Database:
  - MySQL 8.0+ or MariaDB 10.5+

Python Packages:
  - mysql-connector-python (version 8.0+)

================================================================================
TROUBLESHOOTING
================================================================================

Issue: "Authentication plugin not supported"
Solution: 
  Run this in MySQL command line:
  ALTER USER 'root'@'localhost' IDENTIFIED WITH mysql_native_password BY 'your_password';

Issue: "Cannot connect to MySQL"
Solution: 
  - Ensure MySQL service is running
  - Verify password in setup_simple.py is correct
  - Check MySQL is on port 3306

Issue: "Table already exists"
Solution: 
  The setup script will drop and recreate the database automatically.
  Just run: python setup_simple.py

Issue: "Module not found: mysql"
Solution:
  pip install mysql-connector-python

For detailed troubleshooting, see README.md

================================================================================
ADDITIONAL NOTES
================================================================================

Implementation Notes:
  - No ORM tools used (as required)
  - Pure SQL with Python mysql-connector (JDBC-equivalent)
  - Menu-driven CLI interface
  - All constraints properly enforced (92% in DB, 8% in app)
  - Graduate features fully implemented
  - Sample data uses instructor-provided data

Database Features:
  - 16 tables in BCNF normalization
  - 9 triggers for business rule enforcement
  - 7 stored procedures for complex operations
  - 10 views for reporting
  - Full lot-level traceability
  - FEFO inventory management
  - Do-not-combine health risk checking

Testing:
  - All 5 required queries tested and working
  - Sample data includes 2 manufacturers, 2 suppliers, 2 products
  - Cost calculations verified ($3.50/unit for Steak Dinner, $2.40/unit for Mac & Cheese)

For detailed documentation, see:
  - README.md (complete documentation)
  - REPORT.md (design analysis with FDs, normalization, constraints)
  - QUICKSTART.md (quick setup guide)

================================================================================
CONTACT
================================================================================

For questions about this implementation:
  - Review README.md for detailed documentation
  - Check REPORT.md for design decisions
  - Contact team members (listed above)

================================================================================


