import{u as M,b as P,c as G,j as e,S as A,E as L,d as z,R as u,g as f,e as O,h as B,A as H}from"./index-DmJCXzIj.js";import{h as V,r}from"./vendor-Dm2XVCt7.js";import{M as U,E as D,e as W,f as $,d as K,C as q,w as Z}from"./icons-BnG0QzAy.js";function J(){const[w]=V(),{store:s}=M(),{notify:h}=P(),{lang:i,tr:a,td:o}=G(),l={de:"Anfrage für private Feier / Firmenveranstaltung",en:"Private Dining / Family & Corporate Event Inquiry",vi:"Tư vấn đặt tiệc riêng / Sự kiện gia đình & công ty"},[m,x]=r.useState(""),[c,b]=r.useState(""),[g,j]=r.useState(""),[y,N]=r.useState(()=>w.get("subject")?.replace(/\+/g," ")||l[i]);r.useEffect(()=>{N(n=>n===l.de||n===l.en||n===l.vi?l[i]:n)},[i]);const[p,v]=r.useState(""),[t,C]=r.useState({}),[S,k]=r.useState(!1),[E,T]=r.useState(null),R=()=>{const n={};return m.trim().length<2&&(n.fullName=a("Bitte geben Sie Ihren Namen ein (mind. 2 Zeichen).","Please enter your full name (at least 2 characters).","Vui lòng nhập họ và tên của bạn (ít nhất 2 ký tự).")),/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(g.trim())||(n.email=a("Bitte geben Sie eine gültige E-Mail-Adresse ein.","Please enter a valid email address.","Vui lòng nhập địa chỉ Email hợp lệ.")),c.trim()&&!/^\+?[0-9() .-]{8,20}$/.test(c.trim())&&(n.phone=a("Ungültige Telefonnummer.","Invalid phone number format.","Số điện thoại chưa đúng định dạng.")),p.trim().length<10&&(n.message=a("Bitte geben Sie eine Nachricht ein (mind. 10 Zeichen).","Please enter a detailed message (at least 10 characters).","Vui lòng nhập nội dung chi tiết (ít nhất 10 ký tự).")),C(n),Object.keys(n).length===0},F=async n=>{if(n.preventDefault(),!R()){h(a("Bitte überprüfen Sie Ihre Angaben","Please check required fields","Vui lòng kiểm tra lại các thông tin cần thiết"),{kind:"error"});return}k(!0);try{const d=await H.sendContact({full_name:m.trim(),phone:c.trim()||void 0,email:g.trim(),subject:y.trim()||a("Website-Anfrage","Website Inquiry","Liên hệ từ Website"),message:p.trim()});T(d.message),x(""),b(""),j(""),v(""),h(a("Nachricht erfolgreich gesendet!","Message sent to restaurant!","Đã gửi lời nhắn tới nhà hàng!"),{kind:"success"})}catch(d){h(a("Nachricht konnte nicht gesendet werden","Could not send message","Chưa gửi được lời nhắn"),{kind:"error",description:d instanceof Error?d.message:a("Bitte versuchen Sie es gleich erneut.","Please try again shortly.","Vui lòng thử lại sau ít giây.")})}finally{k(!1)}},I=`https://www.google.com/maps/search/?api=1&query=${encodeURIComponent(s.address||"88 Đồng Khởi, Quận 1, TP. Hồ Chí Minh")}`;return e.jsxs("div",{style:{paddingBottom:"5rem"},children:[e.jsxs("section",{className:"page-ambient-banner",children:[e.jsx(A,{intensity:.56}),e.jsx(L,{count:14}),e.jsx("div",{className:"container",style:{position:"relative",zIndex:2},children:e.jsx(z,{as:"h1",eyebrow:a("Kontakt & Private Veranstaltungen","Contact & Private Dining","Liên hệ & Đặt tiệc riêng"),titleLines:(()=>{const n=(s.store_name||"L'Âme & Lửa").replace(/ /g," ");return i==="de"?["Persönlicher Kontakt",`mit unserem Team bei ${n}`]:i==="en"?["Connect with Our Host Team",`at ${n}`]:["Trò Chuyện Cùng Đội Ngũ",`Lễ Tân ${n}`]})(),subtitle:a("Planen Sie eine private Familien- oder Firmenfeier, wünschen Sie ein individuelles Menü oder möchten Sie uns Feedback senden — wir sind gerne für Sie da.","Inquire about private dining salons for family or corporate gatherings, request a tailored menu, or share feedback with our team.","Liên hệ đặt phòng tiệc riêng cho gia đình hoặc công ty, yêu cầu thực đơn thiết kế theo nhu cầu hay gửi góp ý để nhà hàng phục vụ bạn ngày một tốt hơn.")})})]}),e.jsx("div",{className:"container",children:e.jsxs("div",{className:"contact-grid",children:[e.jsxs("div",{style:{display:"flex",flexDirection:"column",gap:"1.5rem"},children:[e.jsx(u,{children:e.jsxs(f,{className:"contact-info-card",children:[e.jsxs("div",{className:"contact-info-row",children:[e.jsx("span",{className:"contact-info-icon",children:e.jsx(U,{size:18})}),e.jsxs("div",{children:[e.jsx("span",{className:"contact-info-label",children:a("ADRESSE DES RESTAURANTS","RESTAURANT ADDRESS","ĐỊA CHỈ NHÀ HÀNG")}),e.jsx("strong",{children:o(s.address)}),e.jsxs("a",{href:I,target:"_blank",rel:"noreferrer",className:"contact-ext-link",children:[a("Route in Google Maps öffnen","Open directions in Google Maps","Mở chỉ đường trên Google Maps")," ",e.jsx(D,{size:12})]})]})]}),e.jsxs("div",{className:"contact-info-row",children:[e.jsx("span",{className:"contact-info-icon",children:e.jsx(W,{size:18})}),e.jsxs("div",{children:[e.jsx("span",{className:"contact-info-label",children:a("TELEFON & RESERVIERUNG","RECEPTION & RESERVATIONS","ĐIỆN THOẠI LỄ TÂN & ĐẶT BÀN")}),e.jsx("strong",{children:e.jsx("a",{href:`tel:${s.phone.replace(/\s+/g,"")}`,children:s.phone})}),e.jsx("small",{children:a("Täglich erreichbar von 09:30 – 23:00 Uhr","Available daily 09:30 – 23:00","Đón nghe điện thoại từ 09:30 – 23:00 mỗi ngày")})]})]}),e.jsxs("div",{className:"contact-info-row",children:[e.jsx("span",{className:"contact-info-icon",children:e.jsx($,{size:18})}),e.jsxs("div",{children:[e.jsx("span",{className:"contact-info-label",children:a("E-MAIL & PRIVATE EVENTS","EVENTS & SUPPORT EMAIL","EMAIL ĐẶT TIỆC & HỖ TRỢ")}),e.jsx("strong",{children:e.jsx("a",{href:`mailto:${s.email}`,children:s.email})}),e.jsx("small",{children:a("Antwort innerhalb von 2 Geschäftsstunden","Replies within 2 business hours","Phản hồi yêu cầu đặt tiệc trong vòng 2 giờ làm việc")})]})]}),e.jsxs("div",{className:"contact-info-row",children:[e.jsx("span",{className:"contact-info-icon",children:e.jsx(K,{size:18})}),e.jsxs("div",{children:[e.jsx("span",{className:"contact-info-label",children:a("ÖFFNUNGSZEITEN","OPENING HOURS","KHUNG GIỜ MỞ CỬA")}),e.jsx("strong",{children:o(s.opening_hours)})]})]})]})}),e.jsx(u,{delayMs:120,children:e.jsx(f,{className:"contact-map-spotlight",style:{borderRadius:"var(--radius-lg)"},children:e.jsxs("a",{href:I,target:"_blank",rel:"noreferrer",className:"contact-map-frame","data-cursor":a("Route öffnen","Directions","Chỉ đường"),"aria-label":a(`Google-Maps-Route zu ${o(s.address)} öffnen`,`Open Google Maps directions to ${o(s.address)}`,`Mở bản đồ Google Maps tới ${s.address}`),children:[e.jsxs("svg",{viewBox:"0 0 620 290",fill:"none",xmlns:"http://www.w3.org/2000/svg",className:"contact-map-svg",children:[e.jsx("rect",{width:"620",height:"290",fill:"#1C140F"}),e.jsx("path",{d:"M510 0 C535 90, 565 180, 620 265 L620 0 Z",fill:"rgba(227, 162, 74, 0.08)"}),e.jsx("path",{d:"M506 0 C531 90, 561 180, 620 268",stroke:"rgba(242, 196, 120, 0.34)",strokeWidth:"1.5",strokeDasharray:"4 4"}),e.jsxs("g",{stroke:"rgba(252, 247, 240, 0.1)",strokeWidth:"1",children:[e.jsx("line",{x1:"0",y1:"58",x2:"530",y2:"58"}),e.jsx("line",{x1:"0",y1:"118",x2:"548",y2:"118"}),e.jsx("line",{x1:"0",y1:"184",x2:"572",y2:"184"}),e.jsx("line",{x1:"0",y1:"242",x2:"600",y2:"242"}),e.jsx("line",{x1:"95",y1:"0",x2:"75",y2:"290"}),e.jsx("line",{x1:"195",y1:"0",x2:"175",y2:"290"}),e.jsx("line",{x1:"395",y1:"0",x2:"430",y2:"290"})]}),e.jsx("path",{d:"M275 0 L318 290",stroke:"rgba(242, 196, 120, 0.42)",strokeWidth:"3.5"}),e.jsx("path",{d:"M275 0 L318 290",stroke:"#FFE2A8",strokeWidth:"2.2",strokeDasharray:"10 18",strokeLinecap:"round",className:"map-boulevard-flow"}),e.jsx("path",{d:"M195 0 L245 290",stroke:"rgba(252, 247, 240, 0.2)",strokeWidth:"5"}),e.jsx("path",{d:"M40 152 L555 132",stroke:"rgba(227, 162, 74, 0.28)",strokeWidth:"2.5"}),e.jsx("text",{x:"312",y:"96",fill:"rgba(251, 226, 180, 0.88)",fontSize:"10",fontWeight:"600",fontFamily:"Be Vietnam Pro, sans-serif",letterSpacing:"1.5",children:a("ĐỒNG-KHỞI-STRASSE","DONG KHOI STREET","ĐƯỜNG ĐỒNG KHỞI")}),e.jsx("text",{x:"108",y:"214",fill:"rgba(252, 247, 240, 0.44)",fontSize:"9.5",fontFamily:"Be Vietnam Pro, sans-serif",letterSpacing:"1.2",children:a("FUSSGÄNGERZONE NGUYỄN HUỆ","NGUYEN HUE WALKING ST.","PHỐ ĐI BỘ NGUYỄN HUỆ")}),e.jsx("text",{x:"58",y:"142",fill:"rgba(252, 247, 240, 0.44)",fontSize:"9.5",fontFamily:"Be Vietnam Pro, sans-serif",letterSpacing:"1.2",children:a("LÊ-LỢI-BOULEVARD","LE LOI BOULEVARD","ĐẠI LỘ LÊ LỢI")}),e.jsx("text",{x:"522",y:"64",fill:"rgba(242, 196, 120, 0.55)",fontSize:"9",fontFamily:"Be Vietnam Pro, sans-serif",letterSpacing:"1.2",children:a("SAIGON-FLUSS","SAIGON RIVER","SÔNG SÀI GÒN")}),e.jsx("circle",{cx:"290",cy:"108",r:"3.5",fill:"rgba(252, 247, 240, 0.55)"}),e.jsx("text",{x:"170",y:"111",fill:"rgba(252, 247, 240, 0.58)",fontSize:"9.5",fontFamily:"Be Vietnam Pro, sans-serif",children:a("Opernhaus Saigon","City Opera House","Nhà hát Thành phố")}),e.jsx("circle",{cx:"299",cy:"158",r:"28",fill:"none",stroke:"rgba(242, 196, 120, 0.42)",strokeWidth:"1.2",className:"map-pin-pulse map-pin-pulse--outer"}),e.jsx("circle",{cx:"299",cy:"158",r:"22",fill:"rgba(227, 162, 74, 0.22)",className:"map-pin-pulse"}),e.jsx("circle",{cx:"299",cy:"158",r:"12",fill:"rgba(212, 85, 59, 0.92)",stroke:"#FBE2B4",strokeWidth:"1.6"}),e.jsx("circle",{cx:"299",cy:"158",r:"4",fill:"#FCF7F0"}),e.jsxs("g",{transform:"translate(318, 136)",children:[e.jsx("rect",{width:"180",height:"46",rx:"10",fill:"rgba(28, 20, 15, 0.95)",stroke:"rgba(242, 196, 120, 0.68)"}),e.jsx("text",{x:"13",y:"19",fill:"#FCF7F0",fontSize:"12",fontWeight:"600",fontFamily:"Playfair Display, Georgia, serif",children:s.store_name}),e.jsx("text",{x:"13",y:"35",fill:"#F2C478",fontSize:"9.5",fontWeight:"600",fontFamily:"Be Vietnam Pro, sans-serif",children:a("88 ĐỒNG KHỞI • BEZIRK 1","88 DONG KHOI • DISTRICT 1","88 ĐỒNG KHỞI • QUẬN 1")})]})]}),e.jsxs("div",{className:"contact-map-bar",children:[e.jsx("span",{children:a("Zentrum • Standortkarte","City Center • Location Map","Trung tâm Bến Nghé, Quận 1")}),e.jsx("span",{children:a("Route öffnen ↗","Open Directions ↗","Chạm mở bản đồ chỉ đường ↗")})]})]})})})]}),e.jsx(u,{delayMs:140,children:e.jsxs(f,{className:"contact-form-card",children:[e.jsx("span",{style:{fontSize:"0.74rem",fontWeight:700,letterSpacing:"0.14em",color:"var(--gold-300)",textTransform:"uppercase"},children:e.jsx(O,{speedSec:5.2,children:a("Online-Nachricht senden","Send Online Inquiry","Gửi lời nhắn trực tuyến")})}),e.jsx("h2",{className:"font-display",style:{fontSize:"1.82rem",marginTop:"0.35rem"},children:a("Beratung & private Feier anfragen","Private Dining & Event Inquiry","Yêu Cầu Tư Vấn & Đặt Tiệc Riêng")}),E?e.jsxs("div",{style:{marginTop:"1.75rem",padding:"1.75rem",borderRadius:"16px",background:"rgba(63, 168, 124, 0.14)",border:"1px solid rgba(63, 168, 124, 0.45)"},children:[e.jsx(q,{size:32,color:"#7bf1be"}),e.jsx("h3",{className:"font-display",style:{fontSize:"1.52rem",marginTop:"0.75rem"},children:a("Vielen Dank für Ihre Nachricht","We Have Received Your Message","Nhà hàng đã nhận được lời nhắn")}),e.jsx("p",{style:{color:"var(--text-secondary)",marginTop:"0.45rem",lineHeight:1.65},children:a("Unser Empfangsteam hat Ihre Anfrage erhalten und meldet sich zeitnah bei Ihnen.","Our host team has received your inquiry and will respond shortly.",E)}),e.jsx("button",{type:"button",onClick:()=>T(null),className:"btn-luxury btn-luxury--outline",style:{marginTop:"1.25rem",fontSize:"0.8rem"},children:a("Weitere Nachricht senden","Send Another Message","Gửi thêm lời nhắn khác")})]}):e.jsxs("form",{onSubmit:F,style:{marginTop:"1.5rem",display:"grid",gap:"1.1rem"},noValidate:!0,children:[e.jsxs("div",{style:{display:"grid",gridTemplateColumns:"repeat(auto-fit, minmax(200px, 1fr))",gap:"1rem"},children:[e.jsxs("div",{className:"field-group",children:[e.jsx("label",{className:"field-label",htmlFor:"ct-name",children:a("Vollständiger Name *","Full Name *","Họ và tên *")}),e.jsx("input",{id:"ct-name",type:"text",value:m,onChange:n=>x(n.target.value),placeholder:"Lukas Weber",className:`field-input ${t.fullName?"field-input--error":""}`}),t.fullName&&e.jsx("span",{className:"field-error",children:t.fullName})]}),e.jsxs("div",{className:"field-group",children:[e.jsx("label",{className:"field-label",htmlFor:"ct-phone",children:a("Telefonnummer","Phone Number","Số điện thoại")}),e.jsx("input",{id:"ct-phone",type:"tel",value:c,onChange:n=>b(n.target.value),placeholder:"+49 170 1234567",className:`field-input ${t.phone?"field-input--error":""}`}),t.phone&&e.jsx("span",{className:"field-error",children:t.phone})]})]}),e.jsxs("div",{className:"field-group",children:[e.jsx("label",{className:"field-label",htmlFor:"ct-email",children:a("E-Mail-Adresse *","Email Address *","Địa chỉ Email *")}),e.jsx("input",{id:"ct-email",type:"email",value:g,onChange:n=>j(n.target.value),placeholder:"gast@email.de",className:`field-input ${t.email?"field-input--error":""}`}),t.email&&e.jsx("span",{className:"field-error",children:t.email})]}),e.jsxs("div",{className:"field-group",children:[e.jsx("label",{className:"field-label",htmlFor:"ct-subject",children:a("Betreff","Subject","Chủ đề cần hỗ trợ")}),e.jsx("input",{id:"ct-subject",type:"text",value:y,onChange:n=>N(n.target.value),className:"field-input"})]}),e.jsxs("div",{className:"field-group",children:[e.jsx("label",{className:"field-label",htmlFor:"ct-msg",children:a("Ihre Nachricht *","Your Message *","Nội dung lời nhắn *")}),e.jsx("textarea",{id:"ct-msg",rows:5,value:p,onChange:n=>v(n.target.value),placeholder:a("Gästeanzahl, Wunschtermin oder Menüwünsche mitteilen...","Share expected guest count, preferred date, or menu requests...","Chia sẻ số lượng khách dự kiến, ngày tổ chức hoặc yêu cầu thực đơn riêng của bạn..."),className:`field-input ${t.message?"field-input--error":""}`}),t.message&&e.jsx("span",{className:"field-error",children:t.message})]}),e.jsx(B,{radius:"999px",speedSec:7,background:"transparent",style:{justifySelf:"start",marginTop:"0.35rem"},children:e.jsxs("button",{type:"submit",disabled:S,className:"btn-luxury btn-luxury--gold",children:[S?e.jsx("span",{className:"spinner"}):e.jsx(Z,{size:15}),e.jsx("span",{children:a("Nachricht absenden","Send Message","Gửi lời nhắn tới nhà hàng")})]})})]})]})})]})}),e.jsx("style",{children:`
        .contact-grid {
          margin-top: 2.6rem;
          display: grid;
          grid-template-columns: 0.95fr 1.05fr;
          gap: 2.25rem;
          align-items: start;
        }
        .contact-info-card,
        .contact-form-card {
          padding: clamp(1.5rem, 3.2vw, 2.25rem);
          border-radius: var(--radius-lg);
          background: linear-gradient(165deg, var(--bg-obsidian-elevated) 0%, var(--bg-obsidian-card) 100%);
          border: 1px solid var(--gold-border);
          box-shadow: var(--shadow-card);
        }
        .contact-info-card {
          display: grid;
          gap: 1.35rem;
        }
        .contact-info-row {
          display: flex;
          align-items: flex-start;
          gap: 1rem;
        }
        .contact-info-icon {
          width: 42px;
          height: 42px;
          border-radius: 50%;
          border: 1px solid var(--gold-border-strong);
          background: rgba(227, 162, 74, 0.14);
          color: var(--gold-200);
          display: grid;
          place-items: center;
          flex-shrink: 0;
        }
        .contact-info-label {
          display: block;
          font-size: 0.72rem;
          font-weight: 700;
          letter-spacing: 0.12em;
          color: var(--gold-300);
        }
        .contact-info-row strong {
          display: block;
          font-size: 0.98rem;
          margin-top: 0.2rem;
          line-height: 1.5;
        }
        .contact-info-row small {
          display: block;
          font-size: 0.82rem;
          color: var(--text-muted);
          margin-top: 0.18rem;
        }
        .contact-ext-link {
          margin-top: 0.38rem;
          display: inline-flex;
          align-items: center;
          gap: 0.35rem;
          font-size: 0.78rem;
          font-weight: 600;
          color: var(--gold-300);
        }
        .contact-map-frame {
          position: relative;
          display: block;
          height: 280px;
          border-radius: var(--radius-lg);
          overflow: hidden;
          border: 1px solid var(--gold-border-strong);
          background: #1c140f;
          box-shadow: var(--shadow-card);
        }
        .contact-map-svg {
          width: 100%;
          height: 100%;
          object-fit: cover;
          transition: transform 0.65s var(--ease-luxury);
        }
        .contact-map-frame:hover .contact-map-svg {
          transform: scale(1.03);
        }
        .map-pin-pulse {
          transform-origin: 299px 158px;
          animation: mapPulse 2.6s infinite ease-out;
        }
        .map-pin-pulse--outer {
          animation-delay: 1.15s;
        }
        .map-boulevard-flow {
          animation: mapBoulevardDash 4.2s linear infinite;
        }
        @keyframes mapPulse {
          0% { transform: scale(0.68); opacity: 0.92; }
          100% { transform: scale(1.65); opacity: 0; }
        }
        @keyframes mapBoulevardDash {
          from { stroke-dashoffset: 56; }
          to { stroke-dashoffset: 0; }
        }
        .contact-map-bar {
          position: absolute;
          left: 0.85rem;
          right: 0.85rem;
          bottom: 0.75rem;
          padding: 0.48rem 0.85rem;
          border-radius: 10px;
          background: rgba(23, 17, 13, 0.88);
          backdrop-filter: blur(8px);
          border: 1px solid var(--gold-border);
          display: flex;
          justify-content: space-between;
          font-size: 0.76rem;
          font-weight: 600;
          color: var(--gold-200);
        }

        @media (max-width: 920px) {
          .contact-grid {
            grid-template-columns: 1fr;
          }
        }
      `})]})}export{J as ContactPage};
