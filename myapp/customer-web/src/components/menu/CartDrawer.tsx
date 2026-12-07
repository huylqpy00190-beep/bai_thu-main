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

  const availableTables = tables.filter((t) => t.status === 'AVAILABLE');
  const { discountAmount, appliedCoupon, reason } = evaluateDiscount(coupons);
  const finalPayable = Math.max(0, grossTotal - discountAmount);

  const handleGoPreorderReservation = () => {
    closeCart();
    navigate('/reservation?with_preorder=1');
    notify('Danh sách món đã được đính kèm vào phiếu Đặt bàn', {
      kind: 'info',
      description: 'Vui lòng chọn ngày giờ để Bếp trưởng chuẩn bị sẵn khi Quý khách tới.',
    });
  };

  const handleSubmitDineInOrder = async () => {
    if (!store.is_open) {
      notify('Nhà hàng hiện đang tạm nghỉ nhận đơn tại bàn', {
        kind: 'error',
        description: 'Quý khách có thể chuyển sang Đặt bàn trước cho khung giờ tới.',
      });
      return;
    }
    if (!selectedTableId) {
      notify('Vui lòng chọn đúng bàn Quý khách đang ngồi', { kind: 'error' });
      return;
    }
    if (guestPhone.trim() && !/^\+?[0-9() .-]{8,20}$/.test(guestPhone.trim())) {
      notify('Số điện thoại chưa đúng định dạng', { kind: 'error' });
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
      notify(`Đã gửi yêu cầu gọi món • Mã ${res.order_code}`, {
        kind: 'success',
        description: 'Đơn món đã chuyển thẳng xuống Quầy POS & Bếp theo thời gian thực.',
      });
    } catch (err) {
      notify('Không gửi được đơn gọi món', {
        kind: 'error',
        description: err instanceof Error ? err.message : 'Vui lòng thử lại.',
      });
    } finally {
      setSubmitting(false);
    }
  };

  return (
    <div className="atelier-modal" role="dialog" aria-modal="true" aria-label="Khay chọn món">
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
            <span className="font-mono" style={{ fontSize: '0.68rem', letterSpacing: '0.2em', color: 'var(--gold-400)' }}>
              TASTING TRAY &amp; ORDERING
            </span>
            <h2 className="font-display" style={{ fontSize: '1.65rem', lineHeight: 1.15 }}>
              Khay Tuyển Chọn Của Quý Khách
            </h2>
          </div>
          <button
            type="button"
            onClick={closeCart}
            aria-label="Đóng khay món"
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
                borderRadius: '12px',
                background: 'rgba(56, 161, 121, 0.1)',
                border: '1px solid rgba(56, 161, 121, 0.38)',
              }}
            >
              <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: '0.5rem' }}>
                <span style={{ display: 'inline-flex', alignItems: 'center', gap: '0.45rem', fontSize: '0.84rem', fontWeight: 600, color: '#6ee7b7' }}>
                  <CheckCircle2 size={16} /> Đơn đang phục vụ: {trackedOrder.order_code}
                </span>
                <span className="font-mono" style={{ fontSize: '0.75rem', color: 'var(--gold-300)' }}>
                  {trackedOrder.status}
                </span>
              </div>
              <div style={{ fontSize: '0.8rem', color: 'var(--text-secondary)', marginTop: '0.35rem' }}>
                {trackedOrder.table_name ? `Bàn ${trackedOrder.table_name} • ` : ''}
                Tổng đơn: <strong className="font-mono">{formatCurrency(trackedOrder.total_amount)}</strong>
              </div>
            </div>
          )}

          {items.length === 0 ? (
            <div style={{ textAlign: 'center', padding: '3.5rem 1rem' }}>
              <ReceiptText size={40} color="var(--gold-400)" style={{ marginInline: 'auto', opacity: 0.7 }} />
              <h3 className="font-display" style={{ fontSize: '1.55rem', marginTop: '1rem' }}>
                Khay món đang trống
              </h3>
              <p style={{ fontSize: '0.9rem', color: 'var(--text-muted)', marginTop: '0.45rem', lineHeight: 1.6 }}>
                Hãy khám phá thực đơn để chọn món gọi trực tiếp tại bàn hoặc đặt chuẩn bị trước cho lịch hẹn tối nay.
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
                Khám Phá Thực Đơn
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
                  padding: '0.3rem',
                  borderRadius: '12px',
                  background: 'rgba(255, 255, 255, 0.04)',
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
                    padding: '0.65rem 0.5rem',
                    borderRadius: '9px',
                    fontSize: '0.78rem',
                    fontWeight: 600,
                    background: mode === 'PREORDER' ? 'rgba(200, 164, 107, 0.2)' : 'transparent',
                    color: mode === 'PREORDER' ? 'var(--gold-200)' : 'var(--text-muted)',
                    border: mode === 'PREORDER' ? '1px solid var(--gold-border-strong)' : '1px solid transparent',
                  }}
                >
                  <CalendarClock size={15} /> Đặt trước kèm bàn
                </button>
                <button
                  type="button"
                  onClick={() => setMode('DINE_IN')}
                  style={{
                    display: 'flex',
                    alignItems: 'center',
                    justifyContent: 'center',
                    gap: '0.45rem',
                    padding: '0.65rem 0.5rem',
                    borderRadius: '9px',
                    fontSize: '0.78rem',
                    fontWeight: 600,
                    background: mode === 'DINE_IN' ? 'rgba(200, 164, 107, 0.2)' : 'transparent',
                    color: mode === 'DINE_IN' ? 'var(--gold-200)' : 'var(--text-muted)',
                    border: mode === 'DINE_IN' ? '1px solid var(--gold-border-strong)' : '1px solid transparent',
                  }}
                >
                  <UtensilsCrossed size={15} /> Gọi món tại bàn
                </button>
              </div>

              {/* Cart Items List */}
              <div style={{ display: 'flex', flexDirection: 'column', gap: '0.9rem' }}>
                {items.map((it) => (
                  <div
                    key={it.product.product_id}
                    style={{
                      padding: '0.85rem',
                      borderRadius: '12px',
                      background: 'rgba(255, 255, 255, 0.03)',
                      border: '1px solid var(--border-subtle)',
                    }}
                  >
                    <div style={{ display: 'flex', gap: '0.85rem' }}>
                      <img
                        src={resolveMediaUrl(it.product.image_url)}
                        alt={it.product.product_name}
                        style={{ width: '64px', height: '64px', borderRadius: '8px', objectFit: 'cover', flexShrink: 0 }}
                      />
                      <div style={{ flex: 1, minWidth: 0 }}>
                        <div style={{ display: 'flex', justifyContent: 'space-between', gap: '0.5rem' }}>
                          <h4 style={{ fontSize: '0.9rem', fontWeight: 600, lineHeight: 1.35 }}>
                            {it.product.product_name}
                          </h4>
                          <button
                            type="button"
                            onClick={() => removeItem(it.product.product_id)}
                            aria-label="Xóa món"
                            style={{ color: 'var(--text-muted)', flexShrink: 0 }}
                          >
                            <Trash2 size={15} />
                          </button>
                        </div>
                        <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginTop: '0.55rem' }}>
                          <span className="font-mono" style={{ fontSize: '0.85rem', color: 'var(--gold-300)' }}>
                            {formatCurrency(it.product.price * it.quantity)}
                          </span>
                          <div style={{ display: 'inline-flex', alignItems: 'center', gap: '0.55rem', border: '1px solid var(--border-strong)', borderRadius: '99px', padding: '0.2rem 0.55rem' }}>
                            <button
                              type="button"
                              onClick={() => updateQuantity(it.product.product_id, it.quantity - 1)}
                              aria-label="Giảm"
                            >
                              <Minus size={13} />
                            </button>
                            <span className="font-mono" style={{ fontSize: '0.8rem' }}>{it.quantity}</span>
                            <button
                              type="button"
                              onClick={() => updateQuantity(it.product.product_id, it.quantity + 1)}
                              disabled={it.quantity >= Math.floor(it.product.stock_quantity)}
                              aria-label="Tăng"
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
                      placeholder="Ghi chú khẩu vị riêng cho món này..."
                      style={{
                        marginTop: '0.6rem',
                        width: '100%',
                        padding: '0.45rem 0.65rem',
                        borderRadius: '6px',
                        background: 'rgba(0,0,0,0.22)',
                        border: '1px solid var(--border-subtle)',
                        fontSize: '0.78rem',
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
                    <Tag size={13} color="var(--gold-400)" /> Mã ưu đãi khả dụng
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
                            padding: '0.38rem 0.7rem',
                            borderRadius: '99px',
                            fontSize: '0.74rem',
                            border: active ? '1px solid var(--gold-300)' : '1px solid var(--border-strong)',
                            background: active ? 'rgba(200, 164, 107, 0.2)' : 'rgba(255,255,255,0.03)',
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
                    <p style={{ fontSize: '0.75rem', color: '#f2b866', marginTop: '0.35rem' }}>{reason}</p>
                  )}
                </div>
              )}

              {/* Dine-In Table Selection Form */}
              {mode === 'DINE_IN' && (
                <div
                  style={{
                    marginTop: '1.25rem',
                    padding: '1rem',
                    borderRadius: '12px',
                    background: 'rgba(200, 164, 107, 0.05)',
                    border: '1px solid var(--gold-border)',
                    display: 'grid',
                    gap: '0.8rem',
                  }}
                >
                  <div className="field-group">
                    <label className="field-label" htmlFor="dinein-table-select">
                      Chọn bàn đang ngồi ({availableTables.length} bàn trống) *
                    </label>
                    <select
                      id="dinein-table-select"
                      value={selectedTableId}
                      onChange={(e) => setSelectedTableId(Number(e.target.value))}
                      className="field-input"
                      style={{ background: '#171311' }}
                    >
                      <option value={0}>-- Chạm chọn bàn của Quý khách --</option>
                      {availableTables.map((t) => (
                        <option key={t.table_id} value={t.table_id}>
                          {t.table_name} • {t.area_name || 'Sảnh chính'} ({t.capacity} ghế)
                        </option>
                      ))}
                    </select>
                  </div>
                  <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '0.6rem' }}>
                    <input
                      type="text"
                      value={guestName}
                      onChange={(e) => setGuestName(e.target.value)}
                      placeholder="Tên Quý khách (tùy chọn)"
                      className="field-input"
                      style={{ padding: '0.65rem 0.8rem', fontSize: '0.85rem' }}
                    />
                    <input
                      type="tel"
                      value={guestPhone}
                      onChange={(e) => setGuestPhone(e.target.value)}
                      placeholder="Số điện thoại (tùy chọn)"
                      className="field-input"
                      style={{ padding: '0.65rem 0.8rem', fontSize: '0.85rem' }}
                    />
                  </div>
                  <input
                    type="text"
                    value={orderNote}
                    onChange={(e) => setOrderNote(e.target.value)}
                    placeholder="Ghi chú chung cho bàn / phục vụ..."
                    className="field-input"
                    style={{ padding: '0.65rem 0.8rem', fontSize: '0.85rem' }}
                  />
                </div>
              )}
            </>
          )}
        </div>

        {/* Summary & Primary CTA */}
        {items.length > 0 && (
          <div
            style={{
              padding: '1.15rem 1.5rem calc(1.2rem + env(safe-area-inset-bottom, 0px))',
              borderTop: '1px solid var(--gold-border)',
              background: 'rgba(16, 13, 12, 0.98)',
            }}
          >
            <div style={{ display: 'grid', gap: '0.35rem', fontSize: '0.85rem', marginBottom: '0.95rem' }}>
              <div style={{ display: 'flex', justifyContent: 'space-between', color: 'var(--text-secondary)' }}>
                <span>Tạm tính</span>
                <span className="font-mono">{formatCurrency(subtotal)}</span>
              </div>
              <div style={{ display: 'flex', justifyContent: 'space-between', color: 'var(--text-secondary)' }}>
                <span>Thuế VAT</span>
                <span className="font-mono">{formatCurrency(taxTotal)}</span>
              </div>
              {discountAmount > 0 && (
                <div style={{ display: 'flex', justifyContent: 'space-between', color: '#6ee7b7' }}>
                  <span>Ưu đãi ({appliedCoupon?.code})</span>
                  <span className="font-mono">-{formatCurrency(discountAmount)}</span>
                </div>
              )}
              <div
                style={{
                  display: 'flex',
                  justifyContent: 'space-between',
                  paddingTop: '0.45rem',
                  borderTop: '1px solid var(--border-subtle)',
                  fontSize: '1.05rem',
                  fontWeight: 600,
                  color: 'var(--gold-200)',
                }}
              >
                <span>Tổng tạm tính</span>
                <span className="font-mono">{formatCurrency(finalPayable)}</span>
              </div>
            </div>

            {mode === 'PREORDER' ? (
              <button
                type="button"
                onClick={handleGoPreorderReservation}
                className="btn-luxury btn-luxury--gold"
                style={{ width: '100%' }}
              >
                <CalendarClock size={16} />
                <span>Tiếp Tục Đặt Bàn Kèm Thực Đơn Này</span>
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
                <span>Gửi Yêu Cầu Gọi Món Xuống Bếp &amp; POS</span>
              </button>
            )}
          </div>
        )}
      </div>
    </div>
  );
}
