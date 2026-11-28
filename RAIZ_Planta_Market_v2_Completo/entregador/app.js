/* RAIZ — App do Entregador (JavaScript) */

const logoSVG = `<svg class="logo-mark" viewBox="0 0 64 64" aria-hidden="true"><path d="M31 51C22 37 15 28 5 18c11-2 22 1 28 9 2 4 2 9-2 24Z" fill="#2D6A4F"/><path d="M33 50c1-19 5-31 20-39 3 13 0 24-7 30-4 4-8 6-13 9Z" fill="#52B788"/><path d="M31 27v29" stroke="#1B4332" stroke-width="3.4" stroke-linecap="round"/></svg><span>RAIZ Entregador</span>`;

const productSeed = [
  {id:1, name:'Costela de Adão', category:'plantas', seller:'Flora Verde', emoji:'🌿', fragile:true, size:'Médio porte'},
  {id:2, name:'Zamioculca', category:'plantas', seller:'Flora Verde', emoji:'🌱', fragile:true, size:'Pequeno porte'},
  {id:3, name:'Lírio da Paz', category:'plantas', seller:'Casa Botânica', emoji:'🌾', fragile:true, size:'Médio porte'},
  {id:4, name:'Jiboia', category:'plantas', seller:'Verde Vivo', emoji:'🍃', fragile:true, size:'Pequeno porte'},
  {id:5, name:'Vaso de Cerâmica', category:'vasos', seller:'Ateliê Terra', emoji:'🏺', fragile:true, size:'Médio porte'},
  {id:6, name:'Substrato Orgânico', category:'insumos', seller:'Raiz Forte', emoji:'🧺', fragile:false, size:'Pacote 2 kg'},
  {id:7, name:'Kit de Jardinagem', category:'ferramentas', seller:'Jardim & Cia', emoji:'🧰', fragile:false, size:'Kit compacto'},
  {id:8, name:'Cachepô Natural', category:'vasos', seller:'Ateliê Terra', emoji:'🪴', fragile:true, size:'Médio porte'}
];

const deliverySeed = [
  {id:5842, distance:'2,1 km', value:12.50, pickup:'Floricultura Verde Vida', pickupAddress:'Rua das Flores, 123 • Cáceres - MT', drop:'Jardim Primavera', dropAddress:'Rua Ipê, 456 • Cáceres - MT', item:'Costela de Adão', productId:1, fragile:true, size:'Médio porte', note:'Manter a planta em pé e evitar exposição direta ao sol.'},
  {id:5841, distance:'4,8 km', value:18.90, pickup:'Viveiro Raízes', pickupAddress:'Av. Getúlio Vargas, 321 • Cáceres - MT', drop:'Centro', dropAddress:'Rua Cuiabá, 789 • Cáceres - MT', item:'Zamioculca', productId:2, fragile:true, size:'Pequeno porte', note:'Transportar o vaso em posição estável e sem pressionar a folhagem.'},
  {id:5839, distance:'3,6 km', value:15.00, pickup:'Casa Botânica', pickupAddress:'Rua Tiradentes, 119 • Cáceres - MT', drop:'Jardim Guanabara', dropAddress:'Rua 13 de Junho, 402 • Cáceres - MT', item:'Substrato Orgânico', productId:6, fragile:false, size:'Pacote 2 kg', note:'Conferir se a embalagem está lacrada antes da coleta.'}
];

function getStorage(key, fallback) {
  try {
    const item = localStorage.getItem('raiz_' + key);
    return item ? JSON.parse(item) : fallback;
  } catch (e) {
    return fallback;
  }
}

function setStorage(key, value) {
  try {
    localStorage.setItem('raiz_' + key, JSON.stringify(value));
  } catch (e) {}
}

const currentUser = window.RaizDB?.auth?.getCurrentUser();
const isRealUser = currentUser && window.RaizDB?.auth?.isDemoUser ? !window.RaizDB.auth.isDemoUser(currentUser) : false;

const state = {
  page: 'home',
  courierOnline: getStorage('courier_online', true),
  deliveries: isRealUser ? getStorage('deliveries', []) : getStorage('deliveries', structuredClone(deliverySeed)),
  deliveryHistory: isRealUser ? getStorage('delivery_history', []) : getStorage('delivery_history', [
    {id:5837, value:9.50, status:'Cancelada', date:'Ontem, 10:10'},
    {id:5835, value:22.00, status:'Concluída', date:'12/09/2026'}
  ]),
  currentDelivery: getStorage('current_delivery', null),
  deliveryStep: getStorage('delivery_step', 0),
  wallet: isRealUser ? getStorage('courier_wallet', 0.00) : getStorage('courier_wallet', 245.30),
  todayDeliveries: getStorage('today_deliveries', 0),
  todayEarnings: getStorage('today_earnings', 0.00),
  deliveryFilter: 'todas',
  historyFilter: 'todas'
};

if (!isRealUser && (!state.deliveries || !state.deliveries.length)) {
  state.deliveries = structuredClone(deliverySeed);
  setStorage('deliveries', state.deliveries);
}

const courierNavItems = [
  ['home', '⌂', 'Início'],
  ['deliveries', '▣', 'Entregas'],
  ['activeDelivery', '⌖', 'Mapa'],
  ['history', '◷', 'Histórico'],
  ['wallet', '💰', 'Carteira']
];

function money(v) {
  return `R$ ${Number(v).toFixed(2).replace('.', ',')}`;
}

function productById(id) {
  return productSeed.find(p => p.id === Number(id)) || { emoji: '📦', name: 'Item Botânico' };
}

function toast(msg) {
  const t = document.getElementById('toast');
  if (!t) return;
  t.textContent = msg;
  t.classList.add('show');
  clearTimeout(window.__toast);
  window.__toast = setTimeout(() => t.classList.remove('show'), 2000);
}

function pageTitle() {
  const all = {
    home: 'Painel do Entregador',
    deliveries: 'Entregas Disponíveis',
    activeDelivery: 'Entrega em Andamento',
    history: 'Histórico de Entregas',
    wallet: 'Minha Carteira'
  };
  return all[state.page] || 'RAIZ Entregador';
}

function go(page) {
  state.page = page;
  renderApp();
  window.scrollTo(0, 0);
}

function renderApp() {
  const appContainer = document.getElementById('appView');
  const title = pageTitle();
  const availableCount = state.deliveries.length;
  const currentUser = window.RaizDB?.auth?.getCurrentUser() || {
    nome: 'Lucas Motoboy',
    email: 'lucas.motoboy@email.com',
    role: 'entregador'
  };

  appContainer.innerHTML = `
    <div class="app-shell">
      <aside class="sidebar">
        <a class="logo" href="#home" onclick="go('home')">${logoSVG}</a>
        
        <div class="user-mini" style="cursor:pointer" onclick="go('wallet')" title="Ver minha carteira">
          <div class="row">
            <div class="avatar" style="overflow:hidden">
              ${currentUser.avatar_url ? `<img src="${currentUser.avatar_url}" style="width:100%;height:100%;object-fit:cover" />` : '🛵'}
            </div>
            <div>
              <strong>${currentUser.nome || 'Lucas Motoboy'}</strong>
              <div class="tiny ${state.courierOnline ? 'badge green' : 'badge gray'}" style="margin-top:2px">
                ${state.courierOnline ? '● Online' : '○ Offline'}
              </div>
            </div>
          </div>
        </div>

        <nav class="side-nav">
          ${courierNavItems.map(([p, i, l]) => `
            <button class="nav-btn ${state.page === p ? 'active' : ''}" onclick="go('${p}')">
              <span class="nav-icon">${i}</span>${l}
              ${p === 'deliveries' && state.courierOnline && availableCount > 0 ? `
                <span class="badge green" style="margin-left:auto;padding:2px 7px;font-size:.7rem">${availableCount}</span>
              ` : ''}
              ${p === 'activeDelivery' && state.currentDelivery ? `
                <span class="badge blue" style="margin-left:auto;padding:2px 7px;font-size:.7rem">Em rota</span>
              ` : ''}
            </button>
          `).join('')}
        </nav>

        <div class="sidebar-foot">
          <div class="hub-tag">
            <span>🌿</span>
            <span>Entregas Seguras</span>
          </div>
          <a class="nav-btn" href="../index.html">↩ Central de Apps</a>
        </div>
      </aside>

      <main class="main">
        <header class="topbar">
          <div>
            <h2>${title}</h2>
            <div class="tiny muted">RAIZ • Logística Botânica</div>
          </div>
          <div class="top-actions">
            <div id="topAuthContainer"></div>
            <label class="row" style="background:var(--card);padding:4px 8px;border:1px solid var(--border);border-radius:12px;cursor:pointer;gap:4px">
              <span style="font-weight:800;font-size:.72rem">${state.courierOnline ? 'ON' : 'OFF'}</span>
              <span class="switch" style="width:38px;height:22px;margin-left:2px">
                <input type="checkbox" ${state.courierOnline ? 'checked' : ''} onchange="toggleCourier(this.checked)">
                <span class="slider" style="border-radius:999px"></span>
              </span>
            </label>
            <button class="icon-btn" onclick="toast('Nenhum alerta de rota no momento')" title="Notificações">🔔</button>
            <a class="icon-btn mobile-only" href="../index.html" title="Voltar ao portal">↩</a>
          </div>
        </header>

        <div class="app-content" id="pageContent"></div>
      </main>
    </div>

    <nav class="bottom-nav">
      ${courierNavItems.map(([p, i, l]) => `
        <button class="nav-btn ${state.page === p ? 'active' : ''}" onclick="go('${p}')">
          <span class="nav-icon">${i}</span>
          <span>${l}</span>
          ${p === 'deliveries' && state.courierOnline && availableCount > 0 ? `<span class="icon-badge">${availableCount}</span>` : ''}
          ${p === 'activeDelivery' && state.currentDelivery ? `<span class="icon-badge" style="background:var(--blue-500)">1</span>` : ''}
        </button>
      `).join('')}
    </nav>
  `;

  if (window.RaizDB && window.RaizDB.renderAuthTopbar) {
    window.RaizDB.renderAuthTopbar(document.getElementById('topAuthContainer'), { role: 'entregador' });
  }

  renderPage();
}

function renderPage() {
  const c = document.getElementById('pageContent');
  if (!c) return;

  if (state.page === 'home') {
    const user = window.RaizDB?.auth?.getCurrentUser() || { nome: 'Lucas Motoboy' };
    c.innerHTML = `
      <div class="page-title">
        <div>
          <h1>Olá, ${user.nome ? user.nome.split(' ')[0] : 'Entregador'}!</h1>
          <p>Você está ${state.courierOnline ? 'online e apto a receber novas chamadas de entrega.' : 'offline no momento. Fique online para visualizar corridas.'}</p>
        </div>
      </div>

      <div class="hero-card" style="min-height:220px">
        <span class="badge ${state.courierOnline ? 'green' : 'orange'}">
          ${state.courierOnline ? '● Conectado à Rede' : '○ Disponibilidade Pausada'}
        </span>
        <h2 style="margin-top:10px">
          ${state.courierOnline ? 'Novas entregas disponíveis na sua área!' : 'Conecte-se para começar a faturar'}
        </h2>
        <p>
          ${state.courierOnline ? 'Consulte as rotas botânicas disponíveis e escolha as melhores oportunidades de Cáceres - MT.' : 'Ative seu status para receber oportunidades próximas com cuidados especiais de plantas.'}
        </p>
        <button class="btn btn-primary" onclick="toggleCourier(!state.courierOnline)">
          ${state.courierOnline ? 'Ver entregas disponíveis' : '✓ Ficar online agora'}
        </button>
        <div class="plant">🛵</div>
      </div>

      <div class="grid-3" style="margin-top:18px">
        <div class="card metric">
          <div class="label">Entregas Realizadas Hoje</div>
          <div class="value">${state.todayDeliveries}</div>
          <div class="small muted" style="margin-top:4px">Meta diária: 5 entregas</div>
        </div>
        <div class="card metric">
          <div class="label">Ganhos de Hoje</div>
          <div class="value" style="color:var(--green)">${money(state.todayEarnings)}</div>
          <div class="small muted" style="margin-top:4px">Sem taxas ocultas</div>
        </div>
        <div class="card metric">
          <div class="label">Saldo em Carteira</div>
          <div class="value">${money(state.wallet)}</div>
          <button class="small" style="background:none;border:none;color:var(--deep);font-weight:bold;padding:0;margin-top:4px;cursor:pointer" onclick="go('wallet')">
            Ver detalhes da carteira ›
          </button>
        </div>
      </div>

      ${state.currentDelivery ? `
        <div class="card" style="margin-top:18px;border-color:var(--sage);background:linear-gradient(180deg,#fff,#F4FBF6)">
          <div class="row space">
            <div>
              <span class="badge blue">Corrida em Andamento</span>
              <h3 style="margin:8px 0 2px">Entrega #${state.currentDelivery.id} — ${money(state.currentDelivery.value)}</h3>
              <div class="small muted">Item: ${state.currentDelivery.item} (${state.currentDelivery.pickup} ➔ ${state.currentDelivery.drop})</div>
            </div>
            <button class="btn btn-primary" onclick="go('activeDelivery')">Acessar rota ativa</button>
          </div>
        </div>
      ` : ''}
    `;
    return;
  }

  if (state.page === 'deliveries') {
    c.innerHTML = deliveriesPage();
    return;
  }

  if (state.page === 'activeDelivery') {
    c.innerHTML = activeDeliveryPage();
    return;
  }

  if (state.page === 'history') {
    c.innerHTML = historyPage();
    return;
  }

  if (state.page === 'wallet') {
    c.innerHTML = walletPage();
    return;
  }
}

function toggleCourier(v) {
  state.courierOnline = typeof v === 'boolean' ? v : !state.courierOnline;
  setStorage('courier_online', state.courierOnline);
  if (state.courierOnline && state.page === 'home') {
    state.page = 'deliveries';
  }
  renderApp();
  toast(state.courierOnline ? 'Você está ONLINE e recebendo entregas' : 'Você ficou OFFLINE');
}

function deliveriesPage() {
  if (!state.courierOnline) {
    return `
      <div class="empty">
        <div class="big">🛵</div>
        <h3>Você está offline</h3>
        <p>Ative sua disponibilidade para receber corridas botânicas e visualizar o valor de cada entrega.</p>
        <button class="btn btn-primary" onclick="toggleCourier(true)" style="margin-top:10px">Ficar online agora</button>
      </div>
    `;
  }

  let list = state.deliveries;
  if (state.deliveryFilter === 'proximas') {
    list = [...state.deliveries].sort((a, b) => parseFloat(a.distance) - parseFloat(b.distance));
  } else if (state.deliveryFilter === 'melhor_valor') {
    list = [...state.deliveries].sort((a, b) => b.value - a.value);
  }

  return `
    <div class="page-title">
      <div>
        <h1>Entregas Disponíveis</h1>
        <p>Confira distância, valor do frete, cuidados botânicos e pontos de coleta.</p>
      </div>
      <span class="badge green">● Conectado em Cáceres - MT</span>
    </div>

    <div class="filter-line">
      <button class="chip ${state.deliveryFilter === 'todas' ? 'active' : ''}" onclick="setDeliveryFilter('todas')">
        Todas (${state.deliveries.length})
      </button>
      <button class="chip ${state.deliveryFilter === 'proximas' ? 'active' : ''}" onclick="setDeliveryFilter('proximas')">
        Mais próximas
      </button>
      <button class="chip ${state.deliveryFilter === 'melhor_valor' ? 'active' : ''}" onclick="setDeliveryFilter('melhor_valor')">
        Melhor valor
      </button>
    </div>

    ${list.length ? `
      <div class="grid-2">
        ${list.map(d => `
          <div class="card">
            <div class="row space">
              <strong>📍 Distância total: ${d.distance}</strong>
              <strong class="money" style="font-size:1.25rem">${money(d.value)}</strong>
            </div>
            <div class="divider"></div>
            <div class="small">
              <strong style="color:var(--deep)">🟢 Coleta: ${d.pickup}</strong>
              <div class="muted">${d.pickupAddress}</div>
            </div>
            <div class="small" style="margin-top:10px">
              <strong style="color:#C62828">🔴 Entrega: ${d.drop}</strong>
              <div class="muted">${d.dropAddress}</div>
            </div>
            <div class="row wrap" style="margin-top:14px">
              <span class="badge gray">📦 ${d.item}</span>
              ${d.fragile ? '<span class="badge orange">⚠ Espécie Frágil</span>' : ''}
              <span class="badge gray">${d.size}</span>
            </div>
            <button class="btn btn-primary btn-block" style="margin-top:16px" onclick="openDeliveryDetail(${d.id})">
              Ver detalhes e rota
            </button>
          </div>
        `).join('')}
      </div>
    ` : `
      <div class="empty">
        <div class="big">📦</div>
        <h3>Nenhuma entrega disponível no momento</h3>
        <p>Aguarde novos pedidos de clientes ou volte ao painel inicial.</p>
      </div>
    `}
  `;
}

function setDeliveryFilter(f) {
  state.deliveryFilter = f;
  renderPage();
}

function openDeliveryDetail(id) {
  const d = state.deliveries.find(x => x.id === id);
  if (!d) return;

  const prod = productById(d.productId);

  openModal(`
    <div class="modal-head">
      <div>
        <h2>Detalhes da Entrega</h2>
        <div class="small muted">Corrida #${d.id} • ${d.distance}</div>
      </div>
      <button class="icon-btn" onclick="closeModal()">✕</button>
    </div>
    <div class="modal-body">
      <div class="row space">
        <strong>Remuneração da Corrida</strong>
        <strong class="money" style="font-size:1.4rem;color:var(--green)">${money(d.value)}</strong>
      </div>
      <div class="divider"></div>
      
      <div class="timeline">
        <div class="timeline-step current">
          <div class="timeline-marker">
            <div class="timeline-dot">1</div>
            <div class="timeline-line"></div>
          </div>
          <div class="timeline-copy">
            <strong>Coleta: ${d.pickup}</strong>
            <small>${d.pickupAddress}</small>
          </div>
        </div>
        <div class="timeline-step">
          <div class="timeline-marker">
            <div class="timeline-dot">2</div>
            <div class="timeline-line"></div>
          </div>
          <div class="timeline-copy">
            <strong>Destino do Cliente: ${d.drop}</strong>
            <small>${d.dropAddress}</small>
          </div>
        </div>
      </div>

      <h3 style="margin:16px 0 8px">Item para Transporte</h3>
      <div class="list-item">
        <div class="thumb">${prod.emoji}</div>
        <div class="list-main">
          <strong>${d.item}</strong>
          <small>Volume: 1 unidade • ${d.size}</small>
        </div>
        ${d.fragile ? '<span class="badge orange">⚠ Cuidado com Folhas e Vasos</span>' : ''}
      </div>

      <h3 style="margin:16px 0 8px">Instruções de Transporte Seguro</h3>
      <div class="card soft">
        <div class="small">🌱 <strong>Orientações:</strong> ${d.note}</div>
      </div>

      <button class="btn btn-primary btn-block" style="margin-top:20px" onclick="acceptDelivery(${d.id})">
        Aceitar esta entrega por ${money(d.value)}
      </button>
    </div>
  `);
}

function acceptDelivery(id) {
  const d = state.deliveries.find(x => x.id === id);
  if (!d) return;

  state.currentDelivery = d;
  state.deliveryStep = 0;
  state.deliveries = state.deliveries.filter(x => x.id !== id);

  setStorage('current_delivery', state.currentDelivery);
  setStorage('delivery_step', 0);
  setStorage('deliveries', state.deliveries);

  closeModal();
  state.page = 'activeDelivery';
  renderApp();
  toast('Corrida aceita! Siga para o ponto de coleta.');
}

function activeDeliveryPage() {
  const d = state.currentDelivery;
  if (!d) {
    return `
      <div class="empty">
        <div class="big">🗺️</div>
        <h3>Nenhuma entrega em andamento</h3>
        <p>Aceite uma oportunidade disponível para acompanhar o trajeto no mapa.</p>
        <button class="btn btn-primary" onclick="go('deliveries')" style="margin-top:12px">
          Ver entregas disponíveis
        </button>
      </div>
    `;
  }

  const prod = productById(d.productId);
  const stepTitles = [
    'Siga para o ponto de coleta na floricultura.',
    'Item coletado com sucesso. Siga para a entrega do cliente.',
    'Entrega finalizada com sucesso! Ganhos creditados.'
  ];

  return `
    <div class="page-title">
      <div>
        <h1>Entrega em Rota #${d.id}</h1>
        <p>${stepTitles[state.deliveryStep] || 'Acompanhe as instruções.'}</p>
      </div>
      <strong class="money" style="font-size:1.35rem;color:var(--green)">${money(d.value)}</strong>
    </div>

    <div class="grid-2">
      <div class="card">
        <div class="map-box">
          <div class="road r1"></div>
          <div class="road r2"></div>
          <div class="road r3"></div>
          <div class="block" style="left:8%;top:12%;width:100px;height:70px"></div>
          <div class="block" style="right:8%;top:16%;width:120px;height:65px"></div>
          <div class="block" style="right:26%;bottom:10%;width:90px;height:65px"></div>
          <div class="route"></div>
          <div class="pin green" title="Coleta: ${d.pickup}"><span>✓</span></div>
          <div class="pin blue" title="Sua posição atual"></div>
          <div class="pin red" title="Destino: ${d.drop}"><span>●</span></div>
        </div>
        <button class="btn btn-primary btn-block" style="margin-top:14px" onclick="toast('Navegação GPS iniciada em Cáceres - MT (Modo Simulação)')">
          ➤ Iniciar navegação no GPS
        </button>
      </div>

      <div class="card">
        <h3 style="margin-top:0">Progresso da Rota</h3>
        ${deliveryTimeline(d)}

        <div class="divider"></div>

        <div class="small muted" style="margin-bottom:12px">
          Item: <strong>${d.item}</strong> (${d.fragile ? '⚠ Item frágil' : 'Padrão'})
        </div>

        ${state.deliveryStep === 0 ? `
          <button class="btn btn-primary btn-block" onclick="confirmPickup()">
            Confirmar coleta na loja
          </button>
        ` : state.deliveryStep === 1 ? `
          <button class="btn btn-primary btn-block" onclick="confirmDropoff()">
            Confirmar entrega ao cliente
          </button>
        ` : `
          <div class="card soft" style="text-align:center">
            <div class="success-icon" style="width:55px;height:55px;font-size:1.4rem">✓</div>
            <strong>Entrega Concluída com Sucesso!</strong>
            <div class="money" style="font-size:1.3rem;margin-top:7px;color:var(--green)">+ ${money(d.value)}</div>
            <button class="btn btn-outline btn-block" style="margin-top:12px" onclick="clearCurrentDelivery()">
              Voltar para novas entregas
            </button>
          </div>
        `}
      </div>
    </div>
  `;
}

function deliveryTimeline(d) {
  const labels = [
    ['Ponto de Coleta', `${d.pickup} • ${d.pickupAddress}`],
    ['Em Deslocamento', 'Em trânsito com segurança botânica até o destino'],
    ['Destino do Cliente', `${d.drop} • ${d.dropAddress}`]
  ];
  return `
    <div class="timeline">
      ${labels.map((x, i) => `
        <div class="timeline-step ${i < state.deliveryStep ? 'done' : i === state.deliveryStep ? 'current' : ''}">
          <div class="timeline-marker">
            <div class="timeline-dot">${i < state.deliveryStep ? '✓' : ''}</div>
            <div class="timeline-line"></div>
          </div>
          <div class="timeline-copy">
            <strong>${x[0]}</strong>
            <small>${x[1]}</small>
          </div>
        </div>
      `).join('')}
    </div>
  `;
}

function confirmPickup() {
  const d = state.currentDelivery;
  const prod = productById(d.productId);

  openModal(`
    <div class="modal-head">
      <h2>Confirmação de Coleta na Loja</h2>
      <button class="icon-btn" onclick="closeModal()">✕</button>
    </div>
    <div class="modal-body">
      <div class="card" style="height:150px;background:linear-gradient(150deg,#EBF7EE,#D8EBDD);display:grid;place-items:center;font-size:4rem">
        🏪
      </div>
      <h3 style="margin:12px 0 2px">${d.pickup}</h3>
      <div class="small muted">${d.pickupAddress}</div>

      <h3 style="margin:16px 0 6px">Itens para Coletar</h3>
      <div class="list-item">
        <div class="thumb">${prod.emoji}</div>
        <div class="list-main">
          <strong>${d.item}</strong>
          <small>Volume: 1 unidade • ${d.size}</small>
        </div>
        ${d.fragile ? '<span class="badge orange">⚠ Frágil</span>' : ''}
      </div>

      <div class="card soft" style="margin-top:14px">
        <label class="row" style="cursor:pointer">
          <input id="pickupCheck" type="checkbox" style="width:20px;height:20px">
          <span class="small"><strong>Checklist:</strong> Confirmo que conferi o vaso/planta e que o item está íntegro e embalado adequadamente.</span>
        </label>
      </div>

      <button class="btn btn-primary btn-block" style="margin-top:18px" onclick="finishPickup()">
        Confirmar coleta e iniciar rota
      </button>
    </div>
  `);
}

function finishPickup() {
  const chk = document.getElementById('pickupCheck');
  if (!chk || !chk.checked) {
    toast('Marque a confirmação de conferência das plantas');
    return;
  }

  state.deliveryStep = 1;
  setStorage('delivery_step', 1);

  // Atualiza também o pedido do cliente para "Em transporte"
  const clientOrder = getStorage('client_active_order', null);
  if (clientOrder) {
    clientOrder.step = 2;
    clientOrder.status = 'Em transporte';
    setStorage('client_active_order', clientOrder);
  }

  // Sincroniza com PostgreSQL Online se configurado
  if (window.RaizDB && window.RaizDB.isConfigured() && state.currentDelivery) {
    window.RaizDB.entregador.atualizarEtapa(state.currentDelivery.id, 2, 'Em andamento');
  }

  // Sincroniza com API REST Backend se ativa
  if (window.RaizAPI && state.currentDelivery) {
    window.RaizAPI.entregador.atualizarEtapa(state.currentDelivery.id, {
      etapa: 2,
      status: 'Em andamento',
      checklistVaso: true,
      checklistFolhagem: true
    }).catch(() => {});
  }

  closeModal();
  renderPage();
  toast('Coleta confirmada! Siga com cuidado para o cliente.');
}

function confirmDropoff() {
  const d = state.currentDelivery;
  const prod = productById(d.productId);

  openModal(`
    <div class="modal-head">
      <h2>Confirmação de Entrega ao Cliente</h2>
      <button class="icon-btn" onclick="closeModal()">✕</button>
    </div>
    <div class="modal-body">
      <div class="card soft">
        <strong>🔴 Destino: ${d.drop}</strong>
        <div class="small muted" style="margin-top:3px">${d.dropAddress}</div>
      </div>

      <h3 style="margin:16px 0 6px">Item Entregue</h3>
      <div class="list-item">
        <div class="thumb">${prod.emoji}</div>
        <div class="list-main">
          <strong>${d.item}</strong>
          <small>1 unidade entregue</small>
        </div>
      </div>

      <div class="card soft" style="margin-top:14px">
        <label class="row" style="cursor:pointer">
          <input id="dropCheck" type="checkbox" style="width:20px;height:20px">
          <span class="small"><strong>Checklist:</strong> Confirmo que o cliente ou responsável recebeu o pedido botânico em mãos.</span>
        </label>
      </div>

      <button class="btn btn-primary btn-block" style="margin-top:18px" onclick="finishDropoff()">
        Finalizar entrega e receber ${money(d.value)}
      </button>
    </div>
  `);
}

function finishDropoff() {
  const chk = document.getElementById('dropCheck');
  if (!chk || !chk.checked) {
    toast('Marque a confirmação de recebimento do cliente');
    return;
  }

  const d = state.currentDelivery;
  state.deliveryStep = 2;
  state.wallet += d.value;
  state.todayDeliveries += 1;
  state.todayEarnings += d.value;

  state.deliveryHistory.unshift({
    id: d.id,
    value: d.value,
    status: 'Concluída',
    date: 'Hoje, agora'
  });

  setStorage('delivery_step', 2);
  setStorage('courier_wallet', state.wallet);
  setStorage('today_deliveries', state.todayDeliveries);
  setStorage('today_earnings', state.todayEarnings);
  setStorage('delivery_history', state.deliveryHistory);

  // Atualiza pedido do cliente para "Entregue"
  const clientOrder = getStorage('client_active_order', null);
  if (clientOrder) {
    clientOrder.step = 3;
    clientOrder.status = 'Entregue';
    setStorage('client_active_order', clientOrder);
  }

  // Sincroniza com PostgreSQL Online se configurado
  if (window.RaizDB && window.RaizDB.isConfigured() && d) {
    window.RaizDB.entregador.atualizarEtapa(d.id, 3, 'Concluída');
  }

  // Sincroniza com API REST Backend se ativa
  if (window.RaizAPI && d) {
    window.RaizAPI.entregador.atualizarEtapa(d.id, {
      etapa: 3,
      status: 'Concluída',
      checklistVaso: true,
      checklistFolhagem: true,
      checklistEntrega: true
    }).catch(() => {});
  }

  closeModal();
  renderPage();
  toast(`Entrega concluída com sucesso! + ${money(d.value)} creditados na carteira.`);
}

function clearCurrentDelivery() {
  state.currentDelivery = null;
  state.deliveryStep = 0;
  setStorage('current_delivery', null);
  setStorage('delivery_step', 0);
  go('deliveries');
}

function historyPage() {
  let list = state.deliveryHistory;
  if (state.historyFilter === 'concluidas') list = state.deliveryHistory.filter(x => x.status === 'Concluída');
  if (state.historyFilter === 'canceladas') list = state.deliveryHistory.filter(x => x.status === 'Cancelada');

  return `
    <div class="page-title">
      <div>
        <h1>Histórico de Entregas</h1>
        <p>Acompanhe todos os serviços finalizados e cancelados na sua conta.</p>
      </div>
    </div>

    <div class="filter-line">
      <button class="chip ${state.historyFilter === 'todas' ? 'active' : ''}" onclick="setHistoryFilter('todas')">
        Todas (${state.deliveryHistory.length})
      </button>
      <button class="chip ${state.historyFilter === 'concluidas' ? 'active' : ''}" onclick="setHistoryFilter('concluidas')">
        Concluídas (${state.deliveryHistory.filter(x => x.status === 'Concluída').length})
      </button>
      <button class="chip ${state.historyFilter === 'canceladas' ? 'active' : ''}" onclick="setHistoryFilter('canceladas')">
        Canceladas (${state.deliveryHistory.filter(x => x.status === 'Cancelada').length})
      </button>
    </div>

    <div class="card">
      <div class="list">
        ${list.length ? list.map(x => `
          <div class="list-item">
            <div class="thumb" style="color:var(--deep)">🛵</div>
            <div class="list-main">
              <strong>Corrida #${x.id}</strong>
              <small>${x.date}</small>
            </div>
            <strong class="money">${money(x.value)}</strong>
            <span class="badge ${x.status === 'Concluída' ? 'green' : 'red'}">${x.status}</span>
          </div>
        `).join('') : `
          <div class="empty">
            <div class="big">📋</div>
            Nenhum registro encontrado no histórico.
          </div>
        `}
      </div>
    </div>
  `;
}

function setHistoryFilter(f) {
  state.historyFilter = f;
  renderPage();
}

function walletPage() {
  const vals = [24, 42, 35, 58, 48, 70, 62];
  const completed = state.deliveryHistory.filter(x => x.status === 'Concluída');

  return `
    <div class="page-title">
      <div>
        <h1>Minha Carteira</h1>
        <p>Saldo para saque, histórico de ganhos semanais e extrato detalhado.</p>
      </div>
    </div>

    <div class="grid-2">
      <div class="card" style="background:linear-gradient(135deg,var(--deep),#40916C);color:white">
        <div class="small" style="color:#D8F3DC">Saldo disponível para resgate via Pix</div>
        <div style="font-size:2.3rem;font-weight:950;margin-top:6px">${money(state.wallet)}</div>
        <p class="small" style="color:#E8F5E9;margin-top:6px">Transferências instantâneas sem taxa para sua chave Pix cadastrada.</p>
        <button class="btn" style="background:#fff;color:var(--deep);margin-top:14px" onclick="toast('Solicitação de transferência Pix de ${money(state.wallet)} simulada com sucesso!')">
          Sacar valor via Pix
        </button>
      </div>

      <div class="card">
        <div class="row space">
          <h3 style="margin:0">Ganhos da Semana</h3>
          <span class="money" style="color:var(--green)">R$ 98,40</span>
        </div>
        <div class="stat-bars">
          ${vals.map((v, i) => `
            <div class="bar-col" title="Ganhos: R$ ${(v * 2.2).toFixed(2)}">
              <div class="bar" style="height:${v}px"></div>
              <span>${['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'][i]}</span>
            </div>
          `).join('')}
        </div>
      </div>
    </div>

    <div class="card" style="margin-top:18px">
      <h3 style="margin-top:0">Últimas Transações Recebidas</h3>
      <div class="list">
        ${completed.length ? completed.map(x => `
          <div class="list-item">
            <div class="thumb" style="color:var(--green)">✓</div>
            <div class="list-main">
              <strong>Pagamento por Entrega #${x.id}</strong>
              <small>${x.date} • Transferência concluída</small>
            </div>
            <strong style="color:var(--green);font-size:1.1rem">+ ${money(x.value)}</strong>
          </div>
        `).join('') : `
          <div class="empty">Nenhuma transação concluída ainda.</div>
        `}
      </div>
    </div>
  `;
}

function openModal(html, wide = false) {
  const m = document.getElementById('modal');
  m.innerHTML = `<div class="modal-card ${wide ? 'wide' : ''}" onclick="event.stopPropagation()">${html}</div>`;
  m.classList.add('open');
}

function closeModal() {
  document.getElementById('modal').classList.remove('open');
}

function modalBackdrop(e) {
  if (e.target.id === 'modal') closeModal();
}

// Inicializa a aplicação
renderApp();

if (window.RaizDB) {
  window.RaizDB.renderDbStatusUI('App do Entregador');
  if (window.RaizDB.isConfigured()) {
    window.RaizDB.entregador.getCorridas().then(dbCorridas => {
      if (dbCorridas && dbCorridas.length) {
        state.deliveries = dbCorridas;
        setStorage('deliveries', dbCorridas);
        renderApp();
      }
    });
  }
}

window.addEventListener('raiz:auth-changed', () => {
  renderApp();
});


