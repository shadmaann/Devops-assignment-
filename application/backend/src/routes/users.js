const express = require('express');
const router = express.Router();
const { query } = require('../config/db');
const { logger } = require('../middleware/logger');

// GET /api/users - Fetch all users
router.get('/', async (req, res, next) => {
  try {
    const result = await query(
      'SELECT id, username, email, full_name, role, created_at FROM users ORDER BY created_at DESC LIMIT 50;'
    );
    res.status(200).json({
      status: 'success',
      count: result.rows.length,
      data: result.rows
    });
  } catch (error) {
    logger.error('Failed to query users from database', { error: error.message });
    next(error);
  }
});

// GET /api/users/:id - Fetch user by ID
router.get('/:id', async (req, res, next) => {
  try {
    const { id } = req.params;
    const result = await query(
      'SELECT id, username, email, full_name, role, created_at FROM users WHERE id = $1;',
      [id]
    );

    if (result.rows.length === 0) {
      return res.status(404).json({
        status: 'fail',
        message: `User with ID ${id} not found`
      });
    }

    res.status(200).json({
      status: 'success',
      data: result.rows[0]
    });
  } catch (error) {
    next(error);
  }
});

// POST /api/users - Create new user
router.post('/', async (req, res, next) => {
  try {
    const { username, email, full_name, role } = req.body;

    if (!username || !email || !full_name) {
      return res.status(400).json({
        status: 'fail',
        message: 'Validation error: username, email, and full_name are required'
      });
    }

    const result = await query(
      `INSERT INTO users (username, email, full_name, role)
       VALUES ($1, $2, $3, $4)
       RETURNING id, username, email, full_name, role, created_at;`,
      [username, email, full_name, role || 'user']
    );

    logger.info('Created new user successfully', { userId: result.rows[0].id, username });

    res.status(201).json({
      status: 'success',
      message: 'User created successfully',
      data: result.rows[0]
    });
  } catch (error) {
    // Handle PostgreSQL Unique Constraint Violation
    if (error.code === '23505') {
      return res.status(409).json({
        status: 'fail',
        message: 'Conflict: User with this email or username already exists'
      });
    }
    next(error);
  }
});

// DELETE /api/users/:id - Delete user
router.delete('/:id', async (req, res, next) => {
  try {
    const { id } = req.params;
    const result = await query('DELETE FROM users WHERE id = $1 RETURNING id;', [id]);

    if (result.rowCount === 0) {
      return res.status(404).json({
        status: 'fail',
        message: `User with ID ${id} not found`
      });
    }

    res.status(200).json({
      status: 'success',
      message: `User with ID ${id} deleted successfully`
    });
  } catch (error) {
    next(error);
  }
});

module.exports = router;
