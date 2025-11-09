#!/usr/bin/env python3
"""
Inventory Management System - Main Application
CSC540 Database Application Project
Prepared/Frozen Meals Manufacturer
"""

import sys
import os
from db_connection import DatabaseConnection, test_connection
from ui.login_menu import LoginMenu
from ui.manufacturer_menu import ManufacturerMenu
from ui.supplier_menu import SupplierMenu
from ui.viewer_menu import ViewerMenu
from ui.query_menu import QueryMenu


class InventoryApp:
    """Main application controller"""
    
    def __init__(self):
        self.db = DatabaseConnection()
        self.current_user = None
        self.current_role = None
        self.entity_id = None  # manufacturer_id or supplier_id
        self.running = True
    
    def start(self):
        """Start the application"""
        self.clear_screen()
        self.print_banner()
        
        # Test database connection
        if not self.db.connect():
            print("\n[ERROR] Failed to connect to database!")
            print("  Please check your db_config.py settings.")
            return
        
        print("[OK] Database connected successfully!\n")
        
        # Main application loop
        while self.running:
            self.show_main_menu()
    
    def show_main_menu(self):
        """Display main menu"""
        self.clear_screen()
        self.print_banner()
        
        print("\n" + "="*60)
        print("MAIN MENU")
        print("="*60)
        
        if self.current_user:
            print(f"\nLogged in as: {self.current_user['username']} ({self.current_role})")
            print("\n[1] Access Role Menu")
            print("[2] View Required Queries")
            print("[3] Logout")
            print("[4] Exit")
        else:
            print("\n[1] Login")
            print("[2] Register New User")
            print("[3] View Required Queries (Public)")
            print("[4] Exit")
        
        choice = input("\nEnter choice: ").strip()
        
        if self.current_user:
            self.handle_authenticated_menu(choice)
        else:
            self.handle_unauthenticated_menu(choice)
    
    def handle_unauthenticated_menu(self, choice):
        """Handle menu for non-authenticated users"""
        if choice == '1':
            self.login()
        elif choice == '2':
            self.register()
        elif choice == '3':
            self.view_queries()
        elif choice == '4':
            self.exit_app()
        else:
            self.invalid_choice()
    
    def handle_authenticated_menu(self, choice):
        """Handle menu for authenticated users"""
        if choice == '1':
            self.access_role_menu()
        elif choice == '2':
            self.view_queries()
        elif choice == '3':
            self.logout()
        elif choice == '4':
            self.exit_app()
        else:
            self.invalid_choice()
    
    def login(self):
        """Handle user login"""
        login_menu = LoginMenu(self.db)
        user = login_menu.login()
        
        if user:
            self.current_user = user
            self.current_role = user['role']
            self.entity_id = self.get_entity_id(user['user_id'], user['role'])
            print(f"\n[OK] Login successful! Welcome, {user['username']}!")
            self.pause()
    
    def register(self):
        """Handle user registration"""
        login_menu = LoginMenu(self.db)
        user = login_menu.register()
        
        if user:
            self.current_user = user
            self.current_role = user['role']
            self.entity_id = self.get_entity_id(user['user_id'], user['role'])
            print(f"\n[OK] Registration successful! Welcome, {user['username']}!")
            self.pause()
    
    def logout(self):
        """Handle user logout"""
        self.current_user = None
        self.current_role = None
        self.entity_id = None
        print("\n[OK] Logged out successfully!")
        self.pause()
    
    def access_role_menu(self):
        """Access role-specific menu"""
        if self.current_role == 'manufacturer':
            menu = ManufacturerMenu(self.db, self.entity_id, self.current_user)
            menu.show()
        elif self.current_role == 'supplier':
            menu = SupplierMenu(self.db, self.entity_id, self.current_user)
            menu.show()
        elif self.current_role == 'viewer':
            menu = ViewerMenu(self.db)
            menu.show()
        else:
            print(f"\n[ERROR] Unknown role: {self.current_role}")
            self.pause()
    
    def view_queries(self):
        """View required project queries"""
        menu = QueryMenu(self.db)
        menu.show()
    
    def get_entity_id(self, user_id, role):
        """Get manufacturer_id or supplier_id for a user"""
        if role == 'manufacturer':
            query = "SELECT manufacturer_id FROM Manufacturers WHERE user_id = %s"
            result = self.db.execute_query(query, (user_id,))
            return result[0]['manufacturer_id'] if result else None
        elif role == 'supplier':
            query = "SELECT supplier_id FROM Suppliers WHERE user_id = %s"
            result = self.db.execute_query(query, (user_id,))
            return result[0]['supplier_id'] if result else None
        return None
    
    def exit_app(self):
        """Exit the application"""
        print("\n" + "="*60)
        print("Thank you for using Inventory Management System!")
        print("="*60 + "\n")
        self.db.disconnect()
        self.running = False
        sys.exit(0)
    
    def invalid_choice(self):
        """Handle invalid menu choice"""
        print("\n[ERROR] Invalid choice. Please try again.")
        self.pause()
    
    @staticmethod
    def clear_screen():
        """Clear the terminal screen"""
        os.system('cls' if os.name == 'nt' else 'clear')
    
    @staticmethod
    def print_banner():
        """Print application banner"""
        print("\n" + "="*60)
        print("   INVENTORY MANAGEMENT SYSTEM")
        print("   Prepared/Frozen Meals Manufacturer")
        print("   CSC540 Database Application Project")
        print("="*60)
    
    @staticmethod
    def pause():
        """Pause for user input"""
        input("\nPress Enter to continue...")


def main():
    """Main entry point"""
    try:
        app = InventoryApp()
        app.start()
    except KeyboardInterrupt:
        print("\n\nApplication interrupted by user. Goodbye!")
        sys.exit(0)
    except Exception as e:
        print(f"\n[ERROR] Fatal error: {e}")
        import traceback
        traceback.print_exc()
        sys.exit(1)


if __name__ == '__main__':
    main()


