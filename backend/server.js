const express = require('express');
const mysql = require('mysql2/promise');
const nodemailer = require('nodemailer');
const cors = require('cors');
require('dotenv').config();

const app = express();
app.use(express.json());
app.use(cors());

// Pool de conexiones a MySQL
const db = mysql.createPool({
  host: process.env.DB_HOST,
  user: process.env.DB_USER,
  password: process.env.DB_PASS,
  database: process.env.DB_NAME
});

// Transporter de Nodemailer para SMTP
const transporter = nodemailer.createTransport({
  service: 'gmail',
  auth: {
    user: process.env.EMAIL_USER,
    pass: process.env.EMAIL_PASS
  }
});

// ENDPOINT 1: Solicitar código de verificación
app.post('/api/solicitar-codigo', async (req, res) => {
  const { correo } = req.body;

  try {
    const [rows] = await db.execute('SELECT * FROM usuarios WHERE correo = ?', [correo]);
    if (rows.length === 0) {
      return res.status(404).json({ ok: false, mensaje: 'El correo electrónico no está registrado.' });
    }

    // Generar código numérico de 6 dígitos
    const codigo = Math.floor(100000 + Math.random() * 900000).toString();
    const expiracion = new Date(Date.now() + 15 * 60 * 1000); // Expiración: 15 minutos

    await db.execute(
      'INSERT INTO codigos_recuperacion (correo, codigo, expiracion) VALUES (?, ?, ?)',
      [correo, codigo, expiracion]
    );

    await transporter.sendMail({
      from: `"Soporte Sistema" <${process.env.EMAIL_USER}>`,
      to: correo,
      subject: 'Código de verificación para restablecer contraseña',
      html: `
        <h3>Recuperación de Contraseña</h3>
        <p>Tu código de verificación es: <b style="font-size:20px; color:#2196F3;">${codigo}</b></p>
        <p>Este código expira en 15 minutos.</p>
      `
    });

    res.json({ ok: true, mensaje: 'Código enviado a tu correo electrónico.' });
  } catch (error) {
    console.error(error);
    res.status(500).json({ ok: false, mensaje: 'Error interno del servidor.' });
  }
});

// ENDPOINT 2: Verificar código y restablecer contraseña
app.post('/api/restablecer-password', async (req, res) => {
  const { correo, codigo, nuevaPassword } = req.body;

  try {
    const [rows] = await db.execute(
      'SELECT * FROM codigos_recuperacion WHERE correo = ? AND codigo = ? AND expiracion > NOW() ORDER BY id DESC LIMIT 1',
      [correo, codigo]
    );

    if (rows.length === 0) {
      return res.status(400).json({ ok: false, mensaje: 'El código es incorrecto o ha expirado.' });
    }

    await db.execute('UPDATE usuarios SET password = ? WHERE correo = ?', [nuevaPassword, correo]);
    await db.execute('DELETE FROM codigos_recuperacion WHERE correo = ?', [correo]);

    res.json({ ok: true, mensaje: 'Contraseña actualizada correctamente.' });
  } catch (error) {
    console.error(error);
    res.status(500).json({ ok: false, mensaje: 'Error al restablecer la contraseña.' });
  }
});

app.listen(process.env.PORT, () => {
  console.log(`Servidor activo en el puerto ${process.env.PORT}`);
});
