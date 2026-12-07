import{u as M,b as z,j as e,S as T,R as m,A as G}from"./index-CPFmzfEG.js";import{h as P,r as i}from"./vendor-Dm2XVCt7.js";import{M as F,E as H,e as E,f as L,d as I,C as V,x as $}from"./icons-Bw3THLDT.js";function R(){const[v]=P(),{store:t}=M(),{notify:l}=z(),[o,h]=i.useState(""),[r,x]=i.useState(""),[c,g]=i.useState(""),[p,k]=i.useState(()=>v.get("subject")?.replace(/\+/g," ")||"Tư vấn Đặt tiệc riêng / Sự kiện VIP"),[d,f]=i.useState(""),[a,S]=i.useState({}),[u,j]=i.useState(!1),[b,y]=i.useState(null),C=()=>{const s={};return o.trim().length<2&&(s.fullName="Vui lòng nhập họ và tên (tối thiểu 2 ký tự)."),/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(c.trim())||(s.email="Vui lòng nhập địa chỉ Email hợp lệ."),r.trim()&&!/^\+?[0-9() .-]{8,20}$/.test(r.trim())&&(s.phone="Số điện thoại chưa đúng định dạng."),d.trim().length<10&&(s.message="Vui lòng nhập nội dung chi tiết (tối thiểu 10 ký tự)."),S(s),Object.keys(s).length===0},w=async s=>{if(s.preventDefault(),!C()){l("Vui lòng kiểm tra lại các trường thông tin",{kind:"error"});return}j(!0);try{const n=await G.sendContact({full_name:o.trim(),phone:r.trim()||void 0,email:c.trim(),subject:p.trim()||"Liên hệ từ Website",message:d.trim()});y(n.message),h(""),x(""),g(""),f(""),l("Đã gửi liên hệ thành công!",{kind:"success"})}catch(n){l("Không gửi được tin nhắn",{kind:"error",description:n instanceof Error?n.message:"Vui lòng thử lại."})}finally{j(!1)}},N=`https://www.google.com/maps/search/?api=1&query=${encodeURIComponent(t.address||"88 Đồng Khởi, Quận 1, TP. Hồ Chí Minh")}`;return e.jsxs("div",{style:{paddingTop:"calc(var(--header-h) + 2.5rem)",paddingBottom:"5rem"},children:[e.jsxs("div",{className:"container",children:[e.jsx(T,{as:"h1",eyebrow:"Concierge & Private Events",titleLines:["Kết Nối Cùng Đội Ngũ",`Quản Gia ${t.store_name}`],subtitle:"Liên hệ đặt phòng tiệc riêng VIP, sự kiện doanh nghiệp, hợp tác truyền thông hoặc đóng góp ý kiến trải nghiệm."}),e.jsxs("div",{className:"contact-grid",children:[e.jsxs("div",{style:{display:"flex",flexDirection:"column",gap:"1.5rem"},children:[e.jsx(m,{children:e.jsxs("div",{className:"contact-info-card",children:[e.jsxs("div",{className:"contact-info-row",children:[e.jsx("span",{className:"contact-info-icon",children:e.jsx(F,{size:18})}),e.jsxs("div",{children:[e.jsx("span",{className:"font-mono",children:"ĐỊA CHỈ NHÀ HÀNG"}),e.jsx("strong",{children:t.address}),e.jsxs("a",{href:N,target:"_blank",rel:"noreferrer",className:"contact-ext-link font-mono",children:["MỞ CHỈ ĐƯỜNG GOOGLE MAPS ",e.jsx(H,{size:12})]})]})]}),e.jsxs("div",{className:"contact-info-row",children:[e.jsx("span",{className:"contact-info-icon",children:e.jsx(E,{size:18})}),e.jsxs("div",{children:[e.jsx("span",{className:"font-mono",children:"HOTLINE LỄ TÂN & VIP"}),e.jsx("strong",{children:e.jsx("a",{href:`tel:${t.phone.replace(/\s+/g,"")}`,children:t.phone})}),e.jsx("small",{children:"Hỗ trợ trực tiếp 09:30 – 23:00 mỗi ngày"})]})]}),e.jsxs("div",{className:"contact-info-row",children:[e.jsx("span",{className:"contact-info-icon",children:e.jsx(L,{size:18})}),e.jsxs("div",{children:[e.jsx("span",{className:"font-mono",children:"EMAIL QUẢN GIA"}),e.jsx("strong",{children:e.jsx("a",{href:`mailto:${t.email}`,children:t.email})}),e.jsx("small",{children:"Phản hồi yêu cầu đặt tiệc trong vòng 2 giờ làm việc"})]})]}),e.jsxs("div",{className:"contact-info-row",children:[e.jsx("span",{className:"contact-info-icon",children:e.jsx(I,{size:18})}),e.jsxs("div",{children:[e.jsx("span",{className:"font-mono",children:"GIỜ PHỤC VỤ"}),e.jsx("strong",{children:t.opening_hours})]})]})]})}),e.jsx(m,{delayMs:120,children:e.jsxs("a",{href:N,target:"_blank",rel:"noreferrer",className:"contact-map-frame","data-cursor":"Chỉ đường","aria-label":`Mở bản đồ Google Maps tới ${t.address}`,children:[e.jsxs("svg",{viewBox:"0 0 620 290",fill:"none",xmlns:"http://www.w3.org/2000/svg",className:"contact-map-svg",children:[e.jsx("rect",{width:"620",height:"290",fill:"#120F0D"}),e.jsx("path",{d:"M510 0 C535 90, 565 180, 620 265 L620 0 Z",fill:"rgba(200, 164, 107, 0.06)"}),e.jsx("path",{d:"M506 0 C531 90, 561 180, 620 268",stroke:"rgba(200, 164, 107, 0.28)",strokeWidth:"1.5",strokeDasharray:"4 4"}),e.jsxs("g",{stroke:"rgba(246, 241, 233, 0.09)",strokeWidth:"1",children:[e.jsx("line",{x1:"0",y1:"58",x2:"530",y2:"58"}),e.jsx("line",{x1:"0",y1:"118",x2:"548",y2:"118"}),e.jsx("line",{x1:"0",y1:"184",x2:"572",y2:"184"}),e.jsx("line",{x1:"0",y1:"242",x2:"600",y2:"242"}),e.jsx("line",{x1:"95",y1:"0",x2:"75",y2:"290"}),e.jsx("line",{x1:"195",y1:"0",x2:"175",y2:"290"}),e.jsx("line",{x1:"395",y1:"0",x2:"430",y2:"290"})]}),e.jsx("path",{d:"M275 0 L318 290",stroke:"rgba(200, 164, 107, 0.48)",strokeWidth:"3.5"}),e.jsx("path",{d:"M195 0 L245 290",stroke:"rgba(246, 241, 233, 0.18)",strokeWidth:"5"}),e.jsx("path",{d:"M40 152 L555 132",stroke:"rgba(200, 164, 107, 0.25)",strokeWidth:"2.5"}),e.jsx("text",{x:"312",y:"96",fill:"rgba(223, 194, 145, 0.8)",fontSize:"10",fontFamily:"JetBrains Mono, monospace",letterSpacing:"2",children:"ĐỒNG KHỞI BLVD"}),e.jsx("text",{x:"118",y:"214",fill:"rgba(246, 241, 233, 0.38)",fontSize:"9.5",fontFamily:"JetBrains Mono, monospace",letterSpacing:"1.5",children:"PHỐ ĐI BỘ NGUYỄN HUỆ"}),e.jsx("text",{x:"62",y:"142",fill:"rgba(246, 241, 233, 0.38)",fontSize:"9.5",fontFamily:"JetBrains Mono, monospace",letterSpacing:"1.5",children:"ĐẠI LỘ LÊ LỢI"}),e.jsx("text",{x:"528",y:"64",fill:"rgba(200, 164, 107, 0.45)",fontSize:"9",fontFamily:"JetBrains Mono, monospace",letterSpacing:"1.5",children:"SÔNG SÀI GÒN"}),e.jsx("circle",{cx:"290",cy:"108",r:"3.5",fill:"rgba(246, 241, 233, 0.45)"}),e.jsx("text",{x:"166",y:"111",fill:"rgba(246, 241, 233, 0.5)",fontSize:"9",fontFamily:"Plus Jakarta Sans, sans-serif",children:"Nhà Hát Thành Phố"}),e.jsx("circle",{cx:"299",cy:"158",r:"24",fill:"rgba(200, 164, 107, 0.14)",className:"map-pin-pulse"}),e.jsx("circle",{cx:"299",cy:"158",r:"12",fill:"rgba(122, 26, 40, 0.85)",stroke:"#DFC291",strokeWidth:"1.5"}),e.jsx("circle",{cx:"299",cy:"158",r:"4",fill:"#F6F1E9"}),e.jsxs("g",{transform:"translate(318, 136)",children:[e.jsx("rect",{width:"176",height:"44",rx:"8",fill:"rgba(20, 16, 14, 0.94)",stroke:"rgba(200, 164, 107, 0.65)"}),e.jsx("text",{x:"12",y:"18",fill:"#F6F1E9",fontSize:"12",fontWeight:"600",fontFamily:"Cormorant Garamond, Georgia, serif",children:t.store_name}),e.jsx("text",{x:"12",y:"33",fill:"#C8A46B",fontSize:"9.5",fontFamily:"JetBrains Mono, monospace",children:"88 ĐỒNG KHỞI • QUẬN 1"})]})]}),e.jsxs("div",{className:"contact-map-bar font-mono",children:[e.jsx("span",{children:`10°46'35"N • 106°42'11"E`}),e.jsx("span",{children:"CHẠM MỞ GOOGLE MAPS ↗"})]})]})})]}),e.jsx(m,{delayMs:140,children:e.jsxs("div",{className:"contact-form-card",children:[e.jsx("span",{className:"font-mono",style:{fontSize:"0.72rem",letterSpacing:"0.18em",color:"var(--gold-400)"},children:"GỬI THÔNG ĐIỆP TRỰC TUYẾN"}),e.jsx("h2",{className:"font-display",style:{fontSize:"1.95rem",marginTop:"0.35rem"},children:"Yêu Cầu Tư Vấn & Đặt Tiệc Riêng"}),b?e.jsxs("div",{style:{marginTop:"1.75rem",padding:"1.75rem",borderRadius:"14px",background:"rgba(56, 161, 121, 0.12)",border:"1px solid rgba(56, 161, 121, 0.4)"},children:[e.jsx(V,{size:32,color:"#6ee7b7"}),e.jsx("h3",{className:"font-display",style:{fontSize:"1.55rem",marginTop:"0.75rem"},children:"Đã Ghi Nhận Thông Điệp"}),e.jsx("p",{style:{color:"var(--text-secondary)",marginTop:"0.45rem",lineHeight:1.65},children:b}),e.jsx("button",{type:"button",onClick:()=>y(null),className:"btn-luxury btn-luxury--outline",style:{marginTop:"1.25rem",fontSize:"0.76rem"},children:"Gửi Thêm Yêu Cầu Khác"})]}):e.jsxs("form",{onSubmit:w,style:{marginTop:"1.5rem",display:"grid",gap:"1.1rem"},noValidate:!0,children:[e.jsxs("div",{style:{display:"grid",gridTemplateColumns:"repeat(auto-fit, minmax(200px, 1fr))",gap:"1rem"},children:[e.jsxs("div",{className:"field-group",children:[e.jsx("label",{className:"field-label",htmlFor:"ct-name",children:"Họ và tên *"}),e.jsx("input",{id:"ct-name",type:"text",value:o,onChange:s=>h(s.target.value),placeholder:"Nguyễn Minh Quân",className:`field-input ${a.fullName?"field-input--error":""}`}),a.fullName&&e.jsx("span",{className:"field-error",children:a.fullName})]}),e.jsxs("div",{className:"field-group",children:[e.jsx("label",{className:"field-label",htmlFor:"ct-phone",children:"Số điện thoại"}),e.jsx("input",{id:"ct-phone",type:"tel",value:r,onChange:s=>x(s.target.value),placeholder:"090x xxx xxx",className:`field-input ${a.phone?"field-input--error":""}`}),a.phone&&e.jsx("span",{className:"field-error",children:a.phone})]})]}),e.jsxs("div",{className:"field-group",children:[e.jsx("label",{className:"field-label",htmlFor:"ct-email",children:"Địa chỉ Email *"}),e.jsx("input",{id:"ct-email",type:"email",value:c,onChange:s=>g(s.target.value),placeholder:"quankhach@company.vn",className:`field-input ${a.email?"field-input--error":""}`}),a.email&&e.jsx("span",{className:"field-error",children:a.email})]}),e.jsxs("div",{className:"field-group",children:[e.jsx("label",{className:"field-label",htmlFor:"ct-subject",children:"Chủ đề liên hệ"}),e.jsx("input",{id:"ct-subject",type:"text",value:p,onChange:s=>k(s.target.value),className:"field-input"})]}),e.jsxs("div",{className:"field-group",children:[e.jsx("label",{className:"field-label",htmlFor:"ct-msg",children:"Nội dung chi tiết *"}),e.jsx("textarea",{id:"ct-msg",rows:5,value:d,onChange:s=>f(s.target.value),placeholder:"Chia sẻ quy mô buổi tiệc, ngày dự kiến hoặc yêu cầu thực đơn thiết kế riêng...",className:`field-input ${a.message?"field-input--error":""}`}),a.message&&e.jsx("span",{className:"field-error",children:a.message})]}),e.jsxs("button",{type:"submit",disabled:u,className:"btn-luxury btn-luxury--gold",style:{justifySelf:"start",marginTop:"0.35rem"},children:[u?e.jsx("span",{className:"spinner"}):e.jsx($,{size:15}),e.jsx("span",{children:"Gửi Yêu Cầu Tới Nhà Hàng"})]})]})]})})]})]}),e.jsx("style",{children:`
        .contact-grid {
          margin-top: 2.75rem;
          display: grid;
          grid-template-columns: 0.95fr 1.05fr;
          gap: 2.25rem;
          align-items: start;
        }
        .contact-info-card,
        .contact-form-card {
          padding: clamp(1.5rem, 3.2vw, 2.25rem);
          border-radius: var(--radius-lg);
          background: var(--bg-obsidian-card);
          border: 1px solid var(--border-subtle);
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
          width: 40px;
          height: 40px;
          border-radius: 50%;
          border: 1px solid var(--gold-border);
          background: rgba(200, 164, 107, 0.1);
          color: var(--gold-300);
          display: grid;
          place-items: center;
          flex-shrink: 0;
        }
        .contact-info-row span.font-mono {
          display: block;
          font-size: 0.68rem;
          letter-spacing: 0.18em;
          color: var(--gold-400);
        }
        .contact-info-row strong {
          display: block;
          font-size: 0.96rem;
          margin-top: 0.18rem;
          line-height: 1.5;
        }
        .contact-info-row small {
          display: block;
          font-size: 0.8rem;
          color: var(--text-muted);
          margin-top: 0.15rem;
        }
        .contact-ext-link {
          margin-top: 0.35rem;
          display: inline-flex;
          align-items: center;
          gap: 0.35rem;
          font-size: 0.72rem;
          letter-spacing: 0.12em;
          color: var(--gold-300);
        }
        .contact-map-frame {
          position: relative;
          display: block;
          height: 280px;
          border-radius: var(--radius-lg);
          overflow: hidden;
          border: 1px solid var(--gold-border-strong);
          background: #120f0d;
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
          animation: mapPulse 2.4s infinite ease-out;
        }
        @keyframes mapPulse {
          0% { transform: scale(0.7); opacity: 0.9; }
          100% { transform: scale(1.55); opacity: 0; }
        }
        .contact-map-bar {
          position: absolute;
          left: 0.85rem;
          right: 0.85rem;
          bottom: 0.75rem;
          padding: 0.45rem 0.75rem;
          border-radius: 8px;
          background: rgba(12, 10, 9, 0.86);
          backdrop-filter: blur(8px);
          border: 1px solid var(--gold-border);
          display: flex;
          justify-content: space-between;
          font-size: 0.68rem;
          letter-spacing: 0.12em;
          color: var(--gold-300);
        }

        @media (max-width: 920px) {
          .contact-grid {
            grid-template-columns: 1fr;
          }
        }
      `})]})}export{R as ContactPage};
