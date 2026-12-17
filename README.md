# RETAIL SALES AND TRANSACTION MANAGER

**Academic Year:** 2026–2027  
**Student:** MBABAZI Grace  
**Student ID:** 20252SEN198  
**Group:** MON  
**Faculty:** Information Technology  
**Department:** Information Technology  

---

## 1. Project Overview

The **Retail Sales and Transaction Manager** is a database-driven application designed to manage retail business operations, organize sales transactions, maintain accurate records, and improve transaction monitoring.

Many retail businesses experience challenges such as disorganized sales records, inconsistent information, manual errors, difficulties tracking payments, and limited monitoring of business transactions.

This project addresses these challenges by combining Oracle Database 21c, SQL, PL/SQL, Node.js, React, JavaScript, and CSS to develop an organized and interactive retail management system.

The system manages customers, employees, suppliers, categories, products, sales, sale items, and payments. It also incorporates security, auditing, transaction monitoring, and automated application development checks.

## 2. Project Objectives

The main objectives are to:

1. Design and implement a structured retail database.
2. Store and manage retail business information accurately.
3. Clean and validate raw transaction data.
4. Implement SQL and PL/SQL database operations.
5. Automate important business processes using procedures, functions, and triggers.
6. Monitor transactions and maintain audit records.
7. Improve database security and data integrity.
8. Develop a user-friendly web application.
9. Integrate the development workflow with GitHub and automated pipelines.

## 3. Technologies Used

| Technology | Purpose |
|---|---|
| Oracle Database 21c | Database management |
| Oracle PDB | Isolated project database |
| SQL | Database creation and queries |
| PL/SQL | Procedures, functions, triggers and packages |
| Node.js | Backend development |
| Express.js | Backend API |
| React.js | Frontend development |
| JavaScript | Application functionality |
| CSS | User interface styling |
| Git | Version control |
| GitHub | Project repository |
| GitHub Actions | Automated CI workflow |
| Oracle SQL Developer | Database administration and SQL development |
| Visual Studio Code | Application development |

---

# 4. PROJECT DEVELOPMENT PHASES

## PHASE 0: PROJECT INITIATION AND PLANNING

### Overview

Phase 0 establishes the foundation of the project. It identifies the business problem, defines the project direction, and establishes the objectives and expected outcomes.

### Activities

- Identify challenges experienced by retail businesses.
- Define the project topic and scope.
- Identify the expected users of the system.
- Establish project objectives.
- Identify the technologies required.
- Plan the project development activities.

### Problem Statement

Retail businesses may struggle to manage sales transactions, customer information, products, payments, and inventory using disconnected or manual records. These practices can cause inaccurate information, duplicate records, delayed reporting, and difficulties monitoring business operations.

### Expected Outcome

A clear project plan that defines the problem, objectives, scope, technologies, and expected system functionality.

---

## PHASE I: REQUIREMENTS ANALYSIS AND SYSTEM INVESTIGATION

### Overview

This phase focuses on understanding the business requirements and identifying what the Retail Sales and Transaction Manager should accomplish.

### Activities

- Identify the functional requirements.
- Identify the non-functional requirements.
- Determine the system users and their responsibilities.
- Identify the information that must be stored.
- Define the main business processes.
- Identify system security and data integrity requirements.

### Functional Requirements

The system should support:

1. Managing categories.
2. Managing suppliers.
3. Managing customers.
4. Managing employees.
5. Managing products.
6. Recording sales.
7. Managing sale items.
8. Recording payments.
9. Monitoring transactions.
10. Maintaining security audit records.

### Non-Functional Requirements

- Security: Protect user accounts and business information.
- Reliability: Maintain accurate database operations.
- Performance: Execute queries and transactions efficiently.
- Usability: Provide a clear and understandable interface.
- Integrity: Maintain relationships and constraints between tables.
- Maintainability: Organize the system for future improvements.

### Expected Outcome

A documented understanding of the system requirements and the functions that the database and application must provide.

---

## PHASE II: SYSTEM ANALYSIS AND DATABASE DESIGN

### Overview

Phase II focuses on translating the identified requirements into a structured system design.

The database design establishes how information is organized and how different retail entities relate to each other.

### Activities

- Identify database entities.
- Identify attributes for each entity.
- Define primary keys and foreign keys.
- Establish relationships between entities.
- Develop the Entity Relationship Diagram (ERD).
- Apply database normalization.
- Design system workflows and UML diagrams where required.
- Define database constraints and validation rules.

### Main Database Entities

| Entity | Description |
|---|---|
| CATEGORY | Stores product categories |
| SUPPLIER | Stores supplier information |
| CUSTOMER | Stores customer details |
| EMPLOYEE | Stores employee information |
| PRODUCT | Stores product information |
| SALE | Stores sales transaction details |
| SALE_ITEM | Stores products included in each sale |
| PAYMENT | Stores payment information |

### Database Relationships

- One category can contain many products.
- One supplier can supply many products.
- One customer can make many sales.
- One employee can process many sales.
- One sale can contain multiple sale items.
- One product can appear in multiple sale items.
- Sales are associated with payment records.

### Expected Outcome

A database design that provides a clear structure for implementing the retail management database.

---

## PHASE III: ORACLE DATABASE ENVIRONMENT AND PDB SETUP

### Overview

Phase III establishes the Oracle database environment where the project database is created and managed.

Oracle Pluggable Database (PDB) provides an isolated database environment for the project.

### Activities

- Configure the Oracle Database environment.
- Create or configure the project PDB.
- Establish database connectivity.
- Create the project database user.
- Configure the schema and permissions.
- Verify database access using Oracle SQL Developer.
- Confirm that the project user can execute database operations.

### Project Database Configuration

| Configuration | Value |
|---|---|
| Database | Oracle Database 21c |
| Schema | GRACE_ADMIN |
| PDB Service | mon_20252sen198_grace_rsm_db |
| Host | localhost |
| Port | 1521 |
| Database Client | Oracle SQL Developer |

### Expected Outcome

A working Oracle PDB environment that supports database development and project implementation.

---

## PHASE IV: DATABASE IMPLEMENTATION AND DATA MANAGEMENT

### Overview

Phase IV converts the database design into actual Oracle database objects and prepares data for reliable storage and analysis.

### Activities

- Create database tables.
- Define primary keys and foreign keys.
- Implement constraints.
- Apply normalization.
- Create indexes.
- Develop database views.
- Import raw retail transaction data.
- Create staging tables.
- Clean and transform raw data.
- Load validated records into final tables.
- Perform data validation and testing.

### Data Staging and Cleaning

The data preparation process includes:

1. Importing raw data into the staging environment.
2. Removing unnecessary spaces.
3. Handling missing values.
4. Identifying duplicate records.
5. Standardizing names and text formats.
6. Validating dates and numeric values.
7. Standardizing payment methods and transaction statuses.
8. Loading cleaned data into the final database tables.

### Main Database Tables

- CATEGORY
- SUPPLIER
- CUSTOMER
- EMPLOYEE
- PRODUCT
- SALE
- SALE_ITEM
- PAYMENT

### Expected Outcome

A properly structured and populated Oracle database containing validated retail information and enforcing data integrity.

---

## PHASE V: PL/SQL DEVELOPMENT

### Overview

Phase V focuses on developing database programming logic using Oracle PL/SQL.

PL/SQL allows business rules and database operations to be implemented directly inside the Oracle database.

### Activities

- Develop stored procedures.
- Create database functions.
- Implement packages where required.
- Use explicit and implicit cursors.
- Apply exception handling.
- Implement conditional statements and loops.
- Use collections where appropriate.
- Develop analytical and reporting operations.
- Test procedures and functions.

### Main PL/SQL Concepts

**1. Procedures**

Procedures execute specific database operations, such as processing records and managing transactions.

**2. Functions**

Functions perform calculations or return specific values.

**3. Packages**

Packages organize related procedures, functions, and other PL/SQL elements.

**4. Cursors**

Cursors process query results and allow operations to be performed on individual records.

**5. Exception Handling**

Exception handling manages errors and prevents unexpected database failures from going unnoticed.

### Expected Outcome

Reusable and organized PL/SQL programs that automate database operations and implement business logic.

---

## PHASE VI: DATABASE AUTOMATION, SECURITY, AUDITING AND PERFORMANCE

### Overview

Phase VI improves database reliability, security, monitoring, and performance.

It focuses on automating database operations and maintaining accountability for important changes.

### Activities

- Develop database triggers.
- Implement automated business rules.
- Maintain audit records.
- Implement transaction control.
- Apply database security controls.
- Test database integrity.
- Perform performance testing.
- Analyze query execution and database operations.
- Implement monitoring and error handling.

### Database Automation

Triggers execute automatically when specified database events occur.

They can support operations such as monitoring changes to important records and maintaining audit information.

### Security and Auditing

Security and auditing help the system:

- Protect important database information.
- Record important database activities.
- Monitor changes to business records.
- Track user activities.
- Support accountability and investigation of errors.

### Performance Testing

Performance testing evaluates how efficiently the database executes operations.

It can include:

- Comparing bulk processing and row-by-row processing.
- Measuring execution time.
- Evaluating SQL query performance.
- Checking the effectiveness of indexes.
- Identifying inefficient database operations.

### Expected Outcome

A more reliable, secure, auditable, and efficient database system.

---

## PHASE VII: INNOVATION — RETAIL SALES WEB APPLICATION

### Overview

Phase VII introduces the application layer of the project.

The purpose is to make the database functionality accessible through a graphical web interface instead of requiring users to execute SQL statements directly.

The innovation combines a React frontend, Node.js backend, Express API, and Oracle Database 21c.

### Technologies

**Frontend**
- React.js
- JavaScript
- CSS

**Backend**
- Node.js
- Express.js
- Oracle Database driver (node-oracledb)

**Database**
- Oracle Database 21c
- Project PDB
- GRACE_ADMIN schema

### Main Application Features

**1. User Registration**

Allows new users to register accounts. Public registration creates cashier accounts rather than administrator accounts.

**2. Login and Logout**

Allows registered users to access and leave the application securely.

**3. Dashboard**

Provides an interface for accessing retail management functionality.

**4. CRUD Operations**

CRUD represents:

- Create: Add new records.
- Read: View existing records.
- Update: Modify existing records.
- Delete: Remove records.

CRUD functionality is implemented for the eight main business tables, subject to permissions and database constraints.

**5. Database Connectivity**

The Node.js backend connects the React application to the Oracle PDB through database queries and API endpoints.

**6. Role-Based Access Control**

Different user roles have different permissions. For example, deletion is restricted to administrator users in the application API.

**7. Security Audit**

The application records activities such as registration, login, logout, insertion, updating, and deletion.

**8. API Development**

Express.js provides endpoints that allow the frontend to communicate with Oracle through the backend.

### Application Architecture

React Frontend → Express API → Node.js Backend → Oracle Database 21c PDB.

### Expected Outcome

A working web-based Retail Sales and Transaction Manager that provides graphical access to the database and supports retail record management.

---

# 5. GITHUB INTEGRATION AND CI/CD PIPELINE

GitHub integration supports source-code management, version control, collaboration, and project backup.

### GitHub

The repository stores:

- React frontend source code.
- Node.js backend source code.
- Oracle SQL scripts.
- PL/SQL procedures and functions.
- Database documentation.
- Project reports.
- Testing files.
- GitHub Actions workflow files.

### Continuous Integration (CI)

GitHub Actions can automatically:

1. Retrieve the project source code.
2. Install application dependencies.
3. Check backend JavaScript syntax.
4. Build the React frontend.
5. Run configured automated tests.
6. Report successful or failed workflow steps.

### Continuous Deployment (CD)

The deployment stage can be configured to deploy approved application and database changes to an accessible environment.

For local Oracle PDB deployment, a properly secured self-hosted GitHub Actions runner or another controlled deployment environment is required.

### Expected Outcome

An organized development workflow that supports code management, automated validation, and controlled deployment.

---

# 6. OVERALL SYSTEM WORKFLOW

The general workflow of the Retail Sales and Transaction Manager is:

1. Collect retail transaction information.
2. Import raw data into staging tables.
3. Clean and validate the information.
4. Load validated information into normalized database tables.
5. Execute SQL and PL/SQL operations.
6. Apply database constraints and business rules.
7. Monitor transactions and maintain audit information.
8. Access database operations through the web application.
9. Validate and maintain application changes through GitHub.

---

# 7. PROJECT STRUCTURE

The recommended project organization is:

```text
Retail-Sales-and-Transaction-Manager/
│
├── database/
│   ├── phase0/
│   ├── phase1/
│   ├── phase2/
│   ├── phase3/
│   ├── phase4/
│   ├── phase5/
│   ├── phase6/
│   └── phase7/
│
├── innovation/
│   ├── client/
│   │   ├── src/
│   │   ├── public/
│   │   └── package.json
│   │
│   └── server/
│       ├── server.js
│       ├── package.json
│       ├── create-admin.js
│       └── .env
│
├── documentation/
│   ├── design/
│   ├── screenshots/
│   ├── reports/
│   └── testing/
│
├── .github/
│   └── workflows/
│       └── ci.yml
│
├── .gitignore
└── README.md
```

The `.env` file and other sensitive credentials must not be committed to the public GitHub repository.

---

# 8. TESTING AND VALIDATION

Testing is important to confirm that the database and application work correctly.

The project should be tested at the following levels:

| Test Area | What to Verify |
|---|---|
| Database connectivity | Application connects to Oracle PDB |
| Database structure | All eight business tables exist |
| Data integrity | Primary keys, foreign keys and constraints work |
| Data preparation | Staging, cleaning and loading work correctly |
| PL/SQL | Procedures, functions and triggers execute correctly |
| Transactions | Commit and rollback work as expected |
| Security | Authentication and authorization work |
| CRUD | Create, read, update and delete operations work |
| Auditing | Important user and database activities are recorded |
| Performance | Database operations execute efficiently |
| Frontend | React interface works correctly |
| Pipeline | GitHub Actions checks complete successfully |

---

# 9. EXPECTED PROJECT RESULTS

At completion, the Retail Sales and Transaction Manager is expected to provide:

- A structured Oracle retail database.
- Validated and organized retail records.
- Automated PL/SQL database operations.
- Database security and audit functionality.
- Transaction monitoring capabilities.
- A graphical web application.
- Backend API connectivity.
- User registration and authentication.
- CRUD management for retail business records.
- GitHub source-code management.
- An automated CI workflow.

---

# 10. FUTURE IMPROVEMENTS

Possible future improvements include:

- Advanced sales analytics and visual dashboards.
- Automated stock alerts.
- Sales forecasting.
- More advanced transaction fraud detection.
- Detailed financial reports.
- Improved user permission management.
- Automated production deployment.
- Mobile application support.

---

# 11. CONCLUSION

The Retail Sales and Transaction Manager demonstrates how database technologies and application development can be combined to solve retail business information-management challenges.

The project progresses from initial planning and requirements analysis through database design, Oracle PDB implementation, data management, PL/SQL development, security, auditing, performance testing, and web application innovation.

By integrating Oracle Database 21c with React and Node.js, the project provides a foundation for managing retail information through an organized database and a graphical application.

The final goal is to provide a reliable, maintainable, and secure system that improves the management and monitoring of retail sales transactions.

---

**Project:** Retail Sales and Transaction Manager  
**Student:** MBABAZI Grace  
**Student ID:** 20252SEN198  
**Group:** MON  
**Academic Year:** 2026–2027
