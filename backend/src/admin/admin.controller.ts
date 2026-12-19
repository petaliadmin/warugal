import { createHash, createHmac, timingSafeEqual } from 'node:crypto';
import {
  Body, Controller, Get, HttpStatus, Inject, Param, ParseIntPipe, ParseUUIDPipe, Post, Req, Res,
} from '@nestjs/common';
import { ApiExcludeController } from '@nestjs/swagger';
import { Throttle } from '@nestjs/throttler';
import type { Request, Response } from 'express';
import { Public } from '../auth/auth.guard.js';
import { ApiError } from '../common/errors.js';
import { CONFIG, type Config } from '../config.js';
import { Database } from '../db/database.js';
import { IdentityService } from '../identity/identity.service.js';

interface PendingCheck {
  id: number;
  first_name: string;
  birth_year: number;
  gender: string;
  created_at: Date;
  document_id: string | null;
  selfie_id: string | null;
}

interface OpenReport {
  id: number;
  reason: string;
  details: string | null;
  voice_id: string | null;
  created_at: Date;
  reporter: string | null;
  reported: string | null;
  reported_id: string | null;
}

interface Suspended {
  id: string;
  first_name: string;
  suspended_at: Date;
  suspension_note: string | null;
}

interface SupportMessage {
  id: number;
  body: string;
  created_at: Date;
  member: string | null;
}

/**
 * Page de modération : vérifications d'identité, signalements, messages à
 * l'équipe. Protégée par mot de passe (authentification « Basic » du
 * navigateur) ; chaque formulaire porte un jeton qui déjoue les envois forgés
 * depuis un autre site. Sans ADMIN_PASSWORD, elle n'existe pas.
 */
@Public()
@ApiExcludeController()
@Controller('admin')
@Throttle({ default: { limit: 30, ttl: 60_000 } })
export class AdminController {
  constructor(
    private readonly db: Database,
    private readonly identity: IdentityService,
    @Inject(CONFIG) private readonly config: Config,
  ) {}

  @Get()
  async page(@Req() request: Request, @Res() response: Response): Promise<void> {
    if (!this.allowed(request, response)) return;
    const [checks, reports, messages, suspended] = await Promise.all([
      this.db.many<PendingCheck>(
        `select c.id, m.first_name, m.birth_year, m.gender, c.created_at, c.document_id, c.selfie_id
         from app.identity_checks c join app.members m on m.id = c.member_id
         where c.state = 'pending' order by c.id limit 50`,
      ),
      this.db.many<OpenReport>(
        `select r.id, r.reason, r.details, r.voice_id, r.created_at,
           a.first_name as reporter, b.first_name as reported, r.reported_id
         from app.reports r
         left join app.members a on a.id = r.reporter_id
         left join app.members b on b.id = r.reported_id
         where r.handled_at is null order by r.id desc limit 50`,
      ),
      this.db.many<SupportMessage>(
        `select s.id, s.body, s.created_at, m.first_name as member
         from app.support_messages s left join app.members m on m.id = s.member_id
         where s.handled_at is null order by s.id desc limit 50`,
      ),
      this.db.many<Suspended>(
        `select id, first_name, suspended_at, suspension_note from app.members
         where suspended_at is not null order by suspended_at desc limit 50`,
      ),
    ]);
    this.html(response, render(checks, reports, messages, suspended, this.token()));
  }

  /** Pièces d'identité et vocaux de signalement, pour la modération seulement. */
  @Get('media/:id')
  async media(
    @Param('id', ParseUUIDPipe) id: string,
    @Req() request: Request,
    @Res() response: Response,
  ): Promise<void> {
    if (!this.allowed(request, response)) return;
    const file = await this.db.one<{ mime: string; content: Buffer }>(
      'select mime, content from app.media where id = $1',
      [id],
    );
    if (!file) throw new ApiError(HttpStatus.NOT_FOUND, 'not_found');
    response.status(200).set({ 'Content-Type': file.mime, 'Cache-Control': 'no-store' }).end(file.content);
  }

  @Post('identity/:id')
  async decide(
    @Param('id', ParseIntPipe) id: number,
    @Body() form: Record<string, string>,
    @Req() request: Request,
    @Res() response: Response,
  ): Promise<void> {
    if (!this.allowed(request, response, form)) return;
    await this.identity.decide(id, form.decision === 'approve', form.note);
    response.redirect(303, '/v1/admin');
  }

  /**
   * Suspend un compte : il n'est plus proposé, ses échanges se ferment, il ne
   * peut plus rien envoyer. La raison lui est montrée. Réversible.
   */
  @Post('members/:id/suspend')
  async suspend(
    @Param('id', ParseUUIDPipe) id: string,
    @Body() form: Record<string, string>,
    @Req() request: Request,
    @Res() response: Response,
  ): Promise<void> {
    if (!this.allowed(request, response, form)) return;
    await this.db.transaction(async (tx) => {
      await tx.many(
        `update app.members set suspended_at = now(), suspension_note = nullif($2, '')
         where id = $1 and suspended_at is null`,
        [id, (form.note ?? '').trim().slice(0, 300)],
      );
      await tx.many(
        `update app.exchanges set closed_at = now()
         where $1 in (woman_id, man_id) and closed_at is null`,
        [id],
      );
      await tx.many('delete from app.interests where $1 in (from_id, to_id)', [id]);
    });
    response.redirect(303, '/v1/admin');
  }

  @Post('members/:id/reactivate')
  async reactivate(
    @Param('id', ParseUUIDPipe) id: string,
    @Body() form: Record<string, string>,
    @Req() request: Request,
    @Res() response: Response,
  ): Promise<void> {
    if (!this.allowed(request, response, form)) return;
    await this.db.many(
      'update app.members set suspended_at = null, suspension_note = null where id = $1',
      [id],
    );
    response.redirect(303, '/v1/admin');
  }

  @Post(':kind/:id/handled')
  async handled(
    @Param('kind') kind: string,
    @Param('id', ParseIntPipe) id: number,
    @Body() form: Record<string, string>,
    @Req() request: Request,
    @Res() response: Response,
  ): Promise<void> {
    if (!this.allowed(request, response, form)) return;
    const table = { reports: 'app.reports', support: 'app.support_messages' }[kind];
    if (!table) throw new ApiError(HttpStatus.NOT_FOUND, 'not_found');
    await this.db.many(`update ${table} set handled_at = now() where id = $1`, [id]);
    response.redirect(303, '/v1/admin');
  }

  /** Vérifie le mot de passe, et le jeton du formulaire s'il y en a un. */
  private allowed(request: Request, response: Response, form?: Record<string, string>): boolean {
    const password = this.config.adminPassword;
    if (!password) throw new ApiError(HttpStatus.NOT_FOUND, 'not_found');
    const header = request.headers.authorization ?? '';
    const given = header.startsWith('Basic ')
      ? Buffer.from(header.slice(6), 'base64').toString('utf8').split(':').slice(1).join(':')
      : '';
    if (!same(given, password)) {
      response
        .status(401)
        .set('WWW-Authenticate', 'Basic realm="Moderation Warugal", charset="UTF-8"')
        .end();
      return false;
    }
    if (form && !same(form.csrf ?? '', this.token())) {
      throw new ApiError(HttpStatus.FORBIDDEN, 'unauthorized');
    }
    return true;
  }

  private token(): string {
    return createHmac('sha256', this.config.adminPassword!).update('warugal-admin').digest('hex');
  }

  private html(response: Response, body: string): void {
    response
      .status(200)
      .set({
        'Content-Type': 'text/html; charset=utf-8',
        'Cache-Control': 'no-store',
        'Content-Security-Policy':
          "default-src 'none'; img-src 'self'; media-src 'self'; style-src 'unsafe-inline'; " +
          "form-action 'self'; frame-ancestors 'none'",
        'X-Frame-Options': 'DENY',
      })
      .end(body);
  }
}

/** Comparaison en temps constant, quelle que soit la longueur. */
function same(a: string, b: string): boolean {
  const hash = (v: string) => createHash('sha256').update(v).digest();
  return timingSafeEqual(hash(a), hash(b));
}

const escape = (value: unknown): string =>
  String(value ?? '').replace(/[&<>"']/g, (c) => `&#${c.charCodeAt(0)};`);

const when = (date: Date) =>
  new Date(date).toLocaleString('fr-FR', { timeZone: 'Africa/Dakar', dateStyle: 'short', timeStyle: 'short' });

const reasonLabels: Record<string, string> = {
  money: 'Demande d’argent',
  words: 'Propos déplacés',
  fake: 'Faux profil',
  pressure: 'Pression',
  other: 'Expliqué par la voix',
};

function render(
  checks: PendingCheck[], reports: OpenReport[], messages: SupportMessage[], suspended: Suspended[], csrf: string,
): string {
  const token = `<input type="hidden" name="csrf" value="${csrf}">`;
  const age = (year: number) => new Date().getFullYear() - year;
  const empty = (text: string) => `<p class="empty">${text}</p>`;
  const identity = checks.length
    ? checks
        .map(
          (c) => `<article>
  <h3>${escape(c.first_name)}, ${age(c.birth_year)} ans <small>${c.gender === 'woman' ? 'femme' : 'homme'} · ${when(c.created_at)}</small></h3>
  <div class="pair">
    ${c.document_id ? `<figure><img src="/v1/admin/media/${c.document_id}" alt="Pièce d’identité"><figcaption>Pièce</figcaption></figure>` : ''}
    ${c.selfie_id ? `<figure><img src="/v1/admin/media/${c.selfie_id}" alt="Selfie"><figcaption>Selfie</figcaption></figure>` : ''}
  </div>
  <form method="post" action="/v1/admin/identity/${c.id}" class="row">
    ${token}
    <button name="decision" value="approve" class="ok">Valider</button>
    <input name="note" maxlength="300" placeholder="Raison du refus, montrée au membre">
    <button name="decision" value="reject" class="no">Refuser</button>
  </form>
</article>`,
        )
        .join('\n')
    : empty('Aucune vérification en attente.');
  const reported = reports.length
    ? reports
        .map(
          (r) => `<article>
  <h3>${escape(reasonLabels[r.reason] ?? r.reason)} <small>${when(r.created_at)}</small></h3>
  <p>${escape(r.reporter ?? 'Compte supprimé')} a signalé <strong>${escape(r.reported ?? 'un compte supprimé')}</strong>
     <code>${escape(r.reported_id ?? '')}</code></p>
  ${r.details ? `<blockquote>${escape(r.details)}</blockquote>` : ''}
  ${r.voice_id ? `<audio controls preload="none" src="/v1/admin/media/${r.voice_id}"></audio>` : ''}
  <div class="row">
    <form method="post" action="/v1/admin/reports/${r.id}/handled">${token}<button>Traité</button></form>
    ${r.reported_id ? `<form method="post" action="/v1/admin/members/${r.reported_id}/suspend" class="row grow">
      ${token}
      <input name="note" maxlength="300" placeholder="Raison montrée au membre">
      <button class="no">Suspendre ${escape(r.reported ?? '')}</button>
    </form>` : ''}
  </div>
</article>`,
        )
        .join('\n')
    : empty('Aucun signalement à traiter.');
  const support = messages.length
    ? messages
        .map(
          (m) => `<article>
  <h3>${escape(m.member ?? 'Compte supprimé')} <small>${when(m.created_at)}</small></h3>
  <blockquote>${escape(m.body)}</blockquote>
  <form method="post" action="/v1/admin/support/${m.id}/handled">${token}<button>Traité</button></form>
</article>`,
        )
        .join('\n')
    : empty('Aucun message.');
  const blocked = suspended.length
    ? suspended
        .map(
          (m) => `<article>
  <h3>${escape(m.first_name)} <small>suspendu le ${when(m.suspended_at)}</small></h3>
  ${m.suspension_note ? `<blockquote>${escape(m.suspension_note)}</blockquote>` : ''}
  <form method="post" action="/v1/admin/members/${m.id}/reactivate">${token}<button>Réactiver</button></form>
</article>`,
        )
        .join('\n')
    : empty('Aucun compte suspendu.');
  return `<!doctype html>
<html lang="fr"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="robots" content="noindex"><title>Modération · Warugal</title>
<style>
  body { font: 16px/1.5 system-ui, sans-serif; margin: 0; background: #f1f4fc; color: #1b2160; }
  header { background: #1b2160; color: #fff; padding: 16px 24px; }
  main { max-width: 920px; margin: auto; padding: 8px 16px 48px; }
  h2 { margin-top: 32px; }
  article { background: #fff; border-radius: 8px; padding: 16px; margin: 12px 0; }
  h3 { margin: 0 0 8px; } small { color: #555c87; font-weight: 400; }
  .pair { display: flex; gap: 12px; flex-wrap: wrap; }
  figure { margin: 0; flex: 1 1 280px; } img { width: 100%; border-radius: 6px; background: #eee; }
  figcaption { color: #555c87; font-size: 14px; }
  .row { display: flex; gap: 8px; flex-wrap: wrap; margin-top: 12px; align-items: center; }
  .grow { flex: 1 1 320px; margin-top: 0; }
  input[name=note] { flex: 1 1 220px; padding: 8px; border: 1px solid #7c84ad; border-radius: 6px; }
  button { padding: 8px 16px; border: 0; border-radius: 6px; background: #1b2160; color: #fff; cursor: pointer; }
  button.ok { background: #1d7a46; } button.no { background: #c22f5c; }
  blockquote { margin: 8px 0; padding: 8px 12px; background: #f1f4fc; border-radius: 6px; white-space: pre-wrap; }
  .empty { color: #555c87; } code { font-size: 12px; color: #555c87; }
</style></head>
<body><header><strong>Warugal</strong> · modération</header><main>
<h2>Vérifications d’identité (${checks.length})</h2>
<p><small>Les deux images sont effacées dès la décision prise.</small></p>
${identity}
<h2>Signalements (${reports.length})</h2>
${reported}
<h2>Messages à l’équipe (${messages.length})</h2>
${support}
<h2>Comptes suspendus (${suspended.length})</h2>
${blocked}
</main></body></html>`;
}
