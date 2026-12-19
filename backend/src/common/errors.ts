import {
  type ArgumentsHost,
  Catch,
  type ExceptionFilter,
  HttpException,
  HttpStatus,
  Logger,
} from '@nestjs/common';
import type { Response } from 'express';

/** Codes stables, traduits par l'application. */
export type ErrorCode =
  | 'invalid_request'
  | 'invalid_phone'
  | 'country_not_supported'
  | 'invalid_code'
  | 'too_many_requests'
  | 'sms_unavailable'
  | 'unauthorized'
  | 'profile_required'
  | 'identity_required'
  | 'already_verified'
  | 'suspended'
  | 'phone_taken'
  | 'not_found'
  | 'already_matched'
  | 'too_many_exchanges'
  | 'invalid_transition'
  | 'already_extended'
  | 'exchange_closed'
  | 'invalid_media'
  | 'photo_hidden'
  | 'too_large'
  | 'internal';

export class ApiError extends HttpException {
  constructor(
    status: HttpStatus,
    readonly code: ErrorCode,
  ) {
    super({ code }, status);
  }
}

const byStatus: Partial<Record<number, ErrorCode>> = {
  400: 'invalid_request',
  401: 'unauthorized',
  404: 'not_found',
  413: 'too_large',
  429: 'too_many_requests',
};

/** Réponse d'erreur unique : `{ code, details? }`, sans fuite interne. */
@Catch()
export class ErrorFilter implements ExceptionFilter {
  private readonly logger = new Logger('Erreur');

  catch(error: unknown, host: ArgumentsHost): void {
    const response = host.switchToHttp().getResponse<Response>();
    if (error instanceof ApiError) {
      response.status(error.getStatus()).json({ code: error.code });
      return;
    }
    const status =
      error instanceof HttpException
        ? error.getStatus()
        : clientStatus(error) ?? HttpStatus.INTERNAL_SERVER_ERROR;
    const code = byStatus[status] ?? (status < 500 ? 'invalid_request' : 'internal');
    if (status >= 500) {
      this.logger.error(error instanceof Error ? error.stack : String(error));
    }
    const body = error instanceof HttpException ? error.getResponse() : undefined;
    // Seule la validation renvoie une liste : le reste n'est pas montré.
    const details =
      typeof body === 'object' && 'message' in body && Array.isArray(body.message)
        ? body.message
        : undefined;
    response.status(status).json(details ? { code, details } : { code });
  }
}

/** Erreurs d'Express (JSON illisible, corps trop gros), qui ne sont pas Nest. */
function clientStatus(error: unknown): number | undefined {
  if (typeof error !== 'object' || error === null || !('status' in error)) return;
  const status = Number(error.status);
  return status >= 400 && status < 500 ? status : undefined;
}
