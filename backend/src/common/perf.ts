import { CallHandler, ExecutionContext, Injectable, Logger, NestInterceptor, ServiceUnavailableException } from '@nestjs/common';
import { Observable, TimeoutError, catchError, of, tap, throwError, timeout } from 'rxjs';
import { clearAuthCache } from '../gym/gym-auth';

/** No request may run longer than this. Normal requests finish in well under a second. */
export const REQUEST_TIMEOUT_MS = 20_000;
const SLOW_MS = 1_500;
const CACHE_TTL_MS = 30_000;
const CACHE_MAX = 2_000;

type Stat = { count: number; total: number; max: number; slow: number; errors: number; samples: number[] };
const stats = new Map<string, Stat>();
const cache = new Map<string, { until: number; body: unknown }>();
let cacheHits = 0;
let cacheMisses = 0;
const startedAt = Date.now();

function record(route: string, ms: number, failed: boolean) {
  let s = stats.get(route);
  if (!s) stats.set(route, (s = { count: 0, total: 0, max: 0, slow: 0, errors: 0, samples: [] }));
  s.count++;
  s.total += ms;
  s.max = Math.max(s.max, ms);
  if (ms >= SLOW_MS) s.slow++;
  if (failed) s.errors++;
  s.samples.push(ms);
  if (s.samples.length > 200) s.samples.shift();
}
const pct = (xs: number[], p: number) => {
  const sorted = [...xs].sort((a, b) => a - b);
  return sorted.length ? Math.round(sorted[Math.min(sorted.length - 1, Math.floor((p / 100) * sorted.length))]) : 0;
};

/** Per-route timings since the server started, slowest first. */
export function perfReport() {
  const routes = [...stats.entries()]
    .map(([route, s]) => ({ route, count: s.count, avgMs: Math.round(s.total / s.count), p50Ms: pct(s.samples, 50), p95Ms: pct(s.samples, 95), maxMs: Math.round(s.max), slow: s.slow, errors: s.errors }))
    .sort((a, b) => b.p95Ms - a.p95Ms);
  return { upSeconds: Math.round((Date.now() - startedAt) / 1000), slowThresholdMs: SLOW_MS, timeoutMs: REQUEST_TIMEOUT_MS, cache: { hits: cacheHits, misses: cacheMisses, entries: cache.size }, routes };
}

/**
 * Three jobs on every request:
 *  - time it, log the slow ones, and send the time back in a Server-Timing header;
 *  - stop anything that runs past the limit, so no request hangs;
 *  - answer repeated reads from memory for a short while. Any change (a non-GET request) clears the
 *    memory, so on one server a read never shows data older than the last change. With several servers
 *    a read could be up to CACHE_TTL_MS behind a change made on another one.
 */
@Injectable()
export class PerfInterceptor implements NestInterceptor {
  private readonly log = new Logger('Perf');

  intercept(context: ExecutionContext, next: CallHandler): Observable<unknown> {
    if (context.getType() !== 'http') return next.handle();
    const http = context.switchToHttp();
    const req = http.getRequest<{ method: string; url: string; originalUrl?: string; headers: Record<string, string | undefined> }>();
    const res = http.getResponse<{ setHeader?: (k: string, v: string) => void; statusCode?: number }>();
    const route = `${req.method} ${(req.originalUrl ?? req.url).split('?')[0].replace(/[0-9a-f]{8}-[0-9a-f-]{27}/gi, ':id').replace(/\/\d{4}-\d{2}-\d{2}/g, '/:date')}`;
    const start = performance.now();
    const isRead = req.method === 'GET';
    const cacheable = isRead && !route.includes('/platform/perf') && !route.includes('/health');
    const key = cacheable ? `${req.headers.authorization ?? ''}|${req.originalUrl ?? req.url}` : '';
    const done = (failed: boolean, from: string) => {
      const ms = performance.now() - start;
      record(route, ms, failed);
      if (ms >= SLOW_MS) this.log.warn(`slow ${route} ${Math.round(ms)}ms`);
      return `app;dur=${ms.toFixed(1)};desc="${from}"`;
    };

    if (!isRead) {
      // A change is coming: nothing remembered can be trusted after it.
      cache.clear();
      clearAuthCache();
    } else if (cacheable) {
      const hit = cache.get(key);
      if (hit && hit.until > Date.now()) {
        cacheHits++;
        res.setHeader?.('Server-Timing', done(false, 'cache'));
        return of(hit.body);
      }
      cacheMisses++;
    }

    return next.handle().pipe(
      timeout(REQUEST_TIMEOUT_MS),
      tap((body) => {
        if (cacheable && body !== undefined && typeof body === 'object') {
          if (cache.size >= CACHE_MAX) cache.clear();
          cache.set(key, { until: Date.now() + CACHE_TTL_MS, body });
        }
        if (!isRead) {
          cache.clear();
          clearAuthCache();
        }
        try {
          res.setHeader?.('Server-Timing', done(false, 'db'));
        } catch {
          done(false, 'db');
        }
      }),
      catchError((error: unknown) => {
        done(true, 'error');
        if (!isRead) {
          cache.clear();
          clearAuthCache();
        }
        if (error instanceof TimeoutError) {
          this.log.error(`timeout ${route} after ${REQUEST_TIMEOUT_MS}ms`);
          return throwError(() => new ServiceUnavailableException('This is taking too long. Please try again.'));
        }
        return throwError(() => error);
      }),
    );
  }
}
