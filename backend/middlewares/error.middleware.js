import logger from '../logger.js';
import multer from 'multer';

export default async function errorMiddleware(err, req, res, next) {
  if (err instanceof multer.MulterError) {
    err.statusCode ??= 413;
    err.message ??= 'Límite de carga excedido';
  }

  res.status(err.statusCode || 500);
  
  res.json({ error: err.message });
  logger.error(err, console.trace());
}