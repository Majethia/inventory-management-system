# Git Repository Guide
## Inventory Management System

---

## ✅ **Repository Initialized!**

Your project is now a proper Git repository with:
- ✅ 45 files committed
- ✅ 37,664 lines of code
- ✅ `.env` protected (not tracked)
- ✅ Comprehensive `.gitignore`
- ✅ Professional commit history

---

## 📊 **What's Committed**

### **Database (6 SQL files)**
- ✅ schema.sql, triggers.sql, procedures.sql, views.sql
- ✅ queries.sql, sample_data_provided.sql

### **Application (8 Python files)**
- ✅ app.py, db_connection.py
- ✅ ui/ folder (6 menu files)

### **Configuration (3 files)**
- ✅ example.env (template - SAFE)
- ✅ env.example (template - SAFE)
- ✅ requirements.txt
- ✅ .gitignore

### **Scripts (3)**
- ✅ setup_simple.py, test_queries.py, verify_setup.py

### **Documentation (17 files)**
- ✅ README.md, README.txt, REPORT.md, Updated ERD.pdf
- ✅ docs/ folder with all guides

### **Reference (2)**
- ✅ req.txt, Sample Data - Public.pdf

---

## 🔒 **What's Protected (Not Committed)**

### **Ignored Files:**
- ❌ `.env` - Your password! Never committed
- ❌ `__pycache__/` - Python cache (auto-generated)
- ❌ Virtual environments (if created)
- ❌ IDE files (.vscode/, .idea/)
- ❌ OS files (.DS_Store, Thumbs.db)

**Verified:** Run `git status` - should show "working tree clean"

---

## 🚀 **Common Git Commands**

### **Check Status**
```bash
git status              # See what's changed
git status --short      # Compact view
```

### **View History**
```bash
git log                 # See commit history
git log --oneline       # Compact view
git log --stat          # Show files changed
```

### **Make Changes**
```bash
# After editing files:
git add filename.py     # Stage specific file
git add -A              # Stage all changes
git commit -m "message" # Commit with message
```

### **Branching**
```bash
git branch              # List branches
git branch feature-name # Create branch
git checkout feature-name # Switch to branch
git checkout -b feature # Create and switch
```

### **Undo Changes**
```bash
git checkout -- file    # Discard changes to file
git reset HEAD file     # Unstage file
git reset --soft HEAD~1 # Undo last commit (keep changes)
```

---

## 🌐 **Setting Up Remote (GitHub/GitLab)**

### **Option 1: GitHub**

**Step 1: Create repository on GitHub**
- Go to github.com
- New Repository
- Name: `csc540-inventory-management`
- Don't initialize with README (you have one)

**Step 2: Link and push**
```bash
git remote add origin https://github.com/your-username/csc540-inventory-management.git
git branch -M main
git push -u origin main
```

### **Option 2: GitLab/NCSU Git**

```bash
git remote add origin https://gitlab.com/your-username/inventory-mgmt.git
git push -u origin master
```

---

## 🔐 **Security Verification**

### **Verify .env is NOT tracked:**
```bash
git ls-files | grep .env
# Should show ONLY: example.env
# Should NOT show: .env
```

### **Check what's ignored:**
```bash
git status --ignored
# Should list .env under ignored files
```

### **Test protection:**
```bash
# Try to add .env (should be ignored)
git add .env
# Should say: "The following paths are ignored by one of your .gitignore files"
```

---

## 👥 **Team Collaboration Workflow**

### **Team Member Cloning:**

```bash
# Clone repository
git clone https://github.com/your-username/csc540-inventory-management.git
cd csc540-inventory-management

# Setup their environment
pip install -r requirements.txt
copy example.env .env
notepad .env              # Set THEIR password

# Setup database
python setup_simple.py

# Run app
python app.py
```

**Each member has their own `.env` - never shared!**

---

### **Making Changes:**

```bash
# 1. Pull latest changes
git pull

# 2. Make your changes
# Edit files...

# 3. Stage changes
git add filename.py

# 4. Commit
git commit -m "Add feature X"

# 5. Push to remote
git push
```

---

## 📝 **Suggested Commit Message Format**

### **For Features:**
```
Add manufacturer batch cost report

- Created cost breakdown view
- Added report menu option
- Tested with sample data
```

### **For Fixes:**
```
Fix expired ingredient consumption check

- Updated trigger to handle edge case
- Added error message with lot number
- Updated test cases
```

### **For Documentation:**
```
Update ER diagram with formulation tables

- Added Formulations entity
- Added FormulationMaterials relationship
- Updated improvement notes in REPORT.md
```

---

## 🏷️ **Tagging Releases**

### **For Deliverables:**

```bash
# Deliverable 1 (Preliminary)
git tag -a v1.0-preliminary -m "Deliverable 1: ER Model and Preliminary Schema"

# Deliverable 2 (Full Implementation)
git tag -a v2.0-final -m "Deliverable 2: Full Implementation with All Features"

# Push tags
git push --tags
```

---

## 🔄 **Branching Strategy**

### **Suggested Branches:**

```bash
main/master          # Stable, working code
development          # Active development
feature/recipes      # New feature development
bugfix/cost-calc     # Bug fixes
demo-prep            # Demo preparation
```

### **Example Workflow:**

```bash
# Create feature branch
git checkout -b feature/recall-traceability

# Make changes
# ... edit files ...

# Commit
git add -A
git commit -m "Implement recall traceability"

# Merge back to main
git checkout main
git merge feature/recall-traceability

# Delete feature branch
git branch -d feature/recall-traceability
```

---

## 📊 **Repository Statistics**

```bash
# Count lines of code
git ls-files | xargs wc -l

# Count commits
git rev-list --count HEAD

# See contributors
git shortlog -sn

# File history
git log --follow filename.py
```

---

## 🎯 **Best Practices**

### **DO:**
- ✅ Commit often (small, logical changes)
- ✅ Write descriptive commit messages
- ✅ Pull before starting work
- ✅ Test before committing
- ✅ Use branches for features
- ✅ Tag important milestones

### **DON'T:**
- ❌ Commit passwords or `.env` files
- ❌ Commit large binary files (> 100MB)
- ❌ Commit compiled/generated files
- ❌ Force push to main/master
- ❌ Commit commented-out code
- ❌ Make huge commits (100+ files)

---

## 🔍 **Useful Git Commands**

### **View Differences:**
```bash
git diff                    # Unstaged changes
git diff --staged          # Staged changes
git diff HEAD~1            # Last commit vs current
git diff branch1..branch2  # Between branches
```

### **Search History:**
```bash
git log --grep="trigger"   # Search commit messages
git log -S "function_name" # Search code changes
git blame filename.py      # Who changed each line
```

### **Recovery:**
```bash
git reflog                 # See all actions (can recover lost commits)
git checkout <commit-hash> # Time travel to old commit
git revert <commit-hash>   # Undo a commit (safe)
```

---

## 📦 **For Submission**

### **Create Submission Archive:**

```bash
# Option 1: Git archive (clean, no .git folder)
git archive --format=zip --output=TeamName_CSC540_Project.zip HEAD

# Option 2: Manual zip (if you want to include .git)
Compress-Archive -Path * -DestinationPath TeamName_CSC540_Project.zip
```

**Git archive benefits:**
- ✅ Only committed files (clean)
- ✅ No .git folder (smaller)
- ✅ No uncommitted changes
- ✅ Professional

---

## 🎓 **Quick Reference**

```bash
# Daily workflow
git pull                    # Get latest
git status                  # Check changes
git add filename            # Stage file
git commit -m "message"     # Commit
git push                    # Upload

# Check protection
git ls-files | grep .env    # Should only show example.env

# View repo
git log --oneline --graph --all  # Visual history
```

---

## ✨ **Your Repository**

**Stats:**
- 📊 45 files committed
- 📝 37,664 lines of code
- 🔒 Passwords protected
- 📚 Comprehensive docs
- ✅ Production-ready

**Branch:** master  
**Commit:** e87977d (Initial commit)  
**Status:** Clean working tree ✅

---

## 🎯 **Next Steps**

1. **Add remote** (GitHub/GitLab) - Optional
2. **Share with team** - Clone instructions in README
3. **Continue development** - Use branches
4. **Tag deliverables** - v1.0, v2.0, etc.

---

**Your project is now version controlled and team-ready!** 🚀


