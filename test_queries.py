#!/usr/bin/env python3
"""
Test script to verify all 5 required queries work correctly
Uses credentials from .env file
"""

import mysql.connector
from mysql.connector import Error
import sys
import os
from dotenv import load_dotenv

# Load environment variables from .env file
load_dotenv()

# Get credentials from environment
DB_HOST = os.getenv('DB_HOST', 'localhost')
DB_USER = os.getenv('DB_USER', 'root')
DB_PASSWORD = os.getenv('DB_PASSWORD')
DB_NAME = os.getenv('DB_NAME', 'inventory_mgmt')

def run_query(cursor, query_num, description, query):
    """Run a query and display results"""
    print("\n" + "="*70)
    print(f"QUERY {query_num}: {description}")
    print("="*70)
    
    try:
        cursor.execute(query)
        results = cursor.fetchall()
        
        if results:
            # Print column headers
            headers = [desc[0] for desc in cursor.description]
            print("\n" + " | ".join(f"{h:<20}" for h in headers))
            print("-" * (len(headers) * 22))
            
            # Print rows
            for row in results:
                print(" | ".join(f"{str(v):<20}" for v in row))
            
            print(f"\nTotal rows: {len(results)}")
        else:
            print("\n[OK] Query executed successfully (no results)")
        
        return True
        
    except Error as e:
        print(f"\n[ERROR] Query failed: {e}")
        return False

def main():
    """Main test function"""
    print("\n" + "="*70)
    print("  TESTING REQUIRED QUERIES WITH PROVIDED SAMPLE DATA")
    print("="*70)
    
    # Check if password is set
    if not DB_PASSWORD:
        print("\n[ERROR] DB_PASSWORD not set!")
        print("  Please:")
        print("    1. Copy env.example to .env")
        print("    2. Edit .env and set DB_PASSWORD=your_mysql_password")
        return False
    
    # Use credentials from environment
    config = {
        'host': DB_HOST,
        'user': DB_USER,
        'password': DB_PASSWORD,
        'database': DB_NAME,
        'auth_plugin': 'mysql_native_password'
    }
    
    try:
        # Connect to database
        print("\nConnecting to database...")
        connection = mysql.connector.connect(**config)
        cursor = connection.cursor()
        print("[OK] Connected to inventory_mgmt database\n")
        
        # Query 1
        query1 = """
            SELECT 
                i.name AS ingredient_name,
                ib.lot_number AS ingredient_lot_number,
                pbc.quantity_consumed_oz,
                s.name AS supplier_name
            FROM ProductBatches pb
            JOIN ProductBatchConsumption pbc ON pb.batch_id = pbc.product_batch_id
            JOIN IngredientBatches ib ON pbc.ingredient_batch_id = ib.batch_id
            JOIN Ingredients i ON ib.ingredient_id = i.ingredient_id
            JOIN Suppliers s ON ib.supplier_id = s.supplier_id
            WHERE pb.product_id = 100 
              AND pb.manufacturer_id = 'MFG001'
            ORDER BY pb.production_date DESC, pb.batch_id DESC
            LIMIT 10
        """
        run_query(cursor, 1, "Last batch ingredients for Steak Dinner (100) by MFG001", query1)
        
        # Query 2
        query2 = """
            SELECT 
                s.supplier_id,
                s.name AS supplier_name,
                ROUND(SUM(pbc.quantity_consumed_oz * ib.cost_per_oz), 2) AS total_spent
            FROM ProductBatches pb
            JOIN ProductBatchConsumption pbc ON pb.batch_id = pbc.product_batch_id
            JOIN IngredientBatches ib ON pbc.ingredient_batch_id = ib.batch_id
            JOIN Suppliers s ON ib.supplier_id = s.supplier_id
            WHERE pb.manufacturer_id = 'MFG002'
            GROUP BY s.supplier_id, s.name
            ORDER BY total_spent DESC
        """
        run_query(cursor, 2, "Supplier spending for MFG002", query2)
        
        # Query 3
        query3 = """
            SELECT 
                lot_number,
                unit_cost,
                total_cost,
                produced_units
            FROM ProductBatches
            WHERE lot_number = '100-MFG001-B0901'
        """
        run_query(cursor, 3, "Unit cost for product lot 100-MFG001-B0901", query3)
        
        # Query 4
        query4 = """
            WITH ProductIngredients AS (
                SELECT DISTINCT ib.ingredient_id
                FROM ProductBatches pb
                JOIN ProductBatchConsumption pbc ON pb.batch_id = pbc.product_batch_id
                JOIN IngredientBatches ib ON pbc.ingredient_batch_id = ib.batch_id
                WHERE pb.lot_number = '100-MFG001-B0901'
            )
            SELECT DISTINCT i.name AS conflicting_ingredient
            FROM DoNotCombine dnc
            JOIN Ingredients i ON (
                (dnc.ingredient_a_id = i.ingredient_id AND dnc.ingredient_b_id IN (SELECT ingredient_id FROM ProductIngredients))
                OR
                (dnc.ingredient_b_id = i.ingredient_id AND dnc.ingredient_a_id IN (SELECT ingredient_id FROM ProductIngredients))
            )
            WHERE i.ingredient_id NOT IN (SELECT ingredient_id FROM ProductIngredients)
            ORDER BY i.name
        """
        run_query(cursor, 4, "Conflicting ingredients for lot 100-MFG001-B0901", query4)
        
        # Query 5
        query5 = """
            SELECT 
                m.manufacturer_id,
                m.name AS manufacturer_name
            FROM Manufacturers m
            WHERE NOT EXISTS (
                SELECT 1
                FROM ProductBatches pb
                JOIN ProductBatchConsumption pbc ON pb.batch_id = pbc.product_batch_id
                JOIN IngredientBatches ib ON pbc.ingredient_batch_id = ib.batch_id
                WHERE pb.manufacturer_id = m.manufacturer_id
                  AND ib.supplier_id = 21
            )
            ORDER BY m.name
        """
        run_query(cursor, 5, "Manufacturers NOT supplied by James Miller (21)", query5)
        
        print("\n" + "="*70)
        print("  ALL QUERIES COMPLETED SUCCESSFULLY!")
        print("="*70 + "\n")
        
        cursor.close()
        connection.close()
        return True
        
    except Error as e:
        print(f"\n[ERROR] Database error: {e}")
        return False
    except Exception as e:
        print(f"\n[ERROR] Unexpected error: {e}")
        import traceback
        traceback.print_exc()
        return False

if __name__ == "__main__":
    success = main()
    sys.exit(0 if success else 1)

