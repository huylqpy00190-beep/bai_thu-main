export interface StoreInfo {
  store_name: string;
  tagline: string;
  address: string;
  phone: string;
  hotline: string;
  email: string;
  opening_hours: string;
  currency: string;
  is_open: boolean;
  total_tables: number;
  available_tables: number;
}

export interface Category {
  id: number;
  category_id: number;
  category_name: string;
  parent_id: number | null;
  food_type: 'FOOD' | 'DRINK' | 'OTHER';
  description?: string | null;
}

export interface Product {
  id: number;
  product_id: number;
  category_id: number | null;
  parent_category_id?: number | null;
  category_name: string;
  food_type: 'FOOD' | 'DRINK' | 'OTHER';
  product_name: string;
  product_code?: string | null;
  description: string;
  price: number;
  original_price: number;
  happy_hour_percent?: number;
  happy_hour_name?: string;
  stock_quantity: number;
  image_url?: string | null;
  is_available: boolean;
  is_featured?: boolean | number;
  chef_recommended?: boolean | number;
  dietary_tags?: string | null;
  prep_time_minutes?: number;
  tax_percent: number;
}

export interface ItemNote {
  id: number;
  note_id?: number;
  content: string;
  apply_to: string;
  category_id?: number | null;
}

export interface ProductDetail extends Product {
  gallery: string[];
  applicable_notes: ItemNote[];
  pairings: Array<{
    id: number;
    product_id: number;
    product_name: string;
    price: number | string;
    image_url?: string | null;
    category_name: string;
  }>;
}

export interface DiningArea {
  id: number;
  area_id: number;
  area_name: string;
  description?: string | null;
  ambiance_tag?: string | null;
  image_url?: string | null;
  table_count?: number;
  available_count?: number;
  max_capacity?: number;
  max_table_capacity?: number;
  total_capacity?: number;
}

export interface DiningTable {
  id: number;
  table_id: number;
  area_id: number | null;
  area_name: string;
  table_name: string;
  capacity: number;
  status: 'AVAILABLE' | 'OCCUPIED' | 'RESERVED' | 'DISABLED';
  is_available: boolean;
}

export interface Coupon {
  id: number;
  coupon_id?: number;
  code: string;
  discount_type: 'PERCENT' | 'AMOUNT';
  discount_value: number;
  min_order: number;
  end_date?: string | null;
}

export interface HappyHourInfo {
  happy_hour_id?: number;
  name: string;
  start_time: string;
  end_time: string;
  discount_percent: number;
}

export interface CustomerReview {
  id: number;
  review_id: number;
  author_name: string;
  author_title?: string | null;
  rating: number;
  content: string;
  dish_name?: string | null;
  created_at?: string;
}

export interface CulinaryEvent {
  id: number;
  event_id: number;
  title: string;
  subtitle?: string | null;
  description?: string | null;
  image_url?: string | null;
  badge_label?: string | null;
  event_date_label?: string | null;
  cta_text?: string | null;
  cta_link?: string | null;
}

export interface ShowcaseResponse {
  store: StoreInfo;
  areas: DiningArea[];
  featured_products: Product[];
  reviews: CustomerReview[];
  events: CulinaryEvent[];
  coupons: Coupon[];
  active_happy_hour: HappyHourInfo | null;
}

export interface PublicMenuResponse {
  categories: Category[];
  products: Product[];
  item_notes: ItemNote[];
  coupons: Coupon[];
  active_happy_hour: HappyHourInfo | null;
}

export interface AvailabilitySlot {
  time: string;
  period: 'LUNCH' | 'SUNSET' | 'DINNER';
  period_label: string;
  available: boolean;
  is_past: boolean;
  remaining_tables: number;
  remaining_seats: number;
}

export interface ReservationAvailabilityResponse {
  date: string;
  party_size: number;
  preferred_area_id: number | null;
  slots: AvailabilitySlot[];
  areas: DiningArea[];
}

export interface ReservationItemPayload {
  product_id: number;
  quantity: number;
  note?: string;
}

export interface CreateReservationPayload {
  guest_name: string;
  guest_phone: string;
  guest_email?: string;
  reservation_date: string;
  reservation_time: string;
  party_size: number;
  area_id?: number | null;
  occasion?: string;
  dietary_notes?: string;
  special_requests?: string;
  items?: ReservationItemPayload[];
}

export interface ReservationRecord {
  id: number;
  reservation_id: number;
  reservation_code: string;
  guest_name: string;
  guest_phone: string;
  guest_email?: string | null;
  party_size: number;
  reservation_date: string;
  reservation_time: string;
  area_id?: number | null;
  area_name?: string;
  table_id?: number | null;
  table_name?: string;
  occasion?: string | null;
  dietary_notes?: string | null;
  special_requests?: string | null;
  status: 'PENDING' | 'CONFIRMED' | 'SEATED' | 'COMPLETED' | 'CANCELLED' | 'NO_SHOW';
  seated_order_code?: string;
  items: Array<{
    product_id: number;
    product_name: string;
    quantity: number | string;
    unit_price: number | string;
    note?: string | null;
    image_url?: string | null;
  }>;
}

export interface CreatePublicOrderPayload {
  table_id: number;
  order_type?: 'DINE_IN' | 'RESERVATION';
  customer_name?: string;
  customer_phone?: string;
  note?: string;
  coupon_code?: string;
  items: Array<{
    product_id: number;
    quantity: number;
    note?: string;
  }>;
}

export interface PublicOrderRecord {
  order_id: number;
  order_code: string;
  table_id: number;
  table_name?: string;
  area_name?: string;
  subtotal: number | string;
  tax_amount: number | string;
  discount_amount: number | string;
  total_amount: number | string;
  status: string;
  note?: string;
  created_at?: string;
  items: Array<{
    product_id: number;
    product_name: string;
    quantity: number | string;
    unit_price: number | string;
    total_price: number | string;
    note?: string | null;
  }>;
}

export interface ContactPayload {
  full_name: string;
  phone?: string;
  email: string;
  subject?: string;
  message: string;
}

export interface CartItem {
  product: Product;
  quantity: number;
  note: string;
}
