"""
Viewer Menu
General/public access to view product information
"""

import os


class ViewerMenu:
    """Menu for Viewer role (general public)"""
    
    def __init__(self, db):
        self.db = db
    
    def show(self):
        """Display viewer menu"""
        while True:
            self.clear_screen()
            print("\n" + "="*60)
            print("VIEWER MENU - Public Access")
            print("="*60)
            
            print("\n[1] Browse Products")
            print("[2] View Product Ingredient List")
            print("[3] Compare Two Products for Incompatibilities (GRAD)")
            print("[0] Back to Main Menu")
            
            choice = input("\nEnter choice: ").strip()
            
            if choice == '1':
                self.browse_products()
            elif choice == '2':
                self.view_ingredient_list()
            elif choice == '3':
                self.compare_products()
            elif choice == '0':
                break
            else:
                print("\n✗ Invalid choice")
                self.pause()
    
    def browse_products(self):
        """Browse products by manufacturer and category"""
        print("\n" + "-"*60)
        print("BROWSE PRODUCTS")
        print("-"*60)
        
        print("\nBrowse by:")
        print("[1] All Products")
        print("[2] By Manufacturer")
        print("[3] By Category")
        
        choice = input("\nEnter choice: ").strip()
        
        if choice == '1':
            query = """
                SELECT 
                    p.product_id,
                    p.name AS product_name,
                    c.name AS category_name,
                    m.name AS manufacturer_name,
                    p.standard_batch_size,
                    p.description
                FROM Products p
                JOIN Categories c ON p.category_id = c.category_id
                JOIN Manufacturers m ON p.manufacturer_id = m.manufacturer_id
                ORDER BY c.name, p.name
            """
            results = self.db.execute_query(query)
            
        elif choice == '2':
            # List manufacturers
            query = "SELECT manufacturer_id, name FROM Manufacturers ORDER BY name"
            manufacturers = self.db.execute_query(query)
            
            if not manufacturers:
                print("\n✗ No manufacturers found")
                self.pause()
                return
            
            print("\nManufacturers:")
            for idx, m in enumerate(manufacturers, 1):
                print(f"[{idx}] {m['name']} ({m['manufacturer_id']})")
            
            choice_mfg = input("\nSelect manufacturer: ").strip()
            try:
                mfg_idx = int(choice_mfg) - 1
                if 0 <= mfg_idx < len(manufacturers):
                    mfg_id = manufacturers[mfg_idx]['manufacturer_id']
                    
                    query = """
                        SELECT 
                            p.product_id,
                            p.name AS product_name,
                            c.name AS category_name,
                            m.name AS manufacturer_name,
                            p.standard_batch_size,
                            p.description
                        FROM Products p
                        JOIN Categories c ON p.category_id = c.category_id
                        JOIN Manufacturers m ON p.manufacturer_id = m.manufacturer_id
                        WHERE p.manufacturer_id = %s
                        ORDER BY p.name
                    """
                    results = self.db.execute_query(query, (mfg_id,))
                else:
                    print("\n✗ Invalid selection")
                    self.pause()
                    return
            except ValueError:
                print("\n✗ Invalid input")
                self.pause()
                return
        
        elif choice == '3':
            # List categories
            query = "SELECT category_id, name FROM Categories ORDER BY name"
            categories = self.db.execute_query(query)
            
            if not categories:
                print("\n✗ No categories found")
                self.pause()
                return
            
            print("\nCategories:")
            for idx, c in enumerate(categories, 1):
                print(f"[{idx}] {c['name']}")
            
            choice_cat = input("\nSelect category: ").strip()
            try:
                cat_idx = int(choice_cat) - 1
                if 0 <= cat_idx < len(categories):
                    cat_id = categories[cat_idx]['category_id']
                    
                    query = """
                        SELECT 
                            p.product_id,
                            p.name AS product_name,
                            c.name AS category_name,
                            m.name AS manufacturer_name,
                            p.standard_batch_size,
                            p.description
                        FROM Products p
                        JOIN Categories c ON p.category_id = c.category_id
                        JOIN Manufacturers m ON p.manufacturer_id = m.manufacturer_id
                        WHERE p.category_id = %s
                        ORDER BY m.name, p.name
                    """
                    results = self.db.execute_query(query, (cat_id,))
                else:
                    print("\n✗ Invalid selection")
                    self.pause()
                    return
            except ValueError:
                print("\n✗ Invalid input")
                self.pause()
                return
        else:
            print("\n✗ Invalid choice")
            self.pause()
            return
        
        # Display results
        if results:
            print(f"\n{'ID':<6} {'Product':<30} {'Category':<15} {'Manufacturer':<25} {'Batch Size':<12}")
            print("-"*90)
            for row in results:
                print(f"{row['product_id']:<6} {row['product_name']:<30} {row['category_name']:<15} "
                      f"{row['manufacturer_name']:<25} {row['standard_batch_size']:<12}")
            print(f"\nTotal: {len(results)} products")
        else:
            print("\n✗ No products found")
        
        self.pause()
    
    def view_ingredient_list(self):
        """View flattened ingredient list for a product"""
        print("\n" + "-"*60)
        print("PRODUCT INGREDIENT LIST")
        print("-"*60)
        
        # List products
        query = """
            SELECT p.product_id, p.name, m.name AS manufacturer_name
            FROM Products p
            JOIN Manufacturers m ON p.manufacturer_id = m.manufacturer_id
            ORDER BY p.name
        """
        products = self.db.execute_query(query)
        
        if not products:
            print("\n✗ No products found")
            self.pause()
            return
        
        print("\nAvailable Products:")
        for idx, p in enumerate(products, 1):
            print(f"[{idx}] {p['name']} - {p['manufacturer_name']}")
        
        choice = input("\nSelect product: ").strip()
        try:
            prod_idx = int(choice) - 1
            if 0 <= prod_idx < len(products):
                product_id = products[prod_idx]['product_id']
                product_name = products[prod_idx]['name']
                
                # Get ingredient list using stored procedure
                try:
                    self.db.cursor.callproc('sp_get_flattened_ingredients', (product_id,))
                    
                    for result in self.db.cursor.stored_results():
                        ingredients = result.fetchall()
                    
                    if ingredients:
                        print(f"\n{'='*60}")
                        print(f"INGREDIENT LIST: {product_name}")
                        print(f"{'='*60}\n")
                        print(f"{'Ingredient':<35} {'Type':<12} {'Contribution (oz)':<20}")
                        print("-"*67)
                        
                        for ing in ingredients:
                            print(f"{ing['ingredient_name']:<35} {ing['type']:<12} {ing['total_contribution_oz']:<20.3f}")
                        
                        print(f"\nTotal: {len(ingredients)} ingredients")
                    else:
                        print("\n✗ No active recipe found for this product")
                except Exception as e:
                    print(f"\n✗ Error: {e}")
            else:
                print("\n✗ Invalid selection")
        except ValueError:
            print("\n✗ Invalid input")
        
        self.pause()
    
    def compare_products(self):
        """Compare two products for incompatibilities"""
        print("\n" + "-"*60)
        print("COMPARE PRODUCTS FOR INCOMPATIBILITIES (GRAD)")
        print("-"*60)
        
        # List products
        query = """
            SELECT p.product_id, p.name, m.name AS manufacturer_name
            FROM Products p
            JOIN Manufacturers m ON p.manufacturer_id = m.manufacturer_id
            ORDER BY p.name
        """
        products = self.db.execute_query(query)
        
        if not products or len(products) < 2:
            print("\n✗ Need at least 2 products to compare")
            self.pause()
            return
        
        print("\nAvailable Products:")
        for idx, p in enumerate(products, 1):
            print(f"[{idx}] {p['name']} - {p['manufacturer_name']}")
        
        choice1 = input("\nSelect first product: ").strip()
        choice2 = input("Select second product: ").strip()
        
        try:
            prod_idx1 = int(choice1) - 1
            prod_idx2 = int(choice2) - 1
            
            if 0 <= prod_idx1 < len(products) and 0 <= prod_idx2 < len(products):
                if prod_idx1 == prod_idx2:
                    print("\n✗ Please select two different products")
                    self.pause()
                    return
                
                product_id_1 = products[prod_idx1]['product_id']
                product_id_2 = products[prod_idx2]['product_id']
                product_name_1 = products[prod_idx1]['name']
                product_name_2 = products[prod_idx2]['name']
                
                # Call stored procedure
                try:
                    self.db.cursor.callproc('sp_compare_products_incompatibilities', 
                                           (product_id_1, product_id_2))
                    
                    conflicts = []
                    for result in self.db.cursor.stored_results():
                        conflicts = result.fetchall()
                    
                    print(f"\n{'='*80}")
                    print(f"COMPARISON: {product_name_1} vs {product_name_2}")
                    print(f"{'='*80}\n")
                    
                    if conflicts:
                        print(f"⚠ WARNING: Found {len(conflicts)} incompatibility(ies)!\n")
                        print(f"{'Ingredient 1':<30} {'Ingredient 2':<30} {'Reason':<40}")
                        print("-"*100)
                        for conflict in conflicts:
                            reason = conflict['reason'] if conflict['reason'] else 'Not specified'
                            print(f"{conflict['ingredient_1']:<30} {conflict['ingredient_2']:<30} {reason:<40}")
                    else:
                        print("✓ No incompatibilities found - products are safe to combine!")
                except Exception as e:
                    print(f"\n✗ Error: {e}")
            else:
                print("\n✗ Invalid selection")
        except ValueError:
            print("\n✗ Invalid input")
        
        self.pause()
    
    @staticmethod
    def clear_screen():
        """Clear the terminal screen"""
        os.system('cls' if os.name == 'nt' else 'clear')
    
    @staticmethod
    def pause():
        """Pause for user input"""
        input("\nPress Enter to continue...")



