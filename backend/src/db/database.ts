import { Inject, Injectable, Logger, type OnModuleDestroy } from '@nestjs/common';
import pg from 'pg';
import { CONFIG, type Config } from '../config.js';

export interface Queryable {
  many<T>(sql: string, params?: unknown[]): Promise<T[]>;
  one<T>(sql: string, params?: unknown[]): Promise<T | undefined>;
}

// Les identifiants de message tiennent dans un nombre JavaScript.
pg.types.setTypeParser(pg.types.builtins.INT8, Number);
// Une date sans heure reste un texte, sans décalage de fuseau.
pg.types.setTypeParser(pg.types.builtins.DATE, (value) => value);

const wrap = (client: pg.Pool | pg.PoolClient): Queryable => ({
  async many<T>(sql: string, params: unknown[] = []) {
    return (await client.query(sql, params)).rows as T[];
  },
  async one<T>(sql: string, params: unknown[] = []) {
    return (await client.query(sql, params)).rows[0] as T | undefined;
  },
});

@Injectable()
export class Database implements Queryable, OnModuleDestroy {
  private readonly logger = new Logger(Database.name);
  private readonly pool: pg.Pool;
  readonly many: Queryable['many'];
  readonly one: Queryable['one'];

  constructor(@Inject(CONFIG) config: Config) {
    this.pool = new pg.Pool({
      connectionString: config.databaseUrl,
      max: 10,
      connectionTimeoutMillis: 8_000,
      idleTimeoutMillis: 30_000,
      statement_timeout: 10_000,
      ...(config.databaseCa ? { ssl: { ca: config.databaseCa } } : {}),
    });
    this.pool.on('error', (error) => this.logger.error(error.message));
    const db = wrap(this.pool);
    this.many = db.many;
    this.one = db.one;
  }

  /** Exécute [work] en entier ou pas du tout. */
  async transaction<T>(work: (tx: Queryable) => Promise<T>): Promise<T> {
    const client = await this.pool.connect();
    try {
      await client.query('begin');
      const result = await work(wrap(client));
      await client.query('commit');
      return result;
    } catch (error) {
      await client.query('rollback').catch(() => undefined);
      throw error;
    } finally {
      client.release();
    }
  }

  async onModuleDestroy(): Promise<void> {
    await this.pool.end();
  }
}
