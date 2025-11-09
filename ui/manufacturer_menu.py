"""
Manufacturer Menu
Functions for manufacturer role
"""

import os
import json


class ManufacturerMenu:
    """Menu for Manufacturer role"""
    
    def __init__(self, db, manufacturer_id, user):
        self.db = db
        self.manufacturer_id = manufacturer_id
        self.user = user
    
    def show(self):
        """Display manufacturer menu"""
        while True:
            self.clear_screen()
            print("\n" + "="*60)
            print(f"MANUFACTURER MENU - {self.manufacturer_id}")
            print("="*60)
            
            print("\n[1] Manage Products")
            print("[2] Manage Recipe Plans")
            print("[3] Record Ingredient Receipt")
            print("[4] Create Product Batch")
            print("[5] Create Product Batch (FEFO Auto-Select) [GRAD]")
            print("[6] Reports")
            print("[7] Recall Traceability [GRAD]")
            print("[0] Back to Main Menu")
            
            choice = input("\nEnter choice: ").strip()
            
            if choice == '1':
                self.manage_products()
            elif choice == '2':
                self.manage_recipes()
            elif choice == '3':
                self.record_ingredient_receipt()
            elif choice == '4':
                self.create_product_batch()
            elif choice == '5':
                self.create_product_batch_fefo()
            elif choice == '6':
                self.reports_menu()
            elif choice == '7':
                self.recall_traceability()
            elif choice == '0':
                break
            else:
                print("\n✗ Invalid choice")
                self.pause()
    
    def manage_products(self):
        """Manage products"""
        print("\n" + "-"*60)
        print("MANAGE PRODUCTS")
        print("-"*60)
        
        print("\n[1] View My Products")
        print("[2] Create New Product")
        print("[3] Update Product")
        
        choice = input("\nEnter choice: ").strip()
        
        if choice == '1':
            self.view_my_products()
        elif choice == '2':
            self.create_product()
        elif choice == '3':
            self.update_product()
        else:
            print("\n✗ Invalid choice")
            self.pause()
    
    def view_my_products(self):
        """View products owned by this manufacturer"""
        query = """
            SELECT p.product_id, p.name, c.name AS category, 
                   p.standard_batch_size, p.description
            FROM Products p
            JOIN Categories c ON p.category_id = c.category_id
            WHERE p.manufacturer_id = %s
            ORDER BY p.name
        """
        results = self.db.execute_query(query, (self.manufacturer_id,))
        
        if results:
            print(f"\n{'ID':<8} {'Product Name':<30} {'Category':<15} {'Batch Size':<12}")
            print("-"*70)
            for row in results:
                print(f"{row['product_id']:<8} {row['name']:<30} {row['category']:<15} "
                      f"{row['standard_batch_size']:<12}")
            print(f"\nTotal: {len(results)} products")
        else:
            print("\n✗ No products found")
        
        self.pause()
    
    def create_product(self):
        """Create a new product"""
        print("\n" + "-"*60)
        print("CREATE NEW PRODUCT")
        print("-"*60)
        
        name = input("\nProduct Name: ").strip()
        if not name:
            print("✗ Name required")
            self.pause()
            return
        
        # Get categories
        query = "SELECT category_id, name FROM Categories"
        categories = self.db.execute_query(query)
        
        print("\nCategories:")
        for cat in categories:
            print(f"[{cat['category_id']}] {cat['name']}")
        
        category_id = input("\nCategory ID: ").strip()
        
        standard_batch_size = input("Standard Batch Size (units): ").strip()
        description = input("Description: ").strip()
        
        try:
            batch_size = int(standard_batch_size)
            if batch_size <= 0:
                raise ValueError()
        except ValueError:
            print("\n✗ Invalid batch size")
            self.pause()
            return
        
        query = """
            INSERT INTO Products (manufacturer_id, category_id, name, 
                                 standard_batch_size, description)
            VALUES (%s, %s, %s, %s, %s)
        """
        result = self.db.execute_update(query, (self.manufacturer_id, category_id, 
                                                 name, batch_size, description))
        
        if result:
            product_id = self.db.get_last_insert_id()
            print(f"\n✓ Product created successfully! Product ID: {product_id}")
        else:
            print("\n✗ Failed to create product")
        
        self.pause()
    
    def update_product(self):
        """Update existing product"""
        self.view_my_products()
        
        product_id = input("\nEnter Product ID to update: ").strip()
        
        query = """
            SELECT * FROM Products 
            WHERE product_id = %s AND manufacturer_id = %s
        """
        result = self.db.execute_query(query, (product_id, self.manufacturer_id))
        
        if not result:
            print("\n✗ Product not found or access denied")
            self.pause()
            return
        
        product = result[0]
        
        print(f"\nCurrent name: {product['name']}")
        new_name = input("New name (press Enter to keep current): ").strip()
        
        print(f"Current batch size: {product['standard_batch_size']}")
        new_batch_size = input("New batch size (press Enter to keep current): ").strip()
        
        print(f"Current description: {product['description']}")
        new_description = input("New description (press Enter to keep current): ").strip()
        
        name = new_name if new_name else product['name']
        batch_size = int(new_batch_size) if new_batch_size else product['standard_batch_size']
        description = new_description if new_description else product['description']
        
        query = """
            UPDATE Products 
            SET name = %s, standard_batch_size = %s, description = %s
            WHERE product_id = %s AND manufacturer_id = %s
        """
        result = self.db.execute_update(query, (name, batch_size, description, 
                                                 product_id, self.manufacturer_id))
        
        if result:
            print("\n✓ Product updated successfully!")
        else:
            print("\n✗ Failed to update product")
        
        self.pause()
    
    def manage_recipes(self):
        """Manage recipe plans"""
        print("\n" + "-"*60)
        print("MANAGE RECIPE PLANS")
        print("-"*60)
        
        print("\n[1] View Recipe Plans")
        print("[2] Create New Recipe Plan")
        print("[3] Set Active Recipe")
        
        choice = input("\nEnter choice: ").strip()
        
        if choice == '1':
            self.view_recipes()
        elif choice == '2':
            self.create_recipe()
        elif choice == '3':
            self.set_active_recipe()
        else:
            print("\n✗ Invalid choice")
            self.pause()
    
    def view_recipes(self):
        """View recipe plans"""
        query = """
            SELECT rp.plan_id, p.name AS product_name, rp.version_number, 
                   rp.is_active, rp.created_at,
                   COUNT(rpi.ingredient_id) AS num_ingredients
            FROM RecipePlans rp
            JOIN Products p ON rp.product_id = p.product_id
            LEFT JOIN RecipePlanIngredients rpi ON rp.plan_id = rpi.plan_id
            WHERE p.manufacturer_id = %s
            GROUP BY rp.plan_id, p.name, rp.version_number, rp.is_active, rp.created_at
            ORDER BY p.name, rp.version_number DESC
        """
        results = self.db.execute_query(query, (self.manufacturer_id,))
        
        if results:
            print(f"\n{'Plan ID':<10} {'Product':<25} {'Version':<10} {'Active':<8} "
                  f"{'Ingredients':<12} {'Created':<15}")
            print("-"*85)
            for row in results:
                active = "Yes" if row['is_active'] else "No"
                print(f"{row['plan_id']:<10} {row['product_name']:<25} {row['version_number']:<10} "
                      f"{active:<8} {row['num_ingredients']:<12} {str(row['created_at']):<15}")
        else:
            print("\n✗ No recipe plans found")
        
        self.pause()
    
    def create_recipe(self):
        """Create new recipe plan"""
        print("\n" + "-"*60)
        print("CREATE RECIPE PLAN")
        print("-"*60)
        
        # Select product
        self.view_my_products()
        product_id = input("\nEnter Product ID: ").strip()
        
        # Verify ownership
        query = "SELECT name FROM Products WHERE product_id = %s AND manufacturer_id = %s"
        result = self.db.execute_query(query, (product_id, self.manufacturer_id))
        
        if not result:
            print("\n✗ Product not found or access denied")
            self.pause()
            return
        
        # Create recipe plan
        query = """
            INSERT INTO RecipePlans (product_id, version_number, is_active, notes)
            VALUES (%s, 
                    (SELECT COALESCE(MAX(version_number), 0) + 1 
                     FROM RecipePlans WHERE product_id = %s),
                    FALSE, %s)
        """
        notes = input("Notes (optional): ").strip()
        result = self.db.execute_update(query, (product_id, product_id, notes))
        
        if not result:
            print("\n✗ Failed to create recipe plan")
            self.pause()
            return
        
        plan_id = self.db.get_last_insert_id()
        print(f"\n✓ Recipe plan created! Plan ID: {plan_id}")
        
        # Add ingredients
        print("\nAdding ingredients to recipe...")
        while True:
            ingredient_id = input("\nIngredient ID (or 'done' to finish): ").strip()
            if ingredient_id.lower() == 'done':
                break
            
            try:
                quantity_oz = float(input("Quantity (oz): ").strip())
                sequence = int(input("Sequence order: ").strip())
                
                query = """
                    INSERT INTO RecipePlanIngredients 
                    (plan_id, ingredient_id, quantity_oz, sequence_order)
                    VALUES (%s, %s, %s, %s)
                """
                self.db.execute_update(query, (plan_id, ingredient_id, quantity_oz, sequence))
                print("✓ Ingredient added")
            except Exception as e:
                print(f"✗ Error: {e}")
        
        print("\n✓ Recipe plan created successfully!")
        self.pause()
    
    def set_active_recipe(self):
        """Set active recipe plan"""
        self.view_recipes()
        
        plan_id = input("\nEnter Plan ID to activate: ").strip()
        
        query = """
            UPDATE RecipePlans 
            SET is_active = TRUE
            WHERE plan_id = %s 
              AND product_id IN (
                  SELECT product_id FROM Products WHERE manufacturer_id = %s
              )
        """
        result = self.db.execute_update(query, (plan_id, self.manufacturer_id))
        
        if result:
            print("\n✓ Recipe plan activated!")
        else:
            print("\n✗ Failed to activate recipe plan")
        
        self.pause()
    
    def record_ingredient_receipt(self):
        """Record ingredient batch receipt"""
        print("\n" + "-"*60)
        print("RECORD INGREDIENT RECEIPT")
        print("-"*60)
        print("\nNote: Expiration must be at least 90 days from intake date")
        
        # This would be implemented to accept ingredient batch details
        # For brevity, showing simplified version
        print("\n✗ Feature in development - use SQL INSERT for now")
        self.pause()
    
    def create_product_batch(self):
        """Create product batch with manual lot selection"""
        print("\n" + "-"*60)
        print("CREATE PRODUCT BATCH (Manual Selection)")
        print("-"*60)
        
        # This would call sp_create_product_batch
        # Simplified for demonstration
        print("\n✗ Feature in development - use stored procedure directly for now")
        self.pause()
    
    def create_product_batch_fefo(self):
        """Create product batch with FEFO auto-selection"""
        print("\n" + "-"*60)
        print("CREATE PRODUCT BATCH (FEFO Auto-Select) [GRAD]")
        print("-"*60)
        
        # This would call sp_create_product_batch_fefo
        print("\n✗ Feature in development - use stored procedure directly for now")
        self.pause()
    
    def reports_menu(self):
        """Reports submenu"""
        print("\n" + "-"*60)
        print("REPORTS")
        print("-"*60)
        
        print("\n[1] On-Hand Inventory")
        print("[2] Nearly Out of Stock")
        print("[3] Almost Expired Lots")
        print("[4] Batch Cost Summary")
        
        choice = input("\nEnter choice: ").strip()
        
        if choice == '1':
            self.report_on_hand()
        elif choice == '2':
            self.report_nearly_out_of_stock()
        elif choice == '3':
            self.report_almost_expired()
        elif choice == '4':
            self.report_batch_cost()
        else:
            print("\n✗ Invalid choice")
            self.pause()
    
    def report_on_hand(self):
        """On-hand inventory report"""
        query = "SELECT * FROM v_inventory_on_hand ORDER BY expiration_date"
        results = self.db.execute_query(query)
        
        if results:
            print(f"\n{'Lot Number':<20} {'Ingredient':<25} {'On-Hand':<12} {'Expires':<12} {'Status':<10}")
            print("-"*85)
            for row in results:
                print(f"{row['lot_number']:<20} {row['ingredient_name']:<25} "
                      f"{row['on_hand_oz']:<12.2f} {str(row['expiration_date']):<12} "
                      f"{row['expiration_status']:<10}")
            print(f"\nTotal batches: {len(results)}")
        else:
            print("\n✗ No inventory found")
        
        self.pause()
    
    def report_nearly_out_of_stock(self):
        """Nearly out of stock report"""
        query = "SELECT * FROM v_nearly_out_of_stock"
        results = self.db.execute_query(query)
        
        if results:
            print(f"\n{'Ingredient':<30} {'On-Hand':<15} {'Min Batch':<15} {'Batches':<10}")
            print("-"*75)
            for row in results:
                print(f"{row['ingredient_name']:<30} {row['total_on_hand_oz']:<15.2f} "
                      f"{row['min_standard_batch_size'] or 0:<15} {row['num_batches']:<10}")
        else:
            print("\n✓ All ingredients are well stocked")
        
        self.pause()
    
    def report_almost_expired(self):
        """Almost expired lots report"""
        query = "SELECT * FROM v_almost_expired_lots"
        results = self.db.execute_query(query)
        
        if results:
            print(f"\n{'Lot Number':<20} {'Ingredient':<25} {'Quantity':<12} "
                  f"{'Expires':<12} {'Days Left':<10}")
            print("-"*85)
            for row in results:
                print(f"{row['lot_number']:<20} {row['ingredient_name']:<25} "
                      f"{row['on_hand_oz']:<12.2f} {str(row['expiration_date']):<12} "
                      f"{row['days_until_expiration']:<10}")
            print(f"\n⚠ Total at-risk batches: {len(results)}")
        else:
            print("\n✓ No ingredients expiring soon")
        
        self.pause()
    
    def report_batch_cost(self):
        """Batch cost summary"""
        query = """
            SELECT * FROM v_product_batch_summary 
            WHERE manufacturer_id = %s
            ORDER BY production_date DESC
            LIMIT 20
        """
        results = self.db.execute_query(query, (self.manufacturer_id,))
        
        if results:
            print(f"\n{'Lot Number':<20} {'Product':<25} {'Units':<8} {'Total Cost':<12} {'Unit Cost':<10}")
            print("-"*80)
            for row in results:
                print(f"{row['lot_number']:<20} {row['product_name']:<25} "
                      f"{row['produced_units']:<8} ${row['total_cost']:<11.2f} "
                      f"${row['unit_cost']:<9.4f}")
        else:
            print("\n✗ No production batches found")
        
        self.pause()
    
    def recall_traceability(self):
        """Recall traceability query"""
        print("\n" + "-"*60)
        print("RECALL TRACEABILITY [GRAD]")
        print("-"*60)
        
        print("\n[1] By Ingredient ID")
        print("[2] By Ingredient Lot Number")
        
        choice = input("\nEnter choice: ").strip()
        
        ingredient_id = None
        lot_number = None
        
        if choice == '1':
            ingredient_id = input("Ingredient ID: ").strip()
        elif choice == '2':
            lot_number = input("Lot Number: ").strip()
        else:
            print("\n✗ Invalid choice")
            self.pause()
            return
        
        window_days = input("Date window (days, default 20): ").strip() or "20"
        
        try:
            self.db.cursor.callproc('sp_trace_recall', 
                                    (ingredient_id if ingredient_id else None,
                                     lot_number if lot_number else None,
                                     int(window_days)))
            
            for result in self.db.cursor.stored_results():
                affected_batches = result.fetchall()
            
            if affected_batches:
                print(f"\n⚠ WARNING: Found {len(affected_batches)} affected product batch(es)!\n")
                print(f"{'Product Lot':<20} {'Product':<25} {'Production Date':<15} "
                      f"{'Ingredient Lot':<20}")
                print("-"*85)
                for batch in affected_batches:
                    print(f"{batch['product_lot_number']:<20} {batch['product_name']:<25} "
                          f"{str(batch['production_date']):<15} {batch['ingredient_lot_number']:<20}")
            else:
                print("\n✓ No affected product batches found")
        except Exception as e:
            print(f"\n✗ Error: {e}")
        
        self.pause()
    
    @staticmethod
    def clear_screen():
        """Clear the terminal screen"""
        os.system('cls' if os.name == 'nt' else 'clear')
    
    @staticmethod
    def pause():
        """Pause for user input"""
        input("\nPress Enter to continue...")



