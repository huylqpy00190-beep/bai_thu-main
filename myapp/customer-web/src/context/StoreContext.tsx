import React, { createContext, useCallback, useContext, useEffect, useState } from 'react';
import { ApiService } from '../services/api';
import type {
  Category,
  Coupon,
  CulinaryEvent,
  CustomerReview,
  DiningArea,
  DiningTable,
  HappyHourInfo,
  ItemNote,
  Product,
  StoreInfo,
} from '../types/models';

const DEFAULT_STORE: StoreInfo = {
  store_name: "L'Âme & Lửa",
  tagline: 'Nhà Hàng Nướng Than Hồng & Hương Vị Bản Địa Tươi Mới Mỗi Ngày',
  address: '88 Đồng Khởi, Phường Bến Nghé, Quận 1, TP. Hồ Chí Minh',
  phone: '028 3824 8899',
  hotline: '028 3824 8899',
  email: 'datban@lameetlua.vn',
  opening_hours: 'Trưa 11:00 – 14:30  •  Tối 17:30 – 23:00 (Thứ Hai – Chủ Nhật)',
  currency: 'EUR',
  is_open: true,
  total_tables: 8,
  available_tables: 8,
};

interface StoreContextValue {
  store: StoreInfo;
  areas: DiningArea[];
  tables: DiningTable[];
  categories: Category[];
  products: Product[];
  featuredProducts: Product[];
  reviews: CustomerReview[];
  events: CulinaryEvent[];
  coupons: Coupon[];
  itemNotes: ItemNote[];
  activeHappyHour: HappyHourInfo | null;
  loading: boolean;
  error: string | null;
  activeDishId: number | null;
  lastReservationUpdateTick: number;
  openDishDetail: (productId: number) => void;
  closeDishDetail: () => void;
  refreshAll: () => Promise<void>;
  refreshTables: () => Promise<void>;
}

const StoreContext = createContext<StoreContextValue>({
  store: DEFAULT_STORE,
  areas: [],
  tables: [],
  categories: [],
  products: [],
  featuredProducts: [],
  reviews: [],
  events: [],
  coupons: [],
  itemNotes: [],
  activeHappyHour: null,
  loading: true,
  error: null,
  activeDishId: null,
  lastReservationUpdateTick: 0,
  openDishDetail: () => {},
  closeDishDetail: () => {},
  refreshAll: async () => {},
  refreshTables: async () => {},
});

export function StoreProvider({ children }: { children: React.ReactNode }) {
  const [store, setStore] = useState<StoreInfo>(DEFAULT_STORE);
  const [areas, setAreas] = useState<DiningArea[]>([]);
  const [tables, setTables] = useState<DiningTable[]>([]);
  const [categories, setCategories] = useState<Category[]>([]);
  const [products, setProducts] = useState<Product[]>([]);
  const [featuredProducts, setFeaturedProducts] = useState<Product[]>([]);
  const [reviews, setReviews] = useState<CustomerReview[]>([]);
  const [events, setEvents] = useState<CulinaryEvent[]>([]);
  const [coupons, setCoupons] = useState<Coupon[]>([]);
  const [itemNotes, setItemNotes] = useState<ItemNote[]>([]);
  const [activeHappyHour, setActiveHappyHour] = useState<HappyHourInfo | null>(null);
  const [loading, setLoading] = useState<boolean>(true);
  const [error, setError] = useState<string | null>(null);
  const [activeDishId, setActiveDishId] = useState<number | null>(null);
  const [lastReservationUpdateTick, setLastReservationUpdateTick] = useState<number>(0);

  const refreshTables = useCallback(async () => {
    try {
      const tb = await ApiService.getTables();
      setTables(tb.tables || []);
    } catch {
      // silent background refresh
    }
  }, []);

  const refreshAll = useCallback(async () => {
    try {
      const [showcase, menu, tableRes] = await Promise.all([
        ApiService.getShowcase(),
        ApiService.getMenu(),
        ApiService.getTables(),
      ]);
      setStore(showcase.store || DEFAULT_STORE);
      setAreas(showcase.areas?.length ? showcase.areas : tableRes.areas || []);
      setTables(tableRes.tables || []);
      setFeaturedProducts(showcase.featured_products || []);
      setReviews(showcase.reviews || []);
      setEvents(showcase.events || []);
      setCategories(menu.categories || []);
      setProducts(menu.products || []);
      setItemNotes(menu.item_notes || []);
      setCoupons(menu.coupons?.length ? menu.coupons : showcase.coupons || []);
      setActiveHappyHour(menu.active_happy_hour || showcase.active_happy_hour || null);
      setError(null);
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Không thể kết nối máy chủ nhà hàng.');
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    void refreshAll();
    const disconnect = ApiService.connectPublicWebSocket((ev) => {
      if (ev.type === 'MENU_UPDATED' || ev.type === 'STORE_UPDATED') {
        void refreshAll();
      } else if (ev.type === 'TABLES_UPDATED') {
        void refreshTables();
        void ApiService.getShowcase()
          .then((s) => {
            setStore(s.store);
            setAreas(s.areas);
          })
          .catch(() => {});
      } else if (
        ev.type === 'RESERVATION_STATUS_CHANGED' ||
        ev.type === 'RESERVATION_CREATED'
      ) {
        setLastReservationUpdateTick((n) => n + 1);
      }
    });
    return disconnect;
  }, [refreshAll, refreshTables]);

  return (
    <StoreContext.Provider
      value={{
        store,
        areas,
        tables,
        categories,
        products,
        featuredProducts,
        reviews,
        events,
        coupons,
        itemNotes,
        activeHappyHour,
        loading,
        error,
        activeDishId,
        lastReservationUpdateTick,
        openDishDetail: (id: number) => setActiveDishId(id),
        closeDishDetail: () => setActiveDishId(null),
        refreshAll,
        refreshTables,
      }}
    >
      {children}
    </StoreContext.Provider>
  );
}

export function useStore() {
  return useContext(StoreContext);
}
