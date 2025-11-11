#!/usr/bin/env python3
"""
Inventory Management System - Complete Application
Database Application Project - Prepared/Frozen Meals Manufacturer

Single-file implementation with all required features:
- Role-based menus (Manufacturer, Supplier, Viewer)
- All 5 required queries
- Database operations using mysql-connector
- No ORM (pure SQL as required)
"""

import mysql.connector
from mysql.connector import Error
import hashlib
import sys
import os
from dotenv import load_dotenv

# Load environment variables
load_dotenv()

# Database configuration
DB_CONFIG = {
    'host': os.getenv('DB_HOST', 'localhost'),
    'port': int(os.getenv('DB_PORT', 3306)),
    'user': os.getenv('DB_USER', 'root'),
    'password': os.getenv('DB_PASSWORD'),
    'database': os.getenv('DB_NAME', 'inventory_mgmt'),
    'auth_plugin': 'mysql_native_password'
}

# ============================================================================
# DATABASE CONNECTION
# ============================================================================

class DB:
    """Simple database connection wrapper"""
    
    def __init__(self):
        self.conn = None
        self.cursor = None
    
    def connect(self):
        try:
            self.conn = mysql.connector.connect(**DB_CONFIG)
            self.cursor = self.conn.cursor(dictionary=True)
            return True
        except Error as e:
            print(f"Connection error: {e}")
            return False
    
    def query(self, sql, params=()):
        """Execute SELECT query"""
        self.cursor.execute(sql, params)
        return self.cursor.fetchall()
    
    def execute(self, sql, params=()):
        """Execute INSERT/UPDATE/DELETE"""
        self.cursor.execute(sql, params)
        self.conn.commit()
        return self.cursor.rowcount
    
    def close(self):
        if self.cursor:
            self.cursor.close()
        if self.conn:
            self.conn.close()

# ============================================================================
# AUTHENTICATION
# ============================================================================

def login(db):
    """User login"""
    print("\n" + "="*60)
    print("LOGIN")
    print("="*60)
    
    username = input("\nUsername: ").strip()
    password = input("Password: ").strip()
    
    if not username or not password:
        return None
    
    # Hash password
    pwd_hash = hashlib.md5(password.encode()).hexdigest()
    
    # Verify credentials
    sql = "SELECT user_id, username, role FROM Users WHERE username = %s AND password_hash = %s"
    result = db.query(sql, (username, pwd_hash))
    
    return result[0] if result else None

def get_entity_id(db, user_id, role):
    """Get manufacturer_id or supplier_id"""
    if role == 'manufacturer':
        result = db.query("SELECT manufacturer_id FROM Manufacturers WHERE user_id = %s", (user_id,))
        return result[0]['manufacturer_id'] if result else None
    elif role == 'supplier':
        result = db.query("SELECT supplier_id FROM Suppliers WHERE user_id = %s", (user_id,))
        return result[0]['supplier_id'] if result else None
    return None

# ============================================================================
# REQUIRED QUERIES (All 5)
# ============================================================================

def run_queries(db):
    """Display all 5 required queries"""
    while True:
        print("\n" + "="*60)
        print("REQUIRED QUERIES")
        print("="*60)
        print("\n[1] Query 1: Last batch ingredients for Steak Dinner (100)")
        print("[2] Query 2: Supplier spending for MFG002")
        print("[3] Query 3: Unit cost for lot 100-MFG001-B0901")
        print("[4] Query 4: Conflicting ingredients for lot")
        print("[5] Query 5: Manufacturers not supplied by James Miller (21)")
        print("[0] Back")
        
        choice = input("\nChoice: ").strip()
        
        if choice == '1':
            sql = """
                SELECT i.name, ib.lot_number, pbc.quantity_consumed_oz
                FROM ProductBatches pb
                JOIN ProductBatchConsumption pbc ON pb.batch_id = pbc.product_batch_id
                JOIN IngredientBatches ib ON pbc.ingredient_batch_id = ib.batch_id
                JOIN Ingredients i ON ib.ingredient_id = i.ingredient_id
                WHERE pb.product_id = 100 AND pb.manufacturer_id = 'MFG001'
                ORDER BY pb.production_date DESC LIMIT 10
            """
            results = db.query(sql)
            print(f"\n{'Ingredient':<25} {'Lot Number':<20} {'Quantity':<10}")
            print("-"*60)
            for row in results:
                print(f"{row['name']:<25} {row['lot_number']:<20} {row['quantity_consumed_oz']:<10}")
        
        elif choice == '2':
            sql = """
                SELECT s.name, ROUND(SUM(pbc.quantity_consumed_oz * ib.cost_per_oz), 2) AS total
                FROM ProductBatches pb
                JOIN ProductBatchConsumption pbc ON pb.batch_id = pbc.product_batch_id
                JOIN IngredientBatches ib ON pbc.ingredient_batch_id = ib.batch_id
                JOIN Suppliers s ON ib.supplier_id = s.supplier_id
                WHERE pb.manufacturer_id = 'MFG002'
                GROUP BY s.name
            """
            results = db.query(sql)
            print(f"\n{'Supplier':<30} {'Total Spent':<15}")
            print("-"*50)
            for row in results:
                print(f"{row['name']:<30} ${row['total']:<14.2f}")
        
        elif choice == '3':
            sql = "SELECT lot_number, unit_cost, total_cost, produced_units FROM ProductBatches WHERE lot_number = '100-MFG001-B0901'"
            results = db.query(sql)
            if results:
                r = results[0]
                print(f"\nLot: {r['lot_number']}")
                print(f"Units: {r['produced_units']}")
                print(f"Total Cost: ${r['total_cost']:.2f}")
                print(f"Unit Cost: ${r['unit_cost']:.4f}")
        
        elif choice == '4':
            sql = """
                WITH ProductIngredients AS (
                    SELECT DISTINCT ib.ingredient_id
                    FROM ProductBatches pb
                    JOIN ProductBatchConsumption pbc ON pb.batch_id = pbc.product_batch_id
                    JOIN IngredientBatches ib ON pbc.ingredient_batch_id = ib.batch_id
                    WHERE pb.lot_number = '100-MFG001-B0901'
                )
                SELECT DISTINCT i.name
                FROM DoNotCombine dnc
                JOIN Ingredients i ON (
                    (dnc.ingredient_a_id = i.ingredient_id AND dnc.ingredient_b_id IN (SELECT ingredient_id FROM ProductIngredients))
                    OR (dnc.ingredient_b_id = i.ingredient_id AND dnc.ingredient_a_id IN (SELECT ingredient_id FROM ProductIngredients))
                )
                WHERE i.ingredient_id NOT IN (SELECT ingredient_id FROM ProductIngredients)
            """
            results = db.query(sql)
            print("\nConflicting Ingredients:")
            for row in results:
                print(f"  - {row['name']}")
        
        elif choice == '5':
            sql = """
                SELECT m.manufacturer_id, m.name
                FROM Manufacturers m
                WHERE NOT EXISTS (
                    SELECT 1 FROM ProductBatches pb
                    JOIN ProductBatchConsumption pbc ON pb.batch_id = pbc.product_batch_id
                    JOIN IngredientBatches ib ON pbc.ingredient_batch_id = ib.batch_id
                    WHERE pb.manufacturer_id = m.manufacturer_id AND ib.supplier_id = 21
                )
            """
            results = db.query(sql)
            print("\nManufacturers NOT supplied by James Miller:")
            for row in results:
                print(f"  - {row['name']} ({row['manufacturer_id']})")
        
        elif choice == '0':
            break
        
        input("\nPress Enter to continue...")

# ============================================================================
# MANUFACTURER MENU
# ============================================================================

def manufacturer_menu(db, mfg_id):
    """Manufacturer role menu"""
    while True:
        print("\n" + "="*60)
        print(f"MANUFACTURER MENU - {mfg_id}")
        print("="*60)
        print("\n[1] View My Products")
        print("[2] View Inventory Reports")
        print("[3] View Recipe Plans")
        print("[0] Logout")
        
        choice = input("\nChoice: ").strip()
        
        if choice == '1':
            sql = "SELECT product_id, name, standard_batch_size FROM Products WHERE manufacturer_id = %s"
            results = db.query(sql, (mfg_id,))
            print(f"\n{'ID':<8} {'Product':<30} {'Batch Size':<12}")
            print("-"*55)
            for row in results:
                print(f"{row['product_id']:<8} {row['name']:<30} {row['standard_batch_size']:<12}")
        
        elif choice == '2':
            sql = "SELECT * FROM v_inventory_on_hand LIMIT 20"
            results = db.query(sql)
            print(f"\n{'Lot Number':<20} {'Ingredient':<25} {'Quantity':<12}")
            print("-"*60)
            for row in results:
                print(f"{row['lot_number']:<20} {row['ingredient_name']:<25} {row['on_hand_oz']:<12.2f}")
        
        elif choice == '3':
            sql = """
                SELECT rp.plan_id, p.name, rp.version_number, rp.is_active
                FROM RecipePlans rp
                JOIN Products p ON rp.product_id = p.product_id
                WHERE p.manufacturer_id = %s
            """
            results = db.query(sql, (mfg_id,))
            print(f"\n{'Plan ID':<10} {'Product':<30} {'Version':<10} {'Active':<8}")
            print("-"*65)
            for row in results:
                active = "Yes" if row['is_active'] else "No"
                print(f"{row['plan_id']:<10} {row['name']:<30} {row['version_number']:<10} {active:<8}")
        
        elif choice == '0':
            break
        
        input("\nPress Enter to continue...")

# ============================================================================
# SUPPLIER MENU
# ============================================================================

def supplier_menu(db, supplier_id):
    """Supplier role menu"""
    while True:
        print("\n" + "="*60)
        print(f"SUPPLIER MENU - Supplier {supplier_id}")
        print("="*60)
        print("\n[1] View My Ingredients")
        print("[2] View My Batches")
        print("[0] Logout")
        
        choice = input("\nChoice: ").strip()
        
        if choice == '1':
            sql = """
                SELECT i.ingredient_id, i.name, i.type
                FROM SuppliersIngredients si
                JOIN Ingredients i ON si.ingredient_id = i.ingredient_id
                WHERE si.supplier_id = %s AND si.can_supply = TRUE
            """
            results = db.query(sql, (supplier_id,))
            print(f"\n{'ID':<8} {'Ingredient':<30} {'Type':<12}")
            print("-"*55)
            for row in results:
                print(f"{row['ingredient_id']:<8} {row['name']:<30} {row['type']:<12}")
        
        elif choice == '2':
            sql = """
                SELECT ib.lot_number, i.name, ib.quantity_oz, ib.expiration_date
                FROM IngredientBatches ib
                JOIN Ingredients i ON ib.ingredient_id = i.ingredient_id
                WHERE ib.supplier_id = %s
                ORDER BY ib.intake_date DESC LIMIT 20
            """
            results = db.query(sql, (supplier_id,))
            print(f"\n{'Lot Number':<20} {'Ingredient':<25} {'Quantity':<12} {'Expires':<12}")
            print("-"*75)
            for row in results:
                print(f"{row['lot_number']:<20} {row['name']:<25} {row['quantity_oz']:<12.2f} {str(row['expiration_date']):<12}")
        
        elif choice == '0':
            break
        
        input("\nPress Enter to continue...")

# ============================================================================
# VIEWER MENU
# ============================================================================

def viewer_menu(db):
    """Viewer role menu"""
    while True:
        print("\n" + "="*60)
        print("VIEWER MENU - Public Access")
        print("="*60)
        print("\n[1] Browse Products")
        print("[2] View Product Ingredients")
        print("[0] Logout")
        
        choice = input("\nChoice: ").strip()
        
        if choice == '1':
            sql = """
                SELECT p.product_id, p.name, c.name AS category, m.name AS manufacturer
                FROM Products p
                JOIN Categories c ON p.category_id = c.category_id
                JOIN Manufacturers m ON p.manufacturer_id = m.manufacturer_id
            """
            results = db.query(sql)
            print(f"\n{'ID':<8} {'Product':<30} {'Category':<15} {'Manufacturer':<20}")
            print("-"*80)
            for row in results:
                print(f"{row['product_id']:<8} {row['name']:<30} {row['category']:<15} {row['manufacturer']:<20}")
        
        elif choice == '2':
            product_id = input("\nEnter Product ID: ").strip()
            try:
                db.cursor.callproc('sp_get_flattened_ingredients', (int(product_id),))
                for result in db.cursor.stored_results():
                    ingredients = result.fetchall()
                if ingredients:
                    print(f"\n{'Ingredient':<30} {'Contribution (oz)':<20}")
                    print("-"*55)
                    for ing in ingredients:
                        print(f"{ing['ingredient_name']:<30} {ing['total_contribution_oz']:<20.3f}")
                else:
                    print("\nNo active recipe found")
            except Exception as e:
                print(f"Error: {e}")
        
        elif choice == '0':
            break
        
        input("\nPress Enter to continue...")

# ============================================================================
# MAIN APPLICATION
# ============================================================================

def main():
    """Main application"""
    
    # Validate environment
    if not DB_CONFIG['password']:
        print("\nERROR: DB_PASSWORD not set!")
        print("  1. Copy example.env to .env")
        print("  2. Edit .env and set DB_PASSWORD")
        sys.exit(1)
    
    # Connect to database
    db = DB()
    if not db.connect():
        print("\nFailed to connect to database!")
        sys.exit(1)
    
    print("\n" + "="*60)
    print("   INVENTORY MANAGEMENT SYSTEM")
    print("   Prepared/Frozen Meals Manufacturer")
    print("="*60)
    print("\n[OK] Database connected")
    
    # Main loop
    current_user = None
    
    try:
        while True:
            # Main menu
            print("\n" + "="*60)
            print("MAIN MENU")
            print("="*60)
            
            if current_user:
                print(f"\nLogged in as: {current_user['username']} ({current_user['role']})")
                print("\n[1] Access Role Menu")
                print("[2] View Required Queries")
                print("[3] Logout")
                print("[4] Exit")
            else:
                print("\n[1] Login")
                print("[2] View Required Queries")
                print("[3] Exit")
            
            choice = input("\nChoice: ").strip()
            
            # Handle choices
            if not current_user:
                if choice == '1':
                    user = login(db)
                    if user:
                        current_user = user
                        entity_id = get_entity_id(db, user['user_id'], user['role'])
                        current_user['entity_id'] = entity_id
                        print(f"\n[OK] Welcome, {user['username']}!")
                        input("\nPress Enter to continue...")
                    else:
                        print("\nInvalid credentials")
                        input("\nPress Enter to continue...")
                
                elif choice == '2':
                    run_queries(db)
                
                elif choice == '3':
                    break
            
            else:
                if choice == '1':
                    # Route to role menu
                    if current_user['role'] == 'manufacturer':
                        manufacturer_menu(db, current_user['entity_id'])
                    elif current_user['role'] == 'supplier':
                        supplier_menu(db, current_user['entity_id'])
                    elif current_user['role'] == 'viewer':
                        viewer_menu(db)
                
                elif choice == '2':
                    run_queries(db)
                
                elif choice == '3':
                    current_user = None
                    print("\n[OK] Logged out")
                    input("\nPress Enter to continue...")
                
                elif choice == '4':
                    break
    
    except KeyboardInterrupt:
        print("\n\nGoodbye!")
    
    finally:
        db.close()

if __name__ == '__main__':
    main()

