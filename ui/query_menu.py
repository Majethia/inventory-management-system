"""
Query Menu
Displays the 5 required project queries
"""

import os


class QueryMenu:
    """Handles required project queries"""
    
    def __init__(self, db):
        self.db = db
    
    def show(self):
        """Display query menu"""
        while True:
            self.clear_screen()
            print("\n" + "="*60)
            print("REQUIRED PROJECT QUERIES")
            print("="*60)
            
            print("\n[1] Query 1: Last batch ingredients for Steak Dinner (100) by MFG001")
            print("[2] Query 2: Supplier spending for MFG002")
            print("[3] Query 3: Unit cost for product lot 100-MFG001-B0901")
            print("[4] Query 4: Conflicting ingredients for lot 100-MFG001-B0901")
            print("[5] Query 5: Manufacturers not supplied by James Miller (21)")
            print("[0] Back to Main Menu")
            
            choice = input("\nEnter choice: ").strip()
            
            if choice == '1':
                self.query_1()
            elif choice == '2':
                self.query_2()
            elif choice == '3':
                self.query_3()
            elif choice == '4':
                self.query_4()
            elif choice == '5':
                self.query_5()
            elif choice == '0':
                break
            else:
                print("\n✗ Invalid choice")
                self.pause()
    
    def query_1(self):
        """Query 1: Last batch ingredients for Steak Dinner"""
        print("\n" + "-"*60)
        print("QUERY 1: Ingredients in Last Batch of Steak Dinner (100) by MFG001")
        print("-"*60)
        
        query = """
            SELECT 
                i.name AS ingredient_name,
                ib.lot_number AS ingredient_lot_number,
                pbc.quantity_consumed_oz,
                s.name AS supplier_name,
                pb.production_date
            FROM ProductBatches pb
            JOIN ProductBatchConsumption pbc ON pb.batch_id = pbc.product_batch_id
            JOIN IngredientBatches ib ON pbc.ingredient_batch_id = ib.batch_id
            JOIN Ingredients i ON ib.ingredient_id = i.ingredient_id
            JOIN Suppliers s ON ib.supplier_id = s.supplier_id
            WHERE pb.product_id = 100 
              AND pb.manufacturer_id = 'MFG001'
              AND pb.batch_id = (
                  SELECT batch_id
                  FROM ProductBatches
                  WHERE product_id = 100 AND manufacturer_id = 'MFG001'
                  ORDER BY production_date DESC, batch_id DESC
                  LIMIT 1
              )
            ORDER BY i.name
        """
        
        results = self.db.execute_query(query)
        
        if results:
            print(f"\nProduction Date: {results[0]['production_date']}")
            print(f"\nTotal Ingredients: {len(results)}\n")
            print(f"{'Ingredient':<30} {'Lot Number':<20} {'Quantity (oz)':<15} {'Supplier':<25}")
            print("-"*90)
            for row in results:
                print(f"{row['ingredient_name']:<30} {row['ingredient_lot_number']:<20} "
                      f"{row['quantity_consumed_oz']:<15.2f} {row['supplier_name']:<25}")
        else:
            print("\n✗ No results found")
        
        self.pause()
    
    def query_2(self):
        """Query 2: Supplier spending for MFG002"""
        print("\n" + "-"*60)
        print("QUERY 2: Supplier Spending for MFG002")
        print("-"*60)
        
        query = """
            SELECT 
                s.supplier_id,
                s.name AS supplier_name,
                COUNT(DISTINCT ib.batch_id) AS num_batches_purchased,
                SUM(pbc.quantity_consumed_oz) AS total_oz_consumed,
                ROUND(SUM(pbc.quantity_consumed_oz * ib.cost_per_oz), 2) AS total_spent
            FROM ProductBatches pb
            JOIN ProductBatchConsumption pbc ON pb.batch_id = pbc.product_batch_id
            JOIN IngredientBatches ib ON pbc.ingredient_batch_id = ib.batch_id
            JOIN Suppliers s ON ib.supplier_id = s.supplier_id
            WHERE pb.manufacturer_id = 'MFG002'
            GROUP BY s.supplier_id, s.name
            ORDER BY total_spent DESC
        """
        
        results = self.db.execute_query(query)
        
        if results:
            total = sum(row['total_spent'] for row in results)
            print(f"\nTotal Suppliers: {len(results)}")
            print(f"Total Spending: ${total:,.2f}\n")
            print(f"{'Supplier ID':<15} {'Supplier Name':<30} {'Batches':<10} {'Total Oz':<15} {'Total Spent':<15}")
            print("-"*85)
            for row in results:
                print(f"{row['supplier_id']:<15} {row['supplier_name']:<30} "
                      f"{row['num_batches_purchased']:<10} {row['total_oz_consumed']:<15.2f} "
                      f"${row['total_spent']:<14.2f}")
        else:
            print("\n✗ No results found (MFG002 may not have any production yet)")
        
        self.pause()
    
    def query_3(self):
        """Query 3: Unit cost for specific lot"""
        print("\n" + "-"*60)
        print("QUERY 3: Unit Cost for Product Lot 100-MFG001-B0901")
        print("-"*60)
        
        query = """
            SELECT 
                pb.lot_number,
                p.name AS product_name,
                pb.unit_cost,
                pb.total_cost,
                pb.produced_units,
                pb.production_date,
                m.name AS manufacturer_name
            FROM ProductBatches pb
            JOIN Products p ON pb.product_id = p.product_id
            JOIN Manufacturers m ON pb.manufacturer_id = m.manufacturer_id
            WHERE pb.lot_number = '100-MFG001-B0901'
        """
        
        results = self.db.execute_query(query)
        
        if results:
            row = results[0]
            print(f"\nProduct: {row['product_name']}")
            print(f"Manufacturer: {row['manufacturer_name']}")
            print(f"Lot Number: {row['lot_number']}")
            print(f"Production Date: {row['production_date']}")
            print(f"Produced Units: {row['produced_units']}")
            print(f"Total Cost: ${row['total_cost']:,.2f}")
            print(f"\n{'='*60}")
            print(f"UNIT COST: ${row['unit_cost']:.4f}")
            print(f"{'='*60}")
        else:
            print("\n✗ Lot number not found")
        
        self.pause()
    
    def query_4(self):
        """Query 4: Conflicting ingredients for lot"""
        print("\n" + "-"*60)
        print("QUERY 4: Ingredients That Conflict with Lot 100-MFG001-B0901")
        print("-"*60)
        
        query = """
            WITH ProductIngredients AS (
                SELECT DISTINCT ib.ingredient_id, i.name AS ingredient_name
                FROM ProductBatches pb
                JOIN ProductBatchConsumption pbc ON pb.batch_id = pbc.product_batch_id
                JOIN IngredientBatches ib ON pbc.ingredient_batch_id = ib.batch_id
                JOIN Ingredients i ON ib.ingredient_id = i.ingredient_id
                WHERE pb.lot_number = '100-MFG001-B0901'
            )
            SELECT DISTINCT
                i.ingredient_id,
                i.name AS conflicting_ingredient_name,
                pi.ingredient_name AS conflicts_with,
                dnc.reason
            FROM ProductIngredients pi
            JOIN DoNotCombine dnc ON (
                dnc.ingredient_a_id = pi.ingredient_id 
                OR dnc.ingredient_b_id = pi.ingredient_id
            )
            JOIN Ingredients i ON (
                CASE 
                    WHEN dnc.ingredient_a_id = pi.ingredient_id THEN dnc.ingredient_b_id
                    ELSE dnc.ingredient_a_id
                END = i.ingredient_id
            )
            WHERE i.ingredient_id NOT IN (SELECT ingredient_id FROM ProductIngredients)
            ORDER BY i.name, pi.ingredient_name
        """
        
        results = self.db.execute_query(query)
        
        if results:
            print(f"\nTotal Conflicting Ingredients: {len(results)}\n")
            print(f"{'Conflicting Ingredient':<30} {'Conflicts With':<30} {'Reason':<40}")
            print("-"*100)
            for row in results:
                reason = row['reason'] if row['reason'] else 'Not specified'
                print(f"{row['conflicting_ingredient_name']:<30} "
                      f"{row['conflicts_with']:<30} {reason:<40}")
        else:
            print("\n✓ No conflicting ingredients found")
        
        self.pause()
    
    def query_5(self):
        """Query 5: Manufacturers not supplied by James Miller"""
        print("\n" + "-"*60)
        print("QUERY 5: Manufacturers NOT Supplied by James Miller (21)")
        print("-"*60)
        
        query = """
            SELECT 
                m.manufacturer_id,
                m.name AS manufacturer_name,
                m.facility_address,
                COUNT(DISTINCT p.product_id) AS num_products
            FROM Manufacturers m
            LEFT JOIN Products p ON m.manufacturer_id = p.manufacturer_id
            WHERE NOT EXISTS (
                SELECT 1
                FROM ProductBatches pb
                JOIN ProductBatchConsumption pbc ON pb.batch_id = pbc.product_batch_id
                JOIN IngredientBatches ib ON pbc.ingredient_batch_id = ib.batch_id
                WHERE pb.manufacturer_id = m.manufacturer_id
                  AND ib.supplier_id = 21
            )
            GROUP BY m.manufacturer_id, m.name, m.facility_address
            ORDER BY m.name
        """
        
        results = self.db.execute_query(query)
        
        if results:
            print(f"\nTotal Manufacturers: {len(results)}\n")
            print(f"{'Manufacturer ID':<20} {'Manufacturer Name':<35} {'Products':<10} {'Address':<30}")
            print("-"*95)
            for row in results:
                address = row['facility_address'][:27] + "..." if row['facility_address'] and len(row['facility_address']) > 30 else (row['facility_address'] or '')
                print(f"{row['manufacturer_id']:<20} {row['manufacturer_name']:<35} "
                      f"{row['num_products']:<10} {address:<30}")
        else:
            print("\n✓ James Miller has supplied to all manufacturers")
        
        self.pause()
    
    @staticmethod
    def clear_screen():
        """Clear the terminal screen"""
        os.system('cls' if os.name == 'nt' else 'clear')
    
    @staticmethod
    def pause():
        """Pause for user input"""
        input("\nPress Enter to continue...")



