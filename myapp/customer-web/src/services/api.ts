import type {
  ContactPayload,
  CreatePublicOrderPayload,
  CreateReservationPayload,
  DiningArea,
  DiningTable,
  Product,
  ProductDetail,
  PublicMenuResponse,
  PublicOrderRecord,
  ReservationAvailabilityResponse,
  ReservationRecord,
  ShowcaseResponse,
} from '../types/models';

const API_BASE = (import.meta.env.VITE_API_BASE as string | undefined) || '/api';
const CLIENT_TOKEN_KEY = 'lame_client_token_v1';

export function getOrCreateClientToken(): string {
  try {
    const existing = sessionStorage.getItem(CLIENT_TOKEN_KEY);
    if (existing && /^[A-Za-z0-9_-]{8,100}$/.test(existing)) {
      return existing;
    }
    const generated = `ct_${Date.now()}_${Math.random().toString(36).slice(2, 11)}`;
    sessionStorage.setItem(CLIENT_TOKEN_KEY, generated);
    return generated;
  } catch {
    return `ct_${Date.now()}_guest`;
  }
}

export function resolveMediaUrl(url?: string | null): string {
  const fallback =
    'https://images.unsplash.com/photo-1544025162-d76694265947?auto=format&fit=crop&w=1000&q=80';
  if (!url || !url.trim()) return fallback;
  const clean = url.trim();
  if (clean.startsWith('http://') || clean.startsWith('https://') || clean.startsWith('data:')) {
    return clean;
  }
  if (clean.startsWith('/public/uploads/')) {
    return `${API_BASE}${clean}`;
  }
  return clean.startsWith('/') ? `${API_BASE}${clean}` : `${API_BASE}/${clean}`;
}

const euroFormatter = new Intl.NumberFormat('de-DE', {
  style: 'currency',
  currency: 'EUR',
  minimumFractionDigits: 2,
  maximumFractionDigits: 2,
});

export function formatCurrency(amount: number | string | undefined | null): string {
  const numVal = typeof amount === 'number' ? amount : Number(amount || 0);
  if (!Number.isFinite(numVal)) return '0,00 €';
  return euroFormatter.format(numVal).replace(/\u00a0/g, ' ');
}

export function toBool(val: unknown): boolean {
  return val === true || val === 1 || val === '1' || val === 'true';
}

function normalizeProduct(raw: Record<string, unknown>): Product {
  const price = Number(raw.price ?? 0);
  const orig = Number(raw.original_price ?? price);
  return {
    ...(raw as unknown as Product),
    id: Number(raw.id ?? raw.product_id ?? 0),
    product_id: Number(raw.product_id ?? raw.id ?? 0),
    category_id: raw.category_id != null ? Number(raw.category_id) : null,
    parent_category_id:
      raw.parent_category_id != null ? Number(raw.parent_category_id) : null,
    price,
    original_price: orig,
    stock_quantity: Number(raw.stock_quantity ?? 0),
    tax_percent: Number(raw.tax_percent ?? 0),
    prep_time_minutes: Number(raw.prep_time_minutes ?? 15),
    is_available: toBool(raw.is_available ?? true),
    is_featured: toBool(raw.is_featured),
    chef_recommended: toBool(raw.chef_recommended),
  };
}

async function requestJson<T>(path: string, init?: RequestInit): Promise<T> {
  const token = getOrCreateClientToken();
  const res = await fetch(`${API_BASE}${path}`, {
    ...init,
    headers: {
      'Content-Type': 'application/json',
      'X-Client-Token': token,
      ...(init?.headers || {}),
    },
  });

  const text = await res.text();
  let data: unknown = null;
  try {
    data = text ? JSON.parse(text) : null;
  } catch {
    throw new Error(`Phản hồi từ máy chủ không hợp lệ (HTTP ${res.status})`);
  }

  if (!res.ok) {
    const errMsg =
      data && typeof data === 'object' && 'error' in data
        ? String((data as { error: unknown }).error)
        : `Yêu cầu không thành công (HTTP ${res.status})`;
    throw new Error(errMsg);
  }
  return data as T;
}

export const ApiService = {
  async getShowcase(): Promise<ShowcaseResponse> {
    const res = await requestJson<ShowcaseResponse>('/public/showcase');
    return {
      ...res,
      featured_products: (res.featured_products || []).map((p) =>
        normalizeProduct(p as unknown as Record<string, unknown>)
      ),
      coupons: (res.coupons || []).map((c) => ({
        ...c,
        discount_value: Number(c.discount_value ?? 0),
        min_order: Number(c.min_order ?? 0),
      })),
    };
  },

  async getMenu(params?: {
    category_id?: number;
    q?: string;
    min_price?: number;
    max_price?: number;
    featured?: boolean;
  }): Promise<PublicMenuResponse> {
    const qs = new URLSearchParams();
    if (params?.category_id) qs.set('category_id', String(params.category_id));
    if (params?.q?.trim()) qs.set('q', params.q.trim());
    if (params?.min_price != null) qs.set('min_price', String(params.min_price));
    if (params?.max_price != null) qs.set('max_price', String(params.max_price));
    if (params?.featured) qs.set('featured', '1');
    const suffix = qs.toString() ? `?${qs.toString()}` : '';
    const res = await requestJson<PublicMenuResponse>(`/public/menu${suffix}`);
    return {
      ...res,
      products: (res.products || []).map((p) =>
        normalizeProduct(p as unknown as Record<string, unknown>)
      ),
      coupons: (res.coupons || []).map((c) => ({
        ...c,
        discount_value: Number(c.discount_value ?? 0),
        min_order: Number(c.min_order ?? 0),
      })),
    };
  },

  async getProductDetail(productId: number): Promise<ProductDetail> {
    const raw = await requestJson<Record<string, unknown>>(
      `/public/products/${productId}`
    );
    const base = normalizeProduct(raw);
    return {
      ...base,
      gallery: (raw.gallery as string[]) || [],
      applicable_notes: (raw.applicable_notes as ProductDetail['applicable_notes']) || [],
      pairings: (raw.pairings as ProductDetail['pairings']) || [],
    };
  },

  async getTables(): Promise<{ areas: DiningArea[]; tables: DiningTable[] }> {
    return requestJson<{ areas: DiningArea[]; tables: DiningTable[] }>('/public/tables');
  },

  async getReservationAvailability(params: {
    date: string;
    party_size: number;
    area_id?: number | null;
  }): Promise<ReservationAvailabilityResponse> {
    const qs = new URLSearchParams({
      date: params.date,
      party_size: String(params.party_size),
    });
    if (params.area_id) qs.set('area_id', String(params.area_id));
    return requestJson<ReservationAvailabilityResponse>(
      `/public/reservations/availability?${qs.toString()}`
    );
  },

  async createReservation(payload: CreateReservationPayload): Promise<{
    reservation_id: number;
    reservation_code: string;
    client_token: string;
    message: string;
    reservation: ReservationRecord;
  }> {
    return requestJson('/public/reservations', {
      method: 'POST',
      body: JSON.stringify({
        ...payload,
        client_token: getOrCreateClientToken(),
      }),
    });
  },

  async lookupReservation(code: string, phone?: string): Promise<ReservationRecord> {
    const qs = new URLSearchParams({ client_token: getOrCreateClientToken() });
    if (phone?.trim()) qs.set('phone', phone.trim());
    return requestJson<ReservationRecord>(
      `/public/reservations/${encodeURIComponent(code.trim())}?${qs.toString()}`
    );
  },

  async cancelReservation(
    code: string,
    phone?: string
  ): Promise<{ message: string; reservation: ReservationRecord }> {
    return requestJson(`/public/reservations/${encodeURIComponent(code.trim())}/cancel`, {
      method: 'POST',
      body: JSON.stringify({
        client_token: getOrCreateClientToken(),
        phone: phone?.trim() || '',
      }),
    });
  },

  async createOrder(payload: CreatePublicOrderPayload): Promise<{
    order_id: number;
    order_code: string;
    client_token: string;
    message: string;
    order: PublicOrderRecord;
  }> {
    return requestJson('/public/orders', {
      method: 'POST',
      body: JSON.stringify({
        ...payload,
        client_token: getOrCreateClientToken(),
      }),
    });
  },

  async lookupOrder(code: string): Promise<PublicOrderRecord> {
    const qs = new URLSearchParams({ client_token: getOrCreateClientToken() });
    return requestJson<PublicOrderRecord>(
      `/public/orders/${encodeURIComponent(code.trim())}?${qs.toString()}`
    );
  },

  async sendContact(payload: ContactPayload): Promise<{ id: number; message: string }> {
    return requestJson('/public/contacts', {
      method: 'POST',
      body: JSON.stringify(payload),
    });
  },

  connectPublicWebSocket(onEvent: (event: { type: string; [k: string]: unknown }) => void): () => void {
    let ws: WebSocket | null = null;
    let reconnectTimer: number | null = null;
    let disposed = false;

    const connect = () => {
      if (disposed) return;
      try {
        const proto = window.location.protocol === 'https:' ? 'wss:' : 'ws:';
        const wsPath = API_BASE.startsWith('http')
          ? `${API_BASE.replace(/^http/, 'ws')}/public/ws`
          : `${proto}//${window.location.host}${API_BASE}/public/ws`;
        ws = new WebSocket(wsPath);
        ws.onmessage = (ev) => {
          try {
            const parsed = JSON.parse(String(ev.data));
            if (parsed && typeof parsed.type === 'string') {
              onEvent(parsed);
            }
          } catch {
            // ignore malformed messages
          }
        };
        ws.onclose = () => {
          if (!disposed) {
            reconnectTimer = window.setTimeout(connect, 4500);
          }
        };
        ws.onerror = () => {
          ws?.close();
        };
      } catch {
        if (!disposed) {
          reconnectTimer = window.setTimeout(connect, 5000);
        }
      }
    };

    connect();
    return () => {
      disposed = true;
      if (reconnectTimer != null) window.clearTimeout(reconnectTimer);
      ws?.close();
    };
  },
};
