import React, { createContext, useCallback, useContext, useEffect, useMemo, useState } from 'react';
import type { CartItem, Coupon, Product } from '../types/models';
import { formatCurrency } from '../services/api';
import { useLanguage } from '../i18n/LanguageContext';

const round2 = (n: number) => Math.round(n * 100) / 100;

const CART_STORAGE_KEY = 'lame_cart_v1';
const LAST_ORDER_KEY = 'lame_active_order_code';
const LAST_RES_KEY = 'lame_active_res_code';

interface CartContextValue {
  items: CartItem[];
  totalItems: number;
  subtotal: number;
  taxTotal: number;
  grossTotal: number;
  selectedCouponCode: string;
  setSelectedCouponCode: (code: string) => void;
  evaluateDiscount: (coupons: Coupon[]) => { discountAmount: number; appliedCoupon: Coupon | null; reason?: string };
  isCartOpen: boolean;
  openCart: () => void;
  closeCart: () => void;
  addItem: (product: Product, quantity?: number, note?: string) => boolean;
  updateQuantity: (productId: number, quantity: number) => void;
  updateItemNote: (productId: number, note: string) => void;
  removeItem: (productId: number) => void;
  clearCart: () => void;
  activeOrderCode: string | null;
  setActiveOrderCode: (code: string | null) => void;
  activeReservationCode: string | null;
  setActiveReservationCode: (code: string | null) => void;
}

const CartContext = createContext<CartContextValue | null>(null);

export function CartProvider({ children }: { children: React.ReactNode }) {
  const { tr } = useLanguage();
  const [items, setItems] = useState<CartItem[]>(() => {
    try {
      const saved = sessionStorage.getItem(CART_STORAGE_KEY);
      return saved ? (JSON.parse(saved) as CartItem[]) : [];
    } catch {
      return [];
    }
  });
  const [selectedCouponCode, setSelectedCouponCode] = useState<string>('');
  const [isCartOpen, setIsCartOpen] = useState<boolean>(false);
  const [activeOrderCode, setActiveOrderCodeState] = useState<string | null>(() => {
    try {
      return sessionStorage.getItem(LAST_ORDER_KEY);
    } catch {
      return null;
    }
  });
  const [activeReservationCode, setActiveReservationCodeState] = useState<string | null>(() => {
    try {
      return sessionStorage.getItem(LAST_RES_KEY);
    } catch {
      return null;
    }
  });

  useEffect(() => {
    try {
      sessionStorage.setItem(CART_STORAGE_KEY, JSON.stringify(items));
    } catch {
      // ignore storage quota errors
    }
  }, [items]);

  const setActiveOrderCode = useCallback((code: string | null) => {
    setActiveOrderCodeState(code);
    try {
      if (code) sessionStorage.setItem(LAST_ORDER_KEY, code);
      else sessionStorage.removeItem(LAST_ORDER_KEY);
    } catch {
      // ignore
    }
  }, []);

  const setActiveReservationCode = useCallback((code: string | null) => {
    setActiveReservationCodeState(code);
    try {
      if (code) sessionStorage.setItem(LAST_RES_KEY, code);
      else sessionStorage.removeItem(LAST_RES_KEY);
    } catch {
      // ignore
    }
  }, []);

  const addItem = useCallback((product: Product, quantity = 1, note = ''): boolean => {
    const maxStock = Math.max(0, Math.floor(product.stock_quantity));
    if (maxStock <= 0 || !product.is_available) return false;

    let added = false;
    setItems((prev) => {
      const idx = prev.findIndex((x) => x.product.product_id === product.product_id);
      if (idx === -1) {
        added = true;
        return [
          ...prev,
          {
            product,
            quantity: Math.min(quantity, maxStock),
            note: note.trim(),
          },
        ];
      }
      const cur = prev[idx];
      if (cur.quantity >= maxStock) {
        added = false;
        return prev;
      }
      added = true;
      const mergedNote = note.trim()
        ? cur.note
          ? `${cur.note}, ${note.trim()}`
          : note.trim()
        : cur.note;
      const copy = [...prev];
      copy[idx] = {
        ...cur,
        product,
        quantity: Math.min(cur.quantity + quantity, maxStock),
        note: mergedNote.slice(0, 200),
      };
      return copy;
    });
    return added;
  }, []);

  const updateQuantity = useCallback((productId: number, quantity: number) => {
    setItems((prev) => {
      if (quantity <= 0) {
        return prev.filter((x) => x.product.product_id !== productId);
      }
      return prev.map((x) => {
        if (x.product.product_id !== productId) return x;
        const maxStock = Math.max(1, Math.floor(x.product.stock_quantity));
        return { ...x, quantity: Math.min(quantity, maxStock) };
      });
    });
  }, []);

  const updateItemNote = useCallback((productId: number, note: string) => {
    setItems((prev) =>
      prev.map((x) =>
        x.product.product_id === productId ? { ...x, note: note.slice(0, 200) } : x
      )
    );
  }, []);

  const removeItem = useCallback((productId: number) => {
    setItems((prev) => prev.filter((x) => x.product.product_id !== productId));
  }, []);

  const clearCart = useCallback(() => {
    setItems([]);
    setSelectedCouponCode('');
  }, []);

  const { totalItems, subtotal, taxTotal, grossTotal } = useMemo(() => {
    let count = 0;
    let sub = 0;
    let tax = 0;
    for (const item of items) {
      count += item.quantity;
      const lineSub = round2(item.product.price * item.quantity);
      const lineTax = round2((lineSub * (item.product.tax_percent || 0)) / 100);
      sub = round2(sub + lineSub);
      tax = round2(tax + lineTax);
    }
    return {
      totalItems: count,
      subtotal: sub,
      taxTotal: tax,
      grossTotal: round2(sub + tax),
    };
  }, [items]);

  const evaluateDiscount = useCallback(
    (coupons: Coupon[]) => {
      const code = selectedCouponCode.trim().toUpperCase();
      if (!code || grossTotal <= 0) {
        return { discountAmount: 0, appliedCoupon: null };
      }
      const matched = coupons.find((c) => c.code.toUpperCase() === code);
      if (!matched) {
        return {
          discountAmount: 0,
          appliedCoupon: null,
          reason: tr(
            `Gutscheincode "${code}" ist derzeit nicht aktiv.`,
            `Promo code "${code}" is not currently active.`,
            `Mã "${code}" không nằm trong danh sách ưu đãi đang mở.`
          ),
        };
      }
      if (grossTotal < matched.min_order) {
        return {
          discountAmount: 0,
          appliedCoupon: null,
          reason: tr(
            `Mindestbestellwert ${formatCurrency(matched.min_order)} für Code ${matched.code}.`,
            `Minimum order ${formatCurrency(matched.min_order)} required for code ${matched.code}.`,
            `Đơn tối thiểu ${formatCurrency(matched.min_order)} để áp dụng mã ${matched.code}.`
          ),
        };
      }
      const rawDiscount =
        matched.discount_type === 'PERCENT'
          ? round2((grossTotal * matched.discount_value) / 100)
          : round2(matched.discount_value);
      return {
        discountAmount: round2(Math.min(grossTotal, Math.max(0, rawDiscount))),
        appliedCoupon: matched,
      };
    },
    [selectedCouponCode, grossTotal, tr]
  );

  return (
    <CartContext.Provider
      value={{
        items,
        totalItems,
        subtotal,
        taxTotal,
        grossTotal,
        selectedCouponCode,
        setSelectedCouponCode,
        evaluateDiscount,
        isCartOpen,
        openCart: () => setIsCartOpen(true),
        closeCart: () => setIsCartOpen(false),
        addItem,
        updateQuantity,
        updateItemNote,
        removeItem,
        clearCart,
        activeOrderCode,
        setActiveOrderCode,
        activeReservationCode,
        setActiveReservationCode,
      }}
    >
      {children}
    </CartContext.Provider>
  );
}

export function useCart() {
  const ctx = useContext(CartContext);
  if (!ctx) throw new Error('useCart must be used within CartProvider');
  return ctx;
}
