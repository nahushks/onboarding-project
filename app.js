// app.js
// REST API for the Employee Onboarding System
// Requires: npm i express mysql2 dotenv
const express = require("express");
const mysql = require("mysql2/promise");
require("dotenv").config();

const app = express();
app.use(express.json());

const pool = mysql.createPool({
  host: process.env.DB_HOST || "localhost",
  user: process.env.DB_USER || "root",
  password: process.env.DB_PASS || "",
  database: process.env.DB_NAME || "onboarding_db",
  waitForConnections: true,
  connectionLimit: 10,
  queueLimit: 0,
});

// GET all employees (overview)
app.get("/api/employees", async (req, res) => {
  try {
    const [rows] = await pool.query(
      "SELECT * FROM vw_employee_overview ORDER BY start_date DESC"
    );
    res.json(rows);
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: "DB error", details: err.message });
  }
});

// GET employee by id with tasks
app.get("/api/employees/:id", async (req, res) => {
  const id = req.params.id;
  try {
    const [empRows] = await pool.query(
      "SELECT * FROM vw_employee_overview WHERE employee_id = ?",
      [id]
    );
    if (empRows.length === 0)
      return res.status(404).json({ error: "Employee not found" });
    const emp = empRows[0];
    const [tasks] = await pool.query(
      `SELECT et.id, t.code, t.title, et.status, et.assigned_on, et.completed_on, et.remarks
       FROM employee_tasks et JOIN tasks t ON t.id = et.task_id WHERE et.employee_id = ?`,
      [id]
    );
    emp.tasks = tasks;
    res.json(emp);
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: "DB error", details: err.message });
  }
});

// POST add employee (calls stored procedure)
app.post("/api/employees", async (req, res) => {
  const {
    first_name,
    last_name,
    email,
    start_date,
    squad_id,
    chapter_id,
    job_role,
    requirement,
  } = req.body;
  try {
    const conn = await pool.getConnection();
    try {
      await conn.query(
        "CALL sp_add_employee_and_assign_tasks(?,?,?,?,?,?,?,?)",
        [
          first_name,
          last_name,
          email,
          start_date,
          squad_id || null,
          chapter_id || null,
          job_role || "",
          !!requirement,
        ]
      );
      conn.release();
      res.status(201).json({ message: "Employee created and tasks assigned" });
    } catch (err) {
      conn.release();
      throw err;
    }
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: "DB error", details: err.message });
  }
});

// PATCH update an employee_task status
app.patch("/api/employee_tasks/:id", async (req, res) => {
  const id = req.params.id;
  const { status, remarks } = req.body;
  try {
    const [result] = await pool.query(
      "UPDATE employee_tasks SET status = ?, remarks = ? WHERE id = ?",
      [status, remarks || null, id]
    );
    if (result.affectedRows === 0)
      return res.status(404).json({ error: "Task not found" });
    res.json({ message: "Updated" });
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: "DB error", details: err.message });
  }
});

const port = process.env.PORT || 3000;
app.listen(port, () => console.log(`API running on port ${port}`));
