import React, { Suspense, useEffect } from 'react';
import { Routes, Route, Navigate, useLocation } from 'react-router-dom';
import { Header } from './components/layout/Header';
import { Footer } from './components/layout/Footer';
import { MobileBottomDock } from './components/layout/MobileBottomDock';
import { DishDetailModal } from './components/menu/DishDetailModal';
import { CartDrawer } from './components/menu/CartDrawer';
import { PageTransitionShell } from './components/motion/PageTransitionShell';
import { SmoothScrollAndOrb } from './components/motion/SmoothScrollAndOrb';
import { ButtonSparkShell } from './components/motion/HearthMotion';
import { HomePage } from './pages/HomePage';
import { useStore } from './context/StoreContext';
import { useLanguage } from './i18n/LanguageContext';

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
  const { tr } = useLanguage();
  useEffect(() => {
    const brand = store.store_name || "L'Âme & Lửa";
    const map: Record<string, string> = {
      '/': tr(
        `${brand} — Holzkohlegrill & zeitgenössische Kulinarik`,
        `${brand} — Wood-Fire Grill & Contemporary Dining`,
        `${brand} — Nghệ Thuật Ẩm Thực Lửa Than & Di Sản Đương Đại`
      ),
      '/menu': tr(
        `Speisekarte & Bestellung — ${brand}`,
        `Menu & Ordering — ${brand}`,
        `Thực Đơn & Đặt Món — ${brand}`
      ),
      '/reservation': tr(
        `Online-Tischreservierung — ${brand}`,
        `Table Reservation — ${brand}`,
        `Đặt Bàn Trực Tuyến — ${brand}`
      ),
      '/about': tr(
        `Unsere Geschichte & Küchenteam — ${brand}`,
        `Our Story & Culinary Team — ${brand}`,
        `Câu Chuyện & Đội Ngũ Đầu Bếp — ${brand}`
      ),
      '/contact': tr(
        `Kontakt & Private Events — ${brand}`,
        `Contact & Private Dining — ${brand}`,
        `Liên Hệ & Đặt Tiệc VIP — ${brand}`
      ),
    };
    document.title = map[pathname] || `${brand} — Fine Dining`;
  }, [pathname, store.store_name, tr]);
  return null;
}

export default function App() {
  return (
    <ButtonSparkShell>
      <div className="app-shell">
        <SeoTitleSync />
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
    </ButtonSparkShell>
  );
}
