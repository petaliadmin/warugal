import {
  type CanActivate,
  createParamDecorator,
  type ExecutionContext,
  HttpStatus,
  Injectable,
  SetMetadata,
} from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import type { Request } from 'express';
import { ApiError } from '../common/errors.js';
import { AuthGateway } from './auth.gateway.js';

const PUBLIC = 'public';

/** Route ouverte sans connexion. Toutes les autres exigent un jeton. */
export const Public = () => SetMetadata(PUBLIC, true);

type Signed = Request & { userId: string };

@Injectable()
export class AuthGuard implements CanActivate {
  constructor(
    private readonly reflector: Reflector,
    private readonly auth: AuthGateway,
  ) {}

  async canActivate(context: ExecutionContext): Promise<boolean> {
    if (this.reflector.getAllAndOverride(PUBLIC, [context.getHandler(), context.getClass()])) {
      return true;
    }
    const request = context.switchToHttp().getRequest<Signed>();
    const [scheme, token] = (request.headers.authorization ?? '').split(' ');
    const userId = scheme === 'Bearer' && token ? await this.auth.userIdOf(token) : undefined;
    if (!userId) throw new ApiError(HttpStatus.UNAUTHORIZED, 'unauthorized');
    request.userId = userId;
    return true;
  }
}

/** Identifiant du membre connecté. */
export const UserId = createParamDecorator(
  (_: unknown, context: ExecutionContext) => context.switchToHttp().getRequest<Signed>().userId,
);
