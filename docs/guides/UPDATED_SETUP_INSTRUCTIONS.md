# Updated Setup Instructions
## Using Environment Variables (Secure Method)

---

## 🔐 **What Changed**

**Old Approach:** Passwords hardcoded in multiple files ❌  
**New Approach:** All credentials in `.env` file ✅

**Benefits:**
- 🔒 More secure (passwords not in source code)
- 📁 One file to configure
- 🤝 Safe to share code (`.env` not committed to git)
- 🏢 Industry best practice

---

## 🚀 **Complete Setup (5 Minutes)**

### **Step 1: Install Python Dependencies**
```bash
pip install -r requirements.txt
```

This installs:
- `mysql-connector-python` - MySQL driver
- `python-dotenv` - Environment variable loader

### **Step 2: Create Your `.env` File**
```bash
copy env.example .env
```

### **Step 3: Edit `.env` with Your Password**
```bash
notepad .env
```

Change this line:
```
DB_PASSWORD=your_mysql_password_here
```

To your actual password:
```
DB_PASSWORD=YourActualPassword123
```

Save and close.

### **Step 4: Run Database Setup**
```bash
python setup_simple.py
```

You'll see:
```
[Creating Database]
  [OK] Database 'inventory_mgmt' created
[Loading Schema]
  [OK] Loading Schema completed
...
SUCCESS! Database setup complete
```

### **Step 5: Run Application**
```bash
python app.py
```

Login with: `john_smith` / `password`

---

## 📁 **File Structure**

### **Configuration Files:**

**`.env`** (YOUR credentials - DO NOT COMMIT!)
```
DB_HOST=localhost
DB_PORT=3306
DB_USER=root
DB_PASSWORD=H@rdik12345
DB_NAME=inventory_mgmt
```

**`env.example`** (Template - SAFE TO SHARE)
```
DB_HOST=localhost
DB_PORT=3306
DB_USER=root
DB_PASSWORD=your_mysql_password_here
DB_NAME=inventory_mgmt
```

**`requirements.txt`** (Python packages)
```
mysql-connector-python>=8.0.0
python-dotenv>=0.19.0
```

**`.gitignore`** (Prevents accidental commits)
```
.env
db_config.py
__pycache__/
```

---

## 🎯 **All Scripts Now Use Environment Variables**

✅ **`setup_simple.py`** - Setup database  
✅ **`test_queries.py`** - Test all queries  
✅ **`verify_setup.py`** - Verify database  
✅ **`db_config.py`** - Application config  
✅ **`app.py`** - Main application (via db_config.py)  

**No passwords in source code!** 🔐

---

## 💻 **Quick Commands**

```bash
# First time
pip install -r requirements.txt
copy env.example .env
notepad .env               # Set your password
python setup_simple.py     # Setup database

# Regular use
python app.py              # Run application
python test_queries.py     # Test queries
python verify_setup.py     # Check database

# Re-setup (if needed)
python setup_simple.py     # Drops and recreates everything
```

---

## 🏫 **For Departmental Server**

Just edit your `.env` file:

```
DB_HOST=classdb2.csc.ncsu.edu
DB_USER=your_unity_id
DB_PASSWORD=your_db_password
DB_NAME=your_unity_id
```

Then run normally - no code changes needed!

---

## 👥 **For Team Members**

### **When Sharing Project:**

**DO Include:**
- ✅ All `.py` files
- ✅ All `.sql` files
- ✅ `env.example`
- ✅ `requirements.txt`
- ✅ `.gitignore`
- ✅ All documentation

**DO NOT Include:**
- ❌ `.env` (has your password!)
- ❌ `db_config.py` (has your password!)
- ❌ `__pycache__/` folders

### **Team Member Setup:**

Each team member should:
1. Get the shared code
2. Run: `pip install -r requirements.txt`
3. Create their own `.env`:
   ```bash
   copy env.example .env
   notepad .env    # Set THEIR password
   ```
4. Run: `python setup_simple.py`

---

## ⚠️ **Important Security Notes**

### **What's Protected:**

✅ `.env` - In `.gitignore`, won't be committed  
✅ `db_config.py` - In `.gitignore`, won't be committed  
✅ Your password never appears in code  
✅ Safe to push to Git/GitHub  

### **What to Share:**

✅ `env.example` - Template without real password  
✅ All source code  
✅ All SQL files  
✅ Documentation  

---

## 🧪 **Testing**

All scripts automatically validate that `.env` exists and password is set:

```python
if not DB_PASSWORD:
    print("[ERROR] DB_PASSWORD not set!")
    print("  1. Copy env.example to .env")
    print("  2. Edit .env and set DB_PASSWORD")
    sys.exit(1)
```

If you forget to create `.env`, you'll get a clear error message!

---

## 📦 **For Submission Zip**

### **Include:**
- ✅ All `.py` files
- ✅ All `.sql` files
- ✅ `env.example` ← Template for TAs/graders
- ✅ `requirements.txt` ← Lists dependencies
- ✅ `README.txt` ← Setup instructions
- ✅ All documentation

### **DO NOT Include:**
- ❌ `.env` ← Your password!
- ❌ `db_config.py` ← Your password!
- ❌ `__pycache__/`

### **In README.txt, Include:**
```
SETUP:
  1. pip install -r requirements.txt
  2. copy env.example .env
  3. Edit .env and set DB_PASSWORD=your_mysql_password
  4. python setup_simple.py
  5. python app.py
```

---

## ✨ **Summary**

### **Old Way (Before):**
```python
# Hardcoded in setup_simple.py
MYSQL_PASSWORD = "H@rdik12345"  # ❌ Bad!

# Hardcoded in test_queries.py
DB_PASSWORD = "H@rdik12345"     # ❌ Bad!

# Hardcoded in verify_setup.py
'password': 'H@rdik12345'       # ❌ Bad!
```

### **New Way (After):**
```python
# All files use this:
from dotenv import load_dotenv
load_dotenv()
DB_PASSWORD = os.getenv('DB_PASSWORD')  # ✅ Good!
```

```
# .env file (not in git)
DB_PASSWORD=H@rdik12345
```

```
# env.example (in git)
DB_PASSWORD=your_mysql_password_here
```

---

## ✅ **Verification**

Run these to confirm everything works:

```bash
# Check .env exists
dir .env

# Test verify script
python verify_setup.py

# Test queries
python test_queries.py

# Test app (will show menu then exit due to interactive input)
python app.py
```

All should work without errors! ✓

---

**Your project is now secure and follows industry best practices!** 🔐✨


