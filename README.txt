Employee Onboarding Project
Files:
- onboarding.sql      : SQL script to create database, tables, seed data, views, procedures, triggers.
- app.js              : Minimal Node.js + Express REST API using mysql2.
- .env.example        : Example environment variables file.

Quick start:
1. Run the SQL script in MySQL 8+: mysql -u root -p < onboarding.sql
2. Copy .env.example -> .env and fill DB credentials.
3. Install node deps: npm init -y && npm i express mysql2 dotenv
4. Start API: node app.js
5. Test endpoints: GET /api/employees, POST /api/employees, etc.

