# Retail Sales and Transaction Manager

An innovation project built on **React.js**, **Node.js**, and **Oracle Database** to manage retail sales records and monitor transactions across a normalized relational schema.

---

## 1. Project Overview

**Retail Sales and Transaction Manager** is a full-stack web application designed to replace manual database handling with an interactive dashboard. It connects directly to the Oracle database `mon_20252sen198_grace_rsm_db` and provides role-based access, real-time CRUD operations, and monitoring views across core retail entities.

### Key Objectives
- Provide a modern React dashboard for managing Oracle database records (`CATEGORY`, `SUPPLIER`, `CUSTOMER`, `EMPLOYEE`, `PRODUCT`, `SALE`, `SALE ITEM`, `PAYMENT`).
- Enable real-time CRUD operations through a Node.js REST API connected to Oracle.
- Support transaction monitoring across sales, payments, and line items.
- Enforce authentication and role-based access (`CASHIER`, `ADMIN`) via `APP_USERS` / `APP_SESSIONS`.

---

## 2. Technology Stack

| Layer | Technology | Purpose |
|---|---|---|
| Frontend | **React.js (Vite)** | Interactive dashboard (`http://localhost:5173`) |
| Backend | **Node.js + Express** | REST API & Oracle connection pool |
| Database | **Oracle Database** | Persistent normalized schema (`mon_20252sen198_grace_rsm_db`) |
| Oracle Driver | `oracledb` (Node.js) | Thin/Thick database connectivity |
| Authentication | Session + Role-based (`CASHIER` / `ADMIN`) | User login & access control |
| Styling | CSS / Tailwind utility classes | Clean responsive dashboard UI |

---

## 3. System Architecture

```text
+-------------------------------------------------------+
|               React.js Frontend (Vite)                |
|                http://localhost:5173                  |
|  - Sidebar Navigation (8 Tables)                      |
|  - Dashboard Cards (Selected Table, Records, CRUD)    |
|  - Insert / Edit / Delete Forms                       |
|  - Connection Banner (mon_20252sen198_grace_rsm_db)   |
+---------------------------+---------------------------+
                            | HTTP / JSON (REST API)
                            v
+-------------------------------------------------------+
|                 Node.js + Express API                 |
|                http://localhost:5000                  |
|  - Auth Middleware (Login, Role Check)                |
|  - Dynamic Table Routes (/api/category, /sale, etc.)  |
|  - Input Validation & Error Handling                  |
+---------------------------+---------------------------+
                            | oracledb Connection Pool
                            v
+-------------------------------------------------------+
|             Oracle Database (mon_20252sen198_grace_rsm_db) |
|  Core Tables:                                         |
|  CATEGORY, SUPPLIER, CUSTOMER, EMPLOYEE,              |
|  PRODUCT, SALE, SALE_ITEM, PAYMENT                    |
|  Support Tables:                                      |
|  APP_USERS, APP_SESSIONS, APP_SETTING,                |
|  PHASE6_CONTROL, PHASE6_AUDIT_LOG, CLEANING_LOG       |
+-------------------------------------------------------+