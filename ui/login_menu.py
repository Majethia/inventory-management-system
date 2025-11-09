"""
Login and Registration Menu
Handles user authentication and registration
"""

import hashlib


class LoginMenu:
    """Handles user login and registration"""
    
    def __init__(self, db):
        self.db = db
    
    def login(self):
        """Handle user login"""
        print("\n" + "="*60)
        print("USER LOGIN")
        print("="*60)
        
        username = input("\nUsername: ").strip()
        if not username:
            print("✗ Username cannot be empty")
            return None
        
        password = input("Password: ").strip()
        if not password:
            print("✗ Password cannot be empty")
            return None
        
        # Hash password (simple MD5 for demo - use bcrypt in production)
        password_hash = hashlib.md5(password.encode()).hexdigest()
        
        # Verify credentials
        query = """
            SELECT user_id, username, role
            FROM Users
            WHERE username = %s AND password_hash = %s
        """
        result = self.db.execute_query(query, (username, password_hash))
        
        if result and len(result) > 0:
            return result[0]
        else:
            print("\n✗ Invalid username or password")
            return None
    
    def register(self):
        """Handle user registration"""
        print("\n" + "="*60)
        print("USER REGISTRATION")
        print("="*60)
        
        # Get username
        username = input("\nUsername: ").strip()
        if not username:
            print("✗ Username cannot be empty")
            return None
        
        # Check if username exists
        query = "SELECT user_id FROM Users WHERE username = %s"
        if self.db.execute_query(query, (username,)):
            print("✗ Username already exists")
            return None
        
        # Get password
        password = input("Password: ").strip()
        if not password or len(password) < 4:
            print("✗ Password must be at least 4 characters")
            return None
        
        # Hash password
        password_hash = hashlib.md5(password.encode()).hexdigest()
        
        # Select role
        print("\nSelect role:")
        print("[1] Manufacturer")
        print("[2] Supplier")
        print("[3] Viewer")
        
        role_choice = input("\nEnter choice: ").strip()
        role_map = {'1': 'manufacturer', '2': 'supplier', '3': 'viewer'}
        
        if role_choice not in role_map:
            print("✗ Invalid role choice")
            return None
        
        role = role_map[role_choice]
        
        # Get role-specific information
        if role == 'manufacturer':
            manufacturer_id = input("\nManufacturer ID (e.g., MFG001): ").strip().upper()
            if not manufacturer_id:
                print("✗ Manufacturer ID cannot be empty")
                return None
            
            # Check if manufacturer ID already exists
            query = "SELECT manufacturer_id FROM Manufacturers WHERE manufacturer_id = %s"
            if self.db.execute_query(query, (manufacturer_id,)):
                print("✗ Manufacturer ID already exists")
                return None
            
            name = input("Manufacturer Name: ").strip()
            address = input("Facility Address: ").strip()
            
            # Call stored procedure
            try:
                query = "CALL sp_register_user(%s, %s, %s, %s, %s, %s, @user_id, @status)"
                self.db.cursor.execute(query, (username, password_hash, role, manufacturer_id, name, address))
                
                # Get output parameters
                self.db.cursor.execute("SELECT @user_id as user_id, @status as status")
                result = self.db.cursor.fetchone()
                
                if result and result['user_id']:
                    self.db.commit()
                    print(f"\n✓ {result['status']}")
                    return {
                        'user_id': result['user_id'],
                        'username': username,
                        'role': role
                    }
                else:
                    print(f"\n✗ Registration failed: {result['status'] if result else 'Unknown error'}")
                    return None
            except Exception as e:
                print(f"\n✗ Registration error: {e}")
                self.db.rollback()
                return None
        
        elif role == 'supplier':
            name = input("\nSupplier Name: ").strip()
            contact_info = input("Contact Info (email, phone): ").strip()
            
            try:
                query = "CALL sp_register_user(%s, %s, %s, NULL, %s, %s, @user_id, @status)"
                self.db.cursor.execute(query, (username, password_hash, role, name, contact_info))
                
                # Get output parameters
                self.db.cursor.execute("SELECT @user_id as user_id, @status as status")
                result = self.db.cursor.fetchone()
                
                if result and result['user_id']:
                    self.db.commit()
                    print(f"\n✓ {result['status']}")
                    return {
                        'user_id': result['user_id'],
                        'username': username,
                        'role': role
                    }
                else:
                    print(f"\n✗ Registration failed: {result['status'] if result else 'Unknown error'}")
                    return None
            except Exception as e:
                print(f"\n✗ Registration error: {e}")
                self.db.rollback()
                return None
        
        else:  # viewer
            # Simple insert for viewer
            query = "INSERT INTO Users (username, password_hash, role) VALUES (%s, %s, %s)"
            result = self.db.execute_update(query, (username, password_hash, role))
            
            if result:
                user_id = self.db.get_last_insert_id()
                print("\n✓ Viewer account created successfully!")
                return {
                    'user_id': user_id,
                    'username': username,
                    'role': role
                }
            else:
                print("\n✗ Registration failed")
                return None



