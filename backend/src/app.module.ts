import { type DynamicModule, Module } from '@nestjs/common';
import { APP_FILTER, APP_GUARD } from '@nestjs/core';
import { ThrottlerGuard, ThrottlerModule } from '@nestjs/throttler';
import { AuthController } from './auth/auth.controller.js';
import { PhoneController } from './auth/phone.controller.js';
import { AuthGateway } from './auth/auth.gateway.js';
import { AuthGuard } from './auth/auth.guard.js';
import { LocalAuthGateway } from './auth/local-auth.gateway.js';
import { SupabaseAuthGateway } from './auth/supabase-auth.gateway.js';
import { ErrorFilter } from './common/errors.js';
import { CONFIG, type Config } from './config.js';
import { Database } from './db/database.js';
import { ExchangesController } from './exchanges/exchanges.controller.js';
import { ExchangesService } from './exchanges/exchanges.service.js';
import { HealthController } from './health.controller.js';
import { MembersController } from './members/members.controller.js';
import { MembersService } from './members/members.service.js';
import { InterestsController } from './proposals/interests.controller.js';
import { ProposalsController } from './proposals/proposals.controller.js';
import { ProposalsService } from './proposals/proposals.service.js';
import { AdminController } from './admin/admin.controller.js';
import { IdentityController } from './identity/identity.controller.js';
import { IdentityService } from './identity/identity.service.js';
import { MediaController } from './media/media.controller.js';
import { MediaService } from './media/media.service.js';
import { DevicesController } from './push/devices.controller.js';
import { FcmClient } from './push/fcm.js';
import { Notifier, PUSH_SENDER, type PushSender } from './push/notifier.js';
import { ReportsController } from './reports/reports.controller.js';

/** Monolithe modulaire : un dossier par domaine, une seule application. */
@Module({})
export class AppModule {
  /** [push] remplace l'envoi réel des notifications, pour les tests. */
  static with(config: Config, push?: PushSender): DynamicModule {
    const sender = push ?? (config.fcmServiceAccount ? new FcmClient(config.fcmServiceAccount) : null);
    return {
      module: AppModule,
      imports: [ThrottlerModule.forRoot([{ limit: 120, ttl: 60_000 }])],
      controllers: [
        HealthController, AuthController, PhoneController, MembersController,
        ProposalsController, ExchangesController, ReportsController,
        MediaController, DevicesController, InterestsController, IdentityController, AdminController,
      ],
      providers: [
        { provide: CONFIG, useValue: config },
        Database,
        {
          provide: AuthGateway,
          inject: [Database],
          useFactory: (db: Database) =>
            config.authMode === 'local' ? new LocalAuthGateway(db) : new SupabaseAuthGateway(config, db),
        },
        MembersService, ProposalsService, ExchangesService, MediaService, Notifier, IdentityService,
        { provide: PUSH_SENDER, useValue: sender },
        { provide: APP_FILTER, useClass: ErrorFilter },
        // Le débit d'abord : un flot de faux jetons ne coûte alors presque rien.
        { provide: APP_GUARD, useClass: ThrottlerGuard },
        { provide: APP_GUARD, useClass: AuthGuard },
      ],
    };
  }
}
