import{u as ve,a as fe,b as ye,A as j,j as e,S as je,R as E,f as Q}from"./index-CPFmzfEG.js";import{h as Ne,r as t,L as ke}from"./vendor-Dm2XVCt7.js";import{r as X,t as _e,d as Se,p as Te,M as Ce,S as we,o as ze,C as Re,v as Ke}from"./icons-Bw3THLDT.js";const Ee=["Bữa tối thân mật","Kỷ niệm ngày cưới / Hẹn hò","Tiệc sinh nhật","Tiếp đón đối tác","Chef Tasting Menu"];function L(b=0){const l=new Date;l.setDate(l.getDate()+b);const v=l.getFullYear(),f=String(l.getMonth()+1).padStart(2,"0"),d=String(l.getDate()).padStart(2,"0");return`${v}-${f}-${d}`}const Le={PENDING:{label:"Chờ Lễ tân xác nhận",color:"#f2b866"},CONFIRMED:{label:"Đã xác nhận & giữ bàn",color:"#6ee7b7"},SEATED:{label:"Đang phục vụ tại bàn",color:"#6ee7b7"},COMPLETED:{label:"Đã hoàn tất bữa tiệc",color:"var(--gold-300)"},CANCELLED:{label:"Đã hủy lịch",color:"#f27483"},NO_SHOW:{label:"Quá giờ hẹn",color:"#f27483"}};function Oe(){const[b]=Ne(),{store:l,areas:v,lastReservationUpdateTick:f}=ve(),{items:d,subtotal:W,clearCart:Y,activeReservationCode:J,setActiveReservationCode:Z}=fe(),{notify:c}=ye(),[T,B]=t.useState("BOOK"),[m,P]=t.useState(()=>L(0)),[h,ee]=t.useState(2),[n,D]=t.useState(()=>{const s=Number(b.get("area")||0);return Number.isFinite(s)&&s>0?s:0}),[g,O]=t.useState(()=>b.get("time")||"19:00"),[C,se]=t.useState(()=>b.get("occasion")||"Bữa tối thân mật"),[w,re]=t.useState(""),[p,te]=t.useState(""),[N,ae]=t.useState(""),[H,ie]=t.useState(""),[I,ne]=t.useState(""),[k,le]=t.useState(!0),[i,oe]=t.useState({}),[de,ce]=t.useState([]),[me,A]=t.useState(!0),[M,$]=t.useState(!1),[u,_]=t.useState(null),[z,V]=t.useState(()=>J||""),[y,q]=t.useState(""),[x,S]=t.useState(null),[U,F]=t.useState(!1),R=t.useCallback(async()=>{A(!0);try{const r=(await j.getReservationAvailability({date:m,party_size:h,area_id:n>0?n:null})).slots||[];if(ce(r),!r.find(o=>o.time===g&&o.available)){const o=r.find(K=>K.available);o&&O(o.time)}}catch{}finally{A(!1)}},[m,h,n,g]);t.useEffect(()=>{R()},[R,f]),t.useEffect(()=>{const s=u?.reservation_code||x?.reservation_code;!s||f===0||j.lookupReservation(s,p||y).then(r=>{u?.reservation_code===r.reservation_code&&_(r),x?.reservation_code===r.reservation_code&&S(r)}).catch(()=>{})},[f,u?.reservation_code,x?.reservation_code,p,y]);const he=t.useMemo(()=>Array.from({length:5}).map((s,r)=>{const a=L(r),o=new Date(`${a}T12:00:00`),K=r===0?"Hôm nay":r===1?"Ngày mai":o.toLocaleDateString("vi-VN",{weekday:"short",day:"2-digit",month:"2-digit"});return{iso:a,label:K}}),[]),ge=t.useMemo(()=>n?v.find(s=>s.area_id===n)?.area_name||"Khu vực đã chọn":"Bất kỳ khu vực tốt nhất",[n,v]),pe=()=>{const s={};return w.trim().length<2&&(s.guestName="Vui lòng nhập họ và tên Quý khách (tối thiểu 2 ký tự)."),/^\+?[0-9() .-]{8,20}$/.test(p.trim())||(s.guestPhone="Vui lòng nhập số điện thoại hợp lệ (8–20 chữ số)."),N.trim()&&!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(N.trim())&&(s.guestEmail="Địa chỉ Email chưa đúng định dạng."),g||(s.selectedTime="Vui lòng chọn một khung giờ còn bàn trống."),oe(s),Object.keys(s).length===0},ue=async s=>{if(s.preventDefault(),!pe()){c("Vui lòng kiểm tra lại thông tin đặt bàn",{kind:"error"});return}$(!0);try{const r=await j.createReservation({guest_name:w.trim(),guest_phone:p.trim(),guest_email:N.trim()||void 0,reservation_date:m,reservation_time:g,party_size:h,area_id:n>0?n:null,occasion:C,dietary_notes:H.trim()||void 0,special_requests:I.trim()||void 0,items:k&&d.length>0?d.map(a=>({product_id:a.product.product_id,quantity:a.quantity,note:a.note||void 0})):void 0});_(r.reservation),Z(r.reservation_code),V(r.reservation_code),q(p.trim()),k&&d.length>0&&Y(),window.scrollTo({top:0,behavior:"smooth"}),c(`Đặt bàn thành công • Mã ${r.reservation_code}`,{kind:"success",description:"Yêu cầu đã đồng bộ trực tiếp sang hệ thống Lễ tân & Quản trị."})}catch(r){c("Không thể đặt bàn",{kind:"error",description:r instanceof Error?r.message:"Vui lòng thử lại."})}finally{$(!1)}},xe=async s=>{if(s.preventDefault(),!z.trim()){c("Vui lòng nhập mã đặt bàn (ví dụ: RSV-123456)",{kind:"error"});return}F(!0);try{const r=await j.lookupReservation(z.trim(),y.trim());S(r)}catch(r){S(null),c("Không tra cứu được mã đặt bàn",{kind:"error",description:r instanceof Error?r.message:"Vui lòng kiểm tra lại mã và SĐT."})}finally{F(!1)}},be=async s=>{try{const r=await j.cancelReservation(s.reservation_code,s.guest_phone||y);u?.reservation_code===s.reservation_code&&_(r.reservation),x?.reservation_code===s.reservation_code&&S(r.reservation),c("Đã hủy lịch đặt bàn thành công",{kind:"info"}),R()}catch(r){c("Không thể hủy lịch",{kind:"error",description:r instanceof Error?r.message:"Vui lòng liên hệ hotline."})}},G=s=>{const r=Le[s.status]||{label:s.status,color:"var(--gold-300)"};return e.jsxs("div",{className:"res-pass-card",children:[e.jsxs("div",{className:"res-pass-card__seal",children:[e.jsx(Re,{size:28,color:"#6ee7b7"}),e.jsxs("div",{children:[e.jsxs("span",{className:"font-mono",style:{fontSize:"0.7rem",letterSpacing:"0.18em",color:"var(--gold-400)"},children:["THẺ ĐẶT BÀN ĐIỆN TỬ • ",l.store_name.toUpperCase()]}),e.jsx("h2",{className:"font-display",style:{fontSize:"1.9rem",lineHeight:1.1},children:s.reservation_code})]})]}),e.jsxs("div",{style:{marginTop:"1rem",padding:"0.6rem 0.9rem",borderRadius:"8px",background:"rgba(255,255,255,0.04)",display:"flex",justifyContent:"space-between",alignItems:"center",fontSize:"0.84rem"},children:[e.jsx("span",{children:"Trạng thái trực tiếp:"}),e.jsx("strong",{style:{color:r.color},children:r.label})]}),e.jsxs("div",{className:"res-pass-card__grid",children:[e.jsxs("div",{children:[e.jsx("span",{className:"font-mono",children:"THỰC KHÁCH"}),e.jsx("strong",{children:s.guest_name}),e.jsx("small",{children:s.guest_phone})]}),e.jsxs("div",{children:[e.jsx("span",{className:"font-mono",children:"THỜI GIAN"}),e.jsxs("strong",{children:[s.reservation_time," • ",s.reservation_date]}),e.jsxs("small",{children:[s.party_size," khách"]})]}),e.jsxs("div",{children:[e.jsx("span",{className:"font-mono",children:"KHÔNG GIAN / BÀN XẾP"}),e.jsx("strong",{children:s.table_name?`${s.table_name} (${s.area_name||"Đã xếp bàn"})`:s.area_name||"Lễ tân đang chọn bàn đẹp nhất"})]}),s.occasion&&e.jsxs("div",{children:[e.jsx("span",{className:"font-mono",children:"DỊP ĐẶC BIỆT"}),e.jsx("strong",{children:s.occasion})]})]}),s.items&&s.items.length>0&&e.jsxs("div",{style:{marginTop:"1.15rem",paddingTop:"1rem",borderTop:"1px dashed var(--gold-border)"},children:[e.jsxs("div",{className:"font-mono",style:{fontSize:"0.72rem",color:"var(--gold-400)",marginBottom:"0.5rem"},children:["THỰC ĐƠN ĐẶT CHUẨN BỊ TRƯỚC (",s.items.length," MÓN)"]}),s.items.map((a,o)=>e.jsxs("div",{style:{display:"flex",justifyContent:"space-between",fontSize:"0.84rem",paddingBlock:"0.25rem",color:"var(--text-secondary)"},children:[e.jsxs("span",{children:[Number(a.quantity),"x ",a.product_name]}),e.jsx("span",{className:"font-mono",children:Q(Number(a.unit_price)*Number(a.quantity))})]},o))]}),e.jsxs("div",{style:{marginTop:"1.4rem",display:"flex",flexWrap:"wrap",gap:"0.75rem"},children:[(s.status==="PENDING"||s.status==="CONFIRMED")&&e.jsxs("button",{type:"button",onClick:()=>be(s),className:"btn-luxury btn-luxury--outline",style:{fontSize:"0.75rem",padding:"0.62rem 1.15rem",borderColor:"rgba(214,69,86,0.45)",color:"#f27483"},children:[e.jsx(Ke,{size:15})," Hủy lịch hẹn này"]}),e.jsx("button",{type:"button",onClick:()=>_(null),className:"btn-luxury btn-luxury--gold",style:{fontSize:"0.75rem",padding:"0.62rem 1.25rem"},children:"Đặt Thêm Lịch Mới"})]})]})};return e.jsxs("div",{style:{paddingTop:"calc(var(--header-h) + 2.5rem)",paddingBottom:"5rem"},children:[e.jsxs("div",{className:"container",children:[e.jsxs("div",{style:{display:"flex",flexWrap:"wrap",alignItems:"flex-end",justifyContent:"space-between",gap:"1.5rem",marginBottom:"2.5rem"},children:[e.jsx(je,{as:"h1",eyebrow:"Concierge Table Reservation",titleLines:["Giữ Chỗ Cho Buổi Tối","Đáng Nhớ Của Quý Khách"],subtitle:"Hệ thống kiểm tra bàn trống theo thời gian thực và đồng bộ trực tiếp tới bàn Lễ tân nhà hàng."}),e.jsxs("div",{className:"res-mode-tabs",children:[e.jsxs("button",{type:"button",onClick:()=>B("BOOK"),className:T==="BOOK"?"is-active":"",children:[e.jsx(X,{size:15})," Đặt bàn mới"]}),e.jsxs("button",{type:"button",onClick:()=>B("LOOKUP"),className:T==="LOOKUP"?"is-active":"",children:[e.jsx(_e,{size:15})," Tra cứu mã đặt bàn"]})]})]}),T==="LOOKUP"?e.jsxs("div",{className:"container--narrow",style:{marginInline:"auto"},children:[e.jsxs("form",{onSubmit:xe,style:{padding:"1.75rem",borderRadius:"var(--radius-lg)",background:"var(--bg-obsidian-card)",border:"1px solid var(--gold-border)",display:"grid",gap:"1rem"},children:[e.jsxs("div",{style:{display:"grid",gridTemplateColumns:"repeat(auto-fit, minmax(220px, 1fr))",gap:"1rem"},children:[e.jsxs("div",{className:"field-group",children:[e.jsx("label",{className:"field-label",htmlFor:"lookup-code",children:"Mã đặt bàn (RSV-XXXXXX) *"}),e.jsx("input",{id:"lookup-code",type:"text",value:z,onChange:s=>V(s.target.value.toUpperCase()),placeholder:"Ví dụ: RSV-842910",className:"field-input font-mono"})]}),e.jsxs("div",{className:"field-group",children:[e.jsx("label",{className:"field-label",htmlFor:"lookup-phone",children:"Số điện thoại đặt bàn"}),e.jsx("input",{id:"lookup-phone",type:"tel",value:y,onChange:s=>q(s.target.value),placeholder:"Nhập SĐT nếu tra cứu trên thiết bị khác",className:"field-input"})]})]}),e.jsxs("button",{type:"submit",disabled:U,className:"btn-luxury btn-luxury--gold",style:{justifySelf:"start"},children:[U&&e.jsx("span",{className:"spinner"}),e.jsx("span",{children:"Kiểm Tra Trạng Thái Đặt Bàn"})]})]}),x&&e.jsx("div",{style:{marginTop:"1.75rem"},children:G(x)})]}):u?e.jsx("div",{className:"container--narrow",style:{marginInline:"auto"},children:G(u)}):e.jsxs("form",{onSubmit:ue,className:"res-booking-layout",noValidate:!0,children:[e.jsxs("div",{className:"res-steps-col",children:[e.jsx(E,{children:e.jsxs("div",{className:"res-step-box",children:[e.jsxs("div",{className:"res-step-box__header",children:[e.jsx("span",{className:"res-step-num font-mono",children:"01"}),e.jsxs("div",{children:[e.jsx("h2",{className:"font-display",children:"Chọn Ngày & Số Lượng Thực Khách"}),e.jsx("p",{children:"Khung giờ trống sẽ được tính toán chính xác theo quy mô bàn."})]})]}),e.jsxs("div",{className:"quick-dates-row",children:[he.map(s=>e.jsx("button",{type:"button",onClick:()=>P(s.iso),className:`quick-chip ${m===s.iso?"is-active":""}`,children:s.label},s.iso)),e.jsx("input",{type:"date",min:L(0),value:m,onChange:s=>P(s.target.value),"aria-label":"Chọn ngày khác",className:"field-input font-mono",style:{width:"auto",padding:"0.48rem 0.85rem",fontSize:"0.82rem"}})]}),e.jsxs("div",{className:"field-label",style:{marginTop:"1.35rem",marginBottom:"0.55rem"},children:["Số lượng khách (",h," khách)"]}),e.jsx("div",{className:"guest-count-row",children:[1,2,3,4,5,6,8,10,12].map(s=>e.jsx("button",{type:"button",onClick:()=>ee(s),className:`guest-pill font-mono ${h===s?"is-active":""}`,children:s},s))})]})}),e.jsx(E,{delayMs:90,children:e.jsxs("div",{className:"res-step-box",children:[e.jsxs("div",{className:"res-step-box__header",children:[e.jsx("span",{className:"res-step-num font-mono",children:"02"}),e.jsxs("div",{children:[e.jsx("h2",{className:"font-display",children:"Không Gian & Khung Giờ Đón Khách"}),e.jsx("p",{children:"Tất cả khung giờ sáng đèn đều đang sẵn sàng phục vụ Quý khách."})]})]}),e.jsx("div",{className:"field-label",style:{marginBottom:"0.55rem"},children:"Không gian ưu tiên"}),e.jsxs("div",{className:"area-select-grid",children:[e.jsxs("button",{type:"button",onClick:()=>D(0),className:`area-choice ${n===0?"is-active":""}`,children:[e.jsx("strong",{children:"Lễ tân gợi ý vị trí đẹp nhất"}),e.jsx("span",{children:"Tối ưu tầm nhìn & sự riêng tư"})]}),v.map(s=>e.jsxs("button",{type:"button",onClick:()=>D(s.area_id),className:`area-choice ${n===s.area_id?"is-active":""}`,children:[e.jsx("strong",{children:s.area_name}),e.jsx("span",{children:s.ambiance_tag||s.description||"Không gian sang trọng"})]},s.area_id))]}),e.jsxs("div",{className:"field-label",style:{marginTop:"1.4rem",marginBottom:"0.65rem"},children:["Chọn khung giờ ",me?"(Đang kiểm tra bàn trống...)":""]}),e.jsx("div",{className:"time-slots-grid",children:de.map(s=>{const r=g===s.time;return e.jsxs("button",{type:"button",disabled:!s.available,onClick:()=>O(s.time),className:`time-slot-btn font-mono ${r?"is-active":""}`,children:[e.jsx("span",{className:"time-slot-btn__time",children:s.time}),e.jsx("span",{className:"time-slot-btn__sub",children:s.available?s.period_label:s.is_past?"Đã qua":"Hết chỗ"})]},s.time)})}),i.selectedTime&&e.jsx("p",{className:"field-error",style:{marginTop:"0.5rem"},children:i.selectedTime})]})}),e.jsx(E,{delayMs:160,children:e.jsxs("div",{className:"res-step-box",children:[e.jsxs("div",{className:"res-step-box__header",children:[e.jsx("span",{className:"res-step-num font-mono",children:"03"}),e.jsxs("div",{children:[e.jsx("h2",{className:"font-display",children:"Thông Tin Thực Khách & Cá Nhân Hóa"}),e.jsx("p",{children:"Giúp đội ngũ Quản gia chuẩn bị chu đáo nhất trước khi Quý khách tới."})]})]}),e.jsxs("div",{className:"res-fields-grid",children:[e.jsxs("div",{className:"field-group",children:[e.jsx("label",{className:"field-label",htmlFor:"res-name",children:"Danh xưng & Họ tên *"}),e.jsx("input",{id:"res-name",type:"text",value:w,onChange:s=>re(s.target.value),placeholder:"Ví dụ: Anh Minh Quân / Chị Lan Khuê",className:`field-input ${i.guestName?"field-input--error":""}`}),i.guestName&&e.jsx("span",{className:"field-error",children:i.guestName})]}),e.jsxs("div",{className:"field-group",children:[e.jsx("label",{className:"field-label",htmlFor:"res-phone",children:"Số điện thoại xác nhận *"}),e.jsx("input",{id:"res-phone",type:"tel",value:p,onChange:s=>te(s.target.value),placeholder:"090x xxx xxx",className:`field-input ${i.guestPhone?"field-input--error":""}`}),i.guestPhone&&e.jsx("span",{className:"field-error",children:i.guestPhone})]}),e.jsxs("div",{className:"field-group",style:{gridColumn:"1 / -1"},children:[e.jsx("label",{className:"field-label",htmlFor:"res-email",children:"Email nhận thiệp xác nhận (Tùy chọn)"}),e.jsx("input",{id:"res-email",type:"email",value:N,onChange:s=>ae(s.target.value),placeholder:"guest@domain.com",className:`field-input ${i.guestEmail?"field-input--error":""}`}),i.guestEmail&&e.jsx("span",{className:"field-error",children:i.guestEmail})]})]}),e.jsx("div",{className:"field-label",style:{marginTop:"1.25rem",marginBottom:"0.55rem"},children:"Dịp dùng bữa"}),e.jsx("div",{style:{display:"flex",flexWrap:"wrap",gap:"0.5rem"},children:Ee.map(s=>e.jsx("button",{type:"button",onClick:()=>se(s),className:`quick-chip ${C===s?"is-active":""}`,children:s},s))}),e.jsxs("div",{className:"field-group",style:{marginTop:"1.2rem"},children:[e.jsx("label",{className:"field-label",htmlFor:"res-dietary",children:"Lưu ý dị ứng thực phẩm / Khẩu vị"}),e.jsx("input",{id:"res-dietary",type:"text",value:H,onChange:s=>ie(s.target.value),placeholder:"Ví dụ: Dị ứng đậu phộng, có 1 khách ăn chay...",className:"field-input"})]}),e.jsxs("div",{className:"field-group",style:{marginTop:"1rem"},children:[e.jsx("label",{className:"field-label",htmlFor:"res-notes",children:"Yêu cầu trang trí / Bàn cửa sổ / Rượu vang mở thở trước"}),e.jsx("textarea",{id:"res-notes",rows:3,value:I,onChange:s=>ne(s.target.value),placeholder:"Nhập yêu cầu riêng của Quý khách...",className:"field-input"})]})]})})]}),e.jsx("aside",{className:"res-summary-col",children:e.jsxs("div",{className:"res-invitation-card",children:[e.jsx("div",{className:"font-mono",style:{fontSize:"0.68rem",letterSpacing:"0.22em",color:"var(--gold-400)"},children:"PHIẾU TÓM TẮT ĐẶT BÀN"}),e.jsx("h3",{className:"font-display",style:{fontSize:"1.9rem",marginTop:"0.3rem"},children:l.store_name}),e.jsx("p",{style:{fontSize:"0.82rem",color:"var(--text-muted)",marginTop:"0.15rem"},children:l.address}),e.jsxs("div",{className:"res-invitation-card__rows",children:[e.jsxs("div",{children:[e.jsx(X,{size:15,color:"var(--gold-400)"}),e.jsx("span",{children:"Ngày hẹn:"}),e.jsx("strong",{className:"font-mono",children:m})]}),e.jsxs("div",{children:[e.jsx(Se,{size:15,color:"var(--gold-400)"}),e.jsx("span",{children:"Khung giờ:"}),e.jsx("strong",{className:"font-mono",children:g||"--:--"})]}),e.jsxs("div",{children:[e.jsx(Te,{size:15,color:"var(--gold-400)"}),e.jsx("span",{children:"Số lượng:"}),e.jsxs("strong",{children:[h," thực khách"]})]}),e.jsxs("div",{children:[e.jsx(Ce,{size:15,color:"var(--gold-400)"}),e.jsx("span",{children:"Không gian:"}),e.jsx("strong",{children:ge})]}),e.jsxs("div",{children:[e.jsx(we,{size:15,color:"var(--gold-400)"}),e.jsx("span",{children:"Dịp:"}),e.jsx("strong",{children:C})]})]}),d.length>0?e.jsxs("div",{style:{marginTop:"1.2rem",padding:"0.9rem",borderRadius:"10px",background:"rgba(200, 164, 107, 0.08)",border:"1px solid var(--gold-border)"},children:[e.jsxs("label",{style:{display:"flex",alignItems:"center",gap:"0.55rem",fontSize:"0.82rem",fontWeight:600,cursor:"pointer"},children:[e.jsx("input",{type:"checkbox",checked:k,onChange:s=>le(s.target.checked)}),e.jsxs("span",{children:["Đính kèm ",d.length," món trong Khay đặt trước"]})]}),k&&e.jsxs("div",{className:"font-mono",style:{fontSize:"0.76rem",color:"var(--gold-300)",marginTop:"0.35rem"},children:["Tạm tính món đặt trước: ",Q(W)]})]}):e.jsxs(ke,{to:"/menu",style:{marginTop:"1.1rem",display:"inline-flex",alignItems:"center",gap:"0.45rem",fontSize:"0.8rem",color:"var(--gold-300)"},children:[e.jsx(ze,{size:14})," Muốn chọn sẵn món ăn trước? Mở Thực đơn →"]}),e.jsxs("button",{type:"submit",disabled:M,className:"btn-luxury btn-luxury--gold",style:{width:"100%",marginTop:"1.5rem"},children:[M&&e.jsx("span",{className:"spinner"}),e.jsx("span",{children:"Xác Nhận Đặt Bàn Ngay"})]}),e.jsx("p",{style:{fontSize:"0.74rem",color:"var(--text-muted)",textAlign:"center",marginTop:"0.8rem",lineHeight:1.5},children:"Không thu phí giữ chỗ trực tuyến. Bàn được giữ tối đa 20 phút kể từ giờ hẹn."})]})})]})]}),e.jsx("style",{children:`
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
      `})]})}export{Oe as ReservationPage};
