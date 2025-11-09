"""
Database Connection Handler
Manages MySQL database connections for the inventory management system
"""

import mysql.connector
from mysql.connector import Error
import sys
import os
from dotenv import load_dotenv

# Load environment variables from .env file
load_dotenv()

# Build database configuration from environment variables
DB_CONFIG = {
    'host': os.getenv('DB_HOST', 'localhost'),
    'port': int(os.getenv('DB_PORT', 3306)),
    'user': os.getenv('DB_USER', 'root'),
    'password': os.getenv('DB_PASSWORD'),
    'database': os.getenv('DB_NAME', 'inventory_mgmt'),
    'raise_on_warnings': True,
    'autocommit': False,
    'auth_plugin': 'mysql_native_password'
}

# Validate that password is set
if not DB_CONFIG['password']:
    print("ERROR: DB_PASSWORD not set!")
    print("Please:")
    print("  1. Copy env.example to .env")
    print("  2. Edit .env and set DB_PASSWORD=your_mysql_password")
    print("  3. Run the application again")
    sys.exit(1)


class DatabaseConnection:
    """Manages database connection lifecycle"""
    
    def __init__(self):
        self.connection = None
        self.cursor = None
    
    def connect(self):
        """Establish database connection"""
        try:
            self.connection = mysql.connector.connect(**DB_CONFIG)
            if self.connection.is_connected():
                self.cursor = self.connection.cursor(dictionary=True)
                return True
        except Error as e:
            print(f"Error connecting to MySQL: {e}")
            return False
    
    def disconnect(self):
        """Close database connection"""
        if self.cursor:
            self.cursor.close()
        if self.connection and self.connection.is_connected():
            self.connection.close()
    
    def execute_query(self, query, params=None, fetch=True):
        """
        Execute a SELECT query
        
        Args:
            query: SQL query string
            params: Query parameters (tuple or dict)
            fetch: Whether to fetch results
            
        Returns:
            List of dictionaries (rows) if fetch=True, None otherwise
        """
        try:
            self.cursor.execute(query, params or ())
            if fetch:
                return self.cursor.fetchall()
            return None
        except Error as e:
            print(f"Query error: {e}")
            print(f"Query: {query}")
            return None
    
    def execute_update(self, query, params=None, commit=True):
        """
        Execute an INSERT, UPDATE, or DELETE query
        
        Args:
            query: SQL query string
            params: Query parameters (tuple or dict)
            commit: Whether to commit transaction
            
        Returns:
            Number of affected rows, or None on error
        """
        try:
            self.cursor.execute(query, params or ())
            if commit:
                self.connection.commit()
            return self.cursor.rowcount
        except Error as e:
            print(f"Update error: {e}")
            print(f"Query: {query}")
            if commit:
                self.connection.rollback()
            return None
    
    def execute_many(self, query, params_list, commit=True):
        """
        Execute query multiple times with different parameters
        
        Args:
            query: SQL query string
            params_list: List of parameter tuples
            commit: Whether to commit transaction
            
        Returns:
            Number of affected rows, or None on error
        """
        try:
            self.cursor.executemany(query, params_list)
            if commit:
                self.connection.commit()
            return self.cursor.rowcount
        except Error as e:
            print(f"Batch execution error: {e}")
            if commit:
                self.connection.rollback()
            return None
    
    def call_procedure(self, proc_name, args=(), fetch=True):
        """
        Call a stored procedure
        
        Args:
            proc_name: Procedure name
            args: Procedure arguments (tuple)
            fetch: Whether to fetch results
            
        Returns:
            List of result sets if fetch=True
        """
        try:
            results = []
            self.cursor.callproc(proc_name, args)
            
            if fetch:
                # Fetch all result sets
                for result in self.cursor.stored_results():
                    results.append(result.fetchall())
            
            self.connection.commit()
            return results if fetch else None
        except Error as e:
            print(f"Procedure error: {e}")
            self.connection.rollback()
            return None
    
    def get_last_insert_id(self):
        """Get last inserted auto-increment ID"""
        return self.cursor.lastrowid
    
    def commit(self):
        """Commit current transaction"""
        try:
            self.connection.commit()
            return True
        except Error as e:
            print(f"Commit error: {e}")
            return False
    
    def rollback(self):
        """Rollback current transaction"""
        try:
            self.connection.rollback()
            return True
        except Error as e:
            print(f"Rollback error: {e}")
            return False
    
    def __enter__(self):
        """Context manager entry"""
        self.connect()
        return self
    
    def __exit__(self, exc_type, exc_val, exc_tb):
        """Context manager exit"""
        if exc_type:
            self.rollback()
        self.disconnect()


# Global connection pool (simple implementation)
_connection_pool = []

def get_connection():
    """Get a database connection from the pool"""
    if _connection_pool:
        return _connection_pool.pop()
    else:
        db = DatabaseConnection()
        db.connect()
        return db

def return_connection(db):
    """Return a database connection to the pool"""
    if len(_connection_pool) < 5:  # Max pool size
        _connection_pool.append(db)
    else:
        db.disconnect()

def test_connection():
    """Test database connection"""
    try:
        with DatabaseConnection() as db:
            result = db.execute_query("SELECT VERSION() as version")
            if result:
                print(f"✓ Database connection successful!")
                print(f"  MySQL version: {result[0]['version']}")
                
                # Test tables
                result = db.execute_query("SHOW TABLES")
                if result:
                    print(f"  Found {len(result)} tables")
                    return True
            return False
    except Exception as e:
        print(f"✗ Connection test failed: {e}")
        return False


if __name__ == '__main__':
    # Test the connection
    print("Testing database connection...")
    test_connection()



