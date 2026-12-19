import 'reflect-metadata';
import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import { after, before, beforeEach, test } from 'node:test';
import { NestFactory } from '@nestjs/core';
import type { NestExpressApplication } from '@nestjs/platform-express';
import pg from 'pg';
import sharp from 'sharp';
import { prepareLocal } from '../dev/migrate.js';
import { AppModule } from '../src/app.module.js';
import { readConfig } from '../src/config.js';
import { configure } from '../src/configure.js';
import type { PushMessage } from '../src/push/fcm.js';

/** Notifications envoyées pendant le test ; « gone… » imite une application désinstallée. */
const pushes: { token: string; message: PushMessage }[] = [];
const fakePush = {
  async send(token: string, message: PushMessage) {
    if (token.startsWith('gone')) return 'unregistered' as const;
    pushes.push({ token, message });
    return 'sent' as const;
  },
};

const admin = process.env.TEST_DATABASE_URL ?? 'postgres://postgres@127.0.0.1:5432/postgres';
const name = `warugal_test_${process.pid}`;
const databaseUrl = Object.assign(new URL(admin), { pathname: `/${name}` }).toString();

const adminPassword = 'un-mot-de-passe-de-moderation';
let app: NestExpressApplication;
let base: string;
let db: pg.Pool;

async function runAdmin(sql: string) {
  const client = new pg.Client({ connectionString: admin });
  await client.connect();
  await client.query(sql);
  await client.end();
}

before(async () => {
  await runAdmin(`create database ${name}`);
  await prepareLocal(databaseUrl, false);
  db = new pg.Pool({ connectionString: databaseUrl });
  const config = readConfig({
    DATABASE_URL: databaseUrl, AUTH_MODE: 'local', SMS_COUNTRIES: 'SN,FR', TRUST_PROXY: '1',
    ADMIN_PASSWORD: adminPassword,
  });
  app = configure(await NestFactory.create(AppModule.with(config, fakePush), { logger: false }), config);
  await app.listen(0, '127.0.0.1');
  base = `${await app.getUrl()}/v1`;
});

after(async () => {
  await app?.close();
  await db?.end();
  await runAdmin(`drop database if exists ${name} with (force)`);
});

beforeEach(async () => {
  pushes.length = 0;
  await db.query('truncate auth.users cascade; truncate app.reports, app.support_messages');
});

interface Answer { status: number; body: any }
let requests = 0;

async function call(method: string, path: string, body?: unknown, token?: string): Promise<Answer> {
  const response = await fetch(base + path, {
    method,
    headers: {
      ...(body === undefined ? {} : { 'content-type': 'application/json' }),
      ...(token ? { authorization: `Bearer ${token}` } : {}),
      // Une adresse par appel : la limite de débit a son propre test.
      'x-forwarded-for': `10.0.${(requests >> 8) & 255}.${requests++ & 255}`,
    },
    body: body === undefined ? undefined : JSON.stringify(body),
  });
  const text = await response.text();
  return { status: response.status, body: text ? JSON.parse(text) : undefined };
}

class Member {
  private constructor(readonly id: string, readonly token: string) {}

  private static next = 1_000_000;

  static async join(firstName: string, gender: 'woman' | 'man', extra: object = {}, verified = true) {
    const phone = `+22177${Member.next++}`;
    const { body } = await call('POST', '/auth/verify', { phone, code: '123456' });
    const token = body.accessToken as string;
    const me = await call('PUT', '/me', {
      firstName, gender, age: 30, maritalStatus: 'never', marriageDelay: 'within_year', language: 'fr', ...extra,
    }, token);
    assert.equal(me.status, 200, JSON.stringify(me.body));
    if (verified) await db.query('update app.members set identity_verified_at = now() where id = $1', [me.body.id]);
    return new Member(me.body.id, token);
  }

  call(method: string, path: string, body?: unknown) {
    return call(method, path, body, this.token);
  }

  async today() {
    const { status, body } = await this.call('GET', '/proposals/today');
    assert.equal(status, 200);
    return body.items as any[];
  }

  /** Envoi multipart : un fichier et des champs texte. */
  async upload(method: string, path: string, field: string, bytes: Buffer, type: string, fields: object = {}) {
    const form = new FormData();
    for (const [key, value] of Object.entries(fields)) form.append(key, String(value));
    form.append(field, new Blob([new Uint8Array(bytes)], { type }), 'fichier');
    const response = await fetch(base + path, {
      method, body: form,
      headers: { authorization: `Bearer ${this.token}`, 'x-forwarded-for': `10.1.0.${requests++ & 255}` },
    });
    const text = await response.text();
    return { status: response.status, body: text ? JSON.parse(text) : undefined } as Answer;
  }

  /** Lit un fichier ; renvoie le statut et les octets. */
  async media(id: string, variant?: 'preview') {
    const response = await fetch(`${base}/media/${id}${variant ? '?variant=preview' : ''}`, {
      headers: { authorization: `Bearer ${this.token}`, 'x-forwarded-for': `10.2.0.${requests++ & 255}` },
    });
    return { status: response.status, type: response.headers.get('content-type'),
      cache: response.headers.get('cache-control'), bytes: Buffer.from(await response.arrayBuffer()) };
  }

  async exchange() {
    return (await this.call('GET', '/exchanges')).body[0];
  }
}

async function match(woman: Member, man: Member): Promise<string> {
  await Promise.all([woman.today(), man.today()]);
  assert.equal((await woman.call('POST', `/proposals/${man.id}/interest`)).body.status, 'sent');
  const { body } = await man.call('POST', `/proposals/${woman.id}/interest`);
  assert.equal(body.status, 'matched');
  return body.exchangeId;
}

test('le numéro est validé avant tout envoi de SMS', async () => {
  const send = (phone: unknown) => call('POST', '/auth/code', { phone });
  assert.equal((await send('+221771234567')).status, 204);
  assert.equal((await send('+33612345678')).status, 204);
  assert.equal((await send('771234567')).body.code, 'invalid_request');
  assert.equal((await send(221771234567)).body.code, 'invalid_request');
  assert.equal((await send('+221338210000')).body.code, 'invalid_phone', 'fixe');
  assert.equal((await send('+22177123456')).body.code, 'invalid_phone', 'trop court');
  assert.equal((await send('+12015550123')).body.code, 'country_not_supported');
});

test('connexion : code faux refusé, jeton exigé, renouvellement', async () => {
  const phone = '+221771234567';
  assert.equal((await call('POST', '/auth/verify', { phone, code: '000000' })).body.code, 'invalid_code');
  assert.equal((await call('POST', '/auth/verify', { phone, code: '1234' })).status, 400);
  const { body } = await call('POST', '/auth/verify', { phone, code: '123456' });
  assert.equal(body.hasProfile, false);
  assert.equal((await call('GET', '/me')).status, 401);
  assert.equal((await call('GET', '/me', undefined, 'faux')).status, 401);
  assert.equal((await call('GET', '/me', undefined, body.refreshToken)).status, 401);
  assert.equal((await call('GET', '/me', undefined, body.accessToken)).body.code, 'profile_required');
  const renewed = await call('POST', '/auth/refresh', { refreshToken: body.refreshToken });
  assert.equal(renewed.status, 200);
  assert.equal((await call('POST', '/auth/refresh', { refreshToken: body.accessToken })).status, 401);
});

test('le profil refuse les mineurs et les champs inconnus', async () => {
  const { body } = await call('POST', '/auth/verify', { phone: '+221771234568', code: '123456' });
  const profile = {
    firstName: ' Awa ', gender: 'woman', age: 28, maritalStatus: 'never', marriageDelay: 'asap', language: 'fr',
  };
  const save = (change: object) => call('PUT', '/me', { ...profile, ...change }, body.accessToken);
  assert.equal((await save({ age: 17 })).status, 400);
  assert.equal((await save({ firstName: '   ' })).status, 400);
  assert.equal((await save({ identityVerified: true })).status, 400);
  const saved = await save({});
  assert.equal(saved.body.firstName, 'Awa');
  assert.equal(saved.body.age, 28);
  assert.equal(saved.body.identityVerified, false);
  assert.equal(saved.body.settings.blurPhoto, false, 'photo visible par défaut');
  assert.equal((await save({ gender: 'man' })).body.gender, 'woman', 'le genre ne change plus');
});

test('trois profils par jour, du bon genre, et les mêmes toute la journée', async () => {
  const awa = await Member.join('Awa', 'woman');
  for (const name of ['Ali', 'Badou', 'Cheikh', 'Demba']) await Member.join(name, 'man');
  await Member.join('Khady', 'woman');
  await Member.join('Nouveau', 'man', {}, false);
  const paused = await Member.join('Pause', 'man');
  await paused.call('PATCH', '/me/settings', { pause: true });

  const [first, second] = await Promise.all([awa.today(), awa.today()]);
  assert.equal(first.length, 3);
  assert.deepEqual(first, second, 'deux appels simultanés donnent la même liste');
  for (const item of first) {
    assert.equal(item.profile.gender, 'man');
    assert.ok(!['Nouveau', 'Pause'].includes(item.profile.firstName));
    assert.ok(!('phone' in item.profile) && !('settings' in item.profile));
  }
  assert.equal((await awa.call('POST', `/proposals/${first[0].profile.id}/pass`)).status, 204);
  const later = await awa.today();
  assert.equal(later.length, 3, 'passer ne donne pas un quatrième profil');
  assert.equal(later[0].decision, 'pass');

  await db.query("update app.daily_proposals set day = day - 1");
  const tomorrow = (await awa.today()).map((i) => i.profile.id);
  assert.equal(tomorrow.length, 3);
  assert.ok(!tomorrow.includes(first[0].profile.id), 'une personne passée ne revient pas');
});

test('polygamie : un homme marié n’est pas proposé à qui la refuse', async () => {
  await Member.join('Marié', 'man', { maritalStatus: 'married' });
  const no = await Member.join('Non', 'woman', { openToPolygamy: false });
  const yes = await Member.join('Oui', 'woman', { openToPolygamy: true });
  assert.equal((await no.today()).length, 0);
  assert.equal((await yes.today()).length, 1);
});

test('un intérêt réciproque ouvre l’échange, une seule fois', async () => {
  const awa = await Member.join('Awa', 'woman');
  const ali = await Member.join('Ali', 'man');
  await Promise.all([awa.today(), ali.today()]);
  const answers = await Promise.all([
    awa.call('POST', `/proposals/${ali.id}/interest`),
    ali.call('POST', `/proposals/${awa.id}/interest`),
  ]);
  assert.deepEqual(answers.map((a) => a.body.status).sort(), ['matched', 'sent']);
  assert.equal((await awa.call('GET', '/exchanges')).body.length, 1);
  assert.equal((await awa.call('POST', `/proposals/${ali.id}/interest`)).body.status, 'matched');
  assert.equal((await awa.call('DELETE', `/proposals/${ali.id}/decision`)).body.code, 'already_matched');
});

test('intérêt : annulable, réservé aux profils proposés et vérifiés', async () => {
  const awa = await Member.join('Awa', 'woman');
  const ali = await Member.join('Ali', 'man');
  assert.equal((await awa.call('POST', `/proposals/${ali.id}/interest`)).status, 404);
  await Promise.all([awa.today(), ali.today()]);
  await awa.call('POST', `/proposals/${ali.id}/interest`);
  assert.equal((await awa.call('DELETE', `/proposals/${ali.id}/decision`)).status, 204);
  assert.equal((await ali.call('POST', `/proposals/${awa.id}/interest`)).body.status, 'sent');

  const late = await Member.join('Moussa', 'man', {}, false);
  await late.today();
  assert.equal((await late.call('POST', `/proposals/${awa.id}/interest`)).body.code, 'identity_required');
});

test('jamais plus de deux échanges à la fois', async () => {
  const awa = await Member.join('Awa', 'woman');
  const men = [];
  for (const name of ['Ali', 'Badou', 'Cheikh']) men.push(await Member.join(name, 'man'));
  await awa.today();
  for (const man of men) {
    await man.today();
    await man.call('POST', `/proposals/${awa.id}/interest`);
  }
  const answers = await Promise.all(men.map((m) => awa.call('POST', `/proposals/${m.id}/interest`)));
  assert.deepEqual(answers.map((a) => a.body.status ?? a.body.code).sort(), ['matched', 'matched', 'too_many_exchanges']);
});

test('messages : ordre, non lus, renvoi sans doublon, confidentialité', async () => {
  const awa = await Member.join('Awa', 'woman');
  const ali = await Member.join('Ali', 'man');
  const id = await match(awa, ali);
  const clientId = randomUUID();
  const send = () => awa.call('POST', `/exchanges/${id}/messages`, { clientId, text: ' Assalamu alaykum ' });
  const [one, two] = await Promise.all([send(), send()]);
  assert.equal(one.body.id, two.body.id);
  assert.equal(one.body.text, 'Assalamu alaykum');
  assert.equal((await awa.call('POST', `/exchanges/${id}/messages`, { clientId: randomUUID(), text: '  ' })).status, 400);

  let seen = await ali.exchange();
  assert.equal(seen.unread, true);
  assert.equal(seen.messages.length, 1);
  assert.equal(seen.messages[0].fromMe, false);
  await ali.call('PUT', `/exchanges/${id}/read`, { lastMessageId: 999_999_999 });
  assert.equal((await ali.exchange()).unread, false);
  await awa.call('POST', `/exchanges/${id}/messages`, { clientId: randomUUID(), text: 'Ça va ?' });
  assert.equal((await ali.exchange()).unread, true);
  const fresh = await ali.call('GET', `/exchanges/${id}/messages?after=${one.body.id}`);
  assert.deepEqual(fresh.body.map((m: any) => m.text), ['Ça va ?']);

  const intruder = await Member.join('Curieux', 'man');
  assert.equal((await intruder.call('GET', `/exchanges/${id}/messages`)).status, 404);
  assert.equal((await intruder.call('POST', `/exchanges/${id}/close`, {})).status, 404);
});

test('la photo floutée ne se montre qu’avec l’accord de son propriétaire', async () => {
  const awa = await Member.join('Awa', 'woman', { blurPhoto: true });
  const ali = await Member.join('Ali', 'man');
  const id = await match(awa, ali);
  const before = await ali.exchange();
  assert.equal(before.partner.photoBlurred, true);
  assert.equal(before.partner.photoShown, false);
  assert.equal((await awa.exchange()).partner.photoShown, true, 'visible par défaut');

  assert.equal((await ali.call('POST', `/exchanges/${id}/photo-request`)).body.photoRequested, true);
  assert.equal((await ali.exchange()).partner.photoShown, false);
  assert.equal((await awa.exchange()).partnerAsksPhoto, true);
  await awa.call('PUT', `/exchanges/${id}/my-photo`, { shown: false });
  const refused = await ali.call('POST', `/exchanges/${id}/photo-request`);
  assert.equal(refused.body.partner.photoShown, false);
  assert.equal(refused.body.photoRequested, true, 'le refus n’est pas annoncé');
  assert.equal((await awa.exchange()).partnerAsksPhoto, false, 'on n’insiste pas');
  await awa.call('PUT', `/exchanges/${id}/my-photo`, { shown: true });
  assert.equal((await ali.exchange()).partner.photoShown, true);
});

test('le parcours avance quand les deux acceptent, dans l’ordre', async () => {
  const awa = await Member.join('Awa', 'woman');
  const ali = await Member.join('Ali', 'man');
  const id = await match(awa, ali);
  const agree = (m: Member, stage: string) => m.call('POST', `/exchanges/${id}/agreements`, { stage });
  assert.equal((await agree(awa, 'families')).status, 400, 'la rencontre des familles n’existe plus');
  const mine = await agree(awa, 'engaged');
  assert.equal(mine.body.stage, 'exchange');
  assert.equal(mine.body.iAgreed, true);
  assert.equal((await ali.exchange()).partnerAgreed, true);
  assert.equal((await agree(ali, 'engaged')).body.stage, 'engaged');
  assert.equal((await awa.call('POST', `/exchanges/${id}/extension`)).body.code, 'invalid_transition');
});

test('prolonger une fois, clore avec un mot pour l’autre', async () => {
  const awa = await Member.join('Awa', 'woman');
  const ali = await Member.join('Ali', 'man');
  const id = await match(awa, ali);
  assert.equal((await awa.call('POST', `/exchanges/${id}/extension`)).body.daysLeft, 45);
  assert.equal((await ali.call('POST', `/exchanges/${id}/extension`)).body.code, 'already_extended');
  assert.equal((await awa.call('POST', `/exchanges/${id}/close`, { farewell: 'Merci pour tout.' })).status, 204);
  assert.equal(await awa.exchange(), undefined);
  const left = await ali.exchange();
  assert.equal(left.closed, true);
  assert.equal(left.messages.at(-1).text, 'Merci pour tout.');
  const late = await ali.call('POST', `/exchanges/${id}/messages`, { clientId: randomUUID(), text: 'Attends' });
  assert.equal(late.body.code, 'exchange_closed');
});

test('signaler ferme l’échange et sépare les deux membres', async () => {
  const awa = await Member.join('Awa', 'woman');
  const ali = await Member.join('Ali', 'man');
  await match(awa, ali);
  assert.equal((await awa.call('POST', '/reports', { memberId: ali.id, reason: 'money' })).status, 204);
  assert.equal(await awa.exchange(), undefined);
  await db.query('delete from app.daily_proposals');
  assert.equal((await awa.today()).length, 0);
  assert.equal((await ali.today()).length, 0);
  const stranger = await Member.join('Inconnu', 'man');
  assert.equal((await awa.call('POST', '/reports', { memberId: stranger.id, reason: 'fake' })).status, 404);
});

test('supprimer son compte efface ses données', async () => {
  const awa = await Member.join('Awa', 'woman');
  const ali = await Member.join('Ali', 'man');
  const id = await match(awa, ali);
  await awa.call('POST', `/exchanges/${id}/messages`, { clientId: randomUUID(), text: 'Salam' });
  assert.equal((await awa.call('DELETE', '/me')).status, 204);
  assert.equal(await ali.exchange(), undefined);
  const { rows } = await db.query('select count(*)::int as n from app.messages');
  assert.equal(rows[0].n, 0);
});

test('une erreur ne révèle rien de l’intérieur', async () => {
  const bad = await fetch(`${base}/auth/code`, { method: 'POST', headers: { 'content-type': 'application/json' }, body: '{' });
  assert.equal(bad.status, 400);
  assert.deepEqual(await bad.json(), { code: 'invalid_request' });
  const missing = await call('GET', '/inconnu');
  assert.deepEqual(missing.body, { code: 'not_found' });
});

test('les codes SMS sont limités par adresse', async () => {
  const statuses = [];
  for (let i = 0; i < 6; i++) {
    const response = await fetch(`${base}/auth/code`, {
      method: 'POST',
      headers: { 'content-type': 'application/json', 'x-forwarded-for': '192.0.2.1' },
      body: JSON.stringify({ phone: '+221771234567' }),
    });
    statuses.push(response.status);
  }
  assert.deepEqual(statuses, [204, 204, 204, 204, 204, 429]);
});

test('aucune table n’est lisible sans passer par l’API', async () => {
  const { rows } = await db.query(
    `select relname from pg_class c join pg_namespace n on n.oid = relnamespace
     where nspname = 'app' and relkind = 'r' and not relrowsecurity`,
  );
  assert.deepEqual(rows, []);
});

/** Photo de téléphone : JPEG 1600 × 1200 avec une position GPS dans l'EXIF. */
const phonePhoto = () =>
  sharp({ create: { width: 1600, height: 1200, channels: 3, background: { r: 200, g: 120, b: 40 } } })
    .jpeg()
    .withExif({ IFD3: { GPSLatitudeRef: 'N', GPSLatitude: '14/1 41/1 0/1' } })
    .toBuffer();

/** En-tête minimal d'un fichier .m4a. */
const voiceNote = (size = 4000) =>
  Buffer.concat([Buffer.from([0, 0, 0, 0x18]), Buffer.from('ftypM4A '), Buffer.alloc(size, 7)]);

test('photo : réduite, sans métadonnées, visible des seules personnes liées', async () => {
  const awa = await Member.join('Awa', 'woman');
  const ali = await Member.join('Ali', 'man');
  const stranger = await Member.join('Inconnu', 'man');
  assert.equal((await awa.upload('PUT', '/me/photo', 'photo', Buffer.from('pas une image'), 'image/jpeg')).body.code,
    'invalid_media');
  const { status, body } = await awa.upload('PUT', '/me/photo', 'photo', await phonePhoto(), 'image/jpeg');
  assert.equal(status, 200, JSON.stringify(body));
  const photoId = body.photoId as string;
  assert.equal((await awa.call('GET', '/me')).body.photoId, photoId);

  const own = await awa.media(photoId);
  assert.equal(own.status, 200);
  assert.equal(own.type, 'image/webp');
  assert.match(own.cache!, /immutable/);
  const meta = await sharp(own.bytes).metadata();
  assert.ok(meta.width! <= 720 && meta.height! <= 960, `${meta.width}×${meta.height}`);
  assert.equal(meta.exif, undefined, 'la position GPS est retirée');

  assert.equal((await stranger.media(photoId)).status, 404, 'personne sans lien');
  assert.equal((await stranger.media(photoId, 'preview')).status, 404);
  await Promise.all([awa.today(), ali.today()]);
  assert.equal((await ali.media(photoId)).status, 200, 'profil proposé : photo nette par défaut');
  const proposed = (await ali.today()).find((item) => item.profile.id === awa.id);
  assert.equal(proposed.profile.photoId, photoId);

  // Une nouvelle photo remplace l'ancienne, qui n'est plus lisible.
  const second = (await awa.upload('PUT', '/me/photo', 'photo', await phonePhoto(), 'image/jpeg')).body.photoId;
  assert.notEqual(second, photoId);
  assert.equal((await ali.media(photoId)).status, 404);
  assert.equal((await awa.call('DELETE', '/me/photo')).status, 204);
  assert.equal((await awa.call('GET', '/me')).body.photoId, null);
  assert.equal((await db.query('select count(*)::int as n from app.media')).rows[0].n, 0);
});

test('photo floutée : seule la version floue part, jusqu’à l’accord', async () => {
  const awa = await Member.join('Awa', 'woman', { blurPhoto: true });
  const ali = await Member.join('Ali', 'man');
  const photoId = (await awa.upload('PUT', '/me/photo', 'photo', await phonePhoto(), 'image/jpeg')).body.photoId;
  const exchangeId = await match(awa, ali);
  assert.equal((await ali.media(photoId)).status, 403, 'version nette refusée');
  const preview = await ali.media(photoId, 'preview');
  assert.equal(preview.status, 200);
  const small = await sharp(preview.bytes).metadata();
  assert.ok(small.width! <= 64, 'la version floue est minuscule');
  await awa.call('PUT', `/exchanges/${exchangeId}/my-photo`, { shown: true });
  assert.equal((await ali.media(photoId)).status, 200);
  await awa.call('PUT', `/exchanges/${exchangeId}/my-photo`, { shown: false });
  assert.equal((await ali.media(photoId)).status, 403, 'l’accord se retire');
});

test('vocal : enregistré avec son message, lisible des deux seuls membres', async () => {
  const awa = await Member.join('Awa', 'woman');
  const ali = await Member.join('Ali', 'man');
  const other = await Member.join('Autre', 'man');
  const id = await match(awa, ali);
  const clientId = randomUUID();
  const send = () =>
    awa.upload('POST', `/exchanges/${id}/voice`, 'audio', voiceNote(), 'audio/mp4', { clientId, seconds: 7 });
  assert.equal((await awa.upload('POST', `/exchanges/${id}/voice`, 'audio', Buffer.from('ID3 pas un m4a'),
    'audio/mpeg', { clientId, seconds: 7 })).body.code, 'invalid_media');
  assert.equal((await awa.upload('POST', `/exchanges/${id}/voice`, 'audio', voiceNote(), 'audio/mp4',
    { clientId, seconds: 500 })).status, 400);
  const [first, retry] = await Promise.all([send(), send()]);
  assert.equal(first.status, 201, JSON.stringify(first.body));
  assert.deepEqual(first.body, retry.body, 'un nouvel essai ne crée pas de doublon');
  assert.equal(first.body.text, null);
  assert.equal(first.body.voice.seconds, 7);
  assert.equal((await db.query('select count(*)::int as n from app.media')).rows[0].n, 1);

  const seen = (await ali.exchange()).messages.at(-1);
  assert.equal(seen.fromMe, false);
  assert.deepEqual(seen.voice, first.body.voice);
  const heard = await ali.media(seen.voice.id);
  assert.equal(heard.status, 200);
  assert.equal(heard.type, 'audio/mp4');
  assert.ok(heard.bytes.equals(voiceNote()));
  assert.equal((await other.media(seen.voice.id)).status, 404);
  assert.equal((await ali.upload('POST', `/exchanges/${id}/voice`, 'audio', voiceNote(2_000_000), 'audio/mp4',
    { clientId: randomUUID(), seconds: 9 })).body.code, 'too_large');
});

test('notifications : discrètes par défaut, jamais le contenu, jetons périmés oubliés', async () => {
  const awa = await Member.join('Awa', 'woman');
  const ali = await Member.join('Ali', 'man');
  const token = (name: string) => `${name}-${'x'.repeat(30)}`;
  assert.equal((await awa.call('PUT', '/me/devices', { token: token('awa'), platform: 'android' })).status, 204);
  assert.equal((await ali.call('PUT', '/me/devices', { token: token('ali'), platform: 'android' })).status, 204);
  assert.equal((await ali.call('PUT', '/me/devices', { token: 'court', platform: 'android' })).status, 400);
  await ali.call('PATCH', '/me/settings', { discreetAlerts: false, language: 'en' });

  await Promise.all([awa.today(), ali.today()]);
  await awa.call('POST', `/proposals/${ali.id}/interest`);
  assert.deepEqual(pushes.map((p) => [p.token, p.message.body]), [
    [token('ali'), 'Someone is interested in your profile.'],
  ]);
  pushes.length = 0;
  const { body } = await ali.call('POST', `/proposals/${awa.id}/interest`);
  assert.deepEqual(pushes.map((p) => [p.token, p.message.body, p.message.data]), [
    [token('awa'), 'Vous avez du nouveau sur Warugal.', { type: 'match', exchangeId: body.exchangeId }],
  ]);
  pushes.length = 0;
  await awa.call('POST', `/exchanges/${body.exchangeId}/messages`, { clientId: randomUUID(), text: 'Secret' });
  assert.deepEqual(pushes.map((p) => p.message.body), ['Awa sent you a message.']);
  assert.ok(!JSON.stringify(pushes).includes('Secret'), 'le texte du message ne part pas');

  // Le téléphone a désinstallé l'application : son jeton est effacé.
  await awa.call('PUT', '/me/devices', { token: token('gone'), platform: 'android' });
  await ali.call('POST', `/exchanges/${body.exchangeId}/messages`, { clientId: randomUUID(), text: 'Salut' });
  const left = (await db.query('select token from app.devices order by token')).rows.map((r) => r.token);
  assert.deepEqual(left, [token('ali'), token('awa')]);
  assert.equal((await ali.call('DELETE', `/me/devices/${token('ali')}`)).status, 204);
  assert.equal((await db.query('select count(*)::int as n from app.devices')).rows[0].n, 1);
});

test('intérêts : chacun voit ceux qu’il a reçus et envoyés, et peut y répondre', async () => {
  const ali = await Member.join('Ali', 'man');
  const awa = await Member.join('Awa', 'woman');
  const khady = await Member.join('Khady', 'woman');
  await Promise.all([ali.today(), awa.today(), khady.today()]);
  await awa.call('POST', `/proposals/${ali.id}/interest`);
  await khady.call('POST', `/proposals/${ali.id}/interest`);

  const lists = async (m: Member) => (await m.call('GET', '/interests')).body;
  const forAli = await lists(ali);
  assert.deepEqual(forAli.received.map((i: any) => [i.profile.firstName, i.status]).sort(),
    [['Awa', 'pending'], ['Khady', 'pending']]);
  assert.deepEqual(forAli.sent, []);
  assert.deepEqual((await lists(awa)).sent.map((i: any) => [i.profile.id, i.status]), [[ali.id, 'pending']]);

  // Ali décline Awa : elle le voit « sans suite », sans savoir pourquoi.
  assert.equal((await ali.call('POST', `/interests/${awa.id}/decline`)).status, 204);
  assert.equal((await ali.call('POST', `/interests/${awa.id}/decline`)).status, 404);
  assert.deepEqual((await lists(ali)).received.map((i: any) => i.profile.id), [khady.id]);
  assert.equal((await lists(awa)).sent[0].status, 'closed');
  assert.equal((await ali.call('POST', `/interests/${awa.id}/accept`)).status, 404, 'déjà décliné');

  // Ali répond oui à Khady depuis la liste : l'échange s'ouvre.
  const yes = await ali.call('POST', `/interests/${khady.id}/accept`);
  assert.equal(yes.body.status, 'matched');
  assert.ok(yes.body.exchangeId);
  assert.deepEqual((await lists(ali)).received, []);
  assert.deepEqual((await lists(khady)).sent, []);
  assert.equal((await khady.exchange()).partner.id, ali.id);

  // Awa retire son intérêt « sans suite ».
  assert.equal((await awa.call('DELETE', `/interests/${ali.id}`)).status, 204);
  assert.deepEqual((await lists(awa)).sent, []);
});

/** La page de modération, avec ou sans mot de passe. */
async function moderation(path = '', init: RequestInit = {}, password = adminPassword) {
  const response = await fetch(`${base}/admin${path}`, {
    redirect: 'manual',
    ...init,
    headers: {
      ...(init.headers as Record<string, string>),
      'x-forwarded-for': `10.3.0.${requests++ & 255}`,
      ...(password ? { authorization: `Basic ${Buffer.from(`equipe:${password}`).toString('base64')}` } : {}),
    },
  });
  return { status: response.status, text: await response.text(), headers: response.headers };
}

/** Envoie un formulaire de la page, avec son jeton. */
async function moderate(path: string, fields: Record<string, string>) {
  const page = await moderation();
  const csrf = /name="csrf" value="([0-9a-f]+)"/.exec(page.text)?.[1] ?? '';
  return moderation(path, {
    method: 'POST',
    headers: { 'content-type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({ csrf, ...fields }).toString(),
  });
}

test('présentation vocale : écoutée par les profils liés seulement', async () => {
  const awa = await Member.join('Awa', 'woman');
  const ali = await Member.join('Ali', 'man');
  const stranger = await Member.join('Inconnu', 'man');
  assert.equal((await awa.upload('PUT', '/me/voice', 'audio', voiceNote(), 'audio/mp4', { seconds: 90 })).status, 400);
  const { status, body } = await awa.upload('PUT', '/me/voice', 'audio', voiceNote(), 'audio/mp4', { seconds: 24 });
  assert.equal(status, 200, JSON.stringify(body));
  assert.deepEqual((await awa.call('GET', '/me')).body.voice, { id: body.id, seconds: 24 });
  assert.equal((await awa.media(body.id)).status, 200);
  assert.equal((await stranger.media(body.id)).status, 404);
  await Promise.all([awa.today(), ali.today()]);
  const seen = (await ali.today()).find((item) => item.profile.id === awa.id);
  assert.deepEqual(seen.profile.voice, { id: body.id, seconds: 24 });
  assert.equal((await ali.media(body.id)).status, 200);
  assert.equal((await awa.call('DELETE', '/me/voice')).status, 204);
  assert.equal((await awa.call('GET', '/me')).body.voice, null);
  assert.equal((await ali.media(body.id)).status, 404);
});

test('identité : pièce et selfie vus par la modération seule, effacés après décision', async () => {
  const awa = await Member.join('Awa', 'woman', {}, false);
  assert.deepEqual((await awa.call('GET', '/me/identity')).body, { state: 'none', note: null });
  const send = async () => {
    const form = new FormData();
    form.append('document', new Blob([new Uint8Array(await phonePhoto())], { type: 'image/jpeg' }), 'piece.jpg');
    form.append('selfie', new Blob([new Uint8Array(await phonePhoto())], { type: 'image/jpeg' }), 'selfie.jpg');
    const response = await fetch(`${base}/me/identity`, {
      method: 'PUT', body: form,
      headers: { authorization: `Bearer ${awa.token}`, 'x-forwarded-for': `10.4.0.${requests++ & 255}` },
    });
    return { status: response.status, body: await response.json() };
  };
  const first = await send();
  assert.equal(first.status, 200, JSON.stringify(first.body));
  assert.equal(first.body.state, 'pending');
  const [{ document_id }] = (await db.query('select document_id from app.identity_checks')).rows;
  assert.equal((await awa.media(document_id)).status, 404, 'pas même pour son propriétaire');

  assert.equal((await moderation('', {}, '')).status, 401);
  assert.equal((await moderation('', {}, 'mauvais-mot-de-passe-long')).status, 401);
  const page = await moderation();
  assert.equal(page.status, 200);
  assert.match(page.text, /Awa, \d+ ans/);
  assert.match(page.headers.get('content-security-policy')!, /frame-ancestors 'none'/);
  assert.equal((await moderation(`/media/${document_id}`)).status, 200);
  const id = (await db.query('select id from app.identity_checks')).rows[0].id;
  const forged = await moderation(`/identity/${id}`, {
    method: 'POST', headers: { 'content-type': 'application/x-www-form-urlencoded' }, body: 'decision=approve',
  });
  assert.equal(forged.status, 403, 'formulaire sans jeton refusé');

  assert.equal((await moderate(`/identity/${id}`, { decision: 'reject', note: 'Pièce illisible' })).status, 303);
  assert.deepEqual((await awa.call('GET', '/me/identity')).body, { state: 'rejected', note: 'Pièce illisible' });
  assert.equal((await db.query("select count(*)::int as n from app.media where kind = 'identity'")).rows[0].n, 0);

  await send();
  const again = (await db.query("select id from app.identity_checks where state = 'pending'")).rows[0].id;
  await moderate(`/identity/${again}`, { decision: 'approve' });
  assert.equal((await awa.call('GET', '/me')).body.identityVerified, true);
  assert.equal((await awa.call('GET', '/me/identity')).body.state, 'approved');
  assert.equal((await send()).body.code, 'already_verified');
  assert.equal((await db.query("select count(*)::int as n from app.media where kind = 'identity'")).rows[0].n, 0);
});

test('signalement vocal et message à l’équipe arrivent à la modération', async () => {
  const awa = await Member.join('Awa', 'woman');
  const ali = await Member.join('Ali', 'man');
  await Promise.all([awa.today(), ali.today()]);
  const voice = await awa.upload('POST', '/reports/voice', 'audio', voiceNote(), 'audio/mp4', { memberId: ali.id, seconds: 12 });
  assert.equal(voice.status, 204, JSON.stringify(voice.body));
  const [report] = (await db.query('select id, voice_id, reason from app.reports')).rows;
  assert.equal(report.reason, 'other');
  assert.equal((await awa.media(report.voice_id)).status, 404, 'le vocal ne ressort pas par /media');

  assert.equal((await awa.call('POST', '/support', { message: '  ' })).status, 400);
  assert.equal((await awa.call('POST', '/support', { message: 'Je ne reçois pas le code SMS.' })).status, 204);
  const page = await moderation();
  assert.match(page.text, /Expliqué par la voix/);
  assert.match(page.text, new RegExp(`/v1/admin/media/${report.voice_id}`));
  assert.match(page.text, /Je ne reçois pas le code SMS\./);
  assert.equal((await moderate(`/reports/${report.id}/handled`, {})).status, 303);
  const [message] = (await db.query('select id from app.support_messages')).rows;
  await moderate(`/support/${message.id}/handled`, {});
  const after = await moderation();
  assert.match(after.text, /Aucun signalement à traiter/);
  assert.match(after.text, /Aucun message/);
});

test('profil : modifiable après l’inscription, sauf le genre', async () => {
  const awa = await Member.join('Awa', 'woman');
  const saved = await awa.call('PUT', '/me', {
    firstName: 'Awa', gender: 'man', age: 31, maritalStatus: 'divorced', marriageDelay: 'asap', language: 'fr',
    occupation: 'Infirmière à Thiès', quote: 'La confiance d’abord.', practice: 'five_prayers', children: 1,
    familyInformed: true,
  });
  assert.equal(saved.status, 200, JSON.stringify(saved.body));
  const me = (await awa.call('GET', '/me')).body;
  assert.equal(me.gender, 'woman', 'le genre ne change pas');
  assert.equal(me.age, 31);
  assert.equal(me.occupation, 'Infirmière à Thiès');
  assert.equal(me.quote, 'La confiance d’abord.');
  assert.equal(me.maritalStatus, 'divorced');
  assert.equal(me.children, 1);
  assert.deepEqual(me.seeking, { minAge: null, maxAge: null });
});

test('critères d’âge : respectés des deux côtés', async () => {
  const ali = await Member.join('Ali', 'man', { age: 34 });
  const young = await Member.join('Fatou', 'woman', { age: 24 });
  await Member.join('Awa', 'woman', { age: 30 });
  const older = await Member.join('Coumba', 'woman', { age: 40 });
  assert.equal((await ali.call('PUT', '/me/seeking', { minAge: 35, maxAge: 25 })).status, 400);
  assert.equal((await ali.call('PUT', '/me/seeking', { minAge: 25, maxAge: 38 })).status, 200);
  // Fatou ne veut pas d'un homme de plus de 30 ans.
  await young.call('PUT', '/me/seeking', { minAge: null, maxAge: 30 });
  const names = (await ali.today()).map((item) => item.profile.firstName);
  assert.deepEqual(names, ['Awa']);
  assert.ok(!(await older.today()).some((item) => item.profile.id === ali.id), 'Ali exclut Coumba, et réciproquement');
});

test('suspension : le compte ne peut plus rien faire, puis est réactivé', async () => {
  const ali = await Member.join('Ali', 'man');
  const awa = await Member.join('Awa', 'woman');
  const id = await match(awa, ali);
  await awa.call('POST', '/reports', { memberId: ali.id, reason: 'money' });
  const page = await moderation();
  assert.match(page.text, new RegExp(`/v1/admin/members/${ali.id}/suspend`));
  assert.equal((await moderate(`/members/${ali.id}/suspend`, { note: 'Demandes d’argent' })).status, 303);

  assert.equal((await ali.call('GET', '/proposals/today')).body.code, 'suspended');
  assert.equal((await ali.call('POST', `/exchanges/${id}/messages`, { clientId: randomUUID(), text: 'Allô' })).body.code,
    'suspended');
  const me = await ali.call('GET', '/me');
  assert.equal(me.status, 200, 'il voit encore son compte');
  assert.deepEqual(me.body.suspended, { note: 'Demandes d’argent' });
  assert.equal((await ali.call('POST', '/support', { message: 'Pourquoi ?' })).status, 204);
  const khady = await Member.join('Khady', 'woman');
  assert.ok(!(await khady.today()).some((item) => item.profile.id === ali.id), 'plus proposé');

  assert.match((await moderation()).text, /Comptes suspendus \(1\)/);
  await moderate(`/members/${ali.id}/reactivate`, {});
  assert.equal((await ali.call('GET', '/me')).body.suspended, null);
  assert.equal((await ali.call('GET', '/proposals/today')).status, 200);
});

test('changer de numéro : code au nouveau numéro, compte gardé', async () => {
  const awa = await Member.join('Awa', 'woman');
  const other = await Member.join('Ali', 'man');
  const otherPhone = (await db.query('select phone from auth.users where id = $1', [other.id])).rows[0].phone;
  assert.equal((await awa.call('POST', '/me/phone', { phone: `+${otherPhone}`.replace('++', '+') })).body.code,
    'phone_taken');
  assert.equal((await awa.call('POST', '/me/phone', { phone: '+221338210000' })).body.code, 'invalid_phone');
  assert.equal((await awa.call('POST', '/me/phone', { phone: '+221775550101' })).status, 204);
  assert.equal((await awa.call('POST', '/me/phone/verify', { phone: '+221775550101', code: '000000' })).body.code,
    'invalid_code');
  const tokens = await awa.call('POST', '/me/phone/verify', { phone: '+221775550101', code: '123456' });
  assert.equal(tokens.status, 200);
  assert.ok(tokens.body.accessToken);
  // Le nouveau numéro ouvre le même compte.
  const again = await call('POST', '/auth/verify', { phone: '+221775550101', code: '123456' });
  assert.equal(again.body.hasProfile, true);
  assert.equal((await call('GET', '/me', undefined, again.body.accessToken)).body.id, awa.id);
});
