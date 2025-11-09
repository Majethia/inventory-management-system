# Setup Guide - Using Environment Variables
## Secure Configuration with .env File

---

## 🔐 **New Security Approach**

All database credentials are now stored in a `.env` file instead of being hardcoded. This is:
- ✅ **More secure** - Passwords not in source code
- ✅ **Easier to manage** - One file to configure
- ✅ **Better practice** - Industry standard
- ✅ **Git-safe** - .env is in .gitignore

---

## 📋 **Quick Setup (3 Steps)**

### **Step 1: Install Dependencies**
```bash
pip install -r requirements.txt
```

This installs:
- `mysql-connector-python` - MySQL database driver
- `python-dotenv` - Environment variable loader

### **Step 2: Configure Credentials**
```bash
# Copy the example file
copy env.example .env

# Edit .env with your password
notepad .env
```

**Edit this line in `.env`:**
```
DB_PASSWORD=your_actual_mysql_password
```

### **Step 3: Run Setup**
```bash
python setup_simple.py
```

---

## 📁 **Configuration Files**

### **`.env`** (Your actual credentials - NOT in git)
```
DB_HOST=localhost
DB_PORT=3306
DB_USER=root
DB_PASSWORD=your_password_here
DB_NAME=inventory_mgmt
```

### **`env.example`** (Template - safe to share)
```
DB_HOST=localhost
DB_PORT=3306
DB_USER=root
DB_PASSWORD=your_mysql_password_here
DB_NAME=inventory_mgmt
```

### **`requirements.txt`** (Python dependencies)
```
mysql-connector-python>=8.0.0
python-dotenv>=0.19.0
```

---

## 🔄 **What Changed**

### **Before (Hardcoded):**
```python
# setup_simple.py
MYSQL_PASSWORD = "H@rdik12345"  # ← Bad! Password in code!
```

### **After (Environment Variables):**
```python
# setup_simple.py
from dotenv import load_dotenv
load_dotenv()
MYSQL_PASSWORD = os.getenv('DB_PASSWORD')  # ← Good! From .env
```

---

## 📝 **Files Updated**

✅ **`db_config.py`** - Now uses `load_dotenv()`  
✅ **`setup_simple.py`** - No hardcoded password  
✅ **`test_queries.py`** - Loads from .env  
✅ **`verify_setup.py`** - Loads from .env  
✅ **`.gitignore`** - Prevents .env from being committed  
✅ **`requirements.txt`** - Lists python-dotenv dependency  
✅ **`env.example`** - Template for other users  

---

## 🚀 **Running the Project**

### **First Time Setup:**
```bash
# 1. Install dependencies
pip install -r requirements.txt

# 2. Create .env file
copy env.example .env

# 3. Edit .env and set your password
notepad .env

# 4. Setup database
python setup_simple.py

# 5. Run application
python app.py
```

### **After Setup:**
```bash
# Just run the app
python app.py

# Or test queries
python test_queries.py

# Or verify data
python verify_setup.py
```

---

## 🎓 **For Team Members**

When sharing the project:
1. ✅ Share all files EXCEPT `.env` and `db_config.py`
2. ✅ Include `env.example` as template
3. ✅ Each person creates their own `.env` file
4. ✅ Each person sets their own password

---

## 🏫 **For Departmental Server**

Edit `.env` file:
```
DB_HOST=classdb2.csc.ncsu.edu
DB_PORT=3306
DB_USER=your_unity_id
DB_PASSWORD=your_db_password
DB_NAME=your_unity_id
```

Then run normally:
```bash
python setup_simple.py
python app.py
```

---

## ✅ **Benefits**

1. **Security**
   - Passwords never in source code
   - Can't accidentally commit passwords to Git
   - Safe to share code with team

2. **Flexibility**
   - Easy to switch between local and server
   - Each developer has own credentials
   - No code changes needed

3. **Standard Practice**
   - Industry-standard approach
   - Works with CI/CD pipelines
   - Professional development practice

---

## 🛡️ **Security Notes**

- ✅ `.env` file is in `.gitignore` (won't be committed)
- ✅ `db_config.py` is also in `.gitignore` (won't be committed)
- ✅ Only `env.example` is committed (no real passwords)
- ✅ All scripts validate password is set before running

---

## 📦 **For Submission**

**Include in zip:**
- ✅ `env.example` (template)
- ✅ `requirements.txt` (dependencies)
- ✅ All source code
- ❌ Do NOT include `.env` (has your password!)
- ❌ Do NOT include `db_config.py` (has your password!)

**README.txt should say:**
```
Setup:
  1. pip install -r requirements.txt
  2. Copy env.example to .env
  3. Edit .env and set DB_PASSWORD
  4. python setup_simple.py
  5. python app.py
```

---

## ✨ **Summary**

**Old way:** Passwords hardcoded in 5+ files ❌  
**New way:** One `.env` file, secure and flexible ✅

All passwords removed from:
- ✅ setup_simple.py
- ✅ test_queries.py
- ✅ verify_setup.py
- ✅ db_config.py

All scripts now load from `.env` file! 🔐


