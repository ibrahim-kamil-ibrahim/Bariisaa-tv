import { Request, Response, NextFunction } from 'express';
import { errorResponse } from '../utils/response';
import logger from '../utils/logger';

export class AppError extends Error {
  statusCode: number;
  isOperational: boolean;

  constructor(message: string, statusCode: number, isOperational = true) {
    super(message);
    this.statusCode = statusCode;
    this.isOperational = isOperational;
    Object.setPrototypeOf(this, AppError.prototype);
  }
}

export function errorHandler(err: Error, _req: Request, res: Response, _next: NextFunction) {
  if (err instanceof AppError) {
    if (!err.isOperational) {
      logger.error('AppError (non-operational):', err);
    }
    return errorResponse(res, err.message, err.statusCode);
  }

  // Malformed JSON is a client error, not a server fault — answer 400 and keep
  // the error log clean.
  if (err.name === 'SyntaxError' && (err as Error & { type?: string }).type === 'entity.parse.failed') {
    return errorResponse(res, 'Invalid JSON in request body', 400);
  }

  // Static file responses (Range requests) carry their own status/headers.
  // Passing them through avoids turning a 416 into a 500.
  const httpErr = err as Error & {
    status?: number;
    statusCode?: number;
    headers?: Record<string, string>;
  };
  if (httpErr.statusCode && httpErr.statusCode < 500) {
    res.status(httpErr.statusCode);
    if (httpErr.headers) res.set(httpErr.headers);
    return res.end();
  }

  logger.error(`Unexpected error on ${_req.method} ${_req.originalUrl}:`, err);

  // Prisma schema drift: the generated client knows about a table/column that
  // the connected database does not have yet (pending migration). Without this
  // branch every such request is an opaque "Internal server error" in prod.
  if (err.name === 'PrismaClientKnownRequestError') {
    const code = (err as Error & { code?: string }).code;
    if (code === 'P2021' || code === 'P2022') {
      logger.error(
        `Database schema is out of date (${code}). Run "npx prisma migrate deploy" on this environment.`
      );
      return errorResponse(
        res,
        'Database schema is out of date. Please apply pending migrations and try again.',
        500
      );
    }
  }

  if (err.name === 'ZodError') {
    return errorResponse(res, 'Validation error', 422);
  }

  if (err.name === 'JsonWebTokenError') {
    return errorResponse(res, 'Session expired. Please log in again.', 401);
  }

  if (err.name === 'TokenExpiredError') {
    return errorResponse(res, 'Session expired. Please log in again.', 401);
  }

  if (err.name === 'UnauthorizedError') {
    return errorResponse(res, 'You need to log in to do that.', 401);
  }

  if (err.name === 'MulterError') {
    const code = (err as Error & { code?: string }).code;
    let message = 'Upload failed';
    if (code === 'LIMIT_FILE_SIZE') message = 'Each image must be 5 MB or smaller';
    else if (code === 'LIMIT_FILE_COUNT') message = 'You can upload at most 100 images at a time';
    else if (code === 'LIMIT_UNEXPECTED_FILE') message = 'Unexpected file field. Use "files".';
    return errorResponse(res, message, 400);
  }

  return errorResponse(
    res,
    process.env.NODE_ENV === 'production' ? 'Internal server error' : err.message,
    500
  );
}

export function notFoundHandler(_req: Request, res: Response) {
  return errorResponse(res, 'Route not found', 404);
}
