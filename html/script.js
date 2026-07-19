const app = document.getElementById('app');
const listEl = document.getElementById('list');
const searchEl = document.getElementById('search');

let state = null;
let query = '';

function resourceName() {
    try {
        if (typeof GetParentResourceName === 'function') return GetParentResourceName();
    } catch (e) {}
    return 'bsrp-garage';
}

function post(name, data) {
    return fetch('https://' + resourceName() + '/' + name, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json; charset=UTF-8' },
        body: JSON.stringify(data || {})
    }).then(function (r) {
        return r.json().catch(function () { return {}; });
    }).catch(function () { return {}; });
}

function renderList() {
    listEl.innerHTML = '';
    let vehicles = (state && state.vehicles) || [];
    const max = (state && state.maxVehicles) || 40;
    document.getElementById('vehCount').textContent = vehicles.length + ' / ' + max;

    if (query) {
        const q = query.toLowerCase();
        vehicles = vehicles.filter(function (v) {
            return (v.label || '').toLowerCase().indexOf(q) !== -1
                || (v.plate || '').toLowerCase().indexOf(q) !== -1
                || (v.modelName || '').toLowerCase().indexOf(q) !== -1;
        });
    }

    if (!vehicles.length) {
        listEl.innerHTML = '<div class="empty-hint">' +
            (state && state.isImpound
                ? 'No vehicles to recover.'
                : 'No vehicles stored yet. Drive in and press STORE CURRENT.') +
            '</div>';
        return;
    }

    vehicles.forEach(function (v) {
        const card = document.createElement('div');
        card.className = 'card';

        const top = document.createElement('div');
        top.className = 'card-top';
        const info = document.createElement('div');
        info.innerHTML =
            '<div class="card-title">' + (v.label || v.modelName || 'Vehicle') + '</div>' +
            '<div class="card-meta">' + (v.modelName || '—') +
            ' · ' + (v.plate || 'NO PLATE') +
            ' · ' + (v.garage || 'Garage') + '</div>';
        const badge = document.createElement('span');
        const st = v.state || 'garaged';
        badge.className = 'badge-state ' + st;
        badge.textContent = st.toUpperCase();
        top.appendChild(info);
        top.appendChild(badge);
        card.appendChild(top);

        const actions = document.createElement('div');
        actions.className = 'card-actions';

        const rename = document.createElement('input');
        rename.type = 'text';
        rename.placeholder = 'Rename…';
        rename.maxLength = 24;
        rename.value = v.label || '';

        const saveName = document.createElement('button');
        saveName.type = 'button';
        saveName.className = 'btn tiny ghost';
        saveName.textContent = 'NAME';
        saveName.addEventListener('click', function () {
            post('rename', { uid: v.uid, label: rename.value });
        });

        const take = document.createElement('button');
        take.type = 'button';
        take.className = 'btn tiny primary';
        if (state && state.isImpound) {
            take.textContent = 'RECOVER';
            take.disabled = false;
        } else {
            take.textContent = 'TAKE OUT';
            take.disabled = st === 'out';
        }
        take.addEventListener('click', function () {
            post('retrieve', { uid: v.uid });
        });

        const del = document.createElement('button');
        del.type = 'button';
        del.className = 'btn tiny danger';
        del.textContent = 'DEL';
        del.addEventListener('click', function () {
            post('delete', { uid: v.uid });
        });

        actions.appendChild(rename);
        actions.appendChild(saveName);
        actions.appendChild(take);
        actions.appendChild(del);
        card.appendChild(actions);
        listEl.appendChild(card);
    });
}

function openUi(data) {
    state = data || {};
    query = '';
    searchEl.value = '';
    document.getElementById('shopName').textContent = state.shopName || 'GARAGE';
    document.getElementById('subtitle').textContent = state.subtitle || '';
    document.getElementById('garageName').textContent = state.garageName || 'Garage';
    document.getElementById('sectionTitle').textContent =
        state.isImpound ? 'Recover vehicles' : 'Garage list';

    const storeBtn = document.getElementById('btnStore');
    if (state.isImpound) {
        storeBtn.style.display = 'none';
    } else {
        storeBtn.style.display = '';
        storeBtn.disabled = !state.canStore;
        storeBtn.textContent = state.canStore ? 'STORE CURRENT' : 'STORE (GET IN VEHICLE)';
    }

    app.classList.remove('hidden');
    renderList();
}

function closeUi() {
    app.classList.add('hidden');
    state = null;
    post('close', {});
}

document.getElementById('btnClose').addEventListener('click', closeUi);
document.getElementById('btnStore').addEventListener('click', function () {
    post('store', {});
});
document.getElementById('btnRefresh').addEventListener('click', function () {
    post('refresh', {});
});

searchEl.addEventListener('input', function () {
    query = (searchEl.value || '').trim();
    renderList();
});
searchEl.addEventListener('keydown', function (e) { e.stopPropagation(); });

window.addEventListener('message', function (event) {
    const msg = event.data || {};
    if (msg.action === 'open') {
        openUi(msg.data);
    } else if (msg.action === 'close') {
        app.classList.add('hidden');
        state = null;
    } else if (msg.action === 'update') {
        state = Object.assign(state || {}, msg.data || {});
        if (!app.classList.contains('hidden')) {
            const storeBtn = document.getElementById('btnStore');
            if (state.isImpound) {
                storeBtn.style.display = 'none';
            } else {
                storeBtn.style.display = '';
                storeBtn.disabled = !state.canStore;
            }
            document.getElementById('garageName').textContent = state.garageName || 'Garage';
            renderList();
        }
    }
});

document.addEventListener('keydown', function (e) {
    if (app.classList.contains('hidden')) return;
    if (e.key === 'Escape') {
        const tag = (document.activeElement && document.activeElement.tagName) || '';
        if (tag === 'INPUT') return;
        closeUi();
    }
});
