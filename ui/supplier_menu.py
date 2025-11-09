"""
Supplier Menu
Functions for supplier role
"""

import os


class SupplierMenu:
    """Menu for Supplier role"""
    
    def __init__(self, db, supplier_id, user):
        self.db = db
        self.supplier_id = supplier_id
        self.user = user
    
    def show(self):
        """Display supplier menu"""
        while True:
            self.clear_screen()
            print("\n" + "="*60)
            print(f"SUPPLIER MENU - Supplier ID: {self.supplier_id}")
            print("="*60)
            
            print("\n[1] Manage Ingredients Supplied")
            print("[2] Manage Formulations")
            print("[3] Create Ingredient Batch (Lot Intake)")
            print("[4] View My Ingredient Batches")
            print("[5] Manage Do-Not-Combine List [GRAD]")
            print("[0] Back to Main Menu")
            
            choice = input("\nEnter choice: ").strip()
            
            if choice == '1':
                self.manage_ingredients_supplied()
            elif choice == '2':
                self.manage_formulations()
            elif choice == '3':
                self.create_ingredient_batch()
            elif choice == '4':
                self.view_my_batches()
            elif choice == '5':
                self.manage_do_not_combine()
            elif choice == '0':
                break
            else:
                print("\n✗ Invalid choice")
                self.pause()
    
    def manage_ingredients_supplied(self):
        """Manage ingredients this supplier can provide"""
        print("\n" + "-"*60)
        print("MANAGE INGREDIENTS SUPPLIED")
        print("-"*60)
        
        print("\n[1] View My Ingredients")
        print("[2] Add Ingredient to Catalog")
        print("[3] Remove Ingredient from Catalog")
        
        choice = input("\nEnter choice: ").strip()
        
        if choice == '1':
            self.view_my_ingredients()
        elif choice == '2':
            self.add_ingredient_to_catalog()
        elif choice == '3':
            self.remove_ingredient_from_catalog()
        else:
            print("\n✗ Invalid choice")
            self.pause()
    
    def view_my_ingredients(self):
        """View ingredients this supplier can provide"""
        query = """
            SELECT i.ingredient_id, i.name, i.type, si.since_date
            FROM SuppliersIngredients si
            JOIN Ingredients i ON si.ingredient_id = i.ingredient_id
            WHERE si.supplier_id = %s AND si.can_supply = TRUE
            ORDER BY i.name
        """
        results = self.db.execute_query(query, (self.supplier_id,))
        
        if results:
            print(f"\n{'ID':<8} {'Ingredient Name':<35} {'Type':<12} {'Since Date':<15}")
            print("-"*75)
            for row in results:
                print(f"{row['ingredient_id']:<8} {row['name']:<35} {row['type']:<12} "
                      f"{str(row['since_date']) if row['since_date'] else 'N/A':<15}")
            print(f"\nTotal: {len(results)} ingredients")
        else:
            print("\n✗ No ingredients found")
        
        self.pause()
    
    def add_ingredient_to_catalog(self):
        """Add ingredient to supplier catalog"""
        print("\n" + "-"*60)
        print("ADD INGREDIENT TO CATALOG")
        print("-"*60)
        
        # Show all ingredients
        query = "SELECT ingredient_id, name, type FROM Ingredients ORDER BY name"
        ingredients = self.db.execute_query(query)
        
        if not ingredients:
            print("\n✗ No ingredients available")
            self.pause()
            return
        
        print("\nAvailable Ingredients:")
        for ing in ingredients[:20]:  # Show first 20
            print(f"[{ing['ingredient_id']}] {ing['name']} ({ing['type']})")
        
        if len(ingredients) > 20:
            print(f"... and {len(ingredients) - 20} more")
        
        ingredient_id = input("\nEnter Ingredient ID: ").strip()
        
        # Check if already exists
        query = """
            SELECT * FROM SuppliersIngredients 
            WHERE supplier_id = %s AND ingredient_id = %s
        """
        existing = self.db.execute_query(query, (self.supplier_id, ingredient_id))
        
        if existing:
            print("\n✗ This ingredient is already in your catalog")
            self.pause()
            return
        
        query = """
            INSERT INTO SuppliersIngredients (supplier_id, ingredient_id, can_supply, since_date)
            VALUES (%s, %s, TRUE, CURDATE())
        """
        result = self.db.execute_update(query, (self.supplier_id, ingredient_id))
        
        if result:
            print("\n✓ Ingredient added to catalog successfully!")
        else:
            print("\n✗ Failed to add ingredient")
        
        self.pause()
    
    def remove_ingredient_from_catalog(self):
        """Remove ingredient from supplier catalog"""
        self.view_my_ingredients()
        
        ingredient_id = input("\nEnter Ingredient ID to remove: ").strip()
        
        query = """
            UPDATE SuppliersIngredients 
            SET can_supply = FALSE
            WHERE supplier_id = %s AND ingredient_id = %s
        """
        result = self.db.execute_update(query, (self.supplier_id, ingredient_id))
        
        if result:
            print("\n✓ Ingredient removed from catalog")
        else:
            print("\n✗ Failed to remove ingredient")
        
        self.pause()
    
    def manage_formulations(self):
        """Manage ingredient formulations"""
        print("\n" + "-"*60)
        print("MANAGE FORMULATIONS")
        print("-"*60)
        
        print("\n[1] View My Formulations")
        print("[2] Create New Formulation")
        print("[3] Update Formulation")
        
        choice = input("\nEnter choice: ").strip()
        
        if choice == '1':
            self.view_formulations()
        elif choice == '2':
            self.create_formulation()
        elif choice == '3':
            self.update_formulation()
        else:
            print("\n✗ Invalid choice")
            self.pause()
    
    def view_formulations(self):
        """View formulations"""
        query = """
            SELECT f.formulation_id, i.name AS ingredient_name, 
                   f.pack_size_oz, f.price_per_pack, f.is_active,
                   f.effective_from, f.effective_to
            FROM Formulations f
            JOIN Ingredients i ON f.ingredient_id = i.ingredient_id
            WHERE f.supplier_id = %s
            ORDER BY i.name, f.effective_from DESC
        """
        results = self.db.execute_query(query, (self.supplier_id,))
        
        if results:
            print(f"\n{'ID':<8} {'Ingredient':<25} {'Pack Size':<12} {'Price':<12} "
                  f"{'Active':<8} {'Effective From':<15}")
            print("-"*85)
            for row in results:
                active = "Yes" if row['is_active'] else "No"
                print(f"{row['formulation_id']:<8} {row['ingredient_name']:<25} "
                      f"{row['pack_size_oz']:<12.2f} ${row['price_per_pack']:<11.2f} "
                      f"{active:<8} {str(row['effective_from']):<15}")
        else:
            print("\n✗ No formulations found")
        
        self.pause()
    
    def create_formulation(self):
        """Create new formulation"""
        print("\n" + "-"*60)
        print("CREATE FORMULATION")
        print("-"*60)
        
        # Show supplier's ingredients
        self.view_my_ingredients()
        
        ingredient_id = input("\nEnter Ingredient ID: ").strip()
        
        # Verify this supplier can supply this ingredient
        query = """
            SELECT * FROM SuppliersIngredients 
            WHERE supplier_id = %s AND ingredient_id = %s AND can_supply = TRUE
        """
        result = self.db.execute_query(query, (self.supplier_id, ingredient_id))
        
        if not result:
            print("\n✗ You cannot create formulation for this ingredient")
            self.pause()
            return
        
        try:
            pack_size_oz = float(input("Pack Size (oz): ").strip())
            price_per_pack = float(input("Price per Pack ($): ").strip())
            
            query = """
                INSERT INTO Formulations 
                (supplier_id, ingredient_id, pack_size_oz, price_per_pack, 
                 effective_from, is_active)
                VALUES (%s, %s, %s, %s, CURDATE(), TRUE)
            """
            result = self.db.execute_update(query, (self.supplier_id, ingredient_id, 
                                                     pack_size_oz, price_per_pack))
            
            if result:
                print("\n✓ Formulation created successfully!")
            else:
                print("\n✗ Failed to create formulation")
        except ValueError:
            print("\n✗ Invalid numeric input")
        
        self.pause()
    
    def update_formulation(self):
        """Update formulation"""
        self.view_formulations()
        
        formulation_id = input("\nEnter Formulation ID to update: ").strip()
        
        try:
            new_price = float(input("New Price per Pack ($): ").strip())
            
            query = """
                UPDATE Formulations 
                SET price_per_pack = %s
                WHERE formulation_id = %s AND supplier_id = %s
            """
            result = self.db.execute_update(query, (new_price, formulation_id, self.supplier_id))
            
            if result:
                print("\n✓ Formulation updated successfully!")
            else:
                print("\n✗ Failed to update formulation")
        except ValueError:
            print("\n✗ Invalid numeric input")
        
        self.pause()
    
    def create_ingredient_batch(self):
        """Create ingredient batch (lot intake)"""
        print("\n" + "-"*60)
        print("CREATE INGREDIENT BATCH (Lot Intake)")
        print("-"*60)
        print("\nNote: Expiration must be at least 90 days from today")
        
        # Show supplier's ingredients
        self.view_my_ingredients()
        
        ingredient_id = input("\nEnter Ingredient ID: ").strip()
        
        # Verify this supplier can supply this ingredient
        query = """
            SELECT i.name FROM SuppliersIngredients si
            JOIN Ingredients i ON si.ingredient_id = i.ingredient_id
            WHERE si.supplier_id = %s AND si.ingredient_id = %s AND si.can_supply = TRUE
        """
        result = self.db.execute_query(query, (self.supplier_id, ingredient_id))
        
        if not result:
            print("\n✗ You cannot create batches for this ingredient")
            self.pause()
            return
        
        ingredient_name = result[0]['name']
        
        try:
            quantity_oz = float(input("Quantity (oz): ").strip())
            cost_per_oz = float(input("Cost per oz ($): ").strip())
            expiration_date = input("Expiration Date (YYYY-MM-DD): ").strip()
            
            # Insert will trigger lot number generation and expiration validation
            query = """
                INSERT INTO IngredientBatches 
                (ingredient_id, supplier_id, quantity_oz, initial_quantity_oz, 
                 cost_per_oz, expiration_date, intake_date)
                VALUES (%s, %s, %s, %s, %s, %s, CURDATE())
            """
            result = self.db.execute_update(query, (ingredient_id, self.supplier_id, 
                                                     quantity_oz, quantity_oz, 
                                                     cost_per_oz, expiration_date))
            
            if result:
                batch_id = self.db.get_last_insert_id()
                
                # Get generated lot number
                query = "SELECT lot_number FROM IngredientBatches WHERE batch_id = %s"
                lot_result = self.db.execute_query(query, (batch_id,))
                
                if lot_result:
                    lot_number = lot_result[0]['lot_number']
                    print(f"\n✓ Ingredient batch created successfully!")
                    print(f"  Ingredient: {ingredient_name}")
                    print(f"  Lot Number: {lot_number}")
                    print(f"  Quantity: {quantity_oz} oz")
                    print(f"  Expiration: {expiration_date}")
                else:
                    print("\n✓ Batch created but lot number not retrieved")
            else:
                print("\n✗ Failed to create ingredient batch")
                print("  Check that expiration is at least 90 days from today")
        except ValueError:
            print("\n✗ Invalid numeric input")
        except Exception as e:
            print(f"\n✗ Error: {e}")
        
        self.pause()
    
    def view_my_batches(self):
        """View ingredient batches created by this supplier"""
        query = """
            SELECT ib.lot_number, i.name AS ingredient_name, 
                   ib.quantity_oz, ib.initial_quantity_oz,
                   ib.cost_per_oz, ib.expiration_date, ib.intake_date
            FROM IngredientBatches ib
            JOIN Ingredients i ON ib.ingredient_id = i.ingredient_id
            WHERE ib.supplier_id = %s
            ORDER BY ib.intake_date DESC
            LIMIT 50
        """
        results = self.db.execute_query(query, (self.supplier_id,))
        
        if results:
            print(f"\n{'Lot Number':<20} {'Ingredient':<25} {'On-Hand':<12} {'Initial':<12} "
                  f"{'Cost/oz':<10} {'Expires':<12}")
            print("-"*95)
            for row in results:
                print(f"{row['lot_number']:<20} {row['ingredient_name']:<25} "
                      f"{row['quantity_oz']:<12.2f} {row['initial_quantity_oz']:<12.2f} "
                      f"${row['cost_per_oz']:<9.4f} {str(row['expiration_date']):<12}")
            print(f"\nShowing last {min(len(results), 50)} batches")
        else:
            print("\n✗ No ingredient batches found")
        
        self.pause()
    
    def manage_do_not_combine(self):
        """Manage do-not-combine incompatibility list"""
        print("\n" + "-"*60)
        print("MANAGE DO-NOT-COMBINE LIST [GRAD]")
        print("-"*60)
        
        print("\n[1] View Do-Not-Combine Rules")
        print("[2] Add Incompatibility Rule")
        
        choice = input("\nEnter choice: ").strip()
        
        if choice == '1':
            self.view_do_not_combine()
        elif choice == '2':
            self.add_do_not_combine()
        else:
            print("\n✗ Invalid choice")
            self.pause()
    
    def view_do_not_combine(self):
        """View do-not-combine rules"""
        query = """
            SELECT 
                i1.name AS ingredient_1,
                i2.name AS ingredient_2,
                dnc.reason
            FROM DoNotCombine dnc
            JOIN Ingredients i1 ON dnc.ingredient_a_id = i1.ingredient_id
            JOIN Ingredients i2 ON dnc.ingredient_b_id = i2.ingredient_id
            ORDER BY i1.name, i2.name
        """
        results = self.db.execute_query(query)
        
        if results:
            print(f"\n{'Ingredient 1':<30} {'Ingredient 2':<30} {'Reason':<40}")
            print("-"*105)
            for row in results:
                reason = row['reason'] if row['reason'] else 'Not specified'
                print(f"{row['ingredient_1']:<30} {row['ingredient_2']:<30} {reason:<40}")
            print(f"\nTotal rules: {len(results)}")
        else:
            print("\n✗ No do-not-combine rules found")
        
        self.pause()
    
    def add_do_not_combine(self):
        """Add incompatibility rule"""
        print("\n" + "-"*60)
        print("ADD INCOMPATIBILITY RULE")
        print("-"*60)
        
        # Show ingredients
        query = "SELECT ingredient_id, name FROM Ingredients ORDER BY name LIMIT 30"
        ingredients = self.db.execute_query(query)
        
        print("\nIngredients (showing first 30):")
        for ing in ingredients:
            print(f"[{ing['ingredient_id']}] {ing['name']}")
        
        try:
            ing_a_id = int(input("\nFirst Ingredient ID: ").strip())
            ing_b_id = int(input("Second Ingredient ID: ").strip())
            
            if ing_a_id == ing_b_id:
                print("\n✗ Cannot add rule for same ingredient")
                self.pause()
                return
            
            # Ensure ing_a_id < ing_b_id for consistency
            if ing_a_id > ing_b_id:
                ing_a_id, ing_b_id = ing_b_id, ing_a_id
            
            reason = input("Reason (optional): ").strip()
            
            query = """
                INSERT INTO DoNotCombine (ingredient_a_id, ingredient_b_id, reason)
                VALUES (%s, %s, %s)
            """
            result = self.db.execute_update(query, (ing_a_id, ing_b_id, reason or None))
            
            if result:
                print("\n✓ Incompatibility rule added successfully!")
            else:
                print("\n✗ Failed to add rule (may already exist)")
        except ValueError:
            print("\n✗ Invalid input")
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



