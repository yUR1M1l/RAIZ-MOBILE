/* RAIZ: persistencia local IndexedDB + sincronizacao REST Supabase com RLS.
   O app sempre salva primeiro no dispositivo; pendencias sao idempotentes por UUID.
   O remoto requer autenticacao real Supabase Auth e tabelas do 05_RAIZ.sql. */
(() => {
  'use strict';
  const $ = id => document.getElementById(id);
  const CONFIG = window.RAIZ_SUPABASE_CONFIG || {};
  const client = window.supabase && CONFIG.url && CONFIG.anonKey
    ? window.supabase.createClient(CONFIG.url.replace(/\/rest\/v1\/?$/, ''), CONFIG.anonKey)
    : null;
  const state = { db: null, user: null, lastId: localStorage.getItem('raiz_dados_last_user') || 'guest', busy: false };
  const categoryNames = { plantas: 'Plantas', vasos: 'Vasos', insumos: 'Insumos', ferramentas: 'Ferramentas' };
  let notificationTimer;

  function notify(message, error = false) {
    const area = $('feedback'); area.textContent = message; area.className = 'feedback show' + (error ? ' error' : '');
    clearTimeout(notificationTimer); notificationTimer = setTimeout(() => { area.className = 'feedback'; }, 6500);
  }
  function showLoading(loading) { $('loading').hidden = !loading; $('sync').disabled = loading; $('save-product').disabled = loading; }
  const now = () => new Date().toISOString();
  const uuid = () => globalThis.crypto && crypto.randomUUID ? crypto.randomUUID() : 'xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx'.replace(/[xy]/g, c => { const r = Math.floor(Math.random() * 16); return (c === 'x' ? r : (r & 3 | 8)).toString(16); });

  function openDb() {
    return new Promise((resolve, reject) => {
      const req = indexedDB.open('raiz_persistencia_v1', 1);
      req.onupgradeneeded = () => {
        const db = req.result;
        if (!db.objectStoreNames.contains('products')) db.createObjectStore('products', { keyPath: 'id' });
        if (!db.objectStoreNames.contains('profiles')) db.createObjectStore('profiles', { keyPath: 'id' });
      };
      req.onsuccess = () => resolve(req.result);
      req.onerror = () => reject(req.error);
    });
  }
  function query(store, method, value) {
    return new Promise((resolve, reject) => {
      const tx = state.db.transaction(store, method === 'get' || method === 'getAll' ? 'readonly' : 'readwrite');
      const s = tx.objectStore(store), req = method === 'getAll' ? s.getAll() : s[method](value);
      tx.oncomplete = () => resolve(req.result);
      tx.onerror = () => reject(tx.error);
      tx.onabort = () => reject(tx.error);
    });
  }
  function activeId() { return state.user?.id || state.lastId || 'guest'; }
  function myProduct(p) { return p.owner_id === activeId() || (p.owner_id === 'guest' && activeId() !== 'guest'); }
  function visibleProducts(data) { return data.filter(p => !p.deleted_at && myProduct(p)); }

  function renderStatus(pending) {
    const connected = navigator.onLine && !!state.user && !!client;
    const msg = `${navigator.onLine ? 'Rede disponível' : 'Offline'} · ${state.user ? 'Autenticado' : 'Acesso local'} · ${pending} pendente(s)`;
    $('status').textContent = msg;
    $('session-text').textContent = state.user
      ? `Conectado como ${state.user.email}. Alterações locais são sincronizadas com a conta.`
      : 'Modo local: CRUD disponível sem conexão. Para sincronizar com Supabase, crie uma conta ou entre.';
  }
  async function render() {
    const data = await query('products', 'getAll');
    const profile = await query('profiles', 'get', activeId());
    if (profile && !profile.deleted) {
      if (document.activeElement !== $('profile-name')) $('profile-name').value = profile.nome || '';
      if (document.activeElement !== $('profile-phone')) $('profile-phone').value = profile.telefone || '';
    } else if (state.user && !document.activeElement?.closest?.('#profile-form')) {
      $('profile-name').value = state.user.user_metadata?.nome || state.user.user_metadata?.full_name || '';
      $('profile-phone').value = '';
    }
    const pending = data.filter(p => p.pending && myProduct(p)).length + (profile?.pending ? 1 : 0);
    renderStatus(pending);
    const search = $('search').value.trim().toLocaleLowerCase('pt-BR'), cat = $('filter-category').value;
    const items = visibleProducts(data).filter(p => (!cat || p.categoria === cat) && (!search || [p.nome, p.descricao].join(' ').toLocaleLowerCase('pt-BR').includes(search)));
    $('result-info').textContent = `${items.length} produto(s) encontrados`;
    const list = $('product-list'); list.replaceChildren(); $('empty').hidden = items.length > 0;
    items.sort((a, b) => b.updated_at.localeCompare(a.updated_at));
    for (const p of items) {
      const el = document.createElement('article');el.className = 'product';
      const h3 = document.createElement('h3');h3.textContent = p.nome;
      const price = document.createElement('div'); price.className = 'price';price.textContent = Number(p.preco).toLocaleString('pt-BR', {style:'currency',currency:'BRL'});
      const desc = document.createElement('p');desc.className = 'description muted small';desc.textContent = p.descricao || 'Sem descrição.';
      const info = document.createElement('div');
      for (const t of [categoryNames[p.categoria] || p.categoria, `Estoque: ${p.estoque}`, p.ativo ? 'Ativo' : 'Inativo', ...(p.pending ? ['Pendente de envio'] : [])]) {
        const badge = document.createElement('span');badge.className = `pill${t === 'Pendente de envio' ? ' pending' : ''}`;badge.textContent=t;info.appendChild(badge);
      }
      const actions = document.createElement('div');actions.className='actions';
      const edit = document.createElement('button');edit.className='outline';edit.textContent='Editar';edit.addEventListener('click',()=>editProduct(p.id));
      const detail = document.createElement('button');detail.className='quiet';detail.textContent='Detalhes';detail.addEventListener('click',()=>alert(`Produto: ${p.nome}\nCategoria: ${p.categoria}\nPreço: R$ ${Number(p.preco).toFixed(2)}\nEstoque: ${p.estoque}\nDescrição: ${p.descricao || 'Não informada'}\nUUID: ${p.id}`));
      const del = document.createElement('button');del.className='danger';del.textContent='Excluir';del.addEventListener('click',()=>deleteProduct(p.id));
      actions.append(edit,detail,del);el.append(h3,price,desc,info,actions);list.appendChild(el);
    }
  }
  function resetProductForm() { $('product-form').reset();$('product-id').value='';$('product-active').checked=true; }
  async function editProduct(id) {
    const p=await query('products','get',id);if (!p)return;
    $('product-id').value=p.id;$('product-name').value=p.nome;$('product-category').value=p.categoria;
    $('product-price').value=p.preco;$('product-stock').value=p.estoque;$('product-desc').value=p.descricao;
    $('product-active').checked=p.ativo;$('product-name').focus();window.scrollTo({top:$('product-form').getBoundingClientRect().top+window.scrollY-95,behavior:'smooth'});
  }
  async function saveProduct(event) {
    event.preventDefault();
    const id=$('product-id').value || uuid();
    const previous=await query('products','get',id);
    const preco=Number($('product-price').value),estoque=Number($('product-stock').value);
    if(!Number.isFinite(preco)||preco<0||!Number.isInteger(estoque)||estoque<0){notify('Informe preço e estoque válidos.',true);return;}
    const p={ id, owner_id:previous?.owner_id || activeId(),nome:$('product-name').value.trim(),categoria:$('product-category').value,
      preco,estoque,descricao:$('product-desc').value.trim(),ativo:$('product-active').checked,
      updated_at:now(),deleted_at:null,pending:true};
    if (p.nome.length<2){notify('Nome muito curto.',true);return;}
    await query('products','put',p);resetProductForm();await render();notify('Produto salvo no dispositivo.');
    if (navigator.onLine) sync().catch(e=>notify(`Pendente: ${e.message}`,true));
  }
  async function deleteProduct(id) {
    if (!confirm('Excluir este produto? A exclusão será sincronizada quando houver conexão.'))return;
    const p=await query('products','get',id);if (!p)return;
    await query('products','put',{...p,deleted_at:now(),updated_at:now(),pending:true});
    await render();notify('Produto excluído localmente; exclusão pendente de sincronização.');
    if (navigator.onLine)sync().catch(e=>notify(`Pendente: ${e.message}`,true));
  }
  async function saveProfile(event) {
    event.preventDefault();const nome=$('profile-name').value.trim(),telefone=$('profile-phone').value.trim();
    if(nome.length<2){notify('Informe seu nome.',true);return;}
    const id=activeId();await query('profiles','put',{id,nome,telefone,deleted:false,pending:true,updated_at:now()});
    await render();notify('Perfil salvo no dispositivo.');if(navigator.onLine)sync().catch(e=>notify(e.message,true));
  }
  async function deleteProfile() {
    if(!confirm('Remover dados do seu perfil? Sua conta de acesso NÃO será excluída.'))return;
    const id=activeId();await query('profiles','put',{id,nome:'',telefone:'',deleted:true,pending:true,updated_at:now()});
    $('profile-name').value='';$('profile-phone').value='';await render();notify('Exclusão de perfil registrada localmente.');
    if(navigator.onLine)sync().catch(e=>notify(e.message,true));
  }
  function clientError(error) {
    const text=error?.message || String(error);
    if(/fetch|network|Failed to|timeout/i.test(text))return 'Sem comunicação com o Supabase. As alterações continuam guardadas localmente.';
    return `${text}. Verifique a autenticação, o SQL de tabelas e as políticas RLS.`;
  }
  async function authAction(event) {
    event.preventDefault();if(!client){$('auth-message').textContent='Biblioteca do Supabase indisponível. O CRUD local continua funcionando.';return;}
    if(!navigator.onLine){$('auth-message').textContent='Para cadastro/login inicial é necessário estar online.';return;}
    const submitter=event.submitter;const action=submitter?.value || 'entrar';
    const form=new FormData($('auth-form'));const email=String(form.get('email')).trim().toLowerCase(),password=String(form.get('senha'));
    $('auth-message').textContent='Processando autenticação…';
    try{
      const res=action==='cadastrar'
        ? await client.auth.signUp({email,password,options:{data:{nome:String(form.get('nome')||'').trim()}}})
        : await client.auth.signInWithPassword({email,password});
      if(res.error)throw res.error;
      if(res.data.session && res.data.user){state.user=res.data.user;state.lastId=res.data.user.id;localStorage.setItem('raiz_dados_last_user',state.lastId);$('auth-message').textContent='Conta autenticada com sucesso.';}
      else $('auth-message').textContent='Cadastro recebido. Verifique seu e-mail e confirme a conta antes de entrar.';
      await render();if(state.user)await sync();
    }catch(e){$('auth-message').textContent=clientError(e);notify(clientError(e),true);}
  }
  async function logout() {
    if (client) await client.auth.signOut();
    state.user=null;state.lastId='guest';localStorage.removeItem('raiz_dados_last_user');
    $('auth-message').textContent='Sessão encerrada.';await render();
  }
  function getSessionOrNull() {return client?client.auth.getSession().then(r=>r.data?.session||null).catch(()=>null):Promise.resolve(null);}
  async function sync() {
    if(state.busy)return;
    if(!navigator.onLine){await render();notify('Offline: a sincronização será retomada ao reconectar.');return;}
    if(!client){await render();notify('CRUD local ativo. Biblioteca Supabase não carregada.',true);return;}
    const session=await getSessionOrNull();
    if(!session?.user){await render();notify('Entre com sua conta Supabase para sincronizar.',true);return;}
    state.user=session.user;state.lastId=session.user.id;localStorage.setItem('raiz_dados_last_user',state.lastId);
    state.busy=true;showLoading(true);
    try {
      const items=await query('products','getAll');
      for (const p of items.filter(x=>x.pending && myProduct(x))) {
        const body={id:p.id,owner_id:state.user.id,nome:p.nome,categoria:p.categoria,preco:p.preco,estoque:p.estoque,descricao:p.descricao,ativo:p.ativo,deleted_at:p.deleted_at,updated_at:p.updated_at};
        const {error}=await client.from('raiz_produtos').upsert(body,{onConflict:'id'});
        if(error)throw error;
        await query('products','put',{...p,owner_id:state.user.id,pending:false});
      }
      const profile=await query('profiles','get',state.user.id);
      const guestProfile=await query('profiles','get','guest');
      const pendingProfile=profile?.pending?profile:guestProfile?.pending?guestProfile:null;
      if(pendingProfile) {
        const {error} = pendingProfile.deleted
          ? await client.from('raiz_perfis').delete().eq('id',state.user.id)
          : await client.from('raiz_perfis').upsert({id:state.user.id,nome:pendingProfile.nome,telefone:pendingProfile.telefone,updated_at:pendingProfile.updated_at},{onConflict:'id'});
        if(error)throw error;
        await query('profiles','put',{...pendingProfile,id:state.user.id,pending:false});
        if(pendingProfile.id==='guest')await query('profiles','delete','guest');
      }
      const {data:remote,error:rerr}=await client.from('raiz_produtos').select('id,owner_id,nome,categoria,preco,estoque,descricao,ativo,updated_at,deleted_at').eq('owner_id',state.user.id);
      if(rerr)throw rerr;
      for(const p of (remote||[])){
        const local=await query('products','get',p.id);
        if(!local || (!local.pending && p.updated_at>=local.updated_at))await query('products','put',{...p,preco:Number(p.preco),pending:false});
      }
      const {data:remoteProfile,error:perr}=await client.from('raiz_perfis').select('id,nome,telefone,updated_at').eq('id',state.user.id).maybeSingle();
      if(perr)throw perr;
      const localProfile=await query('profiles','get',state.user.id);
      if(remoteProfile && (!localProfile?.pending))await query('profiles','put',{...remoteProfile,pending:false,deleted:false});
      notify('Sincronização com Supabase concluída.');
    }catch(e){notify('Sincronização não concluída: '+clientError(e),true);throw e;}
    finally{state.busy=false;showLoading(false);await render();}
  }
  async function init() {
    try {
      state.db=await openDb();
      $('product-form').addEventListener('submit',e=>saveProduct(e).catch(err=>notify(err.message,true)));
      $('reset-product').addEventListener('click',resetProductForm);
      $('search').addEventListener('input',()=>render());$('filter-category').addEventListener('change',()=>render());
      $('profile-form').addEventListener('submit',e=>saveProfile(e).catch(err=>notify(err.message,true)));
      $('delete-profile').addEventListener('click',()=>deleteProfile().catch(err=>notify(err.message,true)));
      $('auth-form').addEventListener('submit',authAction);$('logout').addEventListener('click',()=>logout().catch(err=>notify(err.message,true)));
      $('sync').addEventListener('click',()=>sync().catch(()=>{}));
      window.addEventListener('online',()=>sync().catch(()=>{}));window.addEventListener('offline',()=>render());
      const session=await getSessionOrNull();if(session?.user){state.user=session.user;state.lastId=state.user.id;localStorage.setItem('raiz_dados_last_user',state.lastId);}
      await render();
      if(navigator.onLine && state.user)await sync().catch(()=>{});
      else if(!client)notify('Supabase SDK offline: alterações ficam salvas neste dispositivo.');
    }catch(e){$('status').textContent='Erro de armazenamento';notify('Falha ao iniciar IndexedDB: '+e.message,true);}
  }
  init();
})();
