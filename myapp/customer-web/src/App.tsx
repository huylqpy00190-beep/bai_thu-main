import React, { Suspense, useEffect } from 'react';
import { Routes, Route, Navigate, useLocation } from 'react-router-dom';
import { Header } from './components/layout/Header';
import { Footer } from './components/layout/Footer';
import { MobileBottomDock } from './components/layout/MobileBottomDock';
import { DishDetailModal } from './components/menu/DishDetailModal';
import { CartDrawer } from './components/menu/CartDrawer';
import { BrandPreloader } from './components/motion/BrandPreloader';
import { CustomCursor } from './components/motion/CustomCursor';
import { PageTransitionShell } from './components/motion/PageTransitionShell';
import { SmoothScrollAndOrb } from './components/motion/SmoothScrollAndOrb';
import { HomePage } from './pages/HomePage';
import { useStore } from './context/StoreContext';

const MenuPage = React.lazy(() =>
  import('./pages/MenuPage').then((m) => ({ default: m.MenuPage }))
);
const ReservationPage = React.lazy(() =>
  import('./pages/ReservationPage').then((m) => ({ default: m.ReservationPage }))
);
const AboutPage = React.lazy(() =>
  import('./pages/AboutPage').then((m) => ({ default: m.AboutPage }))
);
const ContactPage = React.lazy(() =>
  import('./pages/ContactPage').then((m) => ({ default: m.ContactPage }))
);

function SeoTitleSync() {
  const { pathname } = useLocation();
  const { store } = useStore();
  useEffect(() => {
    const brand = store.store_name || "L'Âme & Lửa";
    const map: Record<string, string> = {
      '/': `${brand} — Nghệ Thuật Ẩm Thực Lửa Than & Di Sản Đương Đại`,
      '/menu': `Thực Đơn & Đặt Món — ${brand}`,
      '/reservation': `Đặt Bàn Trực Tuyến — ${brand}`,
      '/about': `Câu Chuyện & Đội Ngũ Đầu Bếp — ${brand}`,
      '/contact': `Liên Hệ & Đặt Tiệc VIP — ${brand}`,
    };
    document.title = map[pathname] || `${brand} — Fine Dining Saigon`;
  }, [pathname, store.store_name]);
  return null;
}

export default function App() {
  return (
    <div className="app-shell">
      <SeoTitleSync />
      <BrandPreloader />
      <CustomCursor />
      <SmoothScrollAndOrb />
      <Header />
      <main id="main-content">
        <PageTransitionShell>
          <Suspense
            fallback={
              <div
                style={{
                  minHeight: '70vh',
                  display: 'grid',
                  placeItems: 'center',
                  color: 'var(--gold-300)',
                }}
              >
                <span className="spinner" />
              </div>
            }
          >
            <Routes>
              <Route path="/" element={<HomePage />} />
              <Route path="/menu" element={<MenuPage />} />
              <Route path="/reservation" element={<ReservationPage />} />
              <Route path="/about" element={<AboutPage />} />
              <Route path="/contact" element={<ContactPage />} />
              <Route path="*" element={<Navigate to="/" replace />} />
            </Routes>
          </Suspense>
        </PageTransitionShell>
      </main>
      <Footer />
      <MobileBottomDock />
      <DishDetailModal />
      <CartDrawer />
    </div>
  );
}
