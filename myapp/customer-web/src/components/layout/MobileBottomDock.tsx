import { NavLink } from 'react-router-dom';
import { UtensilsCrossed, CalendarCheck, ShoppingBag, PhoneCall, Home } from 'lucide-react';
import { useStore } from '../../context/StoreContext';
import { useCart } from '../../context/CartContext';

export function MobileBottomDock() {
  const { store, activeDishId } = useStore();
  const { totalItems, isCartOpen, openCart } = useCart();

  // Hide dock when slide-over drawers are active so it never overlaps drawer CTAs
  if (isCartOpen || activeDishId != null) return null;

  return (
    <nav className="mobile-concierge-dock" aria-label="Thanh thao tác nhanh di động">
      <NavLink
        to="/"
        end
        className={({ isActive }) => `mobile-dock-btn ${isActive ? 'is-active' : ''}`}
      >
        <Home size={18} strokeWidth={1.75} />
        <span>Trang chủ</span>
      </NavLink>

      <NavLink
        to="/menu"
        className={({ isActive }) => `mobile-dock-btn ${isActive ? 'is-active' : ''}`}
      >
        <UtensilsCrossed size={18} strokeWidth={1.75} />
        <span>Thực đơn</span>
      </NavLink>

      <NavLink
        to="/reservation"
        className={({ isActive }) =>
          `mobile-dock-btn mobile-dock-btn--primary ${isActive ? 'is-active' : ''}`
        }
      >
        <CalendarCheck size={18} strokeWidth={1.9} />
        <span>Đặt bàn</span>
      </NavLink>

      <button type="button" onClick={openCart} className="mobile-dock-btn">
        <span style={{ position: 'relative', display: 'inline-grid' }}>
          <ShoppingBag size={18} strokeWidth={1.75} />
          {totalItems > 0 && (
            <span className="mobile-dock-badge font-mono">{totalItems}</span>
          )}
        </span>
        <span>Khay món</span>
      </button>

      {store.phone && (
        <a
          href={`tel:${store.phone.replace(/\s+/g, '')}`}
          className="mobile-dock-btn"
        >
          <PhoneCall size={18} strokeWidth={1.75} />
          <span>Gọi quán</span>
        </a>
      )}
    </nav>
  );
}
