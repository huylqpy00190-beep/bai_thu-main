import React, { useCallback, useEffect, useMemo, useState } from 'react';
import { useSearchParams, Link } from 'react-router-dom';
import {
  Calendar,
  Clock,
  Users,
  MapPin,
  CheckCircle2,
  Search,
  Sparkles,
  Utensils,
  XCircle,
} from 'lucide-react';
import { useStore } from '../context/StoreContext';
import { useCart } from '../context/CartContext';
import { useToast } from '../context/ToastContext';
import { SectionHeading } from '../components/ui/SectionHeading';
import { Reveal } from '../components/ui/Reveal';
import { ApiService, formatCurrency } from '../services/api';
import type { AvailabilitySlot, ReservationRecord } from '../types/models';

const OCCASIONS = [
  'Bữa tối thân mật',
  'Kỷ niệm ngày cưới / Hẹn hò',
  'Tiệc sinh nhật',
  'Tiếp đón đối tác',
  'Chef Tasting Menu',
];

function getLocalIsoDate(offsetDays = 0): string {
  const d = new Date();
  d.setDate(d.getDate() + offsetDays);
  const yyyy = d.getFullYear();
  const mm = String(d.getMonth() + 1).padStart(2, '0');
  const dd = String(d.getDate()).padStart(2, '0');
  return `${yyyy}-${mm}-${dd}`;
}

const STATUS_LABELS: Record<string, { label: string; color: string }> = {
  PENDING: { label: 'Chờ Lễ tân xác nhận', color: '#f2b866' },
  CONFIRMED: { label: 'Đã xác nhận & giữ bàn', color: '#6ee7b7' },
  SEATED: { label: 'Đang phục vụ tại bàn', color: '#6ee7b7' },
  COMPLETED: { label: 'Đã hoàn tất bữa tiệc', color: 'var(--gold-300)' },
  CANCELLED: { label: 'Đã hủy lịch', color: '#f27483' },
  NO_SHOW: { label: 'Quá giờ hẹn', color: '#f27483' },
};

export function ReservationPage() {
  const [searchParams] = useSearchParams();
  const { store, areas, lastReservationUpdateTick } = useStore();
  const {
    items,
    subtotal,
    clearCart,
    activeReservationCode,
    setActiveReservationCode,
  } = useCart();
  const { notify } = useToast();

  const [tab, setTab] = useState<'BOOK' | 'LOOKUP'>('BOOK');

  // Booking Form State
  const [date, setDate] = useState<string>(() => getLocalIsoDate(0));
  const [partySize, setPartySize] = useState<number>(2);
  const [areaId, setAreaId] = useState<number>(() => {
    const qArea = Number(searchParams.get('area') || 0);
    return Number.isFinite(qArea) && qArea > 0 ? qArea : 0;
  });
  const [selectedTime, setSelectedTime] = useState<string>(
    () => searchParams.get('time') || '19:00'
  );
  const [occasion, setOccasion] = useState<string>(
    () => searchParams.get('occasion') || 'Bữa tối thân mật'
  );
  const [guestName, setGuestName] = useState('');
  const [guestPhone, setGuestPhone] = useState('');
  const [guestEmail, setGuestEmail] = useState('');
  const [dietaryNotes, setDietaryNotes] = useState('');
  const [specialRequests, setSpecialRequests] = useState('');
  const [attachPreorder, setAttachPreorder] = useState<boolean>(true);
  const [errors, setErrors] = useState<Record<string, string>>({});

  // Availability & Submission State
  const [slots, setSlots] = useState<AvailabilitySlot[]>([]);
  const [loadingSlots, setLoadingSlots] = useState<boolean>(true);
  const [submitting, setSubmitting] = useState<boolean>(false);
  const [confirmedRes, setConfirmedRes] = useState<ReservationRecord | null>(null);

  // Lookup Tab State
  const [lookupCode, setLookupCode] = useState<string>(() => activeReservationCode || '');
  const [lookupPhone, setLookupPhone] = useState<string>('');
  const [lookupResult, setLookupResult] = useState<ReservationRecord | null>(null);
  const [lookingUp, setLookingUp] = useState(false);

  const loadAvailability = useCallback(async () => {
    setLoadingSlots(true);
    try {
      const res = await ApiService.getReservationAvailability({
        date,
        party_size: partySize,
        area_id: areaId > 0 ? areaId : null,
      });
      const fetchedSlots = res.slots || [];
      setSlots(fetchedSlots);
      const currentOk = fetchedSlots.find((s) => s.time === selectedTime && s.available);
      if (!currentOk) {
        const firstOpen = fetchedSlots.find((s) => s.available);
        if (firstOpen) setSelectedTime(firstOpen.time);
      }
    } catch {
      // fallback slots if offline
    } finally {
      setLoadingSlots(false);
    }
  }, [date, partySize, areaId, selectedTime]);

  useEffect(() => {
    void loadAvailability();
  }, [loadAvailability, lastReservationUpdateTick]);

  // Live refresh confirmed reservation when Admin approves/assigns table via WebSocket!
  useEffect(() => {
    const codeToRefresh = confirmedRes?.reservation_code || lookupResult?.reservation_code;
    if (!codeToRefresh || lastReservationUpdateTick === 0) return;
    ApiService.lookupReservation(codeToRefresh, guestPhone || lookupPhone)
      .then((updated) => {
        if (confirmedRes?.reservation_code === updated.reservation_code) {
          setConfirmedRes(updated);
        }
        if (lookupResult?.reservation_code === updated.reservation_code) {
          setLookupResult(updated);
        }
      })
      .catch(() => {});
  }, [lastReservationUpdateTick, confirmedRes?.reservation_code, lookupResult?.reservation_code, guestPhone, lookupPhone]);

  const quickDates = useMemo(
    () =>
      Array.from({ length: 5 }).map((_, i) => {
        const iso = getLocalIsoDate(i);
        const d = new Date(`${iso}T12:00:00`);
        const label =
          i === 0
            ? 'Hôm nay'
            : i === 1
              ? 'Ngày mai'
              : d.toLocaleDateString('vi-VN', { weekday: 'short', day: '2-digit', month: '2-digit' });
        return { iso, label };
      }),
    []
  );

  const selectedAreaName = useMemo(() => {
    if (!areaId) return 'Bất kỳ khu vực tốt nhất';
    return areas.find((a) => a.area_id === areaId)?.area_name || 'Khu vực đã chọn';
  }, [areaId, areas]);

  const validateForm = (): boolean => {
    const nextErr: Record<string, string> = {};
    if (guestName.trim().length < 2) {
      nextErr.guestName = 'Vui lòng nhập họ và tên Quý khách (tối thiểu 2 ký tự).';
    }
    if (!/^\+?[0-9() .-]{8,20}$/.test(guestPhone.trim())) {
      nextErr.guestPhone = 'Vui lòng nhập số điện thoại hợp lệ (8–20 chữ số).';
    }
    if (guestEmail.trim() && !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(guestEmail.trim())) {
      nextErr.guestEmail = 'Địa chỉ Email chưa đúng định dạng.';
    }
    if (!selectedTime) {
      nextErr.selectedTime = 'Vui lòng chọn một khung giờ còn bàn trống.';
    }
    setErrors(nextErr);
    return Object.keys(nextErr).length === 0;
  };

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!validateForm()) {
      notify('Vui lòng kiểm tra lại thông tin đặt bàn', { kind: 'error' });
      return;
    }

    setSubmitting(true);
    try {
      const res = await ApiService.createReservation({
        guest_name: guestName.trim(),
        guest_phone: guestPhone.trim(),
        guest_email: guestEmail.trim() || undefined,
        reservation_date: date,
        reservation_time: selectedTime,
        party_size: partySize,
        area_id: areaId > 0 ? areaId : null,
        occasion,
        dietary_notes: dietaryNotes.trim() || undefined,
        special_requests: specialRequests.trim() || undefined,
        items:
          attachPreorder && items.length > 0
            ? items.map((it) => ({
                product_id: it.product.product_id,
                quantity: it.quantity,
                note: it.note || undefined,
              }))
            : undefined,
      });

      setConfirmedRes(res.reservation);
      setActiveReservationCode(res.reservation_code);
      setLookupCode(res.reservation_code);
      setLookupPhone(guestPhone.trim());
      if (attachPreorder && items.length > 0) {
        clearCart();
      }
      window.scrollTo({ top: 0, behavior: 'smooth' });
      notify(`Đặt bàn thành công • Mã ${res.reservation_code}`, {
        kind: 'success',
        description: 'Yêu cầu đã đồng bộ trực tiếp sang hệ thống Lễ tân & Quản trị.',
      });
    } catch (err) {
      notify('Không thể đặt bàn', {
        kind: 'error',
        description: err instanceof Error ? err.message : 'Vui lòng thử lại.',
      });
    } finally {
      setSubmitting(false);
    }
  };

  const handleLookup = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!lookupCode.trim()) {
      notify('Vui lòng nhập mã đặt bàn (ví dụ: RSV-123456)', { kind: 'error' });
      return;
    }
    setLookingUp(true);
    try {
      const res = await ApiService.lookupReservation(lookupCode.trim(), lookupPhone.trim());
      setLookupResult(res);
    } catch (err) {
      setLookupResult(null);
      notify('Không tra cứu được mã đặt bàn', {
        kind: 'error',
        description: err instanceof Error ? err.message : 'Vui lòng kiểm tra lại mã và SĐT.',
      });
    } finally {
      setLookingUp(false);
    }
  };

  const handleCancelReservation = async (target: ReservationRecord) => {
    try {
      const res = await ApiService.cancelReservation(
        target.reservation_code,
        target.guest_phone || lookupPhone
      );
      if (confirmedRes?.reservation_code === target.reservation_code) {
        setConfirmedRes(res.reservation);
      }
      if (lookupResult?.reservation_code === target.reservation_code) {
        setLookupResult(res.reservation);
      }
      notify('Đã hủy lịch đặt bàn thành công', { kind: 'info' });
      void loadAvailability();
    } catch (err) {
      notify('Không thể hủy lịch', {
        kind: 'error',
        description: err instanceof Error ? err.message : 'Vui lòng liên hệ hotline.',
      });
    }
  };

  const renderTicketPass = (record: ReservationRecord) => {
    const st = STATUS_LABELS[record.status] || {
      label: record.status,
      color: 'var(--gold-300)',
    };
    return (
      <div className="res-pass-card">
        <div className="res-pass-card__seal">
          <CheckCircle2 size={28} color="#6ee7b7" />
          <div>
            <span className="font-mono" style={{ fontSize: '0.7rem', letterSpacing: '0.18em', color: 'var(--gold-400)' }}>
              THẺ ĐẶT BÀN ĐIỆN TỬ • {store.store_name.toUpperCase()}
            </span>
            <h2 className="font-display" style={{ fontSize: '1.9rem', lineHeight: 1.1 }}>
              {record.reservation_code}
            </h2>
          </div>
        </div>

        <div
          style={{
            marginTop: '1rem',
            padding: '0.6rem 0.9rem',
            borderRadius: '8px',
            background: 'rgba(255,255,255,0.04)',
            display: 'flex',
            justifyContent: 'space-between',
            alignItems: 'center',
            fontSize: '0.84rem',
          }}
        >
          <span>Trạng thái trực tiếp:</span>
          <strong style={{ color: st.color }}>{st.label}</strong>
        </div>

        <div className="res-pass-card__grid">
          <div>
            <span className="font-mono">THỰC KHÁCH</span>
            <strong>{record.guest_name}</strong>
            <small>{record.guest_phone}</small>
          </div>
          <div>
            <span className="font-mono">THỜI GIAN</span>
            <strong>
              {record.reservation_time} • {record.reservation_date}
            </strong>
            <small>{record.party_size} khách</small>
          </div>
          <div>
            <span className="font-mono">KHÔNG GIAN / BÀN XẾP</span>
            <strong>
              {record.table_name
                ? `${record.table_name} (${record.area_name || 'Đã xếp bàn'})`
                : record.area_name || 'Lễ tân đang chọn bàn đẹp nhất'}
            </strong>
          </div>
          {record.occasion && (
            <div>
              <span className="font-mono">DỊP ĐẶC BIỆT</span>
              <strong>{record.occasion}</strong>
            </div>
          )}
        </div>

        {record.items && record.items.length > 0 && (
          <div style={{ marginTop: '1.15rem', paddingTop: '1rem', borderTop: '1px dashed var(--gold-border)' }}>
            <div className="font-mono" style={{ fontSize: '0.72rem', color: 'var(--gold-400)', marginBottom: '0.5rem' }}>
              THỰC ĐƠN ĐẶT CHUẨN BỊ TRƯỚC ({record.items.length} MÓN)
            </div>
            {record.items.map((it, idx) => (
              <div
                key={idx}
                style={{
                  display: 'flex',
                  justifyContent: 'space-between',
                  fontSize: '0.84rem',
                  paddingBlock: '0.25rem',
                  color: 'var(--text-secondary)',
                }}
              >
                <span>
                  {Number(it.quantity)}x {it.product_name}
                </span>
                <span className="font-mono">
                  {formatCurrency(Number(it.unit_price) * Number(it.quantity))}
                </span>
              </div>
            ))}
          </div>
        )}

        <div style={{ marginTop: '1.4rem', display: 'flex', flexWrap: 'wrap', gap: '0.75rem' }}>
          {(record.status === 'PENDING' || record.status === 'CONFIRMED') && (
            <button
              type="button"
              onClick={() => handleCancelReservation(record)}
              className="btn-luxury btn-luxury--outline"
              style={{ fontSize: '0.75rem', padding: '0.62rem 1.15rem', borderColor: 'rgba(214,69,86,0.45)', color: '#f27483' }}
            >
              <XCircle size={15} /> Hủy lịch hẹn này
            </button>
          )}
          <button
            type="button"
            onClick={() => setConfirmedRes(null)}
            className="btn-luxury btn-luxury--gold"
            style={{ fontSize: '0.75rem', padding: '0.62rem 1.25rem' }}
          >
            Đặt Thêm Lịch Mới
          </button>
        </div>
      </div>
    );
  };

  return (
    <div style={{ paddingTop: 'calc(var(--header-h) + 2.5rem)', paddingBottom: '5rem' }}>
      <div className="container">
        <div style={{ display: 'flex', flexWrap: 'wrap', alignItems: 'flex-end', justifyContent: 'space-between', gap: '1.5rem', marginBottom: '2.5rem' }}>
          <SectionHeading
            as="h1"
            eyebrow="Concierge Table Reservation"
            titleLines={['Giữ Chỗ Cho Buổi Tối', 'Đáng Nhớ Của Quý Khách']}
            subtitle="Hệ thống kiểm tra bàn trống theo thời gian thực và đồng bộ trực tiếp tới bàn Lễ tân nhà hàng."
          />

          <div className="res-mode-tabs">
            <button
              type="button"
              onClick={() => setTab('BOOK')}
              className={tab === 'BOOK' ? 'is-active' : ''}
            >
              <Calendar size={15} /> Đặt bàn mới
            </button>
            <button
              type="button"
              onClick={() => setTab('LOOKUP')}
              className={tab === 'LOOKUP' ? 'is-active' : ''}
            >
              <Search size={15} /> Tra cứu mã đặt bàn
            </button>
          </div>
        </div>

        {tab === 'LOOKUP' ? (
          <div className="container--narrow" style={{ marginInline: 'auto' }}>
            <form
              onSubmit={handleLookup}
              style={{
                padding: '1.75rem',
                borderRadius: 'var(--radius-lg)',
                background: 'var(--bg-obsidian-card)',
                border: '1px solid var(--gold-border)',
                display: 'grid',
                gap: '1rem',
              }}
            >
              <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(220px, 1fr))', gap: '1rem' }}>
                <div className="field-group">
                  <label className="field-label" htmlFor="lookup-code">
                    Mã đặt bàn (RSV-XXXXXX) *
                  </label>
                  <input
                    id="lookup-code"
                    type="text"
                    value={lookupCode}
                    onChange={(e) => setLookupCode(e.target.value.toUpperCase())}
                    placeholder="Ví dụ: RSV-842910"
                    className="field-input font-mono"
                  />
                </div>
                <div className="field-group">
                  <label className="field-label" htmlFor="lookup-phone">
                    Số điện thoại đặt bàn
                  </label>
                  <input
                    id="lookup-phone"
                    type="tel"
                    value={lookupPhone}
                    onChange={(e) => setLookupPhone(e.target.value)}
                    placeholder="Nhập SĐT nếu tra cứu trên thiết bị khác"
                    className="field-input"
                  />
                </div>
              </div>
              <button
                type="submit"
                disabled={lookingUp}
                className="btn-luxury btn-luxury--gold"
                style={{ justifySelf: 'start' }}
              >
                {lookingUp && <span className="spinner" />}
                <span>Kiểm Tra Trạng Thái Đặt Bàn</span>
              </button>
            </form>

            {lookupResult && (
              <div style={{ marginTop: '1.75rem' }}>{renderTicketPass(lookupResult)}</div>
            )}
          </div>
        ) : confirmedRes ? (
          <div className="container--narrow" style={{ marginInline: 'auto' }}>
            {renderTicketPass(confirmedRes)}
          </div>
        ) : (
          <form onSubmit={handleSubmit} className="res-booking-layout" noValidate>
            {/* LEFT: 3-Step Interactive Configurator */}
            <div className="res-steps-col">
              {/* STEP 1: Date & Guests */}
              <Reveal>
                <div className="res-step-box">
                  <div className="res-step-box__header">
                    <span className="res-step-num font-mono">01</span>
                    <div>
                      <h2 className="font-display">Chọn Ngày &amp; Số Lượng Thực Khách</h2>
                      <p>Khung giờ trống sẽ được tính toán chính xác theo quy mô bàn.</p>
                    </div>
                  </div>

                  <div className="quick-dates-row">
                    {quickDates.map((qd) => (
                      <button
                        key={qd.iso}
                        type="button"
                        onClick={() => setDate(qd.iso)}
                        className={`quick-chip ${date === qd.iso ? 'is-active' : ''}`}
                      >
                        {qd.label}
                      </button>
                    ))}
                    <input
                      type="date"
                      min={getLocalIsoDate(0)}
                      value={date}
                      onChange={(e) => setDate(e.target.value)}
                      aria-label="Chọn ngày khác"
                      className="field-input font-mono"
                      style={{ width: 'auto', padding: '0.48rem 0.85rem', fontSize: '0.82rem' }}
                    />
                  </div>

                  <div className="field-label" style={{ marginTop: '1.35rem', marginBottom: '0.55rem' }}>
                    Số lượng khách ({partySize} khách)
                  </div>
                  <div className="guest-count-row">
                    {[1, 2, 3, 4, 5, 6, 8, 10, 12].map((num) => (
                      <button
                        key={num}
                        type="button"
                        onClick={() => setPartySize(num)}
                        className={`guest-pill font-mono ${partySize === num ? 'is-active' : ''}`}
                      >
                        {num}
                      </button>
                    ))}
                  </div>
                </div>
              </Reveal>

              {/* STEP 2: Dining Area & Time Slot */}
              <Reveal delayMs={90}>
                <div className="res-step-box">
                  <div className="res-step-box__header">
                    <span className="res-step-num font-mono">02</span>
                    <div>
                      <h2 className="font-display">Không Gian &amp; Khung Giờ Đón Khách</h2>
                      <p>Tất cả khung giờ sáng đèn đều đang sẵn sàng phục vụ Quý khách.</p>
                    </div>
                  </div>

                  <div className="field-label" style={{ marginBottom: '0.55rem' }}>
                    Không gian ưu tiên
                  </div>
                  <div className="area-select-grid">
                    <button
                      type="button"
                      onClick={() => setAreaId(0)}
                      className={`area-choice ${areaId === 0 ? 'is-active' : ''}`}
                    >
                      <strong>Lễ tân gợi ý vị trí đẹp nhất</strong>
                      <span>Tối ưu tầm nhìn &amp; sự riêng tư</span>
                    </button>
                    {areas.map((a) => (
                      <button
                        key={a.area_id}
                        type="button"
                        onClick={() => setAreaId(a.area_id)}
                        className={`area-choice ${areaId === a.area_id ? 'is-active' : ''}`}
                      >
                        <strong>{a.area_name}</strong>
                        <span>{a.ambiance_tag || a.description || 'Không gian sang trọng'}</span>
                      </button>
                    ))}
                  </div>

                  <div className="field-label" style={{ marginTop: '1.4rem', marginBottom: '0.65rem' }}>
                    Chọn khung giờ {loadingSlots ? '(Đang kiểm tra bàn trống...)' : ''}
                  </div>
                  <div className="time-slots-grid">
                    {slots.map((slot) => {
                      const active = selectedTime === slot.time;
                      return (
                        <button
                          key={slot.time}
                          type="button"
                          disabled={!slot.available}
                          onClick={() => setSelectedTime(slot.time)}
                          className={`time-slot-btn font-mono ${active ? 'is-active' : ''}`}
                        >
                          <span className="time-slot-btn__time">{slot.time}</span>
                          <span className="time-slot-btn__sub">
                            {!slot.available
                              ? slot.is_past
                                ? 'Đã qua'
                                : 'Hết chỗ'
                              : slot.period_label}
                          </span>
                        </button>
                      );
                    })}
                  </div>
                  {errors.selectedTime && (
                    <p className="field-error" style={{ marginTop: '0.5rem' }}>
                      {errors.selectedTime}
                    </p>
                  )}
                </div>
              </Reveal>

              {/* STEP 3: Guest Details & Special Requests */}
              <Reveal delayMs={160}>
                <div className="res-step-box">
                  <div className="res-step-box__header">
                    <span className="res-step-num font-mono">03</span>
                    <div>
                      <h2 className="font-display">Thông Tin Thực Khách &amp; Cá Nhân Hóa</h2>
                      <p>Giúp đội ngũ Quản gia chuẩn bị chu đáo nhất trước khi Quý khách tới.</p>
                    </div>
                  </div>

                  <div className="res-fields-grid">
                    <div className="field-group">
                      <label className="field-label" htmlFor="res-name">
                        Danh xưng &amp; Họ tên *
                      </label>
                      <input
                        id="res-name"
                        type="text"
                        value={guestName}
                        onChange={(e) => setGuestName(e.target.value)}
                        placeholder="Ví dụ: Anh Minh Quân / Chị Lan Khuê"
                        className={`field-input ${errors.guestName ? 'field-input--error' : ''}`}
                      />
                      {errors.guestName && <span className="field-error">{errors.guestName}</span>}
                    </div>

                    <div className="field-group">
                      <label className="field-label" htmlFor="res-phone">
                        Số điện thoại xác nhận *
                      </label>
                      <input
                        id="res-phone"
                        type="tel"
                        value={guestPhone}
                        onChange={(e) => setGuestPhone(e.target.value)}
                        placeholder="090x xxx xxx"
                        className={`field-input ${errors.guestPhone ? 'field-input--error' : ''}`}
                      />
                      {errors.guestPhone && <span className="field-error">{errors.guestPhone}</span>}
                    </div>

                    <div className="field-group" style={{ gridColumn: '1 / -1' }}>
                      <label className="field-label" htmlFor="res-email">
                        Email nhận thiệp xác nhận (Tùy chọn)
                      </label>
                      <input
                        id="res-email"
                        type="email"
                        value={guestEmail}
                        onChange={(e) => setGuestEmail(e.target.value)}
                        placeholder="guest@domain.com"
                        className={`field-input ${errors.guestEmail ? 'field-input--error' : ''}`}
                      />
                      {errors.guestEmail && <span className="field-error">{errors.guestEmail}</span>}
                    </div>
                  </div>

                  <div className="field-label" style={{ marginTop: '1.25rem', marginBottom: '0.55rem' }}>
                    Dịp dùng bữa
                  </div>
                  <div style={{ display: 'flex', flexWrap: 'wrap', gap: '0.5rem' }}>
                    {OCCASIONS.map((occ) => (
                      <button
                        key={occ}
                        type="button"
                        onClick={() => setOccasion(occ)}
                        className={`quick-chip ${occasion === occ ? 'is-active' : ''}`}
                      >
                        {occ}
                      </button>
                    ))}
                  </div>

                  <div className="field-group" style={{ marginTop: '1.2rem' }}>
                    <label className="field-label" htmlFor="res-dietary">
                      Lưu ý dị ứng thực phẩm / Khẩu vị
                    </label>
                    <input
                      id="res-dietary"
                      type="text"
                      value={dietaryNotes}
                      onChange={(e) => setDietaryNotes(e.target.value)}
                      placeholder="Ví dụ: Dị ứng đậu phộng, có 1 khách ăn chay..."
                      className="field-input"
                    />
                  </div>

                  <div className="field-group" style={{ marginTop: '1rem' }}>
                    <label className="field-label" htmlFor="res-notes">
                      Yêu cầu trang trí / Bàn cửa sổ / Rượu vang mở thở trước
                    </label>
                    <textarea
                      id="res-notes"
                      rows={3}
                      value={specialRequests}
                      onChange={(e) => setSpecialRequests(e.target.value)}
                      placeholder="Nhập yêu cầu riêng của Quý khách..."
                      className="field-input"
                    />
                  </div>
                </div>
              </Reveal>
            </div>

            {/* RIGHT: Sticky Embossed Invitation Summary */}
            <aside className="res-summary-col">
              <div className="res-invitation-card">
                <div className="font-mono" style={{ fontSize: '0.68rem', letterSpacing: '0.22em', color: 'var(--gold-400)' }}>
                  PHIẾU TÓM TẮT ĐẶT BÀN
                </div>
                <h3 className="font-display" style={{ fontSize: '1.9rem', marginTop: '0.3rem' }}>
                  {store.store_name}
                </h3>
                <p style={{ fontSize: '0.82rem', color: 'var(--text-muted)', marginTop: '0.15rem' }}>
                  {store.address}
                </p>

                <div className="res-invitation-card__rows">
                  <div>
                    <Calendar size={15} color="var(--gold-400)" />
                    <span>Ngày hẹn:</span>
                    <strong className="font-mono">{date}</strong>
                  </div>
                  <div>
                    <Clock size={15} color="var(--gold-400)" />
                    <span>Khung giờ:</span>
                    <strong className="font-mono">{selectedTime || '--:--'}</strong>
                  </div>
                  <div>
                    <Users size={15} color="var(--gold-400)" />
                    <span>Số lượng:</span>
                    <strong>{partySize} thực khách</strong>
                  </div>
                  <div>
                    <MapPin size={15} color="var(--gold-400)" />
                    <span>Không gian:</span>
                    <strong>{selectedAreaName}</strong>
                  </div>
                  <div>
                    <Sparkles size={15} color="var(--gold-400)" />
                    <span>Dịp:</span>
                    <strong>{occasion}</strong>
                  </div>
                </div>

                {/* Optional Pre-ordered Dishes from Tasting Tray */}
                {items.length > 0 ? (
                  <div
                    style={{
                      marginTop: '1.2rem',
                      padding: '0.9rem',
                      borderRadius: '10px',
                      background: 'rgba(200, 164, 107, 0.08)',
                      border: '1px solid var(--gold-border)',
                    }}
                  >
                    <label style={{ display: 'flex', alignItems: 'center', gap: '0.55rem', fontSize: '0.82rem', fontWeight: 600, cursor: 'pointer' }}>
                      <input
                        type="checkbox"
                        checked={attachPreorder}
                        onChange={(e) => setAttachPreorder(e.target.checked)}
                      />
                      <span>Đính kèm {items.length} món trong Khay đặt trước</span>
                    </label>
                    {attachPreorder && (
                      <div className="font-mono" style={{ fontSize: '0.76rem', color: 'var(--gold-300)', marginTop: '0.35rem' }}>
                        Tạm tính món đặt trước: {formatCurrency(subtotal)}
                      </div>
                    )}
                  </div>
                ) : (
                  <Link
                    to="/menu"
                    style={{
                      marginTop: '1.1rem',
                      display: 'inline-flex',
                      alignItems: 'center',
                      gap: '0.45rem',
                      fontSize: '0.8rem',
                      color: 'var(--gold-300)',
                    }}
                  >
                    <Utensils size={14} /> Muốn chọn sẵn món ăn trước? Mở Thực đơn →
                  </Link>
                )}

                <button
                  type="submit"
                  disabled={submitting}
                  className="btn-luxury btn-luxury--gold"
                  style={{ width: '100%', marginTop: '1.5rem' }}
                >
                  {submitting && <span className="spinner" />}
                  <span>Xác Nhận Đặt Bàn Ngay</span>
                </button>

                <p style={{ fontSize: '0.74rem', color: 'var(--text-muted)', textAlign: 'center', marginTop: '0.8rem', lineHeight: 1.5 }}>
                  Không thu phí giữ chỗ trực tuyến. Bàn được giữ tối đa 20 phút kể từ giờ hẹn.
                </p>
              </div>
            </aside>
          </form>
        )}
      </div>

      <style>{`
        .res-mode-tabs {
          display: inline-flex;
          padding: 0.3rem;
          border-radius: 99px;
          background: rgba(255, 255, 255, 0.04);
          border: 1px solid var(--border-strong);
          gap: 0.35rem;
        }
        .res-mode-tabs button {
          display: inline-flex;
          align-items: center;
          gap: 0.45rem;
          padding: 0.55rem 1.1rem;
          border-radius: 99px;
          font-size: 0.8rem;
          font-weight: 600;
          color: var(--text-secondary);
        }
        .res-mode-tabs button.is-active {
          background: var(--gold-400);
          color: #120e0c;
        }
        .res-booking-layout {
          display: grid;
          grid-template-columns: 1.35fr 0.75fr;
          gap: 2.25rem;
          align-items: start;
        }
        .res-steps-col {
          display: flex;
          flex-direction: column;
          gap: 1.75rem;
        }
        .res-step-box {
          padding: clamp(1.4rem, 3vw, 2.1rem);
          border-radius: var(--radius-lg);
          background: var(--bg-obsidian-card);
          border: 1px solid var(--border-subtle);
        }
        .res-step-box__header {
          display: flex;
          align-items: flex-start;
          gap: 1rem;
          margin-bottom: 1.4rem;
        }
        .res-step-num {
          width: 34px;
          height: 34px;
          border-radius: 50%;
          border: 1px solid var(--gold-border-strong);
          color: var(--gold-300);
          font-size: 0.78rem;
          display: grid;
          place-items: center;
          flex-shrink: 0;
        }
        .res-step-box__header h2 {
          font-size: 1.65rem;
          line-height: 1.18;
        }
        .res-step-box__header p {
          font-size: 0.85rem;
          color: var(--text-muted);
          margin-top: 0.2rem;
        }
        .quick-dates-row {
          display: flex;
          flex-wrap: wrap;
          gap: 0.55rem;
          align-items: center;
        }
        .quick-chip {
          padding: 0.52rem 0.95rem;
          border-radius: 99px;
          font-size: 0.82rem;
          border: 1px solid var(--border-strong);
          background: rgba(255, 255, 255, 0.03);
          color: var(--text-secondary);
          transition: all 0.2s ease;
        }
        .quick-chip.is-active {
          border-color: var(--gold-400);
          background: rgba(200, 164, 107, 0.18);
          color: var(--gold-200);
          font-weight: 600;
        }
        .guest-count-row {
          display: flex;
          flex-wrap: wrap;
          gap: 0.5rem;
        }
        .guest-pill {
          width: 44px;
          height: 44px;
          border-radius: 50%;
          border: 1px solid var(--border-strong);
          background: rgba(255, 255, 255, 0.03);
          font-size: 0.88rem;
          display: grid;
          place-items: center;
          transition: all 0.2s ease;
        }
        .guest-pill.is-active {
          background: var(--gold-400);
          border-color: var(--gold-400);
          color: #120e0c;
          font-weight: 700;
        }
        .area-select-grid {
          display: grid;
          grid-template-columns: repeat(auto-fit, minmax(200px, 1fr));
          gap: 0.75rem;
        }
        .area-choice {
          text-align: left;
          padding: 0.9rem 1rem;
          border-radius: 12px;
          border: 1px solid var(--border-strong);
          background: rgba(255, 255, 255, 0.025);
          display: flex;
          flex-direction: column;
          gap: 0.25rem;
          transition: all 0.25s ease;
        }
        .area-choice strong {
          font-size: 0.9rem;
          color: var(--text-primary);
        }
        .area-choice span {
          font-size: 0.76rem;
          color: var(--text-muted);
          display: -webkit-box;
          -webkit-line-clamp: 2;
          -webkit-box-orient: vertical;
          overflow: hidden;
        }
        .area-choice.is-active {
          border-color: var(--gold-400);
          background: rgba(200, 164, 107, 0.14);
        }
        .time-slots-grid {
          display: grid;
          grid-template-columns: repeat(auto-fill, minmax(98px, 1fr));
          gap: 0.6rem;
        }
        .time-slot-btn {
          padding: 0.65rem 0.5rem;
          border-radius: 10px;
          border: 1px solid var(--border-strong);
          background: rgba(255, 255, 255, 0.03);
          display: flex;
          flex-direction: column;
          align-items: center;
          gap: 0.15rem;
          transition: all 0.2s ease;
        }
        .time-slot-btn__time {
          font-size: 0.92rem;
          font-weight: 600;
        }
        .time-slot-btn__sub {
          font-size: 0.66rem;
          color: var(--text-muted);
        }
        .time-slot-btn.is-active {
          background: var(--gold-400);
          border-color: var(--gold-400);
          color: #120e0c;
        }
        .time-slot-btn.is-active .time-slot-btn__sub {
          color: #2b211b;
        }
        .time-slot-btn:disabled {
          opacity: 0.32;
          cursor: not-allowed;
          text-decoration: line-through;
        }
        .res-fields-grid {
          display: grid;
          grid-template-columns: 1fr 1fr;
          gap: 1rem;
        }
        .res-summary-col {
          position: sticky;
          top: calc(var(--header-h) + 1.5rem);
        }
        .res-invitation-card {
          padding: 1.85rem;
          border-radius: var(--radius-lg);
          background: linear-gradient(165deg, #1b1614 0%, #110e0c 100%);
          border: 1px solid var(--gold-border-strong);
          box-shadow: var(--shadow-luxury);
        }
        .res-invitation-card__rows {
          margin-top: 1.4rem;
          padding-top: 1.1rem;
          border-top: 1px solid var(--border-subtle);
          display: grid;
          gap: 0.85rem;
        }
        .res-invitation-card__rows > div {
          display: flex;
          align-items: center;
          gap: 0.6rem;
          font-size: 0.86rem;
        }
        .res-invitation-card__rows span {
          color: var(--text-muted);
        }
        .res-invitation-card__rows strong {
          margin-left: auto;
          text-align: right;
          color: var(--text-primary);
        }
        .res-pass-card {
          padding: clamp(1.6rem, 4vw, 2.5rem);
          border-radius: var(--radius-lg);
          background: linear-gradient(160deg, #1a1513 0%, #100d0c 100%);
          border: 1px solid var(--gold-border-strong);
          box-shadow: var(--shadow-luxury);
        }
        .res-pass-card__seal {
          display: flex;
          align-items: center;
          gap: 1rem;
        }
        .res-pass-card__grid {
          margin-top: 1.35rem;
          display: grid;
          grid-template-columns: repeat(auto-fit, minmax(200px, 1fr));
          gap: 1.1rem;
        }
        .res-pass-card__grid > div {
          padding: 0.9rem 1rem;
          border-radius: 10px;
          background: rgba(255, 255, 255, 0.03);
          border: 1px solid var(--border-subtle);
          display: flex;
          flex-direction: column;
          gap: 0.2rem;
        }
        .res-pass-card__grid span {
          font-size: 0.68rem;
          letter-spacing: 0.16em;
          color: var(--gold-400);
        }
        .res-pass-card__grid small {
          color: var(--text-muted);
          font-size: 0.8rem;
        }

        @media (max-width: 980px) {
          .res-booking-layout {
            grid-template-columns: 1fr;
          }
          .res-summary-col {
            position: static;
          }
        }
        @media (max-width: 600px) {
          .res-fields-grid {
            grid-template-columns: 1fr;
          }
        }
      `}</style>
    </div>
  );
}
