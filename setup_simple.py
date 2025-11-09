#!/usr/bin/env python3
"""
Simple Database Setup Script
Uses credentials from .env file
"""

import mysql.connector
from mysql.connector import Error
import sys
import subprocess
import os
from dotenv import load_dotenv

# Load environment variables from .env file
load_dotenv()

# Get credentials from environment
MYSQL_HOST = os.getenv('DB_HOST', 'localhost')
MYSQL_USER = os.getenv('DB_USER', 'root')
MYSQL_PASSWORD = os.getenv('DB_PASSWORD')
MYSQL_DATABASE = os.getenv('DB_NAME', 'inventory_mgmt')

def execute_sql_file_cli(filepath, description):
    """Execute SQL file using MySQL CLI"""
    print(f"\n[{description}]")
    try:
        # Use MySQL command-line tool
        cmd = [
            'mysql',
            '-u', MYSQL_USER,
            f'-p{MYSQL_PASSWORD}',
            MYSQL_DATABASE
        ]
        
        with open(filepath, 'r', encoding='utf-8') as f:
            result = subprocess.run(
                cmd,
                stdin=f,
                capture_output=True,
                text=True
            )
        
        if result.returncode != 0:
            print(f"  [ERROR] {result.stderr}")
            return False
        
        print(f"  [OK] {description} completed")
        return True
    except Exception as e:
        print(f"  [ERROR] {e}")
        return False

def main():
    """Setup database"""
    print("\n" + "="*60)
    print("  DATABASE SETUP")
    print("="*60)
    
    if not MYSQL_PASSWORD:
        print("\n[ERROR] DB_PASSWORD not set!")
        print("  Please:")
        print("    1. Copy env.example to .env")
        print("    2. Edit .env and set DB_PASSWORD=your_mysql_password")
        print("    3. Run this script again")
        return False
    
    try:
        print(f"\nConnecting to MySQL as {MYSQL_USER}@{MYSQL_HOST}...")
        conn = mysql.connector.connect(
            host=MYSQL_HOST,
            user=MYSQL_USER,
            password=MYSQL_PASSWORD,
            auth_plugin='mysql_native_password'
        )
        cursor = conn.cursor()
        print("[OK] Connected")
        
        # Create database
        print("\n[Creating Database]")
        cursor.execute(f"DROP DATABASE IF EXISTS {MYSQL_DATABASE}")
        cursor.execute(f"CREATE DATABASE {MYSQL_DATABASE}")
        cursor.execute(f"USE {MYSQL_DATABASE}")
        conn.commit()
        print(f"  [OK] Database '{MYSQL_DATABASE}' created")
        
        # Load files using MySQL CLI (more reliable for complex SQL)
        files = [
            ("schema.sql", "Loading Schema"),
            ("triggers.sql", "Loading Triggers"),
            ("procedures.sql", "Loading Procedures"),
            ("views.sql", "Loading Views"),
            ("sample_data_provided.sql", "Loading Sample Data"),
        ]
        
        for filepath, desc in files:
            if not execute_sql_file_cli(filepath, desc):
                return False
        
        # Verify
        print("\n[Verifying Data]")
        cursor.execute("SELECT COUNT(*) FROM Users")
        print(f"  Users: {cursor.fetchone()[0]}")
        cursor.execute("SELECT COUNT(*) FROM Products")
        print(f"  Products: {cursor.fetchone()[0]}")
        cursor.execute("SELECT COUNT(*) FROM ProductBatches")
        print(f"  Batches: {cursor.fetchone()[0]}")
        
        print("\n" + "="*60)
        print("  SUCCESS! Database setup complete")
        print("="*60)
        print("\nNext: python test_queries.py")
        print("Then: python app.py\n")
        
        cursor.close()
        conn.close()
        return True
        
    except Error as e:
        print(f"\n[ERROR] MySQL Error: {e}")
        return False
    except Exception as e:
        print(f"\n[ERROR] {e}")
        import traceback
        traceback.print_exc()
        return False

if __name__ == "__main__":
    sys.exit(0 if main() else 1)

