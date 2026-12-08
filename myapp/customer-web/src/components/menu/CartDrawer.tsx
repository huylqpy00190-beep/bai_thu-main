import { useEffect, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import {
  X,
  Plus,
  Minus,
  Trash2,
  Tag,
  CalendarClock,
  UtensilsCrossed,
  CheckCircle2,
  ReceiptText,
} from 'lucide-react';
import { useCart } from '../../context/CartContext';
import { useStore } from '../../context/StoreContext';
import { useToast } from '../../context/ToastContext';
import { ApiService, formatCurrency, resolveMediaUrl } from '../../services/api';
import type { PublicOrderRecord } from '../../types/models';
import { useLanguage } from '../../i18n/LanguageContext';

export function CartDrawer() {
  const {
    items,
    subtotal,
    taxTotal,
    grossTotal,
    selectedCouponCode,
    setSelectedCouponCode,
    evaluateDiscount,
    isCartOpen,
    closeCart,
    updateQuantity,
    updateItemNote,
    removeItem,
    clearCart,
    activeOrderCode,
    setActiveOrderCode,
  } = useCart();
  const { store, tables, coupons, refreshTables, refreshAll } = useStore();
  const { notify } = useToast();
  const { tr, td } = useLanguage();
  const navigate = useNavigate();

  const [mode, setMode] = useState<'PREORDER' | 'DINE_IN'>('PREORDER');
  const [selectedTableId, setSelectedTableId] = useState<number>(0);
  const [guestName, setGuestName] = useState('');
  const [guestPhone, setGuestPhone] = useState('');
  const [orderNote, setOrderNote] = useState('');
  const [submitting, setSubmitting] = useState(false);
  const [trackedOrder, setTrackedOrder] = useState<PublicOrderRecord | null>(null);

  useEffect(() => {
    if (!isCartOpen) return;
    document.body.style.overflow = 'hidden';
    void refreshTables();
    if (activeOrderCode) {
      ApiService.lookupOrder(activeOrderCode)
        .then(setTrackedOrder)
        .catch(() => setTrackedOrder(null));
    }
    const onKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape') closeCart();
    };
    window.addEventListener('keydown', onKey);
    return () => {
      document.body.style.overflow = '';
      window.removeEventListener('keydown', onKey);
    };
  }, [isCartOpen, activeOrderCode, refreshTables, closeCart]);

  if (!isCartOpen) return null;

  const orderStatusLabel = (status: string) => {
    switch (status) {
      case 'OPEN':
        return tr('In Vorbereitung', 'Preparing order', 'Đang chuẩn bị món');
      case 'PREPARING':
        return tr('Küche bereitet zu', 'Kitchen cooking', 'Bếp đang chế biến');
      case 'SERVED':
        return tr('Serviert', 'Served', 'Đã lên đủ món');
      case 'COMPLETED':
      case 'PAID':
        return tr('Abgeschlossen', 'Completed', 'Đã hoàn tất');
      case 'CANCELLED':
        return tr('Storniert', 'Cancelled', 'Đã hủy');
      default:
        return status;
    }
  };

  const availableTables = tables.filter((t) => t.status === 'AVAILABLE');
  const { discountAmount, appliedCoupon, reason } = evaluateDiscount(coupons);
  const finalPayable = Math.max(0, Math.round((grossTotal - discountAmount) * 100) / 100);

  const handleGoPreorderReservation = () => {
    closeCart();
    navigate('/reservation?with_preorder=1');
    notify(
      tr(
        'Speisenauswahl Ihrer Reservierung beigefügt',
        'Dishes attached to your reservation',
        'Đã đính kèm danh sách món vào phiếu đặt bàn'
      ),
      {
        kind: 'info',
        description: tr(
          'Wählen Sie nun Datum und Uhrzeit, damit wir alles frisch vorbereiten.',
          'Simply choose your date and time so our kitchen can prepare ahead.',
          'Bạn chỉ cần chọn ngày giờ để nhà hàng chuẩn bị sẵn khi bạn tới.'
        ),
      }
    );
  };

  const handleSubmitDineInOrder = async () => {
    if (!store.is_open) {
      notify(
        tr(
          'Tischbestellung ist derzeit pausiert',
          'Dine-in ordering is currently paused',
          'Nhà hàng hiện đang tạm nghỉ nhận đơn tại bàn'
        ),
        {
          kind: 'error',
          description: tr(
            'Wechseln Sie gerne zur Vorbestellung mit Tischreservierung.',
            'You can switch to Pre-order with a table reservation instead.',
            'Bạn có thể chuyển sang Đặt bàn trước cho khung giờ mở cửa tiếp theo.'
          ),
        }
      );
      return;
    }
    if (!selectedTableId) {
      notify(
        tr(
          'Bitte wählen Sie Ihren aktuellen Tisch aus',
          'Please select the table where you are seated',
          'Vui lòng chọn đúng số bàn bạn đang ngồi'
        ),
        { kind: 'error' }
      );
      return;
    }
    if (guestPhone.trim() && !/^\+?[0-9() .-]{8,20}$/.test(guestPhone.trim())) {
      notify(
        tr('Ungültige Telefonnummer', 'Invalid phone number format', 'Số điện thoại chưa đúng định dạng'),
        { kind: 'error' }
      );
      return;
    }

    setSubmitting(true);
    try {
      const res = await ApiService.createOrder({
        table_id: selectedTableId,
        order_type: 'DINE_IN',
        customer_name: guestName.trim() || undefined,
        customer_phone: guestPhone.trim() || undefined,
        note: orderNote.trim() || undefined,
        coupon_code: appliedCoupon ? appliedCoupon.code : undefined,
        items: items.map((it) => ({
          product_id: it.product.product_id,
          quantity: it.quantity,
          note: it.note || undefined,
        })),
      });
      setActiveOrderCode(res.order_code);
      setTrackedOrder(res.order);
      clearCart();
      await refreshAll();
      notify(
        tr(
          `Bestellung gesendet • Nr. ${res.order_code}`,
          `Order sent • Code ${res.order_code}`,
          `Đã gửi yêu cầu gọi món • Mã ${res.order_code}`
        ),
        {
          kind: 'success',
          description: tr(
            'Unsere Küche bereitet Ihre Speisen frisch für Ihren Tisch zu.',
            'Our kitchen has received your order and is preparing your dishes.',
            'Nhà hàng đã nhận đơn và đang chuẩn bị món cho bàn của bạn.'
          ),
        }
      );
    } catch (err) {
      notify(
        tr('Bestellung konnte nicht gesendet werden', 'Could not submit order', 'Chưa gửi được yêu cầu gọi món'),
        {
          kind: 'error',
          description:
            err instanceof Error
              ? err.message
              : tr('Bitte versuchen Sie es gleich erneut.', 'Please try again shortly.', 'Vui lòng thử lại sau ít giây.'),
        }
      );
    } finally {
      setSubmitting(false);
    }
  };

  return (
    <div
      className="atelier-modal"
      role="dialog"
      aria-modal="true"
      aria-label={tr('Ihre Speisenauswahl', 'Your selected dishes', 'Giỏ món đã chọn')}
    >
      <div className="atelier-modal__backdrop" onClick={closeCart} />
      <div className="atelier-modal__drawer" style={{ width: 'min(520px, 100vw)' }}>
        <div
          style={{
            padding: '1.3rem 1.5rem',
            borderBottom: '1px solid var(--gold-border)',
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'space-between',
          }}
        >
          <div>
            <span style={{ fontSize: '0.72rem', fontWeight: 700, letterSpacing: '0.14em', color: 'var(--gold-300)', textTransform: 'uppercase' }}>
              {tr('Ausgewählte Gerichte', 'Selected Menu', 'Thực đơn đã chọn')}
            </span>
            <h2 className="font-display" style={{ fontSize: '1.58rem', lineHeight: 1.2, marginTop: '2px' }}>
              {tr('Ihre Bestellung', 'Your Order', 'Giỏ Món Của Bạn')}
            </h2>
          </div>
          <button
            type="button"
            onClick={closeCart}
            aria-label={tr('Schließen', 'Close', 'Đóng giỏ món')}
            style={{
              width: '36px',
              height: '36px',
              borderRadius: '50%',
              border: '1px solid var(--border-strong)',
              display: 'grid',
              placeItems: 'center',
            }}
          >
            <X size={18} />
          </button>
        </div>

        <div style={{ flex: 1, overflowY: 'auto', padding: '1.25rem 1.5rem' }}>
          {/* Active Dine-in Order Tracker */}
          {trackedOrder && (
            <div
              style={{
                marginBottom: '1.25rem',
                padding: '1rem 1.1rem',
                borderRadius: '14px',
                background: 'rgba(63, 168, 124, 0.14)',
                border: '1px solid rgba(63, 168, 124, 0.42)',
              }}
            >
              <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: '0.5rem' }}>
                <span style={{ display: 'inline-flex', alignItems: 'center', gap: '0.45rem', fontSize: '0.86rem', fontWeight: 600, color: '#7bf1be' }}>
                  <CheckCircle2 size={16} />{' '}
                  {tr('Aktive Bestellung', 'Active Order', 'Đơn đang phục vụ')}: {trackedOrder.order_code}
                </span>
                <span style={{ fontSize: '0.78rem', fontWeight: 600, color: 'var(--gold-200)' }}>
                  {orderStatusLabel(trackedOrder.status)}
                </span>
              </div>
              <div style={{ fontSize: '0.82rem', color: 'var(--text-secondary)', marginTop: '0.35rem' }}>
                {trackedOrder.table_name ? `${td(trackedOrder.table_name)} • ` : ''}
                {tr('Gesamtbetrag', 'Total', 'Tổng đơn')}:{' '}
                <strong className="font-mono">{formatCurrency(trackedOrder.total_amount)}</strong>
              </div>
            </div>
          )}

          {items.length === 0 ? (
            <div style={{ textAlign: 'center', padding: '3.5rem 1rem' }}>
              <ReceiptText size={42} color="var(--gold-300)" style={{ marginInline: 'auto', opacity: 0.78 }} />
              <h3 className="font-display" style={{ fontSize: '1.5rem', marginTop: '1rem' }}>
                {tr('Ihre Auswahl ist noch leer', 'Your order tray is empty', 'Chưa có món nào trong giỏ')}
              </h3>
              <p style={{ fontSize: '0.92rem', color: 'var(--text-muted)', marginTop: '0.5rem', lineHeight: 1.65 }}>
                {tr(
                  'Entdecken Sie unsere Speisekarte für die Bestellung direkt am Tisch oder als Vorbestellung zu Ihrer Reservierung.',
                  'Browse our menu to order directly to your table or pre-order alongside your reservation.',
                  'Mời bạn xem thực đơn để chọn món gọi ngay tại bàn hoặc đặt chuẩn bị trước cùng lịch hẹn của mình.'
                )}
              </p>
              <button
                type="button"
                onClick={() => {
                  closeCart();
                  navigate('/menu');
                }}
                className="btn-luxury btn-luxury--gold"
                style={{ marginTop: '1.4rem' }}
              >
                {tr('Zur Speisekarte', 'Explore Menu', 'Xem thực đơn món ngon')}
              </button>
            </div>
          ) : (
            <>
              {/* Mode Switcher */}
              <div
                style={{
                  display: 'grid',
                  gridTemplateColumns: '1fr 1fr',
                  gap: '0.5rem',
                  padding: '0.32rem',
                  borderRadius: '14px',
                  background: 'rgba(255, 248, 238, 0.045)',
                  border: '1px solid var(--border-subtle)',
                  marginBottom: '1.25rem',
                }}
              >
                <button
                  type="button"
                  onClick={() => setMode('PREORDER')}
                  style={{
                    display: 'flex',
                    alignItems: 'center',
                    justifyContent: 'center',
                    gap: '0.45rem',
                    padding: '0.66rem 0.5rem',
                    borderRadius: '10px',
                    fontSize: '0.82rem',
                    fontWeight: 600,
                    background: mode === 'PREORDER' ? 'rgba(227, 162, 74, 0.22)' : 'transparent',
                    color: mode === 'PREORDER' ? 'var(--gold-200)' : 'var(--text-muted)',
                    border: mode === 'PREORDER' ? '1px solid var(--gold-border-strong)' : '1px solid transparent',
                  }}
                >
                  <CalendarClock size={15} />{' '}
                  {tr('Mit Tisch reservieren', 'Pre-order with Table', 'Đặt trước kèm bàn')}
                </button>
                <button
                  type="button"
                  onClick={() => setMode('DINE_IN')}
                  style={{
                    display: 'flex',
                    alignItems: 'center',
                    justifyContent: 'center',
                    gap: '0.45rem',
                    padding: '0.66rem 0.5rem',
                    borderRadius: '10px',
                    fontSize: '0.82rem',
                    fontWeight: 600,
                    background: mode === 'DINE_IN' ? 'rgba(227, 162, 74, 0.22)' : 'transparent',
                    color: mode === 'DINE_IN' ? 'var(--gold-200)' : 'var(--text-muted)',
                    border: mode === 'DINE_IN' ? '1px solid var(--gold-border-strong)' : '1px solid transparent',
                  }}
                >
                  <UtensilsCrossed size={15} />{' '}
                  {tr('Direkt am Tisch', 'Order at Table', 'Gọi món tại bàn')}
                </button>
              </div>

              {/* Cart Items List */}
              <div style={{ display: 'flex', flexDirection: 'column', gap: '0.9rem' }}>
                {items.map((it) => (
                  <div
                    key={it.product.product_id}
                    style={{
                      padding: '0.9rem',
                      borderRadius: '14px',
                      background: 'rgba(255, 248, 238, 0.04)',
                      border: '1px solid var(--border-subtle)',
                    }}
                  >
                    <div style={{ display: 'flex', gap: '0.85rem' }}>
                      <img
                        src={resolveMediaUrl(it.product.image_url)}
                        alt={td(it.product.product_name)}
                        style={{ width: '64px', height: '64px', borderRadius: '10px', objectFit: 'cover', flexShrink: 0 }}
                      />
                      <div style={{ flex: 1, minWidth: 0 }}>
                        <div style={{ display: 'flex', justifyContent: 'space-between', gap: '0.5rem' }}>
                          <h4 style={{ fontSize: '0.92rem', fontWeight: 600, lineHeight: 1.38 }}>
                            {td(it.product.product_name)}
                          </h4>
                          <button
                            type="button"
                            onClick={() => removeItem(it.product.product_id)}
                            aria-label={tr('Entfernen', 'Remove', 'Xóa món')}
                            style={{ color: 'var(--text-muted)', flexShrink: 0 }}
                          >
                            <Trash2 size={15} />
                          </button>
                        </div>
                        <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginTop: '0.55rem' }}>
                          <span className="font-mono" style={{ fontSize: '0.88rem', color: 'var(--gold-300)' }}>
                            {formatCurrency(it.product.price * it.quantity)}
                          </span>
                          <div style={{ display: 'inline-flex', alignItems: 'center', gap: '0.55rem', border: '1px solid var(--border-strong)', borderRadius: '99px', padding: '0.22rem 0.6rem' }}>
                            <button
                              type="button"
                              onClick={() => updateQuantity(it.product.product_id, it.quantity - 1)}
                              aria-label={tr('Weniger', 'Decrease', 'Giảm')}
                            >
                              <Minus size={13} />
                            </button>
                            <span className="font-mono" style={{ fontSize: '0.82rem' }}>{it.quantity}</span>
                            <button
                              type="button"
                              onClick={() => updateQuantity(it.product.product_id, it.quantity + 1)}
                              disabled={it.quantity >= Math.floor(it.product.stock_quantity)}
                              aria-label={tr('Mehr', 'Increase', 'Tăng')}
                            >
                              <Plus size={13} />
                            </button>
                          </div>
                        </div>
                      </div>
                    </div>
                    <input
                      type="text"
                      value={it.note}
                      onChange={(e) => updateItemNote(it.product.product_id, e.target.value)}
                      placeholder={tr(
                        'Anmerkung für dieses Gericht (z. B. Medium Rare, mild...)',
                        'Note for this dish (e.g. medium rare, mild...)',
                        'Ghi chú riêng cho món này (ít cay, chín vừa, không hành...)'
                      )}
                      style={{
                        marginTop: '0.65rem',
                        width: '100%',
                        padding: '0.48rem 0.7rem',
                        borderRadius: '8px',
                        background: 'rgba(0, 0, 0, 0.22)',
                        border: '1px solid var(--border-subtle)',
                        fontSize: '0.8rem',
                        color: 'var(--text-secondary)',
                      }}
                    />
                  </div>
                ))}
              </div>

              {/* Coupon Selector */}
              {coupons.length > 0 && (
                <div style={{ marginTop: '1.25rem' }}>
                  <div className="field-label" style={{ marginBottom: '0.45rem', display: 'flex', alignItems: 'center', gap: '0.35rem' }}>
                    <Tag size={13} color="var(--gold-300)" />{' '}
                    {tr('Verfügbare Gutscheine', 'Available Vouchers', 'Mã giảm giá đang có')}
                  </div>
                  <div style={{ display: 'flex', flexWrap: 'wrap', gap: '0.45rem' }}>
                    {coupons.map((c) => {
                      const active = selectedCouponCode.toUpperCase() === c.code.toUpperCase();
                      return (
                        <button
                          key={c.code}
                          type="button"
                          onClick={() => setSelectedCouponCode(active ? '' : c.code)}
                          className="font-mono"
                          style={{
                            padding: '0.4rem 0.75rem',
                            borderRadius: '99px',
                            fontSize: '0.76rem',
                            border: active ? '1px solid var(--gold-300)' : '1px solid var(--border-strong)',
                            background: active ? 'rgba(227, 162, 74, 0.22)' : 'rgba(255, 255, 255, 0.03)',
                            color: active ? 'var(--gold-200)' : 'var(--text-secondary)',
                          }}
                        >
                          {c.code} (
                          {c.discount_type === 'PERCENT'
                            ? `-${c.discount_value}%`
                            : `-${formatCurrency(c.discount_value)}`}
                          )
                        </button>
                      );
                    })}
                  </div>
                  {reason && (
                    <p style={{ fontSize: '0.78rem', color: '#f5be6b', marginTop: '0.35rem' }}>{reason}</p>
                  )}
                </div>
              )}

              {/* Dine-In Table Selection Form */}
              {mode === 'DINE_IN' && (
                <div
                  style={{
                    marginTop: '1.25rem',
                    padding: '1rem',
                    borderRadius: '14px',
                    background: 'rgba(227, 162, 74, 0.07)',
                    border: '1px solid var(--gold-border)',
                    display: 'grid',
                    gap: '0.8rem',
                  }}
                >
                  <div className="field-group">
                    <label className="field-label" htmlFor="dinein-table-select">
                      {tr(
                        `Ihren Tisch wählen (${availableTables.length} frei) *`,
                        `Select your table (${availableTables.length} available) *`,
                        `Chọn bàn bạn đang ngồi (${availableTables.length} bàn sẵn sàng) *`
                      )}
                    </label>
                    <select
                      id="dinein-table-select"
                      value={selectedTableId}
                      onChange={(e) => setSelectedTableId(Number(e.target.value))}
                      className="field-input"
                      style={{ background: '#211712' }}
                    >
                      <option value={0}>
                        {tr('-- Bitte Tisch auswählen --', '-- Select your table --', '-- Chạm để chọn bàn của bạn --')}
                      </option>
                      {availableTables.map((t) => (
                        <option key={t.table_id} value={t.table_id}>
                          {td(t.table_name)} • {td(t.area_name) || tr('Hauptsaal', 'Main Hall', 'Sảnh chính')} (
                          {t.capacity} {tr('Plätze', 'seats', 'ghế')})
                        </option>
                      ))}
                    </select>
                  </div>
                  <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '0.6rem' }}>
                    <input
                      type="text"
                      value={guestName}
                      onChange={(e) => setGuestName(e.target.value)}
                      placeholder={tr('Ihr Name (optional)', 'Your name (optional)', 'Tên của bạn (không bắt buộc)')}
                      className="field-input"
                      style={{ padding: '0.66rem 0.8rem', fontSize: '0.86rem' }}
                    />
                    <input
                      type="tel"
                      value={guestPhone}
                      onChange={(e) => setGuestPhone(e.target.value)}
                      placeholder={tr('Telefon (optional)', 'Phone (optional)', 'Số điện thoại (không bắt buộc)')}
                      className="field-input"
                      style={{ padding: '0.66rem 0.8rem', fontSize: '0.86rem' }}
                    />
                  </div>
                  <input
                    type="text"
                    value={orderNote}
                    onChange={(e) => setOrderNote(e.target.value)}
                    placeholder={tr(
                      'Hinweis für den Service...',
                      'Note for your server...',
                      'Lời nhắn thêm cho nhân viên phục vụ...'
                    )}
                    className="field-input"
                    style={{ padding: '0.66rem 0.8rem', fontSize: '0.86rem' }}
                  />
                </div>
              )}

              {/* Price Breakdown */}
              <div
                style={{
                  marginTop: '1.2rem',
                  padding: '0.92rem 1rem',
                  borderRadius: '12px',
                  background: 'rgba(255, 248, 238, 0.035)',
                  border: '1px solid var(--border-subtle)',
                  display: 'grid',
                  gap: '0.38rem',
                  fontSize: '0.86rem',
                }}
              >
                <div style={{ display: 'flex', justifyContent: 'space-between', color: 'var(--text-secondary)' }}>
                  <span>{tr('Zwischensumme', 'Subtotal', 'Tạm tính tiền món')}</span>
                  <span className="font-mono">{formatCurrency(subtotal)}</span>
                </div>
                <div style={{ display: 'flex', justifyContent: 'space-between', color: 'var(--text-secondary)' }}>
                  <span>{tr('MwSt. (USt.)', 'VAT / Tax', 'Thuế GTGT (VAT)')}</span>
                  <span className="font-mono">{formatCurrency(taxTotal)}</span>
                </div>
                {discountAmount > 0 && (
                  <div style={{ display: 'flex', justifyContent: 'space-between', color: '#7bf1be' }}>
                    <span>
                      {tr('Gutscheinrabatt', 'Discount', 'Giảm giá')} ({appliedCoupon?.code})
                    </span>
                    <span className="font-mono">-{formatCurrency(discountAmount)}</span>
                  </div>
                )}
              </div>
            </>
          )}
        </div>

        {/* Pinned Total & Primary CTA */}
        {items.length > 0 && (
          <div
            style={{
              padding: '0.98rem 1.5rem calc(1.08rem + env(safe-area-inset-bottom, 0px))',
              borderTop: '1px solid var(--gold-border)',
              background: 'rgba(26, 19, 15, 0.98)',
            }}
          >
            <div
              style={{
                display: 'flex',
                justifyContent: 'space-between',
                alignItems: 'baseline',
                marginBottom: '0.82rem',
                fontSize: '1.06rem',
                fontWeight: 700,
                color: 'var(--gold-200)',
              }}
            >
              <span>{tr('Voraussichtliche Summe', 'Estimated Total', 'Tổng cộng tạm tính')}</span>
              <span className="font-mono">{formatCurrency(finalPayable)}</span>
            </div>

            {mode === 'PREORDER' ? (
              <button
                type="button"
                onClick={handleGoPreorderReservation}
                className="btn-luxury btn-luxury--gold"
                style={{ width: '100%' }}
              >
                <CalendarClock size={16} />
                <span>
                  {tr('Tisch mit dieser Auswahl reservieren', 'Reserve Table with Pre-order', 'Đặt bàn kèm thực đơn này')}
                </span>
              </button>
            ) : (
              <button
                type="button"
                disabled={submitting}
                onClick={handleSubmitDineInOrder}
                className="btn-luxury btn-luxury--gold"
                style={{ width: '100%' }}
              >
                {submitting && <span className="spinner" />}
                <span>
                  {tr('Bestellung an die Küche senden', 'Send Order to Kitchen', 'Gửi yêu cầu gọi món xuống bếp')}
                </span>
              </button>
            )}
          </div>
        )}
      </div>
    </div>
  );
}
