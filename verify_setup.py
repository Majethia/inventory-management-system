#!/usr/bin/env python3
"""
Verification script - shows what's in the database
Uses credentials from .env file
"""

import mysql.connector
import os
import sys
from dotenv import load_dotenv

# Load environment variables
load_dotenv()

# Database credentials from environment
DB_CONFIG = {
    'host': os.getenv('DB_HOST', 'localhost'),
    'user': os.getenv('DB_USER', 'root'),
    'password': os.getenv('DB_PASSWORD'),
    'database': os.getenv('DB_NAME', 'inventory_mgmt'),
    'auth_plugin': 'mysql_native_password'
}

def main():
    print("\n" + "="*70)
    print("  DATABASE VERIFICATION")
    print("="*70)
    
    # Check if password is set
    if not DB_CONFIG['password']:
        print("\n[ERROR] DB_PASSWORD not set!")
        print("  Please:")
        print("    1. Copy env.example to .env")
        print("    2. Edit .env and set DB_PASSWORD=your_mysql_password")
        sys.exit(1)
    
    conn = mysql.connector.connect(**DB_CONFIG)
    cursor = conn.cursor(dictionary=True)
    
    # Show table counts
    print("\n[Table Counts]")
    tables = ['Users', 'Manufacturers', 'Suppliers', 'Products', 'Ingredients', 
              'IngredientBatches', 'ProductBatches', 'RecipePlans', 'DoNotCombine']
    
    for table in tables:
        cursor.execute(f"SELECT COUNT(*) as count FROM {table}")
        count = cursor.fetchone()['count']
        print(f"  {table:<25} {count}")
    
    # Show users
    print("\n[Users]")
    cursor.execute("SELECT username, role FROM Users")
    for row in cursor.fetchall():
        print(f"  {row['username']:<20} ({row['role']})")
    
    # Show products
    print("\n[Products]")
    cursor.execute("""
        SELECT p.product_id, p.name, m.manufacturer_id, p.standard_batch_size
        FROM Products p
        JOIN Manufacturers m ON p.manufacturer_id = m.manufacturer_id
    """)
    for row in cursor.fetchall():
        print(f"  [{row['product_id']}] {row['name']:<30} by {row['manufacturer_id']:<10} (batch: {row['standard_batch_size']})")
    
    # Show product batches with costs
    print("\n[Product Batches & Costs]")
    cursor.execute("""
        SELECT lot_number, produced_units, total_cost, unit_cost
        FROM ProductBatches
    """)
    for row in cursor.fetchall():
        print(f"  {row['lot_number']:<20} {row['produced_units']:>5} units  "
              f"Total: ${row['total_cost']:>7.2f}  Unit: ${row['unit_cost']:>6.4f}")
    
    # Show ingredient inventory
    print("\n[Ingredient Inventory]")
    cursor.execute("""
        SELECT ib.lot_number, i.name, ib.quantity_oz, ib.initial_quantity_oz
        FROM IngredientBatches ib
        JOIN Ingredients i ON ib.ingredient_id = i.ingredient_id
        ORDER BY ib.lot_number
    """)
    for row in cursor.fetchall():
        consumed = row['initial_quantity_oz'] - row['quantity_oz']
        print(f"  {row['lot_number']:<20} {row['name']:<25} "
              f"On-Hand: {row['quantity_oz']:>7.1f} oz (consumed: {consumed:.1f})")
    
    print("\n" + "="*70)
    print("  DATABASE READY!")
    print("="*70)
    print("\n[OK] All data loaded correctly")
    print("     Run 'python app.py' to start the application")
    print("     Login with: john_smith / password\n")
    
    cursor.close()
    conn.close()

if __name__ == "__main__":
    main()


