import{u as Ce,a as Re,b as ze,c as Be,A as _,j as e,S as Ae,E as Ee,d as Pe,g as y,R as V,h as se,e as ne,f as te}from"./index-DmJCXzIj.js";import{h as De,r as t,L as Ie}from"./vendor-Dm2XVCt7.js";import{q as ae,s as Ve,d as Ge,p as Le,M as Oe,S as $e,o as Me,C as Ke,u as We}from"./icons-BnG0QzAy.js";function G(j=0){const d=new Date;d.setDate(d.getDate()+j);const N=d.getFullYear(),k=String(d.getMonth()+1).padStart(2,"0"),c=String(d.getDate()).padStart(2,"0");return`${N}-${k}-${c}`}function Ue(){const[j]=De(),{store:d,areas:N,lastReservationUpdateTick:k}=Ce(),{items:c,subtotal:ie,clearCart:le,activeReservationCode:oe,setActiveReservationCode:de}=Re(),{notify:g}=ze(),{lang:u,tr:s,td:i,dateLocale:L}=Be(),T=t.useMemo(()=>[{de:"Abendessen mit Familie & Freunden",en:"Family & Friends Dinner",vi:"Bữa tối gia đình & bạn bè"},{de:"Romantischer Abend / Jubiläum",en:"Date Night / Anniversary",vi:"Hẹn hò / Kỷ niệm"},{de:"Geburtstagsfeier",en:"Birthday Celebration",vi:"Tiệc sinh nhật"},{de:"Geschäftsessen",en:"Business Dinner",vi:"Tiếp đón đối tác"},{de:"Degustationsmenü des Küchenchefs",en:"Chef's Tasting Menu",vi:"Thưởng thức thực đơn bếp trưởng"}],[]),O=t.useMemo(()=>T.map(r=>r[u]),[T,u]),ce={PENDING:{label:s("Wartet auf Bestätigung","Awaiting host confirmation","Đang chờ lễ tân xác nhận"),color:"#f5be6b"},CONFIRMED:{label:s("Bestätigt & Tisch reserviert","Confirmed & table reserved","Đã xác nhận & giữ bàn"),color:"#7bf1be"},SEATED:{label:s("Im Restaurant platziert","Currently dining","Đang dùng bữa tại nhà hàng"),color:"#7bf1be"},COMPLETED:{label:s("Besuch abgeschlossen","Completed","Đã hoàn tất bữa ăn"),color:"var(--gold-300)"},CANCELLED:{label:s("Storniert","Cancelled","Đã hủy lịch hẹn"),color:"#ff8585"},NO_SHOW:{label:s("Termin verstrichen","No-show / expired","Đã qua giờ hẹn"),color:"#ff8585"}},[B,$]=t.useState("BOOK"),[p,M]=t.useState(()=>G(0)),[m,he]=t.useState(2),[o,K]=t.useState(()=>{const r=Number(j.get("area")||0);return Number.isFinite(r)&&r>0?r:0}),[b,W]=t.useState(()=>j.get("time")||"19:00"),[A,X]=t.useState(()=>j.get("occasion")||O[0]);t.useEffect(()=>{X(r=>{const n=T.find(a=>a.de===r||a.en===r||a.vi===r);return n?n[u]:r})},[u,T]);const[E,me]=t.useState(""),[v,ge]=t.useState(""),[w,ue]=t.useState(""),[F,pe]=t.useState(""),[H,be]=t.useState(""),[C,ve]=t.useState(!0),[l,xe]=t.useState({}),[fe,ye]=t.useState([]),[je,U]=t.useState(!0),[q,Y]=t.useState(!1),[x,R]=t.useState(null),[P,Z]=t.useState(()=>oe||""),[S,J]=t.useState(""),[f,z]=t.useState(null),[Q,ee]=t.useState(!1),D=t.useCallback(async()=>{U(!0);try{const n=(await _.getReservationAvailability({date:p,party_size:m,area_id:o>0?o:null})).slots||[];if(ye(n),!n.find(h=>h.time===b&&h.available)){const h=n.find(I=>I.available);h&&W(h.time)}}catch{}finally{U(!1)}},[p,m,o,b]);t.useEffect(()=>{D()},[D,k]),t.useEffect(()=>{const r=x?.reservation_code||f?.reservation_code;!r||k===0||_.lookupReservation(r,v||S).then(n=>{x?.reservation_code===n.reservation_code&&R(n),f?.reservation_code===n.reservation_code&&z(n)}).catch(()=>{})},[k,x?.reservation_code,f?.reservation_code,v,S]);const Ne=t.useMemo(()=>Array.from({length:5}).map((r,n)=>{const a=G(n),h=new Date(`${a}T12:00:00`),I=n===0?s("Heute","Today","Hôm nay"):n===1?s("Morgen","Tomorrow","Ngày mai"):h.toLocaleDateString(L,{weekday:"short",day:"2-digit",month:"2-digit"});return{iso:a,label:I}}),[s,L]),ke=t.useMemo(()=>{if(!o)return s("Beste Platzwahl durch den Empfang","Best available table arranged by host","Nhà hàng sắp xếp vị trí đẹp nhất");const r=N.find(n=>n.area_id===o)?.area_name;return r?i(r):s("Gewählter Bereich","Selected area","Khu vực đã chọn")},[o,N,s,i]),Se=()=>{const r={};return E.trim().length<2&&(r.guestName=s("Bitte geben Sie Ihren Namen ein (mind. 2 Zeichen).","Please enter your full name (at least 2 characters).","Vui lòng nhập họ và tên của bạn (ít nhất 2 ký tự).")),/^\+?[0-9() .-]{8,20}$/.test(v.trim())||(r.guestPhone=s("Bitte geben Sie eine gültige Telefonnummer ein (8–20 Ziffern).","Please enter a valid phone number (8–20 digits).","Vui lòng nhập số điện thoại hợp lệ (8–20 chữ số).")),w.trim()&&!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(w.trim())&&(r.guestEmail=s("Ungültige E-Mail-Adresse.","Invalid email format.","Địa chỉ Email chưa đúng định dạng.")),b||(r.selectedTime=s("Bitte wählen Sie eine verfügbare Uhrzeit.","Please select an available time slot.","Vui lòng chọn một khung giờ còn bàn trống.")),xe(r),Object.keys(r).length===0},_e=async r=>{if(r.preventDefault(),!Se()){g(s("Bitte überprüfen Sie Ihre Reservierungsangaben","Please check your reservation details","Vui lòng kiểm tra lại thông tin đặt bàn"),{kind:"error"});return}Y(!0);try{const n=await _.createReservation({guest_name:E.trim(),guest_phone:v.trim(),guest_email:w.trim()||void 0,reservation_date:p,reservation_time:b,party_size:m,area_id:o>0?o:null,occasion:A,dietary_notes:F.trim()||void 0,special_requests:H.trim()||void 0,items:C&&c.length>0?c.map(a=>({product_id:a.product.product_id,quantity:a.quantity,note:a.note||void 0})):void 0});R(n.reservation),de(n.reservation_code),Z(n.reservation_code),J(v.trim()),C&&c.length>0&&le(),window.scrollTo({top:0,behavior:"smooth"}),g(s(`Reservierung bestätigt • Code ${n.reservation_code}`,`Reservation submitted • Code ${n.reservation_code}`,`Đặt bàn thành công • Mã ${n.reservation_code}`),{kind:"success",description:s("Wir haben Ihren Termin erhalten und bereiten Ihren Tisch sorgfältig vor.","We have received your booking and will prepare your table carefully.","Nhà hàng đã ghi nhận lịch hẹn và sẽ chuẩn bị bàn chu đáo cho bạn.")})}catch(n){g(s("Reservierung fehlgeschlagen","Could not complete reservation","Chưa thể hoàn tất đặt bàn"),{kind:"error",description:n instanceof Error?n.message:s("Bitte versuchen Sie es gleich erneut.","Please try again shortly.","Vui lòng thử lại sau ít giây.")})}finally{Y(!1)}},Te=async r=>{if(r.preventDefault(),!P.trim()){g(s("Bitte geben Sie Ihren Reservierungscode ein (z. B. RSV-123456)","Please enter your reservation code (e.g. RSV-123456)","Vui lòng nhập mã đặt bàn (ví dụ: RSV-123456)"),{kind:"error"});return}ee(!0);try{const n=await _.lookupReservation(P.trim(),S.trim());z(n)}catch(n){z(null),g(s("Keine Reservierung gefunden","Reservation not found","Không tìm thấy thông tin đặt bàn"),{kind:"error",description:n instanceof Error?n.message:s("Bitte prüfen Sie Reservierungscode und Telefonnummer.","Please verify your reservation code and phone number.","Vui lòng kiểm tra lại mã đặt bàn và số điện thoại.")})}finally{ee(!1)}},we=async r=>{try{const n=await _.cancelReservation(r.reservation_code,r.guest_phone||S);x?.reservation_code===r.reservation_code&&R(n.reservation),f?.reservation_code===r.reservation_code&&z(n.reservation),g(s("Reservierung wurde storniert","Reservation cancelled","Đã hủy lịch đặt bàn thành công"),{kind:"info"}),D()}catch(n){g(s("Stornierung nicht möglich","Could not cancel reservation","Chưa thể hủy lịch hẹn"),{kind:"error",description:n instanceof Error?n.message:s("Bitte kontaktieren Sie unser Restaurant telefonisch.","Please contact our restaurant by phone for assistance.","Vui lòng liên hệ số điện thoại nhà hàng để được hỗ trợ.")})}},re=r=>{const n=ce[r.status]||{label:r.status,color:"var(--gold-300)"};return e.jsx(se,{block:!0,radius:"24px",speedSec:8,children:e.jsxs(y,{className:"res-pass-card",style:{border:"none"},children:[e.jsxs("div",{className:"res-pass-card__seal",children:[e.jsx(Ke,{size:30,color:"#7bf1be"}),e.jsxs("div",{children:[e.jsx("span",{style:{fontSize:"0.72rem",fontWeight:700,letterSpacing:"0.14em",color:"var(--gold-300)",textTransform:"uppercase"},children:e.jsxs(ne,{speedSec:5.2,children:[s("Reservierungsbestätigung","Reservation Pass","Phiếu xác nhận đặt bàn")," • ",d.store_name]})}),e.jsx("h2",{className:"font-display",style:{fontSize:"1.9rem",lineHeight:1.15,marginTop:"2px"},children:r.reservation_code})]})]}),e.jsxs("div",{style:{marginTop:"1.05rem",padding:"0.68rem 0.95rem",borderRadius:"10px",background:"rgba(255, 248, 238, 0.05)",display:"flex",justifyContent:"space-between",alignItems:"center",fontSize:"0.88rem"},children:[e.jsx("span",{children:s("Status:","Status:","Tình trạng lịch hẹn:")}),e.jsx("strong",{style:{color:n.color},children:n.label})]}),e.jsxs("div",{className:"res-pass-card__grid",children:[e.jsxs("div",{children:[e.jsx("span",{children:s("GAST","GUEST","NGƯỜI ĐẶT BÀN")}),e.jsx("strong",{children:r.guest_name}),e.jsx("small",{children:r.guest_phone})]}),e.jsxs("div",{children:[e.jsx("span",{children:s("DATUM & UHRZEIT","DATE & TIME","THỜI GIAN DÙNG BỮA")}),e.jsxs("strong",{children:[r.reservation_time," • ",r.reservation_date]}),e.jsxs("small",{children:[r.party_size," ",s("Gäste","guests","khách")]})]}),e.jsxs("div",{children:[e.jsx("span",{children:s("BEREICH / TISCH","AREA / TABLE","KHU VỰC / BÀN PHỤC VỤ")}),e.jsx("strong",{children:r.table_name?`${i(r.table_name)} (${i(r.area_name)||s("Reserviert","Assigned","Đã xếp bàn")})`:i(r.area_name)||s("Empfang wählt den passenden Tisch","Host assigning best table","Lễ tân đang sắp xếp bàn phù hợp")})]}),r.occasion&&e.jsxs("div",{children:[e.jsx("span",{children:s("ANLASS","OCCASION","DỊP DÙNG BỮA")}),e.jsx("strong",{children:r.occasion})]})]}),r.items&&r.items.length>0&&e.jsxs("div",{style:{marginTop:"1.2rem",paddingTop:"1.05rem",borderTop:"1px dashed var(--gold-border)"},children:[e.jsx("div",{style:{fontSize:"0.75rem",fontWeight:700,letterSpacing:"0.1em",color:"var(--gold-300)",marginBottom:"0.55rem",textTransform:"uppercase"},children:s(`Vorbestellte Speisen (${r.items.length})`,`Pre-ordered Dishes (${r.items.length})`,`Món đặt chuẩn bị trước (${r.items.length} món)`)}),r.items.map((a,h)=>e.jsxs("div",{style:{display:"flex",justifyContent:"space-between",fontSize:"0.86rem",paddingBlock:"0.28rem",color:"var(--text-secondary)"},children:[e.jsxs("span",{children:[Number(a.quantity),"x ",i(a.product_name)]}),e.jsx("span",{className:"font-mono",children:te(Number(a.unit_price)*Number(a.quantity))})]},h))]}),e.jsxs("div",{style:{marginTop:"1.45rem",display:"flex",flexWrap:"wrap",gap:"0.75rem"},children:[(r.status==="PENDING"||r.status==="CONFIRMED")&&e.jsxs("button",{type:"button",onClick:()=>we(r),className:"btn-luxury btn-luxury--outline",style:{fontSize:"0.8rem",padding:"0.64rem 1.15rem",borderColor:"rgba(226, 85, 85, 0.5)",color:"#ff8f8f"},children:[e.jsx(We,{size:15})," ",s("Reservierung stornieren","Cancel Reservation","Hủy lịch hẹn này")]}),e.jsx("button",{type:"button",onClick:()=>R(null),className:"btn-luxury btn-luxury--gold",style:{fontSize:"0.8rem",padding:"0.64rem 1.25rem"},children:s("Weitere Reservierung anlegen","Book Another Table","Đặt thêm lịch hẹn mới")})]})]})})};return e.jsxs("div",{style:{paddingBottom:"5rem"},children:[e.jsxs("section",{className:"page-ambient-banner",style:{marginBottom:"2.5rem"},children:[e.jsx(Ae,{intensity:.56}),e.jsx(Ee,{count:14}),e.jsx("div",{className:"container",style:{position:"relative",zIndex:2},children:e.jsxs("div",{style:{display:"flex",flexWrap:"wrap",alignItems:"flex-end",justifyContent:"space-between",gap:"1.5rem"},children:[e.jsx(Pe,{as:"h1",eyebrow:s("Online-Reservierung • Kostenfreie Tischbuchung","Online Reservation • Complimentary Booking","Đặt bàn trực tuyến • Giữ chỗ miễn phí"),titleLines:u==="de"?["Reservieren Sie Ihren Tisch","für einen genussvollen Abend"]:u==="en"?["Reserve Your Inviting Table","for a Memorable Evening"]:["Đặt Trước Góc Bàn Ấm Cúng","Cho Bữa Tối Trọn Vẹn"],subtitle:s("Wählen Sie Datum, freie Uhrzeit und Ihren Wunschbereich — unser Empfangsteam bestätigt umgehend und bereitet Ihren Tisch vor.","Select your date, available time slot, and preferred dining area — our host team receives your booking in real time.","Chọn ngày, khung giờ còn trống và khu vực yêu thích — lễ tân nhà hàng sẽ tiếp nhận ngay và chuẩn bị bàn đón tiếp bạn.")}),e.jsxs("div",{className:"res-mode-tabs",children:[e.jsxs("button",{type:"button",onClick:()=>$("BOOK"),className:B==="BOOK"?"is-active":"",children:[e.jsx(ae,{size:15})," ",s("Tisch buchen","New Booking","Đặt bàn mới")]}),e.jsxs("button",{type:"button",onClick:()=>$("LOOKUP"),className:B==="LOOKUP"?"is-active":"",children:[e.jsx(Ve,{size:15})," ",s("Buchung prüfen","Lookup Booking","Tra cứu lịch đã đặt")]})]})]})})]}),e.jsx("div",{className:"container",children:B==="LOOKUP"?e.jsxs("div",{className:"container--narrow",style:{marginInline:"auto"},children:[e.jsx(y,{style:{padding:"1.85rem",borderRadius:"var(--radius-lg)",background:"linear-gradient(165deg, var(--bg-obsidian-elevated), var(--bg-obsidian-card))",border:"1px solid var(--gold-border)",boxShadow:"var(--shadow-card)"},children:e.jsxs("form",{onSubmit:Te,style:{display:"grid",gap:"1.1rem"},children:[e.jsxs("div",{style:{display:"grid",gridTemplateColumns:"repeat(auto-fit, minmax(220px, 1fr))",gap:"1rem"},children:[e.jsxs("div",{className:"field-group",children:[e.jsx("label",{className:"field-label",htmlFor:"lookup-code",children:s("Reservierungscode (RSV-XXXXXX) *","Reservation Code (RSV-XXXXXX) *","Mã đặt bàn (RSV-XXXXXX) *")}),e.jsx("input",{id:"lookup-code",type:"text",value:P,onChange:r=>Z(r.target.value.toUpperCase()),placeholder:s("z. B. RSV-842910","e.g. RSV-842910","Ví dụ: RSV-842910"),className:"field-input font-mono"})]}),e.jsxs("div",{className:"field-group",children:[e.jsx("label",{className:"field-label",htmlFor:"lookup-phone",children:s("Hinterlegte Telefonnummer","Registered Phone Number","Số điện thoại đã đăng ký")}),e.jsx("input",{id:"lookup-phone",type:"tel",value:S,onChange:r=>J(r.target.value),placeholder:s("Telefonnummer eingeben","Enter phone number","Nhập SĐT khi tra cứu trên thiết bị khác"),className:"field-input"})]})]}),e.jsxs("button",{type:"submit",disabled:Q,className:"btn-luxury btn-luxury--gold",style:{justifySelf:"start"},children:[Q&&e.jsx("span",{className:"spinner"}),e.jsx("span",{children:s("Reservierung abrufen","Find Reservation","Xem thông tin lịch hẹn")})]})]})}),f&&e.jsx("div",{style:{marginTop:"1.75rem"},children:re(f)})]}):x?e.jsx("div",{className:"container--narrow",style:{marginInline:"auto"},children:re(x)}):e.jsxs("form",{onSubmit:_e,className:"res-booking-layout",noValidate:!0,children:[e.jsxs("div",{className:"res-steps-col",children:[e.jsx(V,{children:e.jsxs(y,{className:"res-step-box",children:[e.jsxs("div",{className:"res-step-box__header",children:[e.jsx("span",{className:"res-step-num font-mono",children:"01"}),e.jsxs("div",{children:[e.jsx("h2",{className:"font-display",children:s("Datum & Gästeanzahl wählen","Choose Date & Party Size","Chọn Ngày & Số Khách Đi Cùng")}),e.jsx("p",{children:s("Das System prüft automatisch freie Zeitfenster passend zu Ihrer Gruppengröße.","Available time slots automatically update to fit your party size.","Hệ thống tự động kiểm tra những khung giờ còn bàn phù hợp với số khách.")})]})]}),e.jsxs("div",{className:"quick-dates-row",children:[Ne.map(r=>e.jsx("button",{type:"button",onClick:()=>M(r.iso),className:`quick-chip ${p===r.iso?"is-active":""}`,children:r.label},r.iso)),e.jsx("input",{type:"date",min:G(0),value:p,onChange:r=>M(r.target.value),"aria-label":s("Anderes Datum wählen","Pick another date","Chọn ngày khác"),className:"field-input font-mono",style:{width:"auto",padding:"0.5rem 0.9rem",fontSize:"0.84rem"}})]}),e.jsx("div",{className:"field-label",style:{marginTop:"1.35rem",marginBottom:"0.55rem"},children:s(`Anzahl der Gäste (${m} Gäste)`,`Party Size (${m} guests)`,`Số lượng khách (${m} khách)`)}),e.jsx("div",{className:"guest-count-row",children:[1,2,3,4,5,6,8,10,12].map(r=>e.jsx("button",{type:"button",onClick:()=>he(r),className:`guest-pill font-mono ${m===r?"is-active":""}`,children:r},r))})]})}),e.jsx(V,{delayMs:90,children:e.jsxs(y,{className:"res-step-box",children:[e.jsxs("div",{className:"res-step-box__header",children:[e.jsx("span",{className:"res-step-num font-mono",children:"02"}),e.jsxs("div",{children:[e.jsx("h2",{className:"font-display",children:s("Wunschbereich & Uhrzeit","Select Dining Area & Time","Chọn Khu Vực Ngồi & Giờ Hẹn")}),e.jsx("p",{children:s("Ihr gewählter Bereich wird direkt an den Empfang im Verwaltungsportal übermittelt.","Your chosen area syncs automatically with our reception desk.","Các khung giờ hiển thị sáng đều đang còn bàn sẵn sàng đón tiếp.")})]})]}),e.jsx("div",{className:"field-label",style:{marginBottom:"0.55rem"},children:s("Bevorzugter Bereich","Preferred Dining Area","Khu vực bạn muốn ngồi")}),e.jsxs("div",{className:"area-select-grid",children:[e.jsxs("button",{type:"button",onClick:()=>K(0),className:`area-choice ${o===0?"is-active":""}`,children:[e.jsx("strong",{children:s("Beste Platzwahl durch Empfang","Best Table Chosen by Host","Để lễ tân chọn vị trí đẹp nhất")}),e.jsx("span",{children:s("Komfortabler, ruhiger Tisch","Priority for comfortable seating","Ưu tiên bàn thoáng đãng, thoải mái")})]}),N.map(r=>e.jsxs("button",{type:"button",onClick:()=>K(r.area_id),className:`area-choice ${o===r.area_id?"is-active":""}`,children:[e.jsx("strong",{children:i(r.area_name)}),e.jsx("span",{children:r.ambiance_tag?i(r.ambiance_tag):r.description?i(r.description):s("Gemütliches Ambiente","Warm, inviting atmosphere","Không gian ấm cúng, dễ chịu")})]},r.area_id))]}),e.jsxs("div",{className:"field-label",style:{marginTop:"1.4rem",marginBottom:"0.65rem"},children:[s("Ankunftszeit","Arrival Time","Khung giờ đến dùng bữa")," ",je?s("(Freie Tische werden geprüft...)","(Checking availability...)","(Đang cập nhật bàn trống...)"):""]}),e.jsx("div",{className:"time-slots-grid",children:fe.map(r=>{const n=b===r.time;return e.jsxs("button",{type:"button",disabled:!r.available,onClick:()=>W(r.time),className:`time-slot-btn font-mono ${n?"is-active":""}`,children:[e.jsx("span",{className:"time-slot-btn__time",children:r.time}),e.jsx("span",{className:"time-slot-btn__sub",children:r.available?i(r.period_label):r.is_past?s("Vorbei","Past","Đã qua"):s("Belegt","Full","Kín bàn")})]},r.time)})}),l.selectedTime&&e.jsx("p",{className:"field-error",style:{marginTop:"0.5rem"},children:l.selectedTime})]})}),e.jsx(V,{delayMs:160,children:e.jsxs(y,{className:"res-step-box",children:[e.jsxs("div",{className:"res-step-box__header",children:[e.jsx("span",{className:"res-step-num font-mono",children:"03"}),e.jsxs("div",{children:[e.jsx("h2",{className:"font-display",children:s("Kontaktdaten & Sonderwünsche","Contact Details & Special Requests","Thông Tin Liên Hệ & Yêu Cầu Thêm")}),e.jsx("p",{children:s("Damit unser Team Ihre Reservierung bestätigen und Ihren Tisch vorbereiten kann.","So our team can confirm your booking and tailor your table setup.","Để nhà hàng tiện liên hệ xác nhận và chuẩn bị bàn đúng ý bạn.")})]})]}),e.jsxs("div",{className:"res-fields-grid",children:[e.jsxs("div",{className:"field-group",children:[e.jsx("label",{className:"field-label",htmlFor:"res-name",children:s("Vollständiger Name *","Full Name *","Họ và tên người đặt *")}),e.jsx("input",{id:"res-name",type:"text",value:E,onChange:r=>me(r.target.value),placeholder:s("z. B. Lukas Weber","e.g. Lukas Weber","Ví dụ: Anh Minh Quân / Chị Lan Anh"),className:`field-input ${l.guestName?"field-input--error":""}`}),l.guestName&&e.jsx("span",{className:"field-error",children:l.guestName})]}),e.jsxs("div",{className:"field-group",children:[e.jsx("label",{className:"field-label",htmlFor:"res-phone",children:s("Telefonnummer *","Phone Number *","Số điện thoại liên hệ *")}),e.jsx("input",{id:"res-phone",type:"tel",value:v,onChange:r=>ge(r.target.value),placeholder:"+49 170 1234567",className:`field-input ${l.guestPhone?"field-input--error":""}`}),l.guestPhone&&e.jsx("span",{className:"field-error",children:l.guestPhone})]}),e.jsxs("div",{className:"field-group",style:{gridColumn:"1 / -1"},children:[e.jsx("label",{className:"field-label",htmlFor:"res-email",children:s("E-Mail-Adresse (optional)","Email Address (Optional)","Địa chỉ Email (Không bắt buộc)")}),e.jsx("input",{id:"res-email",type:"email",value:w,onChange:r=>ue(r.target.value),placeholder:"gast@email.de",className:`field-input ${l.guestEmail?"field-input--error":""}`}),l.guestEmail&&e.jsx("span",{className:"field-error",children:l.guestEmail})]})]}),e.jsx("div",{className:"field-label",style:{marginTop:"1.25rem",marginBottom:"0.55rem"},children:s("Anlass Ihres Besuchs","Dining Occasion","Dịp dùng bữa")}),e.jsx("div",{style:{display:"flex",flexWrap:"wrap",gap:"0.5rem"},children:O.map(r=>e.jsx("button",{type:"button",onClick:()=>X(r),className:`quick-chip ${A===r?"is-active":""}`,children:r},r))}),e.jsxs("div",{className:"field-group",style:{marginTop:"1.2rem"},children:[e.jsx("label",{className:"field-label",htmlFor:"res-dietary",children:s("Ernährungshinweise / Allergien","Dietary Preferences / Allergies","Lưu ý khẩu vị / dị ứng thực phẩm")}),e.jsx("input",{id:"res-dietary",type:"text",value:F,onChange:r=>pe(r.target.value),placeholder:s("z. B. mild, keine Erdnüsse, laktosefrei...","e.g. mild spice, peanut allergy, children attending...","Ví dụ: Không ăn cay, dị ứng đậu phộng, có trẻ nhỏ đi cùng..."),className:"field-input"})]}),e.jsxs("div",{className:"field-group",style:{marginTop:"1rem"},children:[e.jsx("label",{className:"field-label",htmlFor:"res-notes",children:s("Weitere Wünsche (Kinderstuhl, Fensterplatz, Geburtstagsdekoration...)","Special Requests (high chair, window table, birthday setup...)","Ghi chú thêm (ghế trẻ em, bàn gần cửa sổ, trang trí sinh nhật...)")}),e.jsx("textarea",{id:"res-notes",rows:3,value:H,onChange:r=>be(r.target.value),placeholder:s("Ihre Nachricht an unser Empfangsteam...","Share any note so we can prepare ahead for you...","Nhập lời nhắn để nhà hàng chuẩn bị trước cho bạn..."),className:"field-input"})]})]})})]}),e.jsx("aside",{className:"res-summary-col",children:e.jsx(se,{block:!0,radius:"24px",speedSec:7.5,children:e.jsxs(y,{className:"res-invitation-card",style:{border:"none"},children:[e.jsx("div",{style:{fontSize:"0.72rem",fontWeight:700,letterSpacing:"0.14em",color:"var(--gold-300)",textTransform:"uppercase"},children:e.jsx(ne,{speedSec:5.4,children:s("Ihre Reservierungsübersicht","Your Booking Summary","Thông tin đặt bàn của bạn")})}),e.jsx("h3",{className:"font-display",style:{fontSize:"1.82rem",marginTop:"0.32rem"},children:d.store_name}),e.jsx("p",{style:{fontSize:"0.84rem",color:"var(--text-muted)",marginTop:"0.2rem"},children:i(d.address)}),e.jsxs("div",{className:"res-invitation-card__rows",children:[e.jsxs("div",{children:[e.jsx(ae,{size:15,color:"var(--gold-300)"}),e.jsx("span",{children:s("Datum:","Date:","Ngày hẹn:")}),e.jsx("strong",{className:"font-mono",children:p})]}),e.jsxs("div",{children:[e.jsx(Ge,{size:15,color:"var(--gold-300)"}),e.jsx("span",{children:s("Uhrzeit:","Time:","Giờ đến:")}),e.jsx("strong",{className:"font-mono",children:b||"--:--"})]}),e.jsxs("div",{children:[e.jsx(Le,{size:15,color:"var(--gold-300)"}),e.jsx("span",{children:s("Gäste:","Guests:","Số khách:")}),e.jsxs("strong",{children:[m," ",s("Gäste","guests","khách")]})]}),e.jsxs("div",{children:[e.jsx(Oe,{size:15,color:"var(--gold-300)"}),e.jsx("span",{children:s("Bereich:","Area:","Khu vực:")}),e.jsx("strong",{children:ke})]}),e.jsxs("div",{children:[e.jsx($e,{size:15,color:"var(--gold-300)"}),e.jsx("span",{children:s("Anlass:","Occasion:","Dịp:")}),e.jsx("strong",{children:A})]})]}),c.length>0?e.jsxs("div",{style:{marginTop:"1.2rem",padding:"0.92rem",borderRadius:"12px",background:"rgba(227, 162, 74, 0.1)",border:"1px solid var(--gold-border)"},children:[e.jsxs("label",{style:{display:"flex",alignItems:"center",gap:"0.55rem",fontSize:"0.84rem",fontWeight:600,cursor:"pointer"},children:[e.jsx("input",{type:"checkbox",checked:C,onChange:r=>ve(r.target.checked)}),e.jsx("span",{children:s(`${c.length} ausgewählte Gerichte vorbestellen`,`Pre-order ${c.length} dishes in tray`,`Đặt chuẩn bị trước ${c.length} món trong giỏ`)})]}),C&&e.jsxs("div",{className:"font-mono",style:{fontSize:"0.78rem",color:"var(--gold-300)",marginTop:"0.38rem"},children:[s("Vorbestellung Zwischensumme:","Pre-order subtotal:","Tạm tính món đặt trước:")," ",te(ie)]})]}):e.jsxs(Ie,{to:"/menu",style:{marginTop:"1.15rem",display:"inline-flex",alignItems:"center",gap:"0.45rem",fontSize:"0.83rem",fontWeight:600,color:"var(--gold-300)"},children:[e.jsx(Me,{size:14})," ",s("Speisen vorab auswählen? Zur Speisekarte →","Want to pre-select dishes? View Menu →","Muốn chọn sẵn món ăn trước? Xem thực đơn →")]}),e.jsxs("button",{type:"submit",disabled:q,className:"btn-luxury btn-luxury--gold",style:{width:"100%",marginTop:"1.5rem"},children:[q&&e.jsx("span",{className:"spinner"}),e.jsx("span",{children:s("Tisch verbindlich reservieren","Confirm Reservation","Xác nhận đặt bàn")})]}),e.jsx("p",{style:{fontSize:"0.76rem",color:"var(--text-muted)",textAlign:"center",marginTop:"0.85rem",lineHeight:1.55},children:s("Die Reservierung ist kostenfrei. Wir halten Ihren Tisch bis zu 20 Minuten nach der vereinbarten Uhrzeit frei.","Table booking is complimentary. Your table is held for up to 20 minutes past your reserved time.","Đặt bàn hoàn toàn miễn phí. Nhà hàng xin phép giữ bàn tối đa 20 phút kể từ giờ hẹn.")})]})})})]})}),e.jsx("style",{children:`
        .res-mode-tabs {
          display: inline-flex;
          padding: 0.32rem;
          border-radius: 99px;
          background: rgba(255, 248, 238, 0.05);
          border: 1px solid var(--border-strong);
          gap: 0.35rem;
        }
        .res-mode-tabs button {
          display: inline-flex;
          align-items: center;
          gap: 0.45rem;
          padding: 0.58rem 1.15rem;
          border-radius: 99px;
          font-size: 0.82rem;
          font-weight: 600;
          color: var(--text-secondary);
          transition: all 0.22s ease;
        }
        .res-mode-tabs button.is-active {
          background: linear-gradient(135deg, var(--gold-200), var(--gold-400));
          color: #1c120c;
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
          background: linear-gradient(165deg, var(--bg-obsidian-elevated) 0%, var(--bg-obsidian-card) 100%);
          border: 1px solid var(--gold-border);
          box-shadow: var(--shadow-card);
        }
        .res-step-box__header {
          display: flex;
          align-items: flex-start;
          gap: 1rem;
          margin-bottom: 1.4rem;
        }
        .res-step-num {
          width: 36px;
          height: 36px;
          border-radius: 50%;
          border: 1px solid var(--gold-border-strong);
          background: rgba(227, 162, 74, 0.12);
          color: var(--gold-200);
          font-size: 0.8rem;
          display: grid;
          place-items: center;
          flex-shrink: 0;
        }
        .res-step-box__header h2 {
          font-size: 1.52rem;
          line-height: 1.24;
        }
        .res-step-box__header p {
          font-size: 0.86rem;
          color: var(--text-muted);
          margin-top: 0.24rem;
        }
        .quick-dates-row {
          display: flex;
          flex-wrap: wrap;
          gap: 0.55rem;
          align-items: center;
        }
        .quick-chip {
          padding: 0.52rem 0.98rem;
          border-radius: 99px;
          font-size: 0.83rem;
          border: 1px solid var(--border-strong);
          background: rgba(255, 248, 238, 0.035);
          color: var(--text-secondary);
          transition: all 0.2s ease;
        }
        .quick-chip.is-active {
          border-color: var(--gold-300);
          background: rgba(227, 162, 74, 0.2);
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
          background: rgba(255, 248, 238, 0.035);
          font-size: 0.88rem;
          display: grid;
          place-items: center;
          transition: all 0.2s ease;
        }
        .guest-pill.is-active {
          background: linear-gradient(135deg, var(--gold-200), var(--gold-400));
          border-color: var(--gold-300);
          color: #1c120c;
          font-weight: 700;
        }
        .area-select-grid {
          display: grid;
          grid-template-columns: repeat(auto-fit, minmax(200px, 1fr));
          gap: 0.75rem;
        }
        .area-choice {
          text-align: left;
          padding: 0.92rem 1.05rem;
          border-radius: 14px;
          border: 1px solid var(--border-strong);
          background: rgba(255, 248, 238, 0.03);
          display: flex;
          flex-direction: column;
          gap: 0.26rem;
          transition: all 0.25s ease;
        }
        .area-choice strong {
          font-size: 0.92rem;
          color: var(--text-primary);
        }
        .area-choice span {
          font-size: 0.78rem;
          color: var(--text-muted);
          line-height: 1.48;
        }
        .area-choice.is-active {
          border-color: var(--gold-300);
          background: rgba(227, 162, 74, 0.16);
        }
        .time-slots-grid {
          display: grid;
          grid-template-columns: repeat(auto-fill, minmax(100px, 1fr));
          gap: 0.6rem;
        }
        .time-slot-btn {
          padding: 0.68rem 0.5rem;
          border-radius: 12px;
          border: 1px solid var(--border-strong);
          background: rgba(255, 248, 238, 0.035);
          display: flex;
          flex-direction: column;
          align-items: center;
          gap: 0.16rem;
          transition: all 0.2s ease;
        }
        .time-slot-btn__time {
          font-size: 0.94rem;
          font-weight: 700;
        }
        .time-slot-btn__sub {
          font-size: 0.68rem;
          font-weight: 500;
          color: var(--text-muted);
        }
        .time-slot-btn.is-active {
          background: linear-gradient(135deg, var(--gold-200), var(--gold-400));
          border-color: var(--gold-300);
          color: #1c120c;
        }
        .time-slot-btn.is-active .time-slot-btn__sub {
          color: #3a2619;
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
          background:
            radial-gradient(circle at 90% 10%, rgba(227, 162, 74, 0.16), transparent 50%),
            linear-gradient(165deg, #2d2019 0%, #1c140f 100%);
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
          font-size: 0.88rem;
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
          background: linear-gradient(160deg, #2b1f18 0%, #1a120e 100%);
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
          padding: 0.92rem 1.05rem;
          border-radius: 12px;
          background: rgba(255, 248, 238, 0.04);
          border: 1px solid var(--border-subtle);
          display: flex;
          flex-direction: column;
          gap: 0.22rem;
        }
        .res-pass-card__grid span {
          font-size: 0.7rem;
          font-weight: 700;
          letter-spacing: 0.12em;
          color: var(--gold-300);
        }
        .res-pass-card__grid small {
          color: var(--text-muted);
          font-size: 0.82rem;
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
      `})]})}export{Ue as ReservationPage};
